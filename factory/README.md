# FactorStack

> Bitcoin Invoice Factoring Protocol on Stacks

FactorStack is a decentralized platform that enables businesses to tokenize and sell their Bitcoin-denominated invoices for immediate liquidity. Built on Stacks, it brings programmable invoice factoring to Bitcoin with full transparency and security.

##  Problem Statement

Traditional invoice factoring is:
- **Expensive**: High fees (3-5% or more)
- **Slow**: Takes days or weeks to process
- **Opaque**: Hidden fees and complex terms
- **Centralized**: Requires trust in intermediaries

FactorStack solves this by creating a trustless, transparent marketplace for invoice factoring on Bitcoin.

##  Features

- **Create Invoices**: Businesses can tokenize their Bitcoin-denominated invoices
- **Flexible Discounting**: Set custom discount rates (0-50%)
- **Instant Liquidity**: Get paid immediately when an investor funds your invoice
- **Transparent Fees**: Protocol fee of 2.5% (adjustable by governance)
- **On-Chain Settlement**: All transactions secured by Bitcoin through Stacks
- **Default Handling**: Built-in mechanisms for handling unpaid invoices

##  Architecture

### Core Components

1. **Invoice Creation**: Businesses create invoices with amount, debtor, discount rate, and due date
2. **Invoice Funding**: Investors browse and fund invoices at a discount
3. **Payment Settlement**: Debtors pay invoices, and investors receive the full amount
4. **Default Management**: Invoices can be marked as defaulted after the due date

### Smart Contract Functions

#### Read-Only Functions
- `get-invoice`: Retrieve invoice details by ID
- `get-user-invoices`: Get all invoices created by a user
- `get-investor-positions`: Get all invoices funded by an investor
- `calculate-discounted-amount`: Calculate the discounted price
- `calculate-protocol-fee`: Calculate the protocol fee
- `get-protocol-fee-bps`: Get current protocol fee in basis points

#### Public Functions
- `create-invoice`: Create a new invoice
- `fund-invoice`: Fund an existing invoice (investor)
- `pay-invoice`: Pay an invoice (debtor)
- `mark-defaulted`: Mark an invoice as defaulted after due date
- `set-protocol-fee`: Update protocol fee (owner only)

##  Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js v16 or higher
- Stacks wallet (Hiro Wallet recommended)

### Installation

```bash
# Clone the repository
git clone https://github.com/sharon177/FactorStack.git
cd factorstack

# Install Clarinet (if not already installed)
curl -L https://github.com/hirosystems/clarinet/releases/latest/download/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin

# Check installation
clarinet --version
```

### Local Development

```bash
# Check the contract
clarinet check

# Run tests
clarinet test

# Start local console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

##  Usage Examples

### Creating an Invoice

```clarity
(contract-call? .factorstack create-invoice
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; debtor address
  u100000000                                      ;; 100 STX invoice amount
  u500                                            ;; 5% discount rate (500 basis points)
  u1000                                           ;; due at block height 1000
)
```

### Funding an Invoice

```clarity
(contract-call? .factorstack fund-invoice u1)  ;; Fund invoice ID 1
```

### Paying an Invoice

```clarity
(contract-call? .factorstack pay-invoice u1)   ;; Pay invoice ID 1
```

### Marking as Defaulted

```clarity
(contract-call? .factorstack mark-defaulted u1)  ;; After due date has passed
```

##  Economics
### Fee Structure
- **Protocol Fee**: 2.5% (250 basis points) of the discounted amount
- **Discount Rate**: Set by invoice issuer (0-50%)

### Example Transaction
- Invoice Amount: 100 STX
- Discount Rate: 5%
- Discounted Amount: 95 STX
- Protocol Fee: 2.375 STX (2.5% of 95)
- Issuer Receives: 92.625 STX
- Investor Pays: 95 STX
- Investor Receives (on payment): 100 STX
- Investor Profit: 5 STX (5.26% return)

##  Security Considerations

- All invoices are immutable once created
- Only the debtor can pay invoices
- Only investors who funded can mark defaults
- Protocol fee capped at 10%
- Discount rates capped at 50%
- Time-based validation for due dates

##  Roadmap

- [ ] Multi-signature invoice approval
- [ ] Insurance pool for defaults
- [ ] Secondary market for invoice NFTs
- [ ] Integration with Bitcoin Lightning Network
- [ ] Reputation system for debtors
- [ ] Automated collections via oracles
- [ ] DAO governance for protocol parameters