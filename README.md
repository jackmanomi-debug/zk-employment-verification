A blockchain-based employment verification platform that leverages zero-knowledge proof concepts to allow individuals to prove their employment history without exposing sensitive personal information or confidential company data.

## Overview

This smart contract system allows employers to register and verify employment records on-chain while preserving privacy. Workers can generate verifiable employment proofs that demonstrate their work history, tenure, position levels, and salary ranges without revealing exact details.

## Core Features

### Employer Registration & Management
- Employers register on-chain with verification status
- Authorized personnel can submit employment records
- Employer reputation tracking based on verified records

### Employment Record Storage
- Secure storage of employment relationships
- Hashed sensitive data to protect privacy
- Time-based verification with start and end dates
- Position level classification system
- Salary range brackets instead of exact amounts

### Zero-Knowledge Verification
- Workers prove employment without revealing exact dates
- Salary range verification without exposing specific amounts
- Position tenure proof without detailed timelines
- Multi-employer verification aggregation

### Verification Requests
- Third parties can request employment verification
- Workers control which information to reveal
- Time-limited verification tokens
- Audit trail for all verification activities

## Technical Architecture

### Data Structures

**Employer Registry**: Stores employer information, verification status, and reputation scores

**Employment Records**: Maintains employment relationships with privacy-preserving hashed identifiers

**Verification Proofs**: Generates time-bound proof tokens for employment validation

**Access Control**: Role-based permissions for employers, workers, and verifiers

## Privacy Model

The system preserves privacy through:
- Cryptographic hashing of sensitive identifiers
- Salary range brackets (6 tiers)
- Position level abstractions (5 levels)
- Selective disclosure of employment facts
- Worker-controlled verification permissions

## Use Cases

1. **Background Checks**: Employers verify candidate work history without accessing unnecessary personal data
2. **Loan Applications**: Financial institutions confirm employment and income range
3. **Professional Credentials**: Workers prove industry experience for certifications
4. **Immigration Applications**: Demonstrate continuous employment history
5. **Freelance Platforms**: Verify corporate experience for profile credibility

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js environment
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
clarinet test
```

### Configuration

Edit `Clarinet.toml` to adjust contract parameters and network settings.

## Contract Functions

### Employer Operations
- `register-employer`: Register a new employer entity
- `verify-employer`: Mark an employer as verified (admin only)
- `update-employer-status`: Modify employer active status

### Employment Record Management
- `add-employment-record`: Create a new employment verification entry
- `end-employment`: Mark employment relationship as concluded
- `update-employment-details`: Modify existing employment record

### Verification & Proofs
- `generate-verification-proof`: Create time-limited proof token
- `verify-employment-claim`: Validate employment without revealing details
- `check-salary-range`: Confirm salary bracket without exact amount
- `verify-tenure`: Prove length of employment within ranges
- `verify-position-level`: Confirm job level without specific title

### Query Functions
- `get-employer-info`: Retrieve employer details
- `get-employment-record`: Fetch employment record
- `get-verification-proof`: Access verification token data
- `get-worker-employment-count`: Count verified employment records
- `check-active-employment`: Verify current employment status

## Security Considerations

- All sensitive personal identifiers are hashed
- Employers must be verified before records carry full weight
- Verification proofs expire after set duration
- Only authorized parties can add employment records
- Workers retain control over proof generation

## Development

Built with Clarity smart contract language for the Stacks blockchain. The contract prioritizes simplicity, data privacy, and verifiable employment claims without unnecessary complexity.

## License

MIT License - Open source employment verification for the decentralized web
