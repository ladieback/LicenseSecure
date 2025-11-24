# LicenseSecure Smart Contract

## Overview
A secure escrow contract for professional license transfers with tokenized payments on the Stacks blockchain. The contract enables safe transfers of professional licenses with funds held in escrow until off-chain verification is completed.

## Key Features

### 1. **Escrow Management**
- Create escrows for license transfers
- Deposit funds into escrow
- Release funds after verification
- Cancel escrows before verification
- Dispute resolution mechanism

### 2. **License Metadata**
- Register license information (type, issuing authority, expiry date)
- Store metadata URI for off-chain data
- Track license ownership and transfer history

### 3. **Verifier System**
- Authorized verifiers for off-chain validation
- Contract owner can add/remove verifiers
- Verifiers confirm license authenticity before fund release

### 4. **Platform Fee**
- Configurable platform fee (default 2.5%)
- Maximum fee capped at 10%
- Fees automatically deducted on fund release

### 5. **User History**
- Track all escrows per user
- Query escrow history by index
- View total escrow count per user

## Contract States

1. **Pending (u1)**: Escrow created, awaiting verification
2. **Verified (u2)**: License verified by authorized verifier
3. **Completed (u3)**: Funds released, transfer complete
4. **Cancelled (u4)**: Escrow cancelled, funds refunded
5. **Disputed (u5)**: Buyer disputed the transfer

## Main Functions

### Public Functions

#### Administrative
- `add-verifier(verifier)` - Add authorized verifier (owner only)
- `remove-verifier(verifier)` - Remove verifier (owner only)
- `set-platform-fee(new-fee)` - Update platform fee (owner only)

#### License Management
- `register-license-metadata(...)` - Register license details
- `create-escrow(buyer, license-id, amount, verifier)` - Create new escrow

#### Escrow Operations
- `deposit-funds(escrow-id)` - Buyer deposits payment
- `verify-license(escrow-id)` - Verifier confirms authenticity
- `release-funds(escrow-id)` - Release payment to seller
- `cancel-escrow(escrow-id)` - Cancel and refund (before verification)
- `raise-dispute(escrow-id)` - Buyer disputes transfer
- `resolve-dispute(escrow-id, refund-buyer)` - Owner resolves dispute

### Read-Only Functions
- `get-escrow(escrow-id)` - Get escrow details
- `get-license-metadata(license-id)` - Get license information
- `is-authorized-verifier(verifier)` - Check verifier status
- `get-user-escrow-count(user)` - Get user's escrow count
- `get-user-escrow-at-index(user, index)` - Get specific user escrow
- `get-platform-fee-percentage()` - Get current fee
- `get-total-escrow-count()` - Get total escrows created
- `get-contract-owner()` - Get contract owner

## Typical Workflow

1. **Setup**: Contract owner adds authorized verifiers
2. **License Registration**: Seller registers license metadata
3. **Escrow Creation**: Seller creates escrow with buyer, amount, and verifier
4. **Fund Deposit**: Buyer deposits STX tokens into escrow
5. **Verification**: Authorized verifier performs off-chain checks and verifies
6. **Release**: Buyer or verifier releases funds to seller (minus platform fee)
7. **Completion**: Transfer marked as completed

## Security Features

- Owner-only administrative functions
- Authorization checks on all state-changing operations
- State validation before transitions
- Dispute resolution mechanism
- Cancellation only before verification
- Platform fee capped at 10%

## Error Codes

- `u100`: Owner-only operation
- `u101`: Escrow/license not found
- `u102`: Already exists
- `u103`: Unauthorized
- `u104`: Invalid state
- `u105`: Insufficient funds
- `u106`: Transfer failed
- `u107`: Invalid amount

## Compilation Status

✅ Contract compiles successfully with Clarinet
⚠️ Contains informational warnings about input validation (expected behavior)

## Next Steps

1. Run tests: `npm install && npm test`
2. Deploy to devnet for testing
3. Conduct security audit
4. Deploy to testnet/mainnet
