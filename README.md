# Eudaimonia NFT Marketplace

**A comprehensive NFT marketplace for the Stacks blockchain featuring fractional ownership, auctions, fixed-price sales, and democratic governance.**

---

## Overview

Eudaimonia is a fully-featured decentralized NFT marketplace built on the Stacks blockchain using Clarity smart contracts. The platform introduces innovative fractional ownership capabilities, enabling multiple users to co-own valuable NFTs while maintaining democratic control over sale decisions.

### Key Features

- **Fixed-Price Listings** - Traditional buy-now NFT sales with customizable royalties
- **Time-Bound Auctions** - Competitive bidding with automatic escrow and bid increments
- **Fractional NFT Ownership** - Revolutionary system for splitting NFT ownership into tradeable shares
- **Democratic Governance** - Shareholder voting on fractional NFT sales with >50% approval requirements
- **Private Offers** - Direct peer-to-peer NFT offers with escrow protection
- **Lazy Minting** - Gas-efficient deferred minting until first sale
- **Revenue Distribution** - Automated profit sharing for fractional NFT holders
- **Creator Royalties** - Built-in royalty support up to 10% per transaction
- **User Reputation System** - Track trading history, volume, and reputation scores

---

## Novel Innovation: Fractional NFT Ownership

The standout feature of Eudaimonia is its fractional ownership system, which democratizes access to high-value NFTs and provides liquidity to NFT holders.

### How It Works

1. **Fractionalization** - NFT owners can split their assets into multiple shares (e.g., 1,000 shares)
2. **Share Trading** - Shares can be bought and sold independently at market-determined prices
3. **Governance** - Shareholders vote on proposals to sell the underlying NFT
4. **Sale Execution** - When >50% of shares vote in favor, the NFT can be sold
5. **Proceeds Distribution** - Sale proceeds are distributed proportionally to shareholders

### Use Cases

- **Collective Ownership** - Groups can pool funds to acquire expensive NFTs
- **Liquidity Solutions** - NFT holders can sell portions while retaining ownership
- **Speculative Trading** - Trade fractional interests without full asset commitment
- **Revenue Sharing** - Distribute ongoing revenues (e.g., from IP licensing) to shareholders

---

## Architecture

### Contract Structure

```
Eudaimonia Smart Contract
│
├── Core Marketplace
│   ├── Fixed-Price Listings
│   ├── Auctions with Escrow
│   └── Private Offers
│
├── Fractional Ownership System
│   ├── NFT Fractionalization
│   ├── Share Trading
│   ├── Governance Proposals
│   ├── Voting Mechanism
│   └── Revenue Distribution
│
├── Supporting Features
│   ├── Lazy Minting
│   ├── User Profiles
│   ├── Royalty Management
│   └── Platform Fees
│
└── Admin Controls
    ├── Treasury Management
    ├── Marketplace Toggle
    └── Emergency Functions
```

### Security Design

- **Escrow System** - All bids and offers held securely in contract
- **Authorization Checks** - Strict validation on all state-changing operations
- **Double-Listing Prevention** - NFTs cannot be listed in multiple markets simultaneously
- **Safe Math** - Overflow protection through Clarity's built-in type system
- **Access Control** - Owner-only admin functions with explicit validation

### Gas Efficiency

- **Optimized Storage** - Minimal data stored on-chain with efficient mapping structures
- **Batch Operations** - Support for bundle sales (up to 10 NFTs)
- **Lazy Evaluation** - Deferred computation where possible
- **Direct Trait Calls** - Efficient NFT transfers using trait system

---

## Core Functions

### Fixed-Price Listings

#### Create Listing
```clarity
(create-listing (nft-contract <nft-trait>) (token-id uint) (price uint) 
                (royalty-percent uint) (royalty-recipient principal))
```
List an NFT for immediate purchase at a fixed price.

#### Buy Listing
```clarity
(buy-listing (listing-id uint) (nft-contract <nft-trait>))
```
Purchase a listed NFT, automatically distributing fees and royalties.

#### Cancel Listing
```clarity
(cancel-listing (listing-id uint))
```
Remove an active listing (seller only).

#### Update Price
```clarity
(update-listing-price (listing-id uint) (new-price uint))
```
Modify the listing price without canceling (seller only).

---

### Auctions

#### Create Auction
```clarity
(create-auction (nft-contract <nft-trait>) (token-id uint) (starting-price uint)
                (duration uint) (royalty-percent uint) (royalty-recipient principal))
```
Start a time-bound auction with customizable duration (1-30 days).

#### Place Bid
```clarity
(place-bid (auction-id uint) (bid-amount uint))
```
Submit a bid with automatic escrow. Minimum 5% increment over current bid required.

#### Finalize Auction
```clarity
(finalize-auction (auction-id uint) (nft-contract <nft-trait>))
```
Complete auction after end time, transferring NFT to highest bidder.

#### Cancel Auction
```clarity
(cancel-auction (auction-id uint))
```
Cancel auction and refund highest bidder (seller only).

---

### Fractional Ownership

#### Fractionalize NFT
```clarity
(fractionalize-nft (nft-contract <nft-trait>) (token-id uint) 
                   (total-shares uint) (share-price uint))
```
Split an NFT into tradeable shares. The NFT is transferred to contract vault.

#### Buy Shares
```clarity
(buy-shares (fraction-id uint) (share-amount uint))
```
Purchase fractional shares from the current holder.

#### Propose Sale
```clarity
(propose-sale (fraction-id uint) (sale-price uint) (proposal-id uint) (voting-duration uint))
```
Create a proposal to sell the underlying NFT (requires share ownership).

#### Vote on Proposal
```clarity
(vote-on-proposal (fraction-id uint) (proposal-id uint) (vote-for bool))
```
Cast votes weighted by share ownership. One vote per shareholder per proposal.

#### Execute Sale
```clarity
(execute-fractional-sale (fraction-id uint) (proposal-id uint) 
                         (buyer principal) (nft-contract <nft-trait>))
```
Execute approved sale (>50% votes required). Proceeds added to revenue pool.

#### Claim Proceeds
```clarity
(claim-fractional-proceeds (fraction-id uint))
```
Claim proportional share of sale proceeds after fractional sale execution.

#### Distribute Revenue
```clarity
(distribute-external-revenue (fraction-id uint) (revenue-amount uint))
```
Add external revenue (e.g., licensing fees) to fractional NFT pool.

#### Claim Revenue
```clarity
(claim-share-revenue (fraction-id uint))
```
Claim proportional share of accumulated revenue while NFT remains fractionalized.

---

### Private Offers

#### Make Offer
```clarity
(make-offer (nft-contract <nft-trait>) (token-id uint) (offer-amount uint)
            (target-seller principal) (duration uint))
```
Create private offer to specific seller. Amount held in escrow.

#### Accept Offer
```clarity
(accept-offer (offer-id uint) (nft-contract <nft-trait>))
```
Accept pending offer, transferring NFT and releasing escrowed funds.

#### Cancel Offer
```clarity
(cancel-offer (offer-id uint))
```
Withdraw offer and receive refund (offerer only).

---

### Lazy Minting

#### Register Lazy Mint
```clarity
(register-lazy-mint (signature-hash (buff 32)) (nft-contract <nft-trait>)
                    (token-id uint) (price uint) (royalty-percent uint) (expiry uint))
```
Register metadata for deferred minting.

#### Claim Lazy Mint
```clarity
(claim-lazy-mint (signature-hash (buff 32)))
```
Purchase and mint NFT in single transaction.

---

## Read-Only Functions

### Query Functions

```clarity
;; Get listing details
(get-listing (listing-id uint))

;; Get auction details
(get-auction (auction-id uint))

;; Get fractional NFT details
(get-fractional-nft (fraction-id uint))

;; Get user's share balance
(get-share-balance (fraction-id uint) (holder principal))

;; Get sale proposal details
(get-sale-proposal (fraction-id uint) (proposal-id uint))

;; Get user profile and reputation
(get-user-profile (user principal))

;; Get offer details
(get-offer (offer-id uint))

;; Get lazy mint details
(get-lazy-mint (signature-hash (buff 32)))

;; Check if NFT is listed
(is-nft-listed (nft-contract principal) (token-id uint))

;; Check if NFT is in auction
(is-nft-in-auction (nft-contract principal) (token-id uint))

;; Get marketplace enabled status
(get-marketplace-status)
```

### Calculation Functions

```clarity
;; Calculate platform fee for given price
(calculate-platform-fee (price uint))

;; Calculate royalty amount
(calculate-royalty (price uint) (royalty-percent uint))

;; Calculate share value
(calculate-share-value (fraction-id uint) (share-amount uint))

;; Get user's ownership percentage
(get-user-share-percentage (fraction-id uint) (user principal))

;; Get marketplace statistics
(get-marketplace-stats)
```

---

## Fee Structure

### Platform Fees
- **Marketplace Fee**: 2.5% (250 basis points) on all sales
- Applied to listings, auctions, offers, and fractional sales
- Collected in STX and sent to platform treasury

### Creator Royalties
- **Maximum**: 10% (1000 basis points)
- **Configurable**: Set per listing/auction
- Automatically distributed on each sale
- Supports any principal as royalty recipient

### Example Fee Calculation

For a 1,000 STX sale with 5% royalty:
- **Platform Fee**: 25 STX (2.5%)
- **Creator Royalty**: 50 STX (5%)
- **Seller Proceeds**: 925 STX

---

## Admin Functions

### Treasury Management
```clarity
(set-platform-treasury (new-treasury principal))
```
Update the address receiving platform fees (owner only).

### Marketplace Control
```clarity
(toggle-marketplace)
```
Enable/disable the entire marketplace (owner only).

### Emergency Functions
```clarity
(emergency-withdraw (auction-id uint))
```
Refund escrowed auction bids in emergency situations (owner only, requires marketplace disabled).

---

## User Reputation System

The contract tracks user activity and builds reputation scores:

- **Sales Completed**: Total number of successful sales
- **Purchases Completed**: Total number of successful purchases
- **Total Volume**: Cumulative transaction value in STX
- **Reputation Score**: Calculated score (increments by 10 per transaction)

Access via: `(get-user-profile (user principal))`

---

## Constants and Limits

### Auction Constraints
- **Minimum Duration**: 144 blocks (~1 day)
- **Maximum Duration**: 4,320 blocks (~30 days)
- **Minimum Bid Increment**: 5% over current bid

### Fee Limits
- **Platform Fee**: Fixed at 2.5%
- **Maximum Royalty**: 10%

### Operational Limits
- **Bundle Size**: Up to 10 NFTs per bundle
- **Share Amount**: No maximum (uint type limit)

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation requires contract owner |
| u101 | err-not-authorized | Caller not authorized for operation |
| u102 | err-listing-not-found | Listing does not exist or inactive |
| u103 | err-auction-not-found | Auction does not exist or inactive |
| u104 | err-invalid-price | Price must be greater than zero |
| u105 | err-auction-ended | Auction has already ended |
| u106 | err-auction-active | Auction still active (cannot finalize) |
| u107 | err-bid-too-low | Bid does not meet minimum requirements |
| u108 | err-transfer-failed | NFT transfer operation failed |
| u109 | err-already-listed | NFT already listed or in auction |
| u110 | err-invalid-royalty | Royalty exceeds maximum (10%) |
| u111 | err-invalid-duration | Auction duration out of bounds |
| u112 | err-fraction-not-found | Fractional NFT does not exist |
| u113 | err-insufficient-shares | Not enough shares for operation |
| u114 | err-sale-not-approved | Proposal did not receive >50% approval |
| u115 | err-invalid-shares | Share amount must be greater than zero |
| u116 | err-not-fractionalized | NFT is not fractionalized |
| u117 | err-still-fractionalized | NFT remains fractionalized (claim unavailable) |
| u118 | err-payment-failed | Payment transfer failed |

---

## NFT Trait Interface

Eudaimonia requires NFT contracts to implement the following trait:

```clarity
(define-trait nft-trait
  (
    (transfer (uint principal principal) (response bool uint))
    (get-owner (uint) (response (optional principal) uint))
  )
)
```

### Trait Requirements
- **transfer**: Transfer token from sender to recipient
- **get-owner**: Return current owner of token (optional for read operations)

---

## Integration Guide

### For NFT Projects

1. **Implement NFT Trait**: Ensure your NFT contract implements the required trait interface
2. **Approve Marketplace**: Users must own NFTs before listing
3. **Call Listing Functions**: Use `create-listing` or `create-auction` with your contract reference

### Example Integration

```clarity
;; User lists NFT for sale
(contract-call? .eudaimonia create-listing 
  .my-nft-contract 
  u42                    ;; token-id
  u1000000               ;; price (1,000 STX)
  u500                   ;; 5% royalty
  'ST1CREATOR...)        ;; royalty recipient
```

### For Buyers

```clarity
;; Purchase listed NFT
(contract-call? .eudaimonia buy-listing 
  u1                     ;; listing-id
  .my-nft-contract)
```

### For Fractional Ownership

```clarity
;; Fractionalize NFT into 1000 shares
(contract-call? .eudaimonia fractionalize-nft
  .my-nft-contract
  u42                    ;; token-id
  u1000                  ;; total shares
  u1000                  ;; price per share (1 STX)
)

;; Buy 100 shares
(contract-call? .eudaimonia buy-shares
  u1                     ;; fraction-id
  u100)                  ;; share amount
```

---

## Use Case Scenarios

### Scenario 1: High-Value Art Collective
A group of 10 collectors want to co-own a rare NFT artwork valued at 100,000 STX:
1. One member purchases the NFT
2. Fractionalizes it into 10,000 shares at 10 STX per share
3. Each collector buys 1,000 shares (10,000 STX total)
4. Group votes democratically on future sale or exhibition opportunities
5. Revenues from exhibitions distributed proportionally

### Scenario 2: NFT Liquidity
An NFT holder needs partial liquidity but wants to retain majority control:
1. Fractionalizes NFT into 1,000 shares
2. Sells 400 shares to market (40% ownership)
3. Retains 600 shares (60% voting power)
4. Maintains control over sale decisions
5. Can repurchase shares later to reconsolidate ownership

### Scenario 3: Competitive Auction
Multiple bidders compete for a limited edition NFT:
1. Seller creates 7-day auction with 10 STX starting price
2. Bidder A places 100 STX bid (escrowed automatically)
3. Bidder B places 110 STX bid (5% increment, Bidder A refunded)
4. Bidding continues until auction end
5. Winner receives NFT, seller receives payment minus fees

### Scenario 4: Direct Private Sale
Collector wants to purchase specific NFT from known owner:
1. Makes private offer of 5,000 STX with 3-day expiry
2. Offer amount locked in escrow
3. Seller accepts offer within timeframe
4. NFT and funds transfer automatically
5. Marketplace fee deducted, remainder sent to seller

---

## Economic Model

### Revenue Streams

**For Platform**:
- 2.5% platform fee on all transactions
- Collected in STX
- Sustainable revenue without excessive extraction

**For Creators**:
- Configurable royalties up to 10%
- Perpetual revenue on secondary sales
- Direct payment on each transaction

**For Shareholders** (Fractional NFTs):
- Proportional sale proceeds
- Ongoing revenue distribution
- Trading profit potential on share appreciation

### Value Proposition

**For Buyers**:
- Transparent fee structure
- Escrow protection
- Access to fractional ownership
- Democratic governance rights

**For Sellers**:
- Multiple listing options
- Automated royalty collection
- Liquidity through fractionalization
- Competitive auction mechanism

**For Communities**:
- Collective ownership models
- Shared governance
- Revenue participation
- Reduced barrier to entry for high-value assets

---

## Smart Contract Details

### Contract Name
`eudaimonia`

### Language
Clarity (Stacks Blockchain)

### Audit Status
⚠️ **Not yet audited** - This is a reference implementation. Professional audit recommended before mainnet deployment.

### Testing Recommendations

Before production deployment:
1. **Unit Testing**: Test all public functions with edge cases
2. **Integration Testing**: Test with real NFT contracts
3. **Security Audit**: Professional third-party audit
4. **Economic Analysis**: Game theory and incentive alignment review
5. **Gas Optimization**: Profiling and optimization pass
6. **Testnet Deployment**: Extended testing on Stacks testnet

---

## Future Enhancements

### Potential Roadmap Items

**V2 Features**:
- Multi-signature support for high-value fractional NFTs
- Time-weighted voting in governance proposals
- Automated market makers for share liquidity
- Cross-contract bundle sales (multiple NFT collections)
- Rental and leasing mechanisms
- Enhanced reputation system with on-chain verification

**Governance Improvements**:
- Proposal discussion period before voting
- Quadratic voting options
- Delegation mechanisms
- Veto rights for original fractionalizer

**DeFi Integration**:
- Collateralized lending against fractional shares
- Yield generation on escrowed funds
- Liquidity mining incentives
- DAO treasury integration

---

## Security Considerations

### For Users

1. **Verify Contract Address**: Always verify you're interacting with the official contract
2. **Check NFT Ownership**: Ensure NFT ownership before listing
3. **Understand Fractionalization**: Once fractionalized, you share control with other shareholders
4. **Monitor Proposals**: Active participation in governance protects your interests
5. **Validate Offers**: Verify offer authenticity before accepting

### For Developers

1. **Trait Compliance**: Ensure NFT contracts properly implement required trait
2. **Access Control**: Never bypass authorization checks
3. **State Validation**: Always validate state before operations
4. **Emergency Procedures**: Understand admin emergency functions
5. **Upgrade Path**: Plan for potential contract migrations
