# Productivity App Hopping Analytics

A decentralized smart contract system built on the Stacks blockchain to track and analyze productivity tool migration patterns and usage behaviors.

## Overview

This project implements a comprehensive analytics platform for monitoring how users hop between different productivity applications (Notion, Obsidian, Todoist, plain text files, etc.) and their actual productivity outcomes. The system leverages Clarity smart contracts to create immutable records of productivity tool usage patterns, configuration time spent, and task completion rates.

## Project Description

**Productivity App Hopping Analytics** addresses the common phenomenon where individuals spend more time setting up and customizing productivity tools than actually being productive. The system tracks:

- Migration patterns between different productivity applications
- Time spent customizing and configuring tools vs. actual productive work
- "Watch Later" queue growth rates and viewing patterns
- Perfect system setup cycles and procrastination loops

## Smart Contracts

### 1. Perfect System Setup Procrastination Loop
Monitors and records instances where users spend excessive time (typically weekends) customizing productivity tools instead of using them for actual productive work. This contract tracks:
- Configuration sessions and duration
- Tool customization frequency
- Productivity vs. setup time ratios
- Procrastination loop detection

### 2. YouTube Video Queue of Shame
Tracks the exponential growth of "Watch Later" playlists compared to actual video consumption rates. Features include:
- Queue growth rate monitoring
- Viewing vs. adding ratios
- Shame score calculation
- Historical queue analytics

## Architecture

The system uses two independent Clarity smart contracts that operate without cross-contract calls or trait dependencies. Each contract maintains its own state and provides specialized tracking functionality.

### Data Model

Contracts use Clarity's native data structures:
- Maps for user-specific data storage
- Uint for counters and timestamps
- String-ascii for identifiers and metadata
- Principal for user identification

## Features

- **Immutable Analytics**: All data stored on-chain for permanent record-keeping
- **Privacy-Focused**: Users maintain control over their data
- **Transparent Metrics**: Clear visibility into productivity patterns
- **Decentralized**: No central authority controlling the data
- **Simple Integration**: Easy-to-use contract interfaces

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- [Node.js](https://nodejs.org/) - For running tests
- Git - Version control

### Installation

1. Clone the repository:
```bash
git clone https://github.com/hamzaabdullahi5656305-crypto/Productivity-App-Hopping-Analytics.git
cd Productivity-App-Hopping-Analytics
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Or use Clarinet directly:
```bash
clarinet test
```

## Contract Interfaces

### Perfect System Setup Procrastination Loop

**Public Functions:**
- `record-setup-session`: Log a tool customization session
- `get-setup-stats`: Retrieve user's setup statistics
- `calculate-procrastination-score`: Compute procrastination metrics

### YouTube Video Queue of Shame

**Public Functions:**
- `add-to-queue`: Record adding videos to watch later
- `mark-as-watched`: Log video consumption
- `get-queue-stats`: Retrieve queue analytics
- `calculate-shame-score`: Compute shame metrics

## Development

### Project Structure

```
Productivity-App-Hopping-Analytics/
├── contracts/
│   ├── perfect-system-setup-procrastination-loop.clar
│   └── youtube-video-queue-of-shame.clar
├── tests/
│   ├── perfect-system-setup-procrastination-loop.test.ts
│   └── youtube-video-queue-of-shame.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Adding New Features

1. Create a new branch for your feature
2. Implement changes in the appropriate contract
3. Add comprehensive tests
4. Run `clarinet check` to validate syntax
5. Submit a pull request

## Use Cases

- **Personal Analytics**: Track your own productivity tool migration patterns
- **Research**: Study productivity tool adoption and abandonment rates
- **Accountability**: Create transparent records of time usage
- **Gamification**: Build productivity challenges based on metrics

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Development Framework**: Clarinet
- **Testing Framework**: Vitest
- **Minimum Clarity Version**: 2.0

## Security Considerations

- All functions validate caller permissions
- Input sanitization on all public functions
- Safe integer arithmetic to prevent overflows
- Read-only functions for data queries

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with clear description

## License

MIT License - see LICENSE file for details

## Acknowledgments

Built with Clarity and Clarinet by the Stacks community.

## Contact

For questions or suggestions, please open an issue on GitHub.

---

**Note**: This project is designed to provide insights into productivity tool usage patterns in a transparent, decentralized manner. Use responsibly and remember: the best productivity tool is the one you actually use!
