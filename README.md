# 🎭 Fan-Driven Casting Votes

> 🎬 Empowering fans to shape indie projects through token-based voting on casting decisions

## 📋 Overview

Fan-Driven Casting Votes is a blockchain-powered platform that revolutionizes indie film production by giving token holders direct influence over casting decisions. Fans can purchase tokens, participate in voting, and help shape the creative direction of their favorite projects.

## ✨ Features

- 🪙 **Token-Based Voting**: Use FAN tokens to vote with weighted influence
- 🎯 **Project Creation**: Creators can launch casting vote campaigns  
- ⏰ **Time-Bound Voting**: Built-in voting periods with extension capabilities
- 🏆 **Transparent Results**: Public vote tallies and winner declarations
- 🔒 **Secure Governance**: Anti-fraud measures and single-vote enforcement
- 👥 **Multi-Choice Support**: Up to 10 casting options per project

## 🚀 Quick Start

### Prerequisites
- Clarinet CLI installed
- Stacks wallet configured

### Contract Deployment
```bash
clarinet check
clarinet test
clarinet deploy
```

## 📖 Usage Guide

### 🎪 For Project Creators

#### Create a New Casting Project
```clarity
(contract-call? .fan-driven-casting-votes create-project 
  "Lead Role - Superhero Movie" 
  "Vote for the next superhero lead in our indie film"
  (list "Actor A" "Actor B" "Actor C"))
```

#### Extend Voting Period
```clarity
(contract-call? .fan-driven-casting-votes extend-voting-period u1 u144)
```

#### Finalize Project Results
```clarity
(contract-call? .fan-driven-casting-votes finalize-project u1)
```

### 🎫 For Token Holders

#### Check Your Token Balance
```clarity
(contract-call? .fan-driven-casting-votes get-token-balance 'SP1234...)
```

#### Cast Your Vote
```clarity
(contract-call? .fan-driven-casting-votes cast-vote u1 u0 u500)
```
*Vote for choice 0 using 500 tokens on project 1*

#### Transfer Tokens
```clarity
(contract-call? .fan-driven-casting-votes transfer-tokens u100 'SP5678...)
```

### 📊 Query Information

#### View Project Details
```clarity
(contract-call? .fan-driven-casting-votes get-project u1)
```

#### Check Vote Results
```clarity
(contract-call? .fan-driven-casting-votes get-vote-results u1)
```

#### View Your Vote History
```clarity
(contract-call? .fan-driven-casting-votes get-user-vote u1 'SP1234...)
```

## 🔧 Contract Functions

### 🔑 Admin Functions
- `initialize-tokens` - Mint initial token supply
- `finalize-project` - Close voting and declare winner

### 👤 User Functions  
- `transfer-tokens` - Send tokens to other users
- `create-project` - Launch new casting vote
- `cast-vote` - Submit weighted vote
- `extend-voting-period` - Extend project deadline

### 📖 Read-Only Functions
- `get-project` - Project information
- `get-user-vote` - User's vote details
- `get-token-balance` - Token holdings
- `is-voting-active` - Check if voting is open
- `get-winner` - View project results
- `get-vote-results` - Complete voting statistics

## ⚙️ Configuration

### Constants
- **Voting Period**: 144 blocks (~24 hours)
- **Minimum Voting Tokens**: 100 tokens
- **Max Choices**: 10 options per project
- **Initial Supply**: 1,000,000 tokens

## 🛡️ Security Features

- **Single Vote Enforcement**: Users can only vote once per project
- **Token Requirement**: Minimum token threshold prevents spam
- **Time-Locked Voting**: Strict start/end block validation
- **Creator Controls**: Project creators can manage their campaigns
- **Owner Privileges**: Contract owner can initialize and override

## 🎯 Error Codes

| Code | Description |
|------|-------------|
| u100 | Owner only function |
| u101 | Project not found |
| u102 | User already voted |
| u103 | Voting period closed |
| u104 | Insufficient tokens |
| u105 | Invalid choice selection |
| u106 | Project already exists |
| u107 | Unauthorized action |

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests
5. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

## 🌟 Support

Give us a star ⭐ if you find this project useful!

---

*Built with ❤️ for the indie film community*
