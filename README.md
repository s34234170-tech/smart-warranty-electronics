
A blockchain-based warranty management system that stores electronic device warranty information on-chain, enabling secure warranty transfers and verifiable claims processing.

## Overview

This smart contract provides a decentralized solution for managing electronic device warranties. By storing warranty data on the blockchain, manufacturers, retailers, and consumers can track warranty status, transfer warranties during device resale, and process warranty claims with full transparency and immutability.

## Core Features

### Warranty Registration
- Manufacturers and authorized retailers can register new warranties for electronic devices
- Each warranty includes device details, coverage period, and terms
- Unique warranty identifiers linked to device serial numbers

### Warranty Transfers
- Owners can transfer warranties to new buyers during device resale
- Transfer history is permanently recorded on-chain
- New owners receive full warranty benefits for remaining coverage period

### Claims Processing
- Warranty holders can submit claims for covered defects or failures
- Claims are tracked with status updates (pending, approved, rejected, completed)
- Claim history provides full audit trail for all parties

### Warranty Verification
- Anyone can verify warranty status and coverage details
- Check remaining warranty period and claim history
- Validate authenticity of warranty information

## Contract Functions

### Administrative Functions
- `register-warranty` - Register a new warranty for an electronic device
- `update-warranty-status` - Update warranty status (active, expired, voided)
- `add-authorized-issuer` - Grant warranty issuing permissions

### User Functions
- `transfer-warranty` - Transfer warranty ownership to another address
- `submit-claim` - File a warranty claim for covered issues
- `update-claim-status` - Process and update claim status
- `extend-warranty` - Extend warranty coverage period

### Read-Only Functions
- `get-warranty-info` - Retrieve complete warranty details
- `get-warranty-owner` - Check current warranty holder
- `get-claim-details` - View specific claim information
- `verify-warranty-active` - Confirm warranty is currently valid
- `get-claims-by-warranty` - List all claims for a warranty

## Data Structures

### Warranty Record
- Warranty ID
- Device information (serial number, model, manufacturer)
- Issue date and expiration date
- Coverage terms and conditions
- Current owner
- Status (active, expired, voided)

### Claim Record
- Claim ID
- Associated warranty ID
- Claim date and description
- Issue category
- Status (pending, approved, rejected, completed)
- Resolution details

## Use Cases

1. **New Device Purchase**: Manufacturer registers warranty upon device sale
2. **Device Resale**: Original owner transfers warranty to buyer with proof of ownership
3. **Warranty Claim**: Device owner submits claim for manufacturing defect
4. **Claim Processing**: Manufacturer reviews claim and updates status
5. **Warranty Verification**: Prospective buyer verifies warranty before purchasing used device

## Security Features

- Only authorized issuers can register warranties
- Only current warranty owner can transfer ownership
- Warranty and claim data is immutable once recorded
- All operations are validated and traceable

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet console
```

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

## Project Structure

```
smart-warranty-electronics/
├── contracts/
│   └── warranty-manager.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT License
