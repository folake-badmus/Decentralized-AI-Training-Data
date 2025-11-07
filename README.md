# Decentralized AI Training Data Marketplace

A comprehensive Clarity smart contract for buying and selling AI training datasets on the Stacks blockchain with built-in reputation systems, dispute resolution, and platform governance.

## Overview

This marketplace enables data providers to monetize their AI training datasets while giving buyers secure access to quality data. The contract handles payments, access control, ratings, and disputes in a fully decentralized manner.

## Key Features

### 📊 Dataset Management
- **List Datasets**: Sellers can list datasets with metadata including title, description, category, format, and pricing
- **Update Pricing**: Dynamic price adjustments for active datasets
- **Toggle Status**: Activate/deactivate dataset listings
- **Data Integrity**: SHA-256 hash storage for dataset verification

### 💰 Secure Transactions
- **Direct STX Payments**: Automatic fund distribution between sellers and platform
- **Platform Fee System**: Configurable fee (default 5%)
- **Anti-Fraud Protection**: Prevents self-purchases and duplicate transactions
- **Access Control**: Automatic access grant upon successful purchase

### ⭐ Rating & Reputation System
- **5-Star Reviews**: Buyers rate purchased datasets (1-5 scale)
- **Written Feedback**: Detailed reviews with each rating
- **Aggregate Ratings**: Automatic calculation of average ratings per dataset
- **Seller Reputation**: Comprehensive seller profiles tracking sales, revenue, and ratings

### 🛡️ Dispute Resolution
- **Buyer Protection**: Create disputes for problematic purchases
- **Owner Arbitration**: Contract owner resolves disputes fairly
- **Reputation Impact**: Disputes affect seller reputation scores
- **Transparent History**: All disputes are recorded on-chain

### 🔐 Security Features
- **Input Validation**: All user inputs are validated before processing
- **Authorization Checks**: Role-based access control for sensitive operations
- **Safe Math**: Protected against overflow/underflow vulnerabilities
- **Comprehensive Error Handling**: 15+ specific error codes

## Contract Functions

### Public Functions

#### `list-dataset`
```clarity
(list-dataset 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (data-hash (string-ascii 64))
    (price uint)
    (sample-url (string-ascii 200))
    (total-records uint)
    (format (string-ascii 20))
)
```
**Description**: List a new dataset for sale  
**Returns**: Dataset ID  
**Requirements**: Price > 0, all fields non-empty

#### `purchase-dataset`
```clarity
(purchase-dataset (dataset-id uint))
```
**Description**: Purchase access to a dataset  
**Returns**: Boolean success  
**Requirements**: Sufficient STX balance, dataset exists and is active, not already purchased

#### `rate-dataset`
```clarity
(rate-dataset 
    (dataset-id uint)
    (rating uint)
    (review (string-ascii 500))
)
```
**Description**: Rate and review a purchased dataset  
**Returns**: Boolean success  
**Requirements**: Must have purchased dataset, rating 1-5, not already rated

#### `create-dispute`
```clarity
(create-dispute 
    (dataset-id uint)
    (reason (string-ascii 500))
)
```
**Description**: Create a dispute for a purchased dataset  
**Returns**: Dispute ID  
**Requirements**: Must have purchased the dataset

#### `update-dataset-status`
```clarity
(update-dataset-status (dataset-id uint) (is-active bool))
```
**Description**: Enable/disable a dataset listing  
**Returns**: Boolean success  
**Requirements**: Must be the dataset seller

#### `update-dataset-price`
```clarity
(update-dataset-price (dataset-id uint) (new-price uint))
```
**Description**: Update the price of a dataset  
**Returns**: Boolean success  
**Requirements**: Must be the dataset seller, price > 0

### Admin Functions (Owner Only)

#### `resolve-dispute`
```clarity
(resolve-dispute 
    (dispute-id uint)
    (resolution (string-ascii 500))
    (refund-buyer bool)
)
```
**Description**: Resolve a pending dispute  
**Returns**: Boolean success  
**Requirements**: Contract owner only

#### `update-platform-fee`
```clarity
(update-platform-fee (new-fee-bps uint))
```
**Description**: Update platform fee (max 10%)  
**Returns**: Boolean success  
**Requirements**: Contract owner only, fee ≤ 1000 basis points

#### `withdraw-earnings`
```clarity
(withdraw-earnings (amount uint))
```
**Description**: Withdraw accumulated platform fees  
**Returns**: Boolean success  
**Requirements**: Contract owner only, sufficient balance

### Read-Only Functions

- `get-dataset` - Retrieve dataset information
- `get-purchase` - Check purchase status
- `get-dataset-rating` - Get aggregate ratings
- `get-seller-reputation` - View seller stats
- `has-access` - Check user access to dataset
- `get-dispute` - View dispute details
- `get-platform-fee` - Current platform fee
- `calculate-fee` - Calculate fee for a price
- `get-user-rating` - Get user's rating for dataset

## Data Structures

### Dataset
```clarity
{
    seller: principal,
    title: string-ascii 100,
    description: string-ascii 500,
    category: string-ascii 50,
    data-hash: string-ascii 64,
    price: uint,
    sample-url: string-ascii 200,
    total-records: uint,
    format: string-ascii 20,
    created-at: uint,
    is-active: bool,
    total-sales: uint,
    total-revenue: uint
}
```

### Seller Reputation
```clarity
{
    total-sales: uint,
    total-revenue: uint,
    total-ratings: uint,
    average-rating: uint,
    dispute-count: uint,
    active-datasets: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-unauthorized | User not authorized |
| u103 | err-insufficient-funds | Insufficient balance |
| u104 | err-already-exists | Resource already exists |
| u105 | err-invalid-price | Price must be greater than 0 |
| u106 | err-already-purchased | Dataset already purchased |
| u107 | err-not-purchased | Must purchase before action |
| u108 | err-invalid-rating | Rating must be 1-5 |
| u109 | err-dispute-exists | Dispute already exists |
| u110 | err-invalid-status | Invalid status for operation |
| u111 | err-self-purchase | Cannot purchase own dataset |
| u112 | err-already-rated | Dataset already rated |
| u113 | err-invalid-percentage | Invalid percentage value |
| u114 | err-invalid-input | Invalid input parameter |
| u115 | err-empty-string | String cannot be empty |

## Usage Example

### Listing a Dataset
```clarity
(contract-call? .ai-marketplace list-dataset
    "Image Classification Dataset"
    "10,000 labeled images across 100 categories"
    "Computer Vision"
    "a1b2c3d4e5f6..."
    u1000000
    "https://example.com/sample"
    u10000
    "JSON"
)
```

### Purchasing a Dataset
```clarity
(contract-call? .ai-marketplace purchase-dataset u1)
```

### Rating a Dataset
```clarity
(contract-call? .ai-marketplace rate-dataset
    u1
    u5
    "Excellent quality data, well-labeled and diverse"
)
```

## Security Considerations

1. **Input Validation**: All user inputs are validated before processing
2. **Access Control**: Proper authorization checks on all sensitive functions
3. **Reentrancy Protection**: Uses Clarity's built-in protections
4. **Integer Overflow**: Safe math operations throughout
5. **Data Integrity**: Dataset hashes ensure data verification

## Deployment

1. Deploy the contract to Stacks blockchain
2. Contract deployer becomes the owner
3. Set initial platform fee (default 5%)
4. Sellers can start listing datasets
5. Buyers can purchase and rate datasets

## Future Enhancements

- Escrow system for dispute refunds
- Multi-tier pricing models
- Dataset bundling
- Subscription-based access
- Automated quality verification
- Off-chain data storage integration (IPFS/Arweave)

