# Impostor Syndrome Fluctuation Graph

> Real-time chart oscillating between 'I am a genius' and 'I forgot how for-loops work'

## Overview

The Impostor Syndrome Fluctuation Graph is a blockchain-based system built on the Stacks blockchain using Clarity smart contracts. This project humorously tracks and visualizes the emotional rollercoaster that developers experience - from moments of absolute brilliance to complete self-doubt.

## System Architecture

This project consists of two primary smart contracts that work together to create a comprehensive tracking and analysis system for developer impostor syndrome metrics:

### Smart Contracts

#### 1. Stack Overflow Dependency Coefficient Contract
Tracks and calculates the percentage of code that's actually copy-pasted from Stack Overflow with minor variable name changes. This contract provides:
- Recording of code snippets and their sources
- Calculation of dependency ratios
- Historical tracking of copy-paste patterns
- Statistical analysis of developer reliance on external resources

#### 2. Senior Dev Bluff Sustainability Contract
Measures how long developers can nod knowingly at architecture discussions before someone asks them a direct question. Features include:
- Session tracking for architecture meetings
- Bluff duration measurement
- Sustainability scoring
- Pattern recognition for optimal nodding strategies

## Technology Stack

- **Blockchain**: Stacks Blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet Testing Framework

## Features

### Core Functionality

- **Metric Tracking**: Record and monitor developer confidence fluctuations
- **Data Storage**: Immutable blockchain storage for all metrics
- **Statistical Analysis**: Calculate trends and patterns in impostor syndrome experiences
- **Public Transparency**: All metrics are publicly viewable on-chain
- **User Privacy**: Optional anonymous contribution mode

### Data Points Tracked

1. **Copy-Paste Coefficient**: Quantifies code originality vs. borrowed implementations
2. **Bluff Duration**: Measures survivability in technical discussions
3. **Confidence Score**: Real-time tracking of developer self-assessment
4. **Pattern Recognition**: Identifies common triggers for impostor syndrome episodes

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet/) installed on your system
- Basic understanding of Clarity smart contracts
- Node.js and npm (for testing utilities)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/alaminbashir52-web/Impostor-Syndrome-Fluctuation-Graph.git
cd Impostor-Syndrome-Fluctuation-Graph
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

Execute the test suite to verify contract functionality:

```bash
npm test
```

### Deployment

Deploy to Stacks testnet:

```bash
clarinet deploy --testnet
```

## Usage Examples

### Recording a Stack Overflow Visit

```clarity
(contract-call? .stack-overflow-dependency-coefficient 
  record-snippet
  u1
  "fibonacci-implementation"
  u75)
```

### Tracking a Meeting Bluff Session

```clarity
(contract-call? .senior-dev-bluff-sustainability
  start-session
  u1
  "microservices-architecture-review")
```

## Contract Functions

### Stack Overflow Dependency Coefficient

- `record-snippet`: Log a code snippet and its source
- `calculate-coefficient`: Compute dependency percentage
- `get-user-stats`: Retrieve user's copy-paste statistics
- `update-snippet-metadata`: Modify snippet information

### Senior Dev Bluff Sustainability

- `start-session`: Begin tracking a new discussion session
- `end-session`: Complete session and calculate sustainability
- `get-bluff-score`: Retrieve current bluff sustainability rating
- `analyze-patterns`: Generate insights from historical data

## Data Models

### Snippet Record
```clarity
{
  snippet-id: uint,
  user: principal,
  source-url: (string-ascii 256),
  originality-score: uint,
  timestamp: uint
}
```

### Bluff Session
```clarity
{
  session-id: uint,
  user: principal,
  duration: uint,
  questions-dodged: uint,
  sustainability-score: uint,
  meeting-topic: (string-ascii 128)
}
```

## Security Considerations

- All contract functions include proper authorization checks
- Input validation prevents malicious data injection
- Read-only functions for safe data querying
- No cross-contract dependencies to minimize attack surface

## Contributing

We welcome contributions from developers at all confidence levels! Whether you're feeling like a genius or questioning your career choices, your input is valuable.

### How to Contribute

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes with a co-author line:
   ```
   git commit -m "Add feature"
   
   Co-Authored-By: Warp <agent@warp.dev>
   ```
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## Roadmap

- [ ] Integration with GitHub activity tracking
- [ ] Machine learning models for confidence prediction
- [ ] Mobile app for on-the-go impostor syndrome logging
- [ ] Community leaderboards (most honest developers)
- [ ] Chrome extension for automatic Stack Overflow tracking
- [ ] Slack bot integration for meeting bluff alerts

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Every developer who's ever copied code from Stack Overflow
- All the senior devs who've perfected the art of the knowing nod
- The impostor syndrome that unites us all

## Support

For questions, issues, or existential developer crises:

- Open an issue on GitHub
- Join our Discord community
- Email: support@impostorsyndrome.dev

---

**Remember**: If you feel like an impostor, you're probably doing something right. Keep coding! 🚀

*Built with Clarity on the Stacks Blockchain*
