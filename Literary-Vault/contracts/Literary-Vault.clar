;; Literary Vault - Decentralized Publishing Platform
;; A smart contract for decentralized publishing with reader engagement tokens

;; Error codes
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-invalid-amount (err u105))

;; Contract owner
(define-constant contract-owner tx-sender)

;; Data variables
(define-data-var next-book-id uint u1)
(define-data-var total-engagement-tokens uint u0)

;; SIP-010 Token trait for engagement tokens
(define-fungible-token engagement-token)

;; Maps
(define-map books 
  { book-id: uint }
  {
    title: (string-ascii 100),
    author: principal,
    content-hash: (string-ascii 64),
    price: uint,
    total-purchases: uint,
    total-engagement: uint,
    is-active: bool,
    created-at: uint
  }
)

(define-map user-purchases
  { user: principal, book-id: uint }
  { purchased-at: uint, has-rated: bool }
)

(define-map book-ratings
  { book-id: uint, user: principal }
  { rating: uint, review-hash: (optional (string-ascii 64)) }
)

(define-map author-stats
  { author: principal }
  { total-books: uint, total-sales: uint, total-earnings: uint }
)

;; Read-only functions

(define-read-only (get-book (book-id uint))
  (map-get? books { book-id: book-id })
)

(define-read-only (get-user-purchase (user principal) (book-id uint))
  (map-get? user-purchases { user: user, book-id: book-id })
)

(define-read-only (get-book-rating (book-id uint) (user principal))
  (map-get? book-ratings { book-id: book-id, user: user })
)

(define-read-only (get-author-stats (author principal))
  (map-get? author-stats { author: author })
)

(define-read-only (get-engagement-token-balance (user principal))
  (ft-get-balance engagement-token user)
)

(define-read-only (get-total-engagement-tokens)
  (var-get total-engagement-tokens)
)

(define-read-only (has-purchased-book (user principal) (book-id uint))
  (is-some (map-get? user-purchases { user: user, book-id: book-id }))
)

;; Public functions

;; Publish a new book
(define-public (publish-book (title (string-ascii 100)) (content-hash (string-ascii 64)) (price uint))
  (let
    (
      (book-id (var-get next-book-id))
      (author tx-sender)
    )
    (asserts! (> price u0) err-invalid-amount)
    
    ;; Create book entry
    (map-set books
      { book-id: book-id }
      {
        title: title,
        author: author,
        content-hash: content-hash,
        price: price,
        total-purchases: u0,
        total-engagement: u0,
        is-active: true,
        created-at: stacks-block-height
      }
    )
    
    ;; Update author stats
    (map-set author-stats
      { author: author }
      (match (map-get? author-stats { author: author })
        existing-stats (merge existing-stats { total-books: (+ (get total-books existing-stats) u1) })
        { total-books: u1, total-sales: u0, total-earnings: u0 }
      )
    )
    
    ;; Increment next book ID
    (var-set next-book-id (+ book-id u1))
    
    ;; Mint engagement tokens to author for publishing
    (try! (ft-mint? engagement-token u100 author))
    (var-set total-engagement-tokens (+ (var-get total-engagement-tokens) u100))
    
    (ok book-id)
  )
)

;; Purchase a book
(define-public (purchase-book (book-id uint))
  (let
    (
      (book (unwrap! (map-get? books { book-id: book-id }) err-not-found))
      (buyer tx-sender)
      (author (get author book))
      (price (get price book))
    )
    (asserts! (get is-active book) err-not-found)
    (asserts! (is-none (map-get? user-purchases { user: buyer, book-id: book-id })) err-already-exists)
    
    ;; Transfer STX from buyer to author
    (try! (stx-transfer? price buyer author))
    
    ;; Record purchase
    (map-set user-purchases
      { user: buyer, book-id: book-id }
      { purchased-at: stacks-block-height, has-rated: false }
    )
    
    ;; Update book stats
    (map-set books
      { book-id: book-id }
      (merge book { total-purchases: (+ (get total-purchases book) u1) })
    )
    
    ;; Update author stats
    (map-set author-stats
      { author: author }
      (match (map-get? author-stats { author: author })
        existing-stats 
        {
          total-books: (get total-books existing-stats),
          total-sales: (+ (get total-sales existing-stats) u1),
          total-earnings: (+ (get total-earnings existing-stats) price)
        }
        { total-books: u0, total-sales: u1, total-earnings: price }
      )
    )
    
    ;; Mint engagement tokens to buyer for purchasing
    (try! (ft-mint? engagement-token u50 buyer))
    (var-set total-engagement-tokens (+ (var-get total-engagement-tokens) u50))
    
    (ok true)
  )
)

;; Rate and review a book (requires purchase)
(define-public (rate-book (book-id uint) (rating uint) (review-hash (optional (string-ascii 64))))
  (let
    (
      (book (unwrap! (map-get? books { book-id: book-id }) err-not-found))
      (purchase (unwrap! (map-get? user-purchases { user: tx-sender, book-id: book-id }) err-unauthorized))
      (rater tx-sender)
    )
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-amount)
    
    ;; Record rating
    (map-set book-ratings
      { book-id: book-id, user: rater }
      { rating: rating, review-hash: review-hash }
    )
    
    ;; Update purchase record to mark as rated
    (map-set user-purchases
      { user: rater, book-id: book-id }
      (merge purchase { has-rated: true })
    )
    
    ;; Update book engagement
    (map-set books
      { book-id: book-id }
      (merge book { total-engagement: (+ (get total-engagement book) u1) })
    )
    
    ;; Mint engagement tokens for rating
    (try! (ft-mint? engagement-token u25 rater))
    
    ;; Mint bonus tokens to author for receiving rating
    (try! (ft-mint? engagement-token u10 (get author book)))
    
    (var-set total-engagement-tokens (+ (var-get total-engagement-tokens) u35))
    
    (ok true)
  )
)

;; Transfer engagement tokens between users
(define-public (transfer-engagement-tokens (amount uint) (recipient principal))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (ft-transfer? engagement-token amount tx-sender recipient))
    (ok true)
  )
)

;; Deactivate book (author only)
(define-public (deactivate-book (book-id uint))
  (let
    (
      (book (unwrap! (map-get? books { book-id: book-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get author book)) err-unauthorized)
    
    (map-set books
      { book-id: book-id }
      (merge book { is-active: false })
    )
    
    (ok true)
  )
)

;; Reactivate book (author only)
(define-public (reactivate-book (book-id uint))
  (let
    (
      (book (unwrap! (map-get? books { book-id: book-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get author book)) err-unauthorized)
    
    (map-set books
      { book-id: book-id }
      (merge book { is-active: true })
    )
    
    (ok true)
  )
)

;; Update book price (author only)
(define-public (update-book-price (book-id uint) (new-price uint))
  (let
    (
      (book (unwrap! (map-get? books { book-id: book-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get author book)) err-unauthorized)
    (asserts! (> new-price u0) err-invalid-amount)
    
    (map-set books
      { book-id: book-id }
      (merge book { price: new-price })
    )
    
    (ok true)
  )
)

;; Initialize contract
(begin
  ;; Mint initial engagement tokens to contract owner
  (try! (ft-mint? engagement-token u1000 contract-owner))
  (var-set total-engagement-tokens u1000)
)