# 🏴‍☠️ On-Chain Treasure Hunt

A decentralized treasure hunt game built on Stacks blockchain where clues and rewards are locked in smart contracts.

## 🎮 Features

- 🧩 **Create Treasure Hunts**: Design puzzles with encrypted clues and answers
- 💰 **Prize Pool**: Lock STX rewards in smart contracts
- ⏰ **Time-Limited**: Set duration for each hunt
- 🔐 **Secure**: Answers are hashed and stored on-chain
- 🏆 **Fair Play**: First correct solver wins the prize
- 📊 **Player Stats**: Track attempts and performance

## 🚀 Quick Start

### Creating a Hunt

```clarity
(contract-call? .On-Chain-Treasure-Hunt create-hunt
  "Lost Pirate Gold"
  "Where the sun meets the sea at the seventh hour"
  (hash-answer "lighthouse")
  u1000)  ;; Duration in blocks
```

### Solving a Hunt

```clarity
(contract-call? .On-Chain-Treasure-Hunt solve-hunt
  u1
  "lighthouse")
```

### Adding More Prize Money

```clarity
(contract-call? .On-Chain-Treasure-Hunt add-prize-to-hunt
  u1
  u500000)  ;; Additional STX in microSTX
```

## 📋 Contract Functions

### Public Functions

- `create-hunt(title, clue, answer-hash, duration-blocks)` - Create a new treasure hunt
- `solve-hunt(hunt-id, answer)` - Attempt to solve a treasure hunt
- `add-prize-to-hunt(hunt-id, amount)` - Add more STX to the prize pool
- `deactivate-hunt(hunt-id)` - Deactivate hunt (creator only)
- `extend-hunt(hunt-id, additional-blocks)` - Extend hunt duration

### Read-Only Functions

- `get-hunt-info(hunt-id)` - Get complete hunt details
- `get-active-hunts()` - List all active hunts
- `get-player-stats(hunt-id, player)` - Get player attempt statistics
- `get-total-hunts()` - Get total number of hunts created
- `hash-answer(answer)` - Hash an answer for verification

## 🔧 Setup

1. **Install Clarinet**
   ```bash
   npm install -g @hirosystems/clarinet
   ```

2. **Deploy Contract**
   ```bash
   clarinet console
   ::deploy_contract On-Chain-Treasure-Hunt
   ```

3. **Run Tests**
   ```bash
   clarinet test
   ```

## 💡 Usage Examples

### Hunt Creator Workflow
1. Hash your answer using `hash-answer`
2. Create hunt with clue and hashed answer
3. Players attempt to solve using the clue
4. First correct answer wins the prize

### Player Workflow
1. Browse active hunts with `get-active-hunts`
2. Read clues and solve puzzles
3. Submit answers to claim rewards
4. Track your stats across multiple hunts

## 🎯 Game Mechanics

- **Prize Pool**: Minimum 1 STX per hunt, creators and others can add more
- **Time Limits**: Each hunt has a block-based duration
- **Answer Protection**: All answers are SHA256 hashed on-chain
- **Fair Distribution**: Only the first correct solver wins
- **Creator Control**: Hunt creators can extend time or deactivate early

## ⚠️ Important Notes

- Answers are case-sensitive
- All amounts are in microSTX (1 STX = 1,000,000 microSTX)
- Hunt creators can retrieve unclaimed prizes by deactivating
- Maximum 50 participants tracked per hunt

## 🌟 Contributing

Feel free to submit issues and enhancement requests!
