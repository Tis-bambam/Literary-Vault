# Literary Vault - Decentralized Publishing Platform

A Clarity smart contract for decentralized book publishing and reader engagement on the Stacks blockchain. Literary Vault enables authors to publish books, readers to purchase and rate them, while rewarding engagement through a native token system.

## Features

### Core Functionality
- **Book Publishing**: Authors can publish books with metadata and set pricing
- **Book Purchasing**: Secure STX-based transactions between readers and authors
- **Rating System**: Verified purchasers can rate and review books (1-5 stars)
- **Engagement Tokens**: SIP-010 compliant fungible tokens reward platform participation
- **Author Management**: Authors can manage their published books (deactivate, reactivate, update pricing)

### Token Economics
- **Publishing Reward**: 100 engagement tokens for publishing a book
- **Purchase Reward**: 50 engagement tokens for purchasing a book
- **Rating Reward**: 25 engagement tokens for rating a book
- **Author Bonus**: 10 engagement tokens when receiving a rating
- **Transferable**: Users can transfer engagement tokens between accounts

## Smart Contract Architecture

### Data Structures

#### Books Map
```clarity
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
```

#### User Purchases Map
```clarity
{
  purchased-at: uint,
  has-rated: bool
}
```

#### Book Ratings Map
```clarity
{
  rating: uint,
  review-hash: (optional (string-ascii 64))
}
```

#### Author Statistics Map
```clarity
{
  total-books: uint,
  total-sales: uint,
  total-earnings: uint
}
```

### Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner only operation |
| u101 | Resource not found |
| u102 | Unauthorized access |
| u103 | Resource already exists |
| u104 | Insufficient balance |
| u105 | Invalid amount |

## Public Functions

### Publishing Functions

#### `publish-book`
```clarity
(define-public (publish-book 
  (title (string-ascii 100)) 
  (content-hash (string-ascii 64)) 
  (price uint)
))
```
Publishes a new book to the platform.

**Parameters:**
- `title`: Book title (max 100 ASCII characters)
- `content-hash`: IPFS or content hash (max 64 ASCII characters)
- `price`: Book price in microSTX (must be > 0)

**Returns:** Book ID (uint)

**Rewards:** 100 engagement tokens to author

#### `purchase-book`
```clarity
(define-public (purchase-book (book-id uint)))
```
Purchases a book using STX tokens.

**Parameters:**
- `book-id`: Unique identifier of the book

**Requirements:**
- Book must be active
- User must not have previously purchased the book
- User must have sufficient STX balance

**Rewards:** 50 engagement tokens to purchaser

#### `rate-book`
```clarity
(define-public (rate-book 
  (book-id uint) 
  (rating uint) 
  (review-hash (optional (string-ascii 64)))
))
```
Rates and optionally reviews a purchased book.

**Parameters:**
- `book-id`: Unique identifier of the book
- `rating`: Rating from 1-5
- `review-hash`: Optional hash of review content

**Requirements:**
- User must have purchased the book
- Rating must be between 1-5

**Rewards:** 25 tokens to rater, 10 tokens to author

### Management Functions

#### `deactivate-book` / `reactivate-book`
```clarity
(define-public (deactivate-book (book-id uint)))
(define-public (reactivate-book (book-id uint)))
```
Allows authors to temporarily disable/enable their books for purchase.

#### `update-book-price`
```clarity
(define-public (update-book-price (book-id uint) (new-price uint)))
```
Allows authors to update the price of their published books.

#### `transfer-engagement-tokens`
```clarity
(define-public (transfer-engagement-tokens (amount uint) (recipient principal)))
```
Transfers engagement tokens between users.

## Read-Only Functions

### Data Retrieval

- `get-book(book-id)`: Retrieve book information
- `get-user-purchase(user, book-id)`: Check user's purchase record
- `get-book-rating(book-id, user)`: Get user's rating for a book
- `get-author-stats(author)`: Retrieve author statistics
- `get-engagement-token-balance(user)`: Check user's token balance
- `get-total-engagement-tokens()`: Total tokens in circulation
- `has-purchased-book(user, book-id)`: Quick purchase verification

## Deployment Instructions

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) CLI tool
- Stacks wallet for deployment
- Node.js for testing

### Local Development

1. **Clone and Setup**
   ```bash
   git clone <repository-url>
   cd literary-vault
   clarinet check
   ```

2. **Run Tests**
   ```bash
   npm install
   npm test
   ```

3. **Local Console**
   ```bash
   clarinet console
   ```

### Mainnet Deployment

1. **Prepare Deployment**
   ```bash
   clarinet check
   clarinet test
   ```

2. **Deploy Contract**
   ```bash
   clarinet deploy --network mainnet
   ```

## Usage Examples

### Publishing a Book
```clarity
(contract-call? .literary-vault publish-book 
  "The Blockchain Chronicles" 
  "QmX7gH2pK9vM3nB4cR5dF8eL1wS6tY9uI0oP3qA5sD7fG" 
  u1000000) ;; 1 STX in microSTX
```

### Purchasing a Book
```clarity
(contract-call? .literary-vault purchase-book u1)
```

### Rating a Book
```clarity
(contract-call? .literary-vault rate-book 
  u1 
  u5 
  (some "QmReviewHashHere"))
```

## Security Considerations

### Access Control
- Only book authors can manage their books
- Only purchasers can rate books
- Prevents double purchases and duplicate ratings

### Economic Security
- Price validation prevents zero-cost books
- STX transfers are atomic with purchase records
- Token minting is controlled and tracked

### Data Integrity
- Content hashes ensure immutable references
- Purchase records are permanent
- Rating system prevents manipulation

## Token Economics Model

### Incentive Structure
The engagement token system creates a circular economy:

1. **Authors** are rewarded for content creation (100 tokens per book)
2. **Readers** are incentivized to purchase (50 tokens) and engage (25 tokens)
3. **Quality Content** receives additional rewards through ratings (10 tokens to authors)
4. **Community Building** through transferable tokens

### Token Distribution
- **Initial Supply**: 1,000 tokens to contract deployer
- **Publishing**: 100 tokens per book
- **Engagement**: 75-85 tokens per purchase/rating cycle
- **Sustainable Growth**: New tokens only minted through platform usage

## Future Enhancements

### Potential Upgrades
- **Royalty System**: Ongoing payments to authors
- **Collection Features**: Book series and collections
- **Advanced Analytics**: Reading time and engagement metrics
- **Social Features**: Following authors, wishlists
- **Governance**: Community voting on platform features

### Integration Possibilities
- **IPFS Integration**: Decentralized content storage
- **Oracle Integration**: Real-world data feeds
- **Cross-chain**: Bridge to other blockchain networks
- **Mobile Apps**: Native mobile interfaces

## Contributing

We welcome contributions to Literary Vault! Please:

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests
4. Submit a pull request
