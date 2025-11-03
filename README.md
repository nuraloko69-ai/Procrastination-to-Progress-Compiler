# Procrastination-to-Progress-Compiler

A blockchain-based smart contract system that transpiles aimless scrolling into tangible outputs that look like deliberate work.

## Overview

The Procrastination-to-Progress-Compiler is a revolutionary system built on the Stacks blockchain using Clarity smart contracts. It transforms passive content consumption into actionable insights and deliverables, helping users convert their digital procrastination into productive outcomes.

## Architecture

This project consists of two core smart contracts that work independently to achieve different aspects of the procrastination-to-progress pipeline:

### 1. Doomscroll Diff Analyzer
The `doomscroll-diff-analyzer` contract tracks and analyzes content consumption patterns. It diffs consumed content over time and emits summarized insights with proper citations, allowing users to see meaningful patterns in their browsing behavior.

**Key Features:**
- Content consumption tracking with timestamps
- Differential analysis between browsing sessions
- Insight generation with citation management
- User-specific analytics and metrics

### 2. Micro Outcome Generator
The `micro-outcome-generator` contract converts idle clicks and passive browsing into concrete deliverables such as notes, diagrams, or draft pull requests.

**Key Features:**
- Activity-to-outcome conversion engine
- Multiple output formats (notes, diagrams, drafts)
- Progress tracking and milestone management
- Achievement system for motivation

## Smart Contract Design

Both contracts are implemented in Clarity and follow these principles:
- **No cross-contract calls**: Each contract operates independently
- **No trait usage**: Simple, straightforward implementations
- **Data integrity**: Proper error handling and validation
- **User ownership**: All data is tied to the principal that created it

## Use Cases

1. **Content Creators**: Track research time and automatically generate content briefs
2. **Developers**: Convert technical reading into documented insights
3. **Students**: Transform study sessions into structured notes
4. **Professionals**: Convert industry news consumption into actionable summaries

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Procrastination-to-Progress-Compiler

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check contract syntax
clarinet check

# Run the console
clarinet console
```

## Contract Functions

### Doomscroll Diff Analyzer
- `track-content`: Record content consumption events
- `get-insights`: Retrieve analyzed insights for a user
- `calculate-diff`: Compute differences between sessions
- `get-user-stats`: View user-specific analytics

### Micro Outcome Generator
- `register-activity`: Log a browsing/clicking activity
- `generate-outcome`: Convert activities into deliverables
- `get-user-progress`: Check progress metrics
- `claim-achievement`: Unlock achievement milestones

## Data Structures

The contracts use Clarity's native data types including:
- Maps for user data storage
- Lists for activity tracking
- Tuples for structured data
- Principal types for ownership

## Testing

Run the test suite with:
```bash
clarinet test
```

Tests cover:
- Contract initialization
- Core functionality
- Edge cases and error handling
- User permissions and ownership

## Deployment

Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## Security Considerations

- All functions validate caller permissions
- Input sanitization is enforced
- No unchecked arithmetic operations
- Proper error handling throughout

## License

MIT License - feel free to use this project as a foundation for your own smart contract applications.

## Acknowledgments

Built with Clarity and the Stacks blockchain ecosystem.

## Contact

For questions, issues, or contributions, please open an issue on GitHub.

---

**Note**: This is a demonstration project showcasing Clarity smart contract development patterns. Always audit contracts thoroughly before deploying to mainnet.
