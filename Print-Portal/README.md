# 3D Design And Print Marketplace Smart Contract

## Overview

A decentralized marketplace smart contract built on the Stacks blockchain that enables buying and selling of 3D printable designs and connects users with printing service providers. The platform facilitates secure transactions, manages design ownership, and includes a comprehensive rating system.

## Features

### Core Functionality

- **Design Marketplace**: Creators can list 3D printable designs with IPFS-stored files
- **Service Provider Network**: Print service providers can register and offer printing services
- **Secure Transactions**: Automated payment processing with platform commission handling
- **Ownership Tracking**: Digital rights management for purchased designs
- **Rating System**: Dual rating system for both designs and service providers
- **Order Management**: Complete order lifecycle tracking from creation to completion

### Security Features

- Emergency pause mechanism for critical situations
- Input validation and sanitization
- Access control for all sensitive operations
- Protection against self-purchases and duplicate ratings

## Technical Specifications

### Design Categories

1. Electronics
2. Automotive
3. Home Goods
4. Toys and Games
5. Jewelry and Accessories
6. Miscellaneous

### Order Status States

1. Pending
2. In Progress
3. Completed
4. Cancelled
5. Disputed

### Commission Structure

- Default platform commission: 2.5 percent (250 basis points)
- Adjustable by contract owner (maximum 10 percent)
- Applied to all design sales and print service orders

## Public Functions

### Design Management

**publish-design**
```clarity
(publish-design 
    (design-name (string-ascii 64))
    (design-description (string-ascii 256))
    (category-type uint)
    (price-microstx uint)
    (file-content-hash (string-ascii 64))
    (preview-image-hash (string-ascii 64))
)
```
Creates a new design listing on the marketplace.

**modify-design-listing**
```clarity
(modify-design-listing
    (design-identifier uint)
    (design-name (string-ascii 64))
    (design-description (string-ascii 256))
    (price-microstx uint)
    (listing-active bool)
)
```
Updates existing design listing details. Only callable by the design creator.

### Service Provider Functions

**register-printing-service**
```clarity
(register-printing-service
    (business-name (string-ascii 64))
    (service-description (string-ascii 256))
    (geographic-location (string-ascii 64))
    (rate-per-hour-microstx uint)
)
```
Registers a new printing service provider profile.

**update-provider-profile**
```clarity
(update-provider-profile
    (business-name (string-ascii 64))
    (service-description (string-ascii 256))
    (geographic-location (string-ascii 64))
    (rate-per-hour-microstx uint)
    (accepting-orders bool)
)
```
Updates service provider profile information.

### Transaction Functions

**execute-design-purchase**
```clarity
(execute-design-purchase (design-identifier uint))
```
Purchases a design, transferring ownership rights to the buyer.

**create-custom-print-order**
```clarity
(create-custom-print-order
    (provider-address principal)
    (estimated-cost-microstx uint)
    (order-notes (string-ascii 256))
)
```
Creates a print order without an associated design file.

**create-design-print-order**
```clarity
(create-design-print-order
    (provider-address principal)
    (design-identifier uint)
    (estimated-cost-microstx uint)
    (order-notes (string-ascii 256))
)
```
Creates a print order using a previously purchased design.

**change-order-status**
```clarity
(change-order-status (order-identifier uint) (updated-status uint))
```
Updates order status. Only callable by the service provider.

**finalize-print-order-payment**
```clarity
(finalize-print-order-payment (order-identifier uint))
```
Completes payment for a print order. Only callable by the buyer when order is in progress.

### Rating Functions

**submit-design-rating**
```clarity
(submit-design-rating (design-identifier uint) (rating-value uint))
```
Submits a rating (1-5) for a purchased design.

**submit-provider-rating**
```clarity
(submit-provider-rating (provider-address principal) (order-identifier uint) (rating-value uint))
```
Submits a rating (1-5) for a service provider after order completion.

### Administrative Functions

**toggle-contract-pause**
```clarity
(toggle-contract-pause (pause-state bool))
```
Enables or disables contract functionality. Owner only.

**update-commission-rate**
```clarity
(update-commission-rate (new-rate-bps uint))
```
Updates platform commission rate in basis points. Owner only.

**withdraw-platform-revenue**
```clarity
(withdraw-platform-revenue (withdrawal-amount uint))
```
Withdraws accumulated platform revenue. Owner only.

## Read-Only Functions

- `get-pause-status`: Returns current pause state
- `get-commission-rate`: Returns current commission rate
- `get-design-details`: Retrieves design listing information
- `get-provider-details`: Retrieves service provider profile
- `get-order-details`: Retrieves order information
- `check-design-ownership`: Verifies if buyer owns a design
- `get-buyer-design-rating`: Retrieves buyer's rating for a design
- `get-buyer-provider-rating`: Retrieves buyer's rating for a provider
- `get-total-platform-earnings`: Returns accumulated platform revenue

## Error Codes

- **404**: Resource not found
- **401**: Unauthorized access
- **400**: Invalid price
- **402**: Insufficient funds
- **403**: Self-purchase attempted
- **405**: Invalid rating value
- **406**: Order not completed
- **407**: Already rated
- **408**: Invalid input
- **409**: Resource already exists
- **422**: Invalid status
- **503**: Contract paused

## Data Structures

### Design Listings
Stores comprehensive design metadata including creator, pricing, file hashes, sales metrics, and ratings.

### Provider Profiles
Contains service provider information including business details, location, rates, and performance metrics.

### Order Records
Tracks all transaction details from creation to completion with status updates and associated metadata.

### Ownership Maps
- `buyer-design-ownership`: Tracks which designs each buyer owns
- `buyer-design-ratings`: Stores individual ratings for designs
- `buyer-provider-ratings`: Stores individual ratings for providers

## Usage Flow

### For Design Creators
1. Publish design with IPFS hashes
2. Manage listing price and availability
3. Receive payments automatically (minus platform commission)
4. Track sales and ratings

### For Buyers
1. Browse and purchase designs
2. Receive ownership rights
3. Create print orders with owned designs
4. Rate designs and service providers

### For Service Providers
1. Register provider profile
2. Accept and manage print orders
3. Update order status through lifecycle
4. Receive payments upon order completion
5. Build reputation through ratings