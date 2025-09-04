# MaskTrust - Pseudonymous Reputation System

**Masked identity, trusted reputation**

## Overview

MaskTrust is a decentralized pseudonymous reputation system built on the Stacks blockchain that enables users to build trusted reputations while preserving their privacy through masked identities. The system allows participants to interact, rate, and endorse each other without revealing their real-world identities, creating a trustless environment for anonymous collaboration.

## Key Features

### **Pseudonymous Identity Management**
- **Masked Identities**: Users can register custom or auto-generated pseudonymous identities
- **Privacy-First**: No connection between real identity and mask required
- **One Mask Per User**: Each address can only register one mask for authenticity

### **Reputation System**
- **Dynamic Scoring**: Weighted reputation scores based on peer ratings (1-100 scale)
- **Anti-Gaming**: Prevents self-rating and duplicate ratings
- **Time-Based Decay**: Reputation decays over time to maintain relevance
- **Activity Tracking**: Monitors interaction patterns and engagement levels

### **Trust Mechanisms**
- **Peer Ratings**: Direct feedback system between masked identities
- **Endorsements**: High-reputation masks can endorse others with weighted trust
- **Minimum Thresholds**: Certain actions require minimum reputation levels
- **Epoch System**: Time-based reputation updates and decay cycles

### **Privacy Protection**
- **Voluntary Burn**: Users can deactivate masks and burn reputation for privacy
- **No Identity Links**: System doesn't store or require real identity information  
- **Selective Disclosure**: Users control what information they reveal

## Architecture

### Smart Contract Components

#### Data Storage
- **Mask Registry**: Maps mask IDs to owner principals and metadata
- **User Mapping**: Links user addresses to their registered masks
- **Reputation Scores**: Stores reputation metrics and weighted scores
- **Rating History**: Tracks all rating relationships and prevents duplicates
- **Activity Logs**: Monitors mask usage and interaction patterns
- **Endorsements**: Records high-trust endorsements between masks

#### Core Functions

##### Registration & Management
- `register-mask(desired-mask-id)` - Register a new pseudonymous identity
- `deactivate-mask()` - Burn reputation and deactivate for privacy

##### Reputation Building
- `rate-mask(mask-id, rating)` - Rate another mask (1-100)
- `endorse-mask(mask-id, weight)` - Endorse with weighted trust (requires high reputation)

##### Data Access
- `get-reputation(mask-id)` - Get current reputation score with decay applied
- `get-mask-info(mask-id)` - Get mask metadata and status
- `get-mask-activity(mask-id)` - Get interaction history and trust level

## Technical Specifications

### Reputation Calculation
```clarity
weighted-score = (total-score × 100) ÷ rating-count
decayed-score = current-score × (0.95 ^ epochs-passed)
```

### System Parameters
- **Maximum Mask ID Length**: 32 characters
- **Rating Scale**: 1-100 points
- **Minimum Reputation for Endorsing**: 10 points
- **Reputation Decay Rate**: 5% per epoch
- **Endorsement Weight Range**: 1-10

### Error Handling
The contract includes comprehensive error handling:
- `ERR_UNAUTHORIZED (401)` - Unauthorized access attempt
- `ERR_INVALID_MASK_ID (402)` - Invalid mask identifier format
- `ERR_MASK_ID_TAKEN (403)` - Mask ID already in use
- `ERR_INVALID_RATING (404)` - Rating outside valid range
- `ERR_SELF_RATING (405)` - Attempted self-rating
- `ERR_ALREADY_RATED (406)` - Duplicate rating attempt
- `ERR_INSUFFICIENT_REPUTATION (407)` - Not enough reputation for action

## Use Cases

### **Anonymous Marketplaces**
Enable trusted transactions between anonymous buyers and sellers based on pseudonymous reputation history.

### **Freelance Platforms**
Allow service providers to build reputation without revealing personal information, protecting privacy while building trust.

### **DAO Governance**
Implement weighted voting and proposal systems based on pseudonymous reputation rather than token holdings alone.

### **Gaming & Social**
Create reputation-based matchmaking and community features while preserving player privacy.

### **Peer Review Systems**
Enable anonymous academic or professional peer review with reputation-weighted feedback.

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) for local development
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) for deployment
- Node.js and npm for frontend integration

### Local Development

1. **Clone and Setup**
```bash
git clone https://github.com/ctrl-success/MaskTrust.git
cd MaskTrust
clarinet new masktrust-project
```

2. **Add Contract**
```bash
# Copy the contract to contracts/masktrust.clar
clarinet check
```

3. **Testing**
```bash
clarinet test
clarinet console
```

### Contract Deployment

1. **Testnet Deployment**
```bash
clarinet deploy --testnet
```

2. **Mainnet Deployment**
```bash
clarinet deploy --mainnet
```

### Integration Example

```typescript
// Example frontend integration
import { StacksApiUrl, StacksNetwork } from '@stacks/network';
import { 
  makeContractCall,
  callReadOnlyFunction,
  standardPrincipalCV,
  stringAsciiCV,
  uintCV
} from '@stacks/transactions';

// Register a new mask
const registerMask = async (maskId: string) => {
  const txOptions = {
    contractAddress: 'SP1XXXXXXXXX',
    contractName: 'masktrust',
    functionName: 'register-mask',
    functionArgs: [stringAsciiCV(maskId)],
    network: new StacksNetwork(),
  };
  
  return makeContractCall(txOptions);
};

// Get reputation score
const getReputation = async (maskId: string) => {
  return callReadOnlyFunction({
    contractAddress: 'SP1XXXXXXXXX',
    contractName: 'masktrust',
    functionName: 'get-reputation',
    functionArgs: [stringAsciiCV(maskId)],
    network: new StacksNetwork(),
  });
};
```

## 🔐 Security Considerations

### Privacy Guarantees
- **No Identity Linkage**: The system never requires or stores real-world identity information
- **Voluntary Disclosure**: Users control what information they reveal about themselves
- **Reputation Burning**: Users can sacrifice reputation to enhance privacy by deactivating masks

### Anti-Gaming Measures
- **One Mask Per Address**: Prevents sybil attacks at the address level
- **Self-Rating Prevention**: Users cannot rate their own masks
- **Duplicate Rating Prevention**: Each mask can only rate another mask once
- **Reputation Requirements**: Certain actions require minimum reputation thresholds

### Economic Incentives
- **Reputation Decay**: Inactive masks lose reputation over time, encouraging continued participation
- **Weighted Endorsements**: High-reputation endorsements carry more weight, incentivizing quality
- **Activity Tracking**: System rewards consistent, positive interactions

## 🛣️ Roadmap

### Phase 1 - Core System ✅
- [x] Basic mask registration and management
- [x] Peer rating system with anti-gaming measures
- [x] Reputation calculation with time decay
- [x] Privacy-preserving deactivation

### Phase 2 - Enhanced Features 🚧
- [ ] Advanced endorsement weighting algorithms
- [ ] Reputation categories (technical skill, communication, reliability)
- [ ] Mask metadata and profile system
- [ ] Integration APIs and SDKs

### Phase 3 - Advanced Privacy 🔮
- [ ] Zero-knowledge proof integration for enhanced privacy
- [ ] Reputation transfer mechanisms between masks
- [ ] Advanced sybil resistance mechanisms
- [ ] Cross-chain reputation bridging

### Phase 4 - Ecosystem 🌐
- [ ] Developer tools and documentation
- [ ] Reference implementations for common use cases
- [ ] Governance token for system parameters
- [ ] Community-driven feature development

## 🤝 Contributing

We welcome contributions from the community! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details on:

- Code standards and style guidelines
- Testing requirements and procedures
- Pull request and review process
- Issue reporting and feature requests

### Development Setup
1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Make your changes and add tests
4. Ensure all tests pass (`clarinet test`)
5. Commit your changes (`git commit -m 'Add amazing feature'`)
6. Push to the branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- [Stacks Foundation](https://stacks.org) for the blockchain infrastructure
- [Clarity Language](https://clarity-lang.org) for the smart contract platform
- The privacy and cryptography research community for inspiration
- All contributors and community members who help make this project possible
