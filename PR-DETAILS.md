## Summary

This PR adds two core smart contracts that enable cryptocurrency transaction aggregation and cost basis calculation for tax reporting purposes.

## Changes

### New Contracts

#### 1. Transaction Amnesia Aggregator (`transaction-amnesia-aggregator.clar`)
A comprehensive transaction management system that consolidates crypto transactions across multiple exchanges.

**Features:**
- **Transaction Storage**: Records transactions with exchange, amount, timestamp, type, asset, and price
- **Multi-Exchange Support**: Tracks transactions across unlimited exchanges with individual statistics
- **User Transaction Indexing**: Fast lookup of user transactions by index
- **Exchange Registry**: Maintains active/inactive status and volume metrics per exchange
- **Transaction Management**: Add, update status, and delete (soft delete) transactions
- **Authorization**: Owner-only access controls for transaction modifications

**Key Functions:**
- `add-transaction`: Record new crypto transactions
- `get-transaction`: Retrieve transaction details by ID
- `update-transaction-status`: Modify transaction status
- `delete-transaction`: Soft delete transactions
- `get-user-transaction-count`: Get total transactions per user
- `get-exchange-info`: View exchange statistics
- `toggle-exchange-status`: Enable/disable exchanges (admin only)

**Data Structures:**
- 292 lines of Clarity code
- 5 data maps for efficient storage
- 8 read-only functions
- 6 public functions
- Error handling with 7 error codes

#### 2. Cost Basis Existentializer (`cost-basis-existentializer.clar`)
Advanced cost basis calculation engine supporting multiple accounting methods for accurate tax reporting.

**Features:**
- **Multiple Calculation Methods**: Supports FIFO, LIFO, and HIFO methodologies
- **Tax Lot Tracking**: Individual purchase lots with timestamps for accurate cost basis
- **Gains/Losses Calculation**: Automatic calculation of capital gains and losses
- **Long-term vs Short-term**: Distinguishes holding periods (365 days threshold)
- **Asset Holdings Management**: Real-time tracking of quantities and cost basis
- **Tax Report Generation**: Annual tax summary generation
- **Average Cost Calculation**: Helper functions for cost averaging

**Key Functions:**
- `record-purchase`: Add asset purchases with lot tracking
- `calculate-cost-basis`: Compute cost basis using selected method
- `calculate-gain-loss`: Calculate gains/losses on sales
- `generate-tax-report`: Create annual tax reports
- `get-asset-holdings`: Retrieve current holdings
- `get-tax-lot`: Access individual purchase lots

**Data Structures:**
- 398 lines of Clarity code
- 7 data maps for comprehensive tracking
- 8 read-only functions
- 5 public functions
- Error handling with 7 error codes

## Technical Details

### Contract Architecture
Both contracts follow Clarity best practices:
- No cross-contract calls (standalone operation)
- Comprehensive error handling
- Owner authorization checks
- Efficient data storage with maps
- Read-only query functions
- Input validation on all public functions

### Data Validation
- Amount validation (must be > 0)
- Timestamp validation
- Authorization checks for ownership
- Method validation for cost basis calculations
- Sufficient holdings checks before sales

### Security Considerations
- Owner-only access for transaction modifications
- Authorization checks on all state-changing operations
- Soft deletion to maintain audit trail
- No external dependencies or trait usage

## Testing

All contracts pass `clarinet check` validation with:
- ✔ 2 contracts checked
- Zero critical errors
- Warnings for potentially unchecked data (standard Clarity warnings)

## Breaking Changes

None - this is the initial implementation.

## Migration Notes

Not applicable - initial release.

## Documentation

Comprehensive README.md included in main branch with:
- System overview and problem statement
- Architecture diagrams
- Feature descriptions
- Usage examples
- Development workflow
- API documentation

## Future Enhancements

Potential improvements for future PRs:
- Integration with transaction-amnesia-aggregator for automatic cost basis calculation
- Support for additional cost basis methods (average cost)
- Batch processing optimizations
- Historical reporting capabilities
- Export functionality for tax software
