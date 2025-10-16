# 🎓 Decentralized E-Learning Incentive Platform

A blockchain-based learning platform that rewards students with tokens for completing courses, achieving milestones, and demonstrating top performance.

## 🌟 Features

- 📚 **Course Creation**: Instructors can create courses with customizable reward structures
- 🎯 **Milestone Tracking**: Students earn tokens for completing course milestones
- 🏆 **Performance Rewards**: Top performers (90%+ scores) receive bonus tokens
- 👤 **Student Profiles**: Track learning progress and reputation scores
- 🪙 **Token Economy**: Native LEARN tokens for incentivizing education
- 📊 **Leaderboards**: Competition tracking for each course

## 🚀 Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

```bash
clarinet new learning-platform
cd learning-platform
```

Copy the contract code into `contracts/Decentralized-E-Learning-Incentive-Platform.clar`

### Testing

```bash
clarinet console
```

## 📖 Usage

### For Instructors

#### Create a Course
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform create-course 
  "Blockchain Fundamentals" 
  u1000    ;; completion reward
  u100     ;; milestone reward  
  u500     ;; top performer bonus
  u5)      ;; total milestones
```

#### Deactivate a Course
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform deactivate-course u1)
```

### For Students

#### Enroll in a Course
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform enroll-in-course u1)
```

#### Complete a Milestone
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform complete-milestone u1)
```

#### Complete a Course
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform complete-course u1 u95)
```

#### Transfer Tokens
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform transfer-tokens u100 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Read-Only Functions

#### Get Course Information
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform get-course u1)
```

#### Check Student Profile
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform get-student-profile 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### View Token Balance
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform get-token-balance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Platform Statistics
```clarity
(contract-call? .Decentralized-E-Learning-Incentive-Platform get-platform-stats)
```

## 🎯 Reward Structure

- **Milestone Completion**: Earn tokens for each milestone completed
- **Course Completion**: Receive completion bonus upon finishing all milestones
- **Top Performance**: Additional 90%+ score bonus for exceptional students
- **Reputation System**: Build reputation through consistent learning

## 🔧 Contract Functions

### Public Functions
- `create-course` - Create new learning course
- `enroll-in-course` - Student enrollment
- `complete-milestone` - Mark milestone as completed
- `complete-course` - Finish course with final score
- `withdraw-tokens` - Withdraw earned tokens
- `transfer-tokens` - Send tokens to other users
- `deactivate-course` - Instructor course management
- `mint-bonus-tokens` - Admin token distribution

### Read-Only Functions
- `get-course` - Course details
- `get-enrollment` - Student enrollment status
- `get-student-profile` - Learning profile data
- `get-leaderboard-entry` - Performance rankings
- `get-token-balance` - User token balance
- `get-total-supply` - Total token circulation
- `get-platform-stats` - Platform metrics

## 🛡️ Security Features

- Owner-only administrative functions
- Enrollment validation
- Duplicate prevention

