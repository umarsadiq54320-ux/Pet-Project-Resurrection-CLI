## Summary

This PR introduces two smart contracts for the Pet-Project-Resurrection-CLI system. The contracts provide on-chain tracking and management for resurrecting old repository branches and maintaining documentation updates on the Stacks blockchain.

## Changes

### New Contracts

**stale-branch-exhumator.clar** (289 lines)
- Manages resurrection of stale branches from old repositories
- Tracks rebase operations and branch status on-chain
- Provides branch lifecycle management (exhume, update, retire, reactivate)
- Maintains user branch registry with contribution tracking
- Includes comprehensive read-only query functions

**readme-time-traveler.clar** (373 lines)
- Tracks README updates and badge modifications
- Implements version control for documentation changes
- Manages repository registry with multi-user support
- Handles badge management independently from code changes
- Provides contributor tracking and version locking

## Technical Details

### Architecture
- Both contracts are fully independent with no cross-contract calls
- Uses Clarity's native data types (maps, variables, tuples)
- Implements principal-based access control
- Safe arithmetic operations throughout

### Data Structures
- **stale-branch-exhumator**: Branch records, rebase history, user tracking
- **readme-time-traveler**: Version control, badge registry, contributor tracking

### Key Features
- Resurrection tracking for experimental branches
- On-chain documentation versioning
- Badge management system
- User contribution metrics
- Flexible ownership and permission controls

## Testing

All contracts pass `clarinet check` with no errors. Warnings are related to potentially unchecked data which is handled through validation in the contract logic.

## Security Considerations

- Owner-only administrative functions
- Principal-based authorization for updates
- Input validation on all public functions
- Version locking to prevent unauthorized modifications
- No external dependencies or cross-contract calls

## Use Cases

1. **Branch Archaeology**: Resurrect old experimental branches dating back years
2. **Documentation Maintenance**: Update badges and README without code changes
3. **Project Timeline**: Maintain immutable records of repository maintenance
4. **Contribution Tracking**: Track who updated what and when

## Future Enhancements

- Batch operations for multiple branches/repos
- Enhanced search and filtering capabilities
- Integration with off-chain GitHub data
- Web interface for easier interaction
- Additional badge types and metadata

---

Ready for review and merge into main branch.
