# LicenseSecure

A secure escrow smart contract for professional license transfers with tokenized payments on the Stacks blockchain. LicenseSecure enables the safe transfer of professional licenses with funds held in escrow until off-chain verification is completed by authorized verifiers.

## Overview

LicenseSecure provides a trustless platform for buying and selling professional licenses (medical, legal, engineering, etc.) with built-in payment protection. The contract holds funds in escrow and only releases them after an authorized verifier confirms the authenticity and validity of the license transfer through off-chain verification processes.

## Features

- **Secure Escrow System**: Funds are held safely in the smart contract until all verification conditions are met
- **License Metadata Registry**: Store and track license information including type, issuing authority, expiry dates, and metadata URIs
- **Authorized Verifier Network**: Only approved verifiers can confirm license authenticity before fund release
- **Dispute Resolution**: Built-in mechanism for buyers to dispute transfers with owner-mediated resolution
- **Configurable Platform Fees**: Adjustable fee structure (default 2.5%, max 10%) automatically deducted from transfers
- **User History Tracking**: Complete escrow history for all participants with indexed retrieval
- **State Management**: Clear state transitions (Pending, Verified, Completed, Cancelled, Disputed)
- **Cancellation Protection**: Escrows can be cancelled and refunded before verification

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Token Standard**: STX (native Stacks tokens)
- **Testing Framework**: Vitest with Clarinet SDK

## Installation

### Prerequisites

- Node.js v18 or higher
- Clarinet v2.0 or higher
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd LicenseSecure
```

2. Install dependencies:
```bash
cd LicenseSecure_contract
npm install
```

3. Verify contract compilation:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

5. Run tests with coverage:
```bash
npm run test:report
```

## Usage Examples

### 1. Register License Metadata

Before creating an escrow, register the license information:

```clarity
(contract-call? .LicenseSecure register-license-metadata
  "MED-12345-2024"
  "Medical License"
  "State Medical Board"
  u1735689600  ;; expiry timestamp
  "ipfs://QmX...metadata")
```

### 2. Add Authorized Verifier (Owner Only)

```clarity
(contract-call? .LicenseSecure add-verifier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 3. Create Escrow

Seller creates an escrow for a license transfer:

```clarity
(contract-call? .LicenseSecure create-escrow
  'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; buyer
  "MED-12345-2024"  ;; license-id
  u1000000000  ;; amount in micro-STX (1000 STX)
  (some 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM))  ;; verifier
```

### 4. Deposit Funds

Buyer deposits funds into the escrow:

```clarity
(contract-call? .LicenseSecure deposit-funds u0)  ;; escrow-id
```

### 5. Verify License

Authorized verifier confirms the license authenticity:

```clarity
(contract-call? .LicenseSecure verify-license u0)  ;; escrow-id
```

### 6. Release Funds

Buyer or verifier releases funds to seller:

```clarity
(contract-call? .LicenseSecure release-funds u0)  ;; escrow-id
```

### 7. Cancel Escrow

Either party can cancel before verification:

```clarity
(contract-call? .LicenseSecure cancel-escrow u0)  ;; escrow-id
```

### 8. Raise Dispute

Buyer can dispute after verification:

```clarity
(contract-call? .LicenseSecure raise-dispute u0)  ;; escrow-id
```

### 9. Query Escrow Details

```clarity
(contract-call? .LicenseSecure get-escrow u0)  ;; escrow-id
```

## Contract Functions Documentation

### Administrative Functions (Owner Only)

#### add-verifier
```clarity
(define-public (add-verifier (verifier principal)))
```
Adds a principal to the authorized verifier list.
- **Parameters**: `verifier` - Principal address to authorize
- **Returns**: `(ok bool)`
- **Authorization**: Contract owner only
- **Error**: `err-owner-only (u100)`

#### remove-verifier
```clarity
(define-public (remove-verifier (verifier principal)))
```
Removes a verifier's authorization.
- **Parameters**: `verifier` - Principal address to deauthorize
- **Returns**: `(ok bool)`
- **Authorization**: Contract owner only
- **Error**: `err-owner-only (u100)`

#### set-platform-fee
```clarity
(define-public (set-platform-fee (new-fee uint)))
```
Updates the platform fee percentage (in basis points).
- **Parameters**: `new-fee` - Fee in basis points (250 = 2.5%, max 1000 = 10%)
- **Returns**: `(ok bool)`
- **Authorization**: Contract owner only
- **Errors**: `err-owner-only (u100)`, `err-invalid-amount (u107)`

#### resolve-dispute
```clarity
(define-public (resolve-dispute (escrow-id uint) (refund-buyer bool)))
```
Resolves a disputed escrow by refunding buyer or paying seller.
- **Parameters**:
  - `escrow-id` - ID of the disputed escrow
  - `refund-buyer` - true to refund buyer, false to pay seller
- **Returns**: `(ok bool)`
- **Authorization**: Contract owner only
- **State Required**: `state-disputed`
- **Errors**: `err-owner-only (u100)`, `err-not-found (u101)`, `err-invalid-state (u104)`

### License Management Functions

#### register-license-metadata
```clarity
(define-public (register-license-metadata
    (license-id (string-ascii 100))
    (license-type (string-ascii 50))
    (issuing-authority (string-ascii 100))
    (expiry-date uint)
    (metadata-uri (string-ascii 256))))
```
Registers metadata for a professional license.
- **Parameters**:
  - `license-id` - Unique license identifier
  - `license-type` - Type of license (e.g., "Medical", "Legal")
  - `issuing-authority` - Authority that issued the license
  - `expiry-date` - License expiry as block height or timestamp
  - `metadata-uri` - URI to additional metadata (IPFS, etc.)
- **Returns**: `(ok bool)`
- **Errors**: `err-already-exists (u102)`

### Escrow Operations

#### create-escrow
```clarity
(define-public (create-escrow
    (buyer principal)
    (license-id (string-ascii 100))
    (amount uint)
    (verifier (optional principal))))
```
Creates a new escrow for license transfer.
- **Parameters**:
  - `buyer` - Principal address of the buyer
  - `license-id` - License being transferred
  - `amount` - Amount in micro-STX
  - `verifier` - Optional authorized verifier
- **Returns**: `(ok uint)` - Returns the new escrow ID
- **Caller**: Seller (tx-sender)
- **Errors**: `err-invalid-amount (u107)`, `err-not-found (u101)`, `err-unauthorized (u103)`

#### deposit-funds
```clarity
(define-public (deposit-funds (escrow-id uint)))
```
Buyer deposits funds into the escrow.
- **Parameters**: `escrow-id` - ID of the escrow
- **Returns**: `(ok bool)`
- **Authorization**: Buyer only
- **State Required**: `state-pending`
- **Errors**: `err-not-found (u101)`, `err-unauthorized (u103)`, `err-invalid-state (u104)`

#### verify-license
```clarity
(define-public (verify-license (escrow-id uint)))
```
Authorized verifier confirms off-chain license verification.
- **Parameters**: `escrow-id` - ID of the escrow
- **Returns**: `(ok bool)`
- **Authorization**: Assigned verifier only
- **State Required**: `state-pending`
- **State Transition**: `state-pending` -> `state-verified`
- **Errors**: `err-not-found (u101)`, `err-unauthorized (u103)`, `err-invalid-state (u104)`

#### release-funds
```clarity
(define-public (release-funds (escrow-id uint)))
```
Releases escrowed funds to seller minus platform fee.
- **Parameters**: `escrow-id` - ID of the escrow
- **Returns**: `(ok bool)`
- **Authorization**: Buyer or verifier
- **State Required**: `state-verified`
- **State Transition**: `state-verified` -> `state-completed`
- **Effects**:
  - Transfers `amount - platform_fee` to seller
  - Transfers `platform_fee` to contract owner
- **Errors**: `err-not-found (u101)`, `err-unauthorized (u103)`, `err-invalid-state (u104)`

#### cancel-escrow
```clarity
(define-public (cancel-escrow (escrow-id uint)))
```
Cancels escrow and refunds buyer (only before verification).
- **Parameters**: `escrow-id` - ID of the escrow
- **Returns**: `(ok bool)`
- **Authorization**: Seller or buyer
- **State Required**: `state-pending`
- **State Transition**: `state-pending` -> `state-cancelled`
- **Effects**: Refunds full amount to buyer
- **Errors**: `err-not-found (u101)`, `err-unauthorized (u103)`, `err-invalid-state (u104)`

#### raise-dispute
```clarity
(define-public (raise-dispute (escrow-id uint)))
```
Buyer raises a dispute after verification.
- **Parameters**: `escrow-id` - ID of the escrow
- **Returns**: `(ok bool)`
- **Authorization**: Buyer only
- **State Required**: `state-verified`
- **State Transition**: `state-verified` -> `state-disputed`
- **Errors**: `err-not-found (u101)`, `err-unauthorized (u103)`, `err-invalid-state (u104)`

### Read-Only Functions

#### get-escrow
```clarity
(define-read-only (get-escrow (escrow-id uint)))
```
Returns complete escrow details.
- **Returns**: `(ok (optional escrow-data))`

#### get-license-metadata
```clarity
(define-read-only (get-license-metadata (license-id (string-ascii 100))))
```
Returns license metadata.
- **Returns**: `(ok (optional license-data))`

#### is-authorized-verifier
```clarity
(define-read-only (is-authorized-verifier (verifier principal)))
```
Checks if a principal is an authorized verifier.
- **Returns**: `(ok bool)`

#### get-user-escrow-count
```clarity
(define-read-only (get-user-escrow-count (user principal)))
```
Returns total number of escrows for a user.
- **Returns**: `(ok uint)`

#### get-user-escrow-at-index
```clarity
(define-read-only (get-user-escrow-at-index (user principal) (index uint)))
```
Returns escrow ID at specific index for a user.
- **Returns**: `(ok (optional {escrow-id: uint}))`

#### get-platform-fee-percentage
```clarity
(define-read-only (get-platform-fee-percentage))
```
Returns current platform fee in basis points.
- **Returns**: `(ok uint)`

#### get-total-escrow-count
```clarity
(define-read-only (get-total-escrow-count))
```
Returns total number of escrows created.
- **Returns**: `(ok uint)`

#### get-contract-owner
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner's principal.
- **Returns**: `(ok principal)`

## Escrow State Machine

```
[PENDING] ----verify-license----> [VERIFIED] ----release-funds----> [COMPLETED]
    |                                  |
    |                                  |----raise-dispute----> [DISPUTED]
    |                                                              |
    |                                                              |
    |----cancel-escrow----> [CANCELLED]                           |
                                                                   |
                                        resolve-dispute------------+----> [COMPLETED/CANCELLED]
```

### State Definitions

- **PENDING (u1)**: Escrow created, awaiting buyer deposit and verification
- **VERIFIED (u2)**: License verified by authorized verifier, ready for fund release
- **COMPLETED (u3)**: Funds released, transfer completed successfully
- **CANCELLED (u4)**: Escrow cancelled, funds refunded to buyer
- **DISPUTED (u5)**: Buyer disputed the transfer, awaiting owner resolution

### Valid State Transitions

- `PENDING -> VERIFIED`: via `verify-license()`
- `PENDING -> CANCELLED`: via `cancel-escrow()`
- `VERIFIED -> COMPLETED`: via `release-funds()`
- `VERIFIED -> DISPUTED`: via `raise-dispute()`
- `DISPUTED -> COMPLETED`: via `resolve-dispute()` (refund or pay)

## Deployment Guide

### Devnet Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy
```

3. Interact with the contract:
```clarity
(contract-call? .LicenseSecure get-contract-owner)
```

### Testnet Deployment

1. Configure Clarinet.toml for testnet deployment

2. Generate deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Conduct thorough security audit

2. Test extensively on testnet

3. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

4. Deploy to mainnet:
```bash
clarinet deployment apply -p deployments/default.mainnet-plan.yaml
```

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Escrow or license not found |
| u102 | err-already-exists | License metadata already registered |
| u103 | err-unauthorized | Caller not authorized for this operation |
| u104 | err-invalid-state | Operation not allowed in current state |
| u105 | err-insufficient-funds | Insufficient funds for operation |
| u106 | err-transfer-failed | STX transfer failed |
| u107 | err-invalid-amount | Amount is invalid or exceeds limits |

## Security Considerations

### Access Control
- Administrative functions (add/remove verifier, set fees, resolve disputes) restricted to contract owner
- Escrow operations protected by role-based authorization (seller, buyer, verifier)
- State transitions validated to prevent unauthorized actions

### Financial Security
- Funds held securely in contract until all conditions met
- Platform fee capped at 10% maximum to prevent exploitation
- Automatic fee calculation prevents manipulation
- Refund mechanism for cancelled escrows
- STX transfers use built-in Clarity functions with error handling

### State Management
- Clear state machine prevents invalid transitions
- State validation before all operations
- Immutable escrow creation timestamp
- Verification and completion timestamps tracked

### Verifier System
- Only authorized verifiers can confirm licenses
- Verifier authorization can be revoked by owner
- Optional verifier assignment for flexibility
- Verifier required for fund release in verified escrows

### Dispute Resolution
- Buyer can dispute after verification but before release
- Owner-mediated resolution ensures fairness
- Disputes freeze escrow until resolution
- Resolution options: full refund or seller payment

### Known Limitations
- Off-chain verification trust assumption: System relies on authorized verifiers to perform honest verification
- No automatic expiry: Escrows do not expire automatically; manual intervention required
- Single verifier per escrow: Each escrow can only have one assigned verifier
- No partial refunds: Dispute resolution is binary (full refund or full payment)
- No escrow modification: Once created, escrow parameters cannot be changed

## Testing

### Run All Tests
```bash
npm test
```

### Run Tests with Coverage
```bash
npm run test:report
```

### Watch Mode (Auto-run on changes)
```bash
npm run test:watch
```

### Test Coverage Areas
- Escrow creation and lifecycle
- Fund deposits and releases
- Verification workflow
- Cancellation and refunds
- Dispute resolution
- Platform fee calculations
- Authorization checks
- State transitions
- User history tracking

## Development

### Project Structure
```
LicenseSecure/
├── README.md
└── LicenseSecure_contract/
    ├── contracts/
    │   └── LicenseSecure.clar
    ├── tests/
    │   └── LicenseSecure.test.ts
    ├── package.json
    ├── tsconfig.json
    └── CONTRACT_SUMMARY.md
```

### Adding New Features

1. Update the Clarity contract in `contracts/LicenseSecure.clar`
2. Add corresponding tests in `tests/`
3. Run tests to ensure no regressions
4. Update documentation

### Code Standards

- Follow Clarity best practices
- Include comprehensive error handling
- Document all public functions
- Validate inputs before state changes
- Use descriptive variable names
- Add tests for all new functionality

## License

ISC

## Support

For issues, questions, or contributions, please refer to the project repository.

## Changelog

### Version 1.0.0
- Initial release
- Escrow system for license transfers
- Authorized verifier network
- License metadata registry
- Dispute resolution mechanism
- Platform fee system
- User history tracking
