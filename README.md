# Pet-Project-Resurrection-CLI

A Clarity smart contract system for reviving and managing old repository projects on the Stacks blockchain.

## Overview

Pet-Project-Resurrection-CLI is a decentralized application that helps developers track, resurrect, and manage abandoned or stale repositories. This system provides on-chain attestation and tracking for repository resurrection activities, branch management, and documentation updates.

## Features

### 🔄 Stale Branch Management
- Track and manage stale branches from old repositories
- Record rebase operations onto current HEAD commits
- Maintain on-chain history of branch resurrection attempts
- Support for experimental branches dating back years

### 📝 README Time-Traveling
- Update repository documentation and badges
- Track README modification history on-chain
- Maintain versioning for documentation updates
- Record badge updates independently from code changes

## Smart Contracts

### 1. stale-branch-exhumator
Handles the resurrection and management of old, stale branches in repositories. This contract:
- Records branch resurrection events
- Tracks rebase operations
- Maintains a registry of exhumed branches
- Provides query functions for branch status

### 2. readme-time-traveler
Manages README updates and documentation changes without affecting the codebase. This contract:
- Tracks README update events
- Records badge modifications
- Maintains documentation version history
- Separates documentation changes from code changes

## Architecture

The system consists of two independent Clarity smart contracts that operate on the Stacks blockchain:

```
Pet-Project-Resurrection-CLI
├── stale-branch-exhumator.clar    # Branch management logic
└── readme-time-traveler.clar      # Documentation tracking logic
```

Both contracts operate independently without cross-contract calls, ensuring maximum reliability and simplicity.

## Data Types

### Branch Records
- Branch name and origin repository
- Resurrection timestamp
- Rebase target commit
- Status (active/inactive)
- Exhumation count

### README Records
- Repository identifier
- Update timestamp
- Badge modification list
- Version number
- Update author

## Use Cases

1. **Repository Archaeology**: Bring old experimental branches back to life
2. **Documentation Maintenance**: Keep badges and docs current without code changes
3. **Project Timeline**: Track when and how repositories were revived
4. **Contribution History**: Maintain on-chain records of repository maintenance

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Node.js for testing

### Installation

```bash
# Clone the repository
git clone https://github.com/umarsadiq54320-ux/Pet-Project-Resurrection-CLI.git

# Navigate to project directory
cd Pet-Project-Resurrection-CLI

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Testing

```bash
# Run test suite
npm test

# Run specific contract tests
clarinet test
```

### Deployment

```bash
# Deploy to devnet
clarinet deploy --devnet

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Functions

### stale-branch-exhumator

**Public Functions:**
- `exhume-branch`: Register a new branch resurrection
- `update-rebase-status`: Update the status of a rebase operation
- `retire-branch`: Mark a branch as inactive

**Read-Only Functions:**
- `get-branch-info`: Retrieve information about a specific branch
- `get-exhumation-count`: Get total number of exhumed branches
- `is-branch-active`: Check if a branch is currently active

### readme-time-traveler

**Public Functions:**
- `update-readme`: Record a new README update
- `add-badge-update`: Record a badge modification
- `create-version`: Create a new documentation version

**Read-Only Functions:**
- `get-readme-version`: Retrieve specific version information
- `get-latest-version`: Get the most recent documentation version
- `get-update-count`: Count total README updates

## Development

### Project Structure

```
Pet-Project-Resurrection-CLI/
├── contracts/
│   ├── stale-branch-exhumator.clar
│   └── readme-time-traveler.clar
├── tests/
│   ├── stale-branch-exhumator.test.ts
│   └── readme-time-traveler.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Code Style

- Follow Clarity best practices
- Use descriptive variable names
- Add comments for complex logic
- Maintain consistent indentation
- Test all public functions

## Security Considerations

- No cross-contract calls to minimize attack surface
- Principal-based access control for sensitive operations
- Immutable historical records
- Input validation on all public functions
- Safe arithmetic operations to prevent overflow

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Contact: umarsadiq54320-ux@users.noreply.github.com

## Roadmap

- [ ] Add batch processing for multiple branches
- [ ] Implement advanced search and filtering
- [ ] Create web interface for contract interaction
- [ ] Add integration with GitHub API
- [ ] Support for additional badge types

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.

---

**Note**: This project revives old repos just long enough to open new issues, rebases 2017 experiments onto HEAD (badly), and updates badges while ignoring the code - all in the spirit of keeping the developer ecosystem alive!
