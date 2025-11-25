# Structured Products Platform

A decentralized investment platform enabling the creation and management of tokenized structured products with customizable risk profiles on the Stacks blockchain.

## Overview

This smart contract provides a trustless infrastructure for creating and managing structured investment products. Fund managers can design products with specific parameters, investors can participate with defined capital commitments, and the platform ensures transparent claim processing through blockchain-enforced rules.

## Key Features

- **Product Creation**: Fund managers create investment vehicles with customized parameters
- **Capital Investment**: Investors commit funds to products meeting their risk appetite
- **Claim Processing**: Transparent payout mechanism with manager approval workflow
- **Management Transfer**: Seamless handover of product management responsibilities
- **Audit Trail**: Complete transaction logging for regulatory compliance

## Core Components

### Investment Products
Each structured product contains:
- Product name and identification
- Total capital pool
- Minimum investment requirement
- Maximum payout threshold
- Investor registry
- Fund manager assignment
- Maturity parameters

### Payout Claims
Investor claims include:
- Associated product reference
- Claimant identity
- Requested amount
- Processing status
- Submission timestamp

## Functions

### Administrative

**activate-platform**
- Enables the platform for operations
- Restricted to contract owner
- One-time initialization

**create-product**
```clarity
(create-product 
  (product-name (string-ascii 50))
  (min-investment uint)
  (max-payout uint)
  (fund-manager principal)
  (maturity-duration uint))
```
Creates a new structured product with specified parameters.

### Investor Operations

**invest-capital**
```clarity
(invest-capital (product-id uint))
```
Transfers minimum investment amount to the product contract.

**submit-claim**
```clarity
(submit-claim (product-id uint) (claim-amount uint))
```
Files a payout claim against an enrolled product.

### Manager Operations

**enroll-investor**
```clarity
(enroll-investor (product-id uint) (investor principal))
```
Adds an investor to the product's registry after capital verification.

**process-claim**
```clarity
(process-claim (claim-id uint) (approve bool))
```
Approves or rejects investor payout claims.

**transfer-management**
```clarity
(transfer-management (product-id uint) (new-manager principal))
```
Transfers product management to a new principal.

### Read-Only Functions

- `get-product`: Retrieves product details
- `get-claim`: Fetches claim information
- `get-log`: Accesses transaction logs
- `total-logs`: Returns total logged transactions

## Security Features

- Owner-only platform activation
- Manager authorization checks
- Investor registry verification
- Capital sufficiency validation
- Maturity period enforcement
- Comprehensive error handling

## Use Cases

1. **Equity-Linked Notes**: Products tied to stock performance
2. **Principal-Protected Investments**: Guaranteed capital return structures
3. **Yield Enhancement Products**: Income-generating instruments
4. **Market-Linked CDs**: Certificate of deposit alternatives
5. **Structured Credit Products**: Fixed-income derivatives

## Error Codes

| Code | Description |
|------|-------------|
| u200 | Owner-only operation |
| u201 | Platform not activated |
| u202 | Platform already active |
| u203 | Invalid product reference |
| u204 | Insufficient capital |
| u205 | Not enrolled as investor |
| u206 | Invalid claim reference |
| u207 | Empty product name |
| u208 | Invalid amount |
| u209 | Threshold misconfiguration |
| u210 | Invalid identifier |
| u211 | Payout calculation error |
| u212 | Unauthorized operation |
| u213 | Manager conflict |
| u214 | Maturity period exceeded |

## Testing

Deploy to testnet and verify:
1. Platform activation
2. Product creation with various parameters
3. Capital investment flow
4. Investor enrollment process
5. Claim submission and processing
6. Management transfer functionality

## Deployment

```bash
clarinet contract deploy structured-products
```

## Contributing

Contributions welcome! Please submit pull requests with:
- Clear description of changes
- Test coverage for new features
- Documentation updates

## Contact

For questions or support, open an issue in the repository.