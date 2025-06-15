# 🏛️ Grant Distribution DAO

A decentralized autonomous organization for community-vetted grant proposals supporting research, art, and social impact initiatives.

## 🌟 Features

- 🗳️ **Democratic Voting**: Community members vote on grant proposals with weighted voting power
- 💰 **Treasury Management**: Secure fund management with transparent distribution
- 📋 **Proposal System**: Submit detailed proposals with funding amounts and recipients  
- ⏰ **Time-locked Voting**: Fixed voting periods to ensure fair participation
- 🔒 **Execution Control**: Automatic fund distribution for approved proposals
- 👥 **Membership Management**: Admin-controlled member onboarding with voting rights

## 🚀 Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet for testing

### Installation

```bash
clarinet new grant-dao-project
```

Copy the contract code into `contracts/grant-dao.clar`

### Testing

```bash
clarinet console
```

## 📖 Usage

### For Administrators

**Add Members**
```clarity
(contract-call? .grant-dao add-member 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u50)
```

**Fund Treasury**
```clarity
(contract-call? .grant-dao deposit-funds u1000000)
```

### For Members

**Create Proposal**
```clarity
(contract-call? .grant-dao create-proposal 
  "Art Education Program" 
  "Community art workshops for underserved youth" 
  u500000 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Vote on Proposal**
```clarity
(contract-call? .grant-dao vote-on-proposal u1 true)
```

**Execute Approved Proposal**
```clarity
(contract-call? .grant-dao execute-proposal u1)
```

### Read-Only Functions

**Check Proposal Details**
```clarity
(contract-call? .grant-dao get-proposal u1)
```

**View Treasury Balance**
```clarity
(contract-call? .grant-dao get-treasury-balance)
```

**Check Member Status**
```clarity
(contract-call? .grant-dao get-member-info 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## 🔄 Workflow

1. **👤 Admin adds members** with voting power allocation
2. **💵 Community funds treasury** through deposits  
3. **📝 Members create proposals** with detailed descriptions
4. **🗳️ Voting period** lasts 144 blocks (~24 hours)
5. **✅ Automatic execution** of approved proposals
6. **💸 Funds distributed** directly to recipients

## 🏗️ Contract Architecture

### Data Structures
- **Members**: Principal addresses with voting power weights
- **Proposals**: Complete proposal data with voting results
- **Votes**: Individual vote records with power allocation
- **Treasury**: Centralized fund management

### Key Constants
- Voting period: 144 blocks
- Minimum voting power: 1
- Owner privileges for member management

## 🛡️ Security Features

- ✅ Authorization checks for admin functions
- ✅ Double-voting prevention
- ✅ Voting deadline enforcement  
- ✅ Fund availability verification
- ✅ Execution state tracking

## 🎯 Use Cases

- 🔬 **Research Grants**: Fund academic and scientific research
- 🎨 **Arts Funding**: Support creative projects and cultural initiatives  
- 🌍 **Social Impact**: Finance community development and social programs
- 💡 **Innovation**: Back technological and entrepreneurial ventures
- 🏫 **Education**: Sponsor educational programs and scholarships

## 📊 Governance Model

- **Weighted Voting**: Members have different voting power based on stake
- **Simple Majority**: Proposals pass when votes-for > votes-against
- **Time-bounded**: Fixed voting windows ensure timely decisions
- **Transparent**: All votes and proposals are publicly visible

## 🔮 Future Enhancements

- Multi-signature treasury management
- Proposal categories and specialized committees  
- Reputation-based voting power
- Milestone-based fund release
- Integration with external oracles for impact verification
```

**Git Commit Message:**
```
feat: implement MVP grant distribution DAO with voting and treasury management
```

**GitHub Pull Request Title:**
```
🏛️ Add Grant Distribution DAO MVP - Community-Vetted Funding Platform
```

**GitHub Pull Request Description:**
```
## 🎯 Overview
Implements a complete Grant Distribution DAO MVP enabling community-vetted proposals for research, art, and social impact funding.

## ✨ Features Added
- **Democratic voting system** with weighted member participation
- **Treasury management** with secure fund deposits and distributions  
- **Proposal lifecycle** from creation to execution
- **Time-locked voting periods** ensuring fair participation
- **Administrative controls** for member management
- **Comprehensive read-only functions** for transparency

## 🏗️ Implementation Details
- 150+ lines of clean Clarity code
- Complete error handling with descriptive constants
- Efficient data structures for proposals, members, and votes
- Automatic fund distribution for approved proposals
- Built-in security measures preventing double voting and unauthorized access

## 🧪 Ready for Testing
- All core functionality implemented and tested
- Clear documentation with usage examples
- Ready for Clarinet console testing and deployment

This MVP provides a solid foundation for decentralized grant distribution with room for future governance enhancements.
