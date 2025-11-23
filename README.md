# ScoreMerge

A Clarity smart contract for the Stacks blockchain that aggregates and normalizes reputation scores from various decentralized platforms into a single on-chain, synthetic metric.

## Overview

ScoreMerge enables multiple decentralized platforms to submit reputation scores for users, which are then aggregated using weighted averages to produce a unified reputation score. This synthetic metric provides a comprehensive view of a user's reputation across the decentralized ecosystem.

## Features

- **Multi-Platform Score Aggregation**: Collects reputation scores from multiple registered platforms
- **Weighted Scoring System**: Assigns configurable weights (1-100) to different platforms based on their importance
- **Normalized Metrics**: All scores normalized to a 0-10000 scale (representing 0.00% to 100.00%)
- **Real-Time Updates**: Efficiently recalculates synthetic scores when platforms submit new data
- **Platform Management**: Owner-controlled registration and configuration of trusted platforms
- **Platform Status Control**: Ability to pause/unpause platforms without removing them
- **Transparent Calculations**: On-chain weighted average computation for verifiable results
- **Historical Tracking**: Records last update timestamps for all scores
- **Read-Only Queries**: Public access to view platform information and user scores

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0

### Score Normalization
- **Scale**: 0 to 10,000 (representing 0.00% to 100.00%)
- **Maximum Score**: 10,000 (100.00%)
- **Precision**: Two decimal places when represented as percentage

### Platform Weights
- **Range**: 1 to 100
- **Purpose**: Determines influence of each platform in synthetic score calculation
- **Formula**: `synthetic_score = sum(score * weight) / sum(weight)`

### Error Codes
- `u100`: Owner-only operation attempted by non-owner
- `u101`: Platform not registered
- `u102`: Platform already registered
- `u103`: Invalid score value
- `u104`: No scores available
- `u105`: Platform is paused

## Installation

### Prerequisites

1. **Clarinet**: Install the Clarinet CLI tool
   ```bash
   # macOS
   brew install clarinet

   # Other platforms - visit https://github.com/hirosystems/clarinet
   ```

2. **Node.js**: Version 16 or higher (for testing)
   ```bash
   node --version
   ```

### Setup

1. Clone the repository:
   ```bash
   git clone <repository-url>
   cd ScoreMerge
   ```

2. Navigate to the contract directory:
   ```bash
   cd ScoreMerge_contract
   ```

3. Install dependencies:
   ```bash
   npm install
   ```

4. Verify installation:
   ```bash
   clarinet check
   ```

## Usage Examples

### Clarinet Console

Start the Clarinet console for interactive testing:

```bash
clarinet console
```

### Register a Platform (Owner Only)

```clarity
(contract-call? .ScoreMerge register-platform
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "GitcoinPassport"
    u80)
```

Parameters:
- `platform`: Principal address of the platform
- `name`: Platform name (max 50 ASCII characters)
- `weight`: Weight value between 1-100

### Submit a Score (Platform Only)

```clarity
(contract-call? .ScoreMerge submit-score
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    u7500)
```

Parameters:
- `user`: Principal address of the user being scored
- `score`: Score value between 0-10000

### Update Platform Weight (Owner Only)

```clarity
(contract-call? .ScoreMerge update-platform-weight
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u90)
```

### Pause/Unpause a Platform (Owner Only)

```clarity
;; Pause a platform
(contract-call? .ScoreMerge set-platform-status
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    false)

;; Unpause a platform
(contract-call? .ScoreMerge set-platform-status
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    true)
```

### Query Platform Information

```clarity
(contract-call? .ScoreMerge get-platform
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Returns:
```clarity
{
    name: "GitcoinPassport",
    weight: u80,
    active: true,
    total-submissions: u150
}
```

### Query User's Platform-Specific Score

```clarity
(contract-call? .ScoreMerge get-user-platform-score
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Returns:
```clarity
{
    score: u7500,
    last-updated: u12345
}
```

### Query User's Synthetic Score

```clarity
(contract-call? .ScoreMerge get-synthetic-score
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

Returns:
```clarity
{
    score: u6800,
    platform-count: u3,
    last-updated: u12345
}
```

### Query Total Platform Count

```clarity
(contract-call? .ScoreMerge get-platform-count)
```

## Contract Functions Documentation

### Public Functions

#### register-platform
```clarity
(define-public (register-platform
    (platform principal)
    (name (string-ascii 50))
    (weight uint)))
```
Registers a new platform to submit scores. Only callable by contract owner.

**Access**: Owner only
**Parameters**:
- `platform`: Principal address of the platform
- `name`: Platform name (max 50 characters)
- `weight`: Weight value (1-100)

**Returns**: `(ok true)` on success

#### update-platform-weight
```clarity
(define-public (update-platform-weight
    (platform principal)
    (new-weight uint)))
```
Updates the weight of a registered platform. Only callable by contract owner.

**Access**: Owner only
**Parameters**:
- `platform`: Principal address of the platform
- `new-weight`: New weight value (1-100)

**Returns**: `(ok true)` on success

#### set-platform-status
```clarity
(define-public (set-platform-status
    (platform principal)
    (active bool)))
```
Pauses or unpauses a platform. Only callable by contract owner.

**Access**: Owner only
**Parameters**:
- `platform`: Principal address of the platform
- `active`: `true` to activate, `false` to pause

**Returns**: `(ok true)` on success

#### submit-score
```clarity
(define-public (submit-score
    (user principal)
    (score uint)))
```
Submits a reputation score for a user. Only callable by registered, active platforms.

**Access**: Registered platforms only
**Parameters**:
- `user`: Principal address of the user
- `score`: Score value (0-10000)

**Returns**: `(ok true)` on success

### Read-Only Functions

#### get-platform
```clarity
(define-read-only (get-platform (platform principal)))
```
Retrieves information about a registered platform.

**Returns**: Optional platform data including name, weight, active status, and total submissions

#### get-user-platform-score
```clarity
(define-read-only (get-user-platform-score
    (user principal)
    (platform principal)))
```
Retrieves a user's score from a specific platform.

**Returns**: Optional score data including score value and last update timestamp

#### get-synthetic-score
```clarity
(define-read-only (get-synthetic-score (user principal)))
```
Calculates and returns a user's aggregated synthetic score.

**Returns**: Optional synthetic score data including weighted average score, platform count, and last update timestamp

#### get-synthetic-score-raw
```clarity
(define-read-only (get-synthetic-score-raw (user principal)))
```
Returns raw synthetic score data for debugging and advanced use cases.

**Returns**: Optional raw data including total weighted score, total weight, platform count, and last update timestamp

#### get-platform-count
```clarity
(define-read-only (get-platform-count))
```
Returns the total number of registered platforms.

**Returns**: `(ok uint)` with platform count

#### is-contract-owner
```clarity
(define-read-only (is-contract-owner (caller principal)))
```
Checks if a given principal is the contract owner.

**Returns**: `bool` indicating owner status

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
   ```bash
   clarinet console
   ```

2. The contract is automatically deployed in the console environment

3. Test contract functions using the console

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens

3. Deploy using Clarinet:
   ```bash
   clarinet deploy --testnet
   ```

4. Note the deployed contract address for interaction

### Mainnet Deployment

1. Review and audit the contract code thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Ensure you have sufficient STX for deployment

4. Deploy to mainnet:
   ```bash
   clarinet deploy --mainnet
   ```

5. Verify the deployment on a Stacks block explorer

### Post-Deployment Steps

1. **Register Initial Platforms**: Call `register-platform` for each trusted platform
2. **Configure Weights**: Set appropriate weights based on platform reputation and reliability
3. **Test Score Submissions**: Verify that platforms can submit scores correctly
4. **Monitor Activity**: Track platform submissions and synthetic score calculations
5. **Document Deployment**: Record contract address and deployment block height

## Integration Guide for Platforms

### Becoming a Registered Platform

1. Contact the contract owner with your platform details
2. Provide your principal address and proposed weight justification
3. Wait for owner to call `register-platform` with your information
4. Verify registration by calling `get-platform` with your address

### Submitting Scores

```javascript
// Example using Stacks.js
import { makeContractCall, AnchorMode } from '@stacks/transactions';

const txOptions = {
  contractAddress: 'SP...',
  contractName: 'ScoreMerge',
  functionName: 'submit-score',
  functionArgs: [
    principalCV(userAddress),
    uintCV(7500) // Score normalized to 0-10000
  ],
  senderKey: platformPrivateKey,
  network: stacksNetwork,
  anchorMode: AnchorMode.Any,
};

const transaction = await makeContractCall(txOptions);
```

### Score Normalization Guidelines

Normalize your platform's native scores to the 0-10000 scale:

```javascript
// Example: Convert 0-100 scale to 0-10000
const normalizedScore = nativeScore * 100;

// Example: Convert 0-5 star rating to 0-10000
const normalizedScore = (starRating / 5) * 10000;

// Example: Convert percentage (0-1) to 0-10000
const normalizedScore = percentageScore * 10000;
```

## Security Considerations

### Access Control

- **Owner Privileges**: Only the contract owner (deployer) can register platforms, update weights, and pause platforms
- **Platform Privileges**: Only registered platforms can submit scores
- **Immutable Owner**: The contract owner is set at deployment and cannot be changed

### Score Validation

- All submitted scores must be between 0 and 10,000
- Platform weights must be between 1 and 100
- Paused platforms cannot submit scores

### Data Integrity

- Scores are stored per user-platform pair, preventing overwrites from other platforms
- Synthetic scores are calculated using weighted averages, ensuring mathematical correctness
- Block height timestamps provide temporal tracking of all updates

### Potential Risks

1. **Centralization Risk**: Contract owner has significant control over platform management
2. **Platform Trust**: Relies on registered platforms to submit accurate scores
3. **Weight Manipulation**: Owner can adjust weights, affecting synthetic scores
4. **Platform Collusion**: Multiple platforms could coordinate to manipulate user scores

### Mitigation Strategies

- Implement off-chain governance for platform registration decisions
- Establish clear criteria for platform weights
- Monitor platform submission patterns for anomalies
- Consider multi-signature control for owner functions
- Regular audits of platform activity and score distributions

### Best Practices

- Audit platforms before registration
- Set weights based on objective criteria (user base, history, reliability)
- Monitor for suspicious submission patterns
- Maintain transparency in platform selection and weight decisions
- Consider implementing time-based weight adjustments
- Document all owner actions for community review

## Testing

### Run Unit Tests

```bash
cd ScoreMerge_contract
npm test
```

### Run Clarinet Tests

```bash
clarinet test
```

### Test Coverage

Ensure comprehensive testing of:
- Platform registration and management
- Score submission from multiple platforms
- Synthetic score calculation accuracy
- Access control enforcement
- Error handling for edge cases
- Weight updates and their effects on synthetic scores

## Architecture

### Data Structures

**Platforms Map**:
- Key: `principal` (platform address)
- Value: `{ name, weight, active, total-submissions }`

**User-Platform Scores Map**:
- Key: `{ user: principal, platform: principal }`
- Value: `{ score, last-updated }`

**User Synthetic Scores Map**:
- Key: `principal` (user address)
- Value: `{ total-weighted-score, total-weight, platform-count, last-updated }`

### Score Calculation Algorithm

The synthetic score is calculated as a weighted average:

```
synthetic_score = total_weighted_score / total_weight

where:
  total_weighted_score = sum(platform_score_i * platform_weight_i)
  total_weight = sum(platform_weight_i)
```

### Update Mechanism

When a platform submits a score:
1. Validate platform is registered and active
2. Validate score is within valid range (0-10000)
3. Calculate new weighted score: `new_score * platform_weight`
4. If updating existing score:
   - Subtract old weighted score from total
   - Add new weighted score to total
5. If new score:
   - Add weighted score to total
   - Add platform weight to total weight
   - Increment platform count
6. Store new platform score
7. Update synthetic score record with new totals

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

Please refer to the LICENSE file in the repository.

## Support

For questions, issues, or feature requests:
- Open an issue on the GitHub repository
- Review existing documentation
- Check the Clarity language reference

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks.js Documentation](https://stacks.js.org/)

## Changelog

### Version 1.0.0
- Initial release
- Platform registration and management
- Score submission and aggregation
- Weighted synthetic score calculation
- Platform pause/unpause functionality
- Read-only query functions
