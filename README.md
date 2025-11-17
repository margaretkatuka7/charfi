
## Overview

CharFi is a decentralized platform for tokenizing and managing biochar carbon credits. The system enables farmers, land stewards, and carbon producers to register biochar production batches, verify carbon sequestration claims, and trade carbon credits as fungible tokens on the blockchain.

Biochar is a carbon-rich material produced through pyrolysis of organic biomass. When applied to soil, it sequesters atmospheric carbon for centuries while improving soil health. CharFi bridges the gap between physical carbon sequestration and digital carbon markets.

## Core Features

### Biochar Batch Registration
- Register biochar production batches with detailed metadata
- Track feedstock type, production date, weight, and carbon content
- Link batches to specific geographic locations and producers

### Carbon Credit Minting
- Convert verified biochar batches into tradable carbon credits
- Each credit represents 1 kilogram of sequestered CO2 equivalent
- Automated calculation based on biochar weight and carbon content percentage

### Verification System
- Multi-step verification workflow for batch authenticity
- Authorized verifiers can approve or reject batches
- Verification status tracking and audit trail

### Credit Trading
- Transfer carbon credits between users
- Batch credit transfers for efficiency
- Transparent ownership tracking

### Retirement Mechanism
- Permanently retire credits to offset carbon emissions
- Retirement records with reason and timestamp
- Prevents double-counting of carbon offsets

### Analytics and Reporting
- Track total credits minted, retired, and in circulation
- Producer-level statistics and performance metrics
- Batch-level audit history

## Technical Architecture

### Data Structures

**Biochar Batch**
- Unique batch identifier
- Producer principal address
- Feedstock type (wood, agricultural waste, etc.)
- Production timestamp
- Weight in kilograms
- Carbon content percentage
- Geographic coordinates
- Verification status

**Carbon Credit**
- Fungible token standard
- Backed by verified biochar batches
- Transferable and retirable

**User Profiles**
- Role-based access (producer, verifier, trader)
- Credit balance tracking
- Activity history

### Smart Contract Functions

**Administrative**
- Initialize system with owner
- Add/remove authorized verifiers
- Pause/unpause system operations

**Producer Operations**
- Register new biochar batches
- Update batch metadata (before verification)
- View batch status and history

**Verifier Operations**
- Approve biochar batches and mint credits
- Reject batches with reasons
- Query pending verifications

**Trading Operations**
- Transfer credits to other users
- Check credit balances
- View transaction history

**Retirement Operations**
- Retire credits with reason documentation
- Query retirement records
- Generate retirement certificates

### Security Features

- Owner-only administrative functions
- Role-based access control for verifiers
- Immutable records post-verification
- Protection against double-minting
- Safe arithmetic operations to prevent overflow

## Installation

```bash
# Clone the repository
git clone <repository-url>
cd charfi

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage Examples

### Register a Biochar Batch
```clarity
(contract-call? .biochar-credits register-batch 
  u1000  ;; weight in kg
  u75    ;; carbon content 75%
  "Hardwood feedstock from sustainable forestry"
  "Wood"
  u1234567890  ;; production timestamp
  37.7749      ;; latitude
  -122.4194)   ;; longitude
```

### Verify and Mint Credits
```clarity
(contract-call? .biochar-credits verify-and-mint-credits u1)
```

### Transfer Credits
```clarity
(contract-call? .biochar-credits transfer-credits 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC u500)
```

### Retire Credits
```clarity
(contract-call? .biochar-credits retire-credits u100 "Corporate carbon neutrality program Q1 2025")
```

## Project Structure

```
charfi/
├── contracts/
│   └── biochar-credits.clar
├── tests/
│   └── biochar-credits.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

Contributions are welcome! Please ensure all tests pass before submitting pull requests.

## License

MIT License
