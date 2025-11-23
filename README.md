# SeedGene

A blockchain-based smart contract system for tokenizing agricultural seed batches with on-chain genetic verification data and verifiable origin metadata on the Stacks blockchain.

## Overview

SeedGene provides a complete solution for agricultural supply chain transparency by representing seed batches as Non-Fungible Tokens (NFTs). Each token contains comprehensive metadata including seed variety information, origin details, and genetic verification data, creating an immutable record of seed provenance and quality.

## Features

- **NFT-Based Seed Batch Tokenization**: Each seed batch is minted as a unique NFT with a permanent on-chain identity
- **Comprehensive Origin Metadata**: Records seed type, variety, quantity, harvest date, country, region, and farm identification
- **Genetic Verification System**: Stores DNA hash, gene markers, purity percentage, germination rate, and disease resistance scores
- **Authorized Verifier Network**: Contract owner can manage trusted third-party verifiers who validate genetic data
- **Transfer History Tracking**: Complete audit trail of all ownership transfers with timestamps and notes
- **Batch Locking Mechanism**: Owners can permanently lock batches to prevent further transfers
- **Pre-verification Updates**: Genetic data can be updated by batch owners before verification occurs

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity (Version 3)
- **Token Standard**: Non-Fungible Token (NFT)
- **Contract Version**: 1.0.0

### Data Structures

**Seed Batch Metadata**
- Seed type (64 characters)
- Variety name (128 characters)
- Quantity in kilograms
- Harvest date (block height)
- Origin country (64 characters)
- Origin region (128 characters)
- Farm ID (64 characters)
- Creator principal
- Creation timestamp
- Lock status

**Genetic Data**
- DNA hash (32-byte buffer)
- Gene markers (256 characters)
- Purity percentage (0-100)
- Germination rate (0-100)
- Disease resistance score (0-100)
- Verification status
- Verifier principal
- Verification date

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-BATCH-NOT-FOUND | Specified batch does not exist |
| u102 | ERR-BATCH-ALREADY-EXISTS | Batch with this ID already exists |
| u103 | ERR-INVALID-BATCH-ID | Invalid batch identifier provided |
| u104 | ERR-NOT-BATCH-OWNER | Caller is not the batch owner |
| u105 | ERR-ALREADY-VERIFIED | Batch genetic data already verified |
| u106 | ERR-NOT-VERIFIER | Caller is not an authorized verifier |
| u107 | ERR-INVALID-INPUT | Input validation failed |
| u108 | ERR-BATCH-LOCKED | Batch is locked and cannot be transferred |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SeedGene
```

2. Install dependencies and verify setup:
```bash
cd SeedGene_contract
clarinet check
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Register a New Seed Batch

```clarity
(contract-call? .SeedGene register-batch
  "wheat"                                    ;; seed-type
  "Winter Red Wheat Premium"                 ;; variety-name
  u5000                                      ;; quantity-kg
  u150000                                    ;; harvest-date (block height)
  "Canada"                                   ;; origin-country
  "Saskatchewan"                             ;; origin-region
  "FARM-2024-001"                           ;; farm-id
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; dna-hash
  "GENE-A1:positive,GENE-B2:negative,GENE-C3:positive"  ;; gene-markers
  u98                                        ;; purity-percentage
  u95                                        ;; germination-rate
  u87                                        ;; disease-resistance-score
)
```

### Transfer Batch Ownership

```clarity
(contract-call? .SeedGene transfer-batch
  u1                                         ;; batch-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKQF6WVQ  ;; recipient
  "Transfer to distribution center"          ;; notes
)
```

### Add an Authorized Verifier

```clarity
;; Contract owner only
(contract-call? .SeedGene add-verifier
  'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; verifier principal
  "Certified Seed Testing Laboratory"          ;; verifier name
)
```

### Verify a Seed Batch

```clarity
;; Authorized verifier only
(contract-call? .SeedGene verify-batch u1)
```

### Query Batch Information

```clarity
;; Get basic batch metadata
(contract-call? .SeedGene get-batch-info u1)

;; Get genetic data
(contract-call? .SeedGene get-genetic-data u1)

;; Get complete batch details (metadata + genetic + owner)
(contract-call? .SeedGene get-complete-batch-details u1)

;; Check verification status
(contract-call? .SeedGene is-batch-verified u1)

;; Get batch owner
(contract-call? .SeedGene get-batch-owner u1)
```

### Transfer History

```clarity
;; Get total transfer count for a batch
(contract-call? .SeedGene get-transfer-count u1)

;; Get specific transfer record
(contract-call? .SeedGene get-transfer-record u1 u0)  ;; batch-id, transfer-index
```

### Lock a Batch

```clarity
;; Permanently prevent further transfers
(contract-call? .SeedGene lock-batch u1)
```

### Update Genetic Data (Before Verification)

```clarity
(contract-call? .SeedGene update-genetic-data
  u1                                         ;; batch-id
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890  ;; new dna-hash
  "GENE-A1:positive,GENE-B2:positive"        ;; updated gene-markers
  u99                                        ;; purity-percentage
  u96                                        ;; germination-rate
  u90                                        ;; disease-resistance-score
)
```

## Contract Functions Documentation

### Public Functions

| Function | Description | Access |
|----------|-------------|--------|
| `register-batch` | Creates a new seed batch NFT with metadata and genetic data | Any user |
| `transfer-batch` | Transfers batch ownership with transfer notes | Batch owner |
| `add-verifier` | Adds a new authorized verifier | Contract owner |
| `remove-verifier` | Removes an authorized verifier | Contract owner |
| `verify-batch` | Marks batch genetic data as verified | Authorized verifiers |
| `lock-batch` | Permanently locks batch from transfers | Batch owner |
| `update-genetic-data` | Updates genetic data before verification | Batch owner |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-batch-info` | Retrieves batch metadata | Optional batch data |
| `get-genetic-data` | Retrieves genetic verification data | Optional genetic data |
| `get-batch-owner` | Gets current batch owner | Optional principal |
| `is-batch-verified` | Checks if batch is verified | Response bool |
| `get-transfer-record` | Gets specific transfer history entry | Optional transfer data |
| `get-transfer-count` | Gets total transfers for a batch | Response uint |
| `get-verifier-info` | Gets verifier details | Optional verifier data |
| `is-authorized-verifier` | Checks if principal is active verifier | Bool |
| `get-total-batches` | Gets total registered batches | Uint |
| `get-last-batch-id` | Gets most recent batch ID | Uint |
| `get-complete-batch-details` | Gets all batch information combined | Response with batch, genetic, owner |

## Deployment Guide

### Local Development (Devnet)

1. Start the Devnet:
```bash
clarinet devnet start
```

2. Deploy contracts:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

### Testnet Deployment

1. Configure your testnet account in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens from the [Stacks Faucet](https://explorer.stacks.co/sandbox/faucet?chain=testnet)

3. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

4. Apply deployment:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet account in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Apply deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Security Notes

### Access Control

- **Contract Owner**: The deploying principal becomes the permanent contract owner with exclusive rights to manage verifiers
- **Batch Owners**: Only the current NFT holder can transfer, lock, or update genetic data for their batches
- **Verifiers**: Only principals explicitly added by the contract owner can verify batches

### Data Integrity

- **Immutable Once Verified**: Genetic data cannot be modified after verification by an authorized verifier
- **Locked Batches**: Once locked, a batch cannot be transferred or unlocked, ensuring permanent record integrity
- **Transfer History**: All transfers are permanently recorded and cannot be altered

### Input Validation

- Percentage values (purity, germination, disease resistance) are validated to be <= 100
- Quantity must be greater than 0
- DNA hash must be exactly 32 bytes

### Best Practices

1. **Verify Before Trusting**: Always check `is-batch-verified` before relying on genetic data
2. **Review Transfer History**: Use `get-transfer-count` and `get-transfer-record` to audit batch provenance
3. **Secure Verifier Keys**: Authorized verifiers should protect their private keys as compromised keys could falsely verify batches
4. **Lock After Distribution**: Consider locking batches after final distribution to prevent unauthorized transfers

### Known Limitations

- Once a batch is locked, it cannot be unlocked (by design)
- Genetic data cannot be updated after verification
- Verifier removal does not invalidate previous verifications
- The contract owner cannot be changed after deployment

## Project Structure

```
SeedGene/
├── README.md
└── SeedGene_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── SeedGene.clar
    └── settings/
        ├── Devnet.toml
        ├── Testnet.toml
        └── Mainnet.toml
```

## License

[Add your license information here]

## Contributing

[Add contribution guidelines here]

## Support

[Add support contact information here]
