
A blockchain-based platform that enables renters to progressively build equity toward homeownership through their monthly rental payments. Each property is represented as an NFT, with rental contributions tracked on-chain and automatically applied toward the purchase price.

## Overview

This smart contract system transforms traditional renting into a pathway to ownership. Property owners list their homes with defined purchase prices and rental terms, while tenants make monthly payments that accumulate as equity. Once accumulated payments reach the full purchase price, ownership of the property NFT automatically transfers to the tenant.

## Core Features

- **Property NFT Minting**: Property owners can tokenize their real estate as unique NFTs with metadata including purchase price, monthly rent amount, and rental terms
- **Rental Payment Processing**: Tenants make monthly payments that are split between the property owner and an equity accumulation pool
- **Equity Tracking**: All rental contributions are recorded on-chain, providing transparent tracking of progress toward full ownership
- **Automatic Ownership Transfer**: When accumulated equity reaches 100% of the purchase price, the property NFT transfers to the tenant
- **Early Buyout Option**: Tenants can pay the remaining balance at any time to immediately acquire ownership
- **Payment History**: Complete on-chain record of all rental payments and equity accumulation
- **Contract Cancellation**: Property owners can cancel agreements (with protections for tenant equity) or tenants can withdraw from agreements

## How It Works

1. **Property Listing**: Owner mints a property NFT with purchase price of 10,000 STX and monthly rent of 500 STX
2. **Tenant Agreement**: Renter initiates a rental agreement and becomes the active tenant
3. **Monthly Payments**: Tenant pays 500 STX monthly, with each payment adding to their equity position
4. **Equity Accumulation**: After 20 months of payments (20 × 500 = 10,000 STX), tenant reaches 100% equity
5. **Ownership Transfer**: Property NFT automatically transfers to tenant, completing the rent-to-own journey

## Contract Functions

### Property Management
- `mint-property`: Create a new property NFT with pricing and rental terms
- `get-property-details`: Retrieve all information about a specific property
- `get-property-owner`: Check current owner of a property NFT

### Rental Operations
- `start-rental-agreement`: Begin a rent-to-own contract for a property
- `make-rental-payment`: Submit monthly rental payment and accumulate equity
- `execute-early-buyout`: Pay remaining balance to immediately acquire ownership
- `cancel-rental-agreement`: Terminate an active rental contract

### Equity Tracking
- `get-equity-position`: Check accumulated equity for a specific property and tenant
- `get-payment-history`: View complete payment record for a property
- `calculate-remaining-balance`: Determine how much equity remains to reach ownership

## Technical Specifications

- Built with Clarity smart contract language
- Compliant with SIP-009 NFT standard principles
- Immutable payment records stored on Stacks blockchain
- Atomic transactions ensure payment and equity updates are synchronized
- No external dependencies or cross-contract calls

## Use Cases

- First-time homebuyers who want to build equity while renting
- Property investors offering alternative financing options
- Markets with high barriers to traditional mortgage qualification
- Transparent rent-to-own arrangements with verifiable payment history
- Estate planning with programmable ownership transfer conditions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd rent-to-own-housing
npm install
```

### Testing

```bash
clarinet check
clarinet test
```

### Deployment

Configure your deployment settings in `Clarinet.toml` and deploy to Devnet, Testnet, or Mainnet using Clarinet deployment commands.

## Project Structure

```
rent-to-own-housing/
├── contracts/
│   └── housing-nft.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- Only property owners can mint new property NFTs
- Only active tenants can make payments on their assigned property
- Equity cannot be withdrawn or reversed once recorded
- Ownership transfers are irreversible once equity reaches 100%
- Contract includes checks to prevent double-payments in the same block

## License

MIT License
