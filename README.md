# UrbanRun - Digital Running Community Platform

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Clarity](https://img.shields.io/badge/clarity-smart%20contract-purple.svg)
![Stacks](https://img.shields.io/badge/stacks-blockchain-orange.svg)

## Overview

UrbanRun is a blockchain-based running community platform built on the Stacks blockchain using Clarity smart contracts. It enables runners to discover routes, log workouts, share experiences, and earn rewards for their running achievements and community contributions.

### Key Features

- **🏃 Running Route Registry** - Community-mapped running routes with detailed metadata
- **⏱️ Workout Logging** - Track distance, pace, heart rate, and effort levels
- **🪙 Pace Token Rewards (UPT)** - Earn tokens for runs, route mapping, and milestones
- **⭐ Route Reviews** - Share experiences and rate running routes
- **🏆 Achievement Milestones** - Unlock and claim milestone rewards
- **📊 Runner Profiles** - Track personal bests, total distance, and stats
- **🌤️ Workout Context** - Log weather conditions and effort levels
- **🗳️ Community Voting** - Vote on helpful reviews

## Token Economics

### UPT Token Details
- **Name:** UrbanRun Pace Token
- **Symbol:** UPT
- **Decimals:** 6
- **Max Supply:** 49,000 UPT

### Reward Structure

| Activity | Reward (UPT) | Description |
|----------|--------------|-------------|
| Completed Run | 2.3 | Complete a logged run |
| Partial Run | 0.575 | Log incomplete run (25% reward) |
| Route Mapping | 3.0 | Add new running route |
| Milestone Achievement | 8.7 | Unlock significant milestones |

### Available Milestones

| Milestone | Requirement | Description |
|-----------|-------------|-------------|
| runner-90 | 90 runs | Complete 90 running sessions |
| mapper-17 | 17 routes | Map 17 unique routes |

## Core Components

### 1. Runner Profiles

Each runner has a comprehensive profile tracking:

```clarity
{
  username: "FastRunner",
  run-style: "distance",      // "distance", "speed", "trail", "urban", "casual"
  runs-completed: 45,
  routes-mapped: 8,
  total-distance: 425000,     // meters (425 km)
  best-pace: 240,             // seconds per km (4:00/km)
  join-date: 12345
}
```

### 2. Running Routes

Community-mapped routes with terrain and difficulty info:

```clarity
{
  route-name: "River Loop",
  start-point: "Central Park",
  terrain-type: "trail",      // "road", "trail", "track", "mixed"
  distance: 5000,             // meters
  elevation: 150,             // meters gained
  traffic-level: "low",       // "low", "medium", "high"
  mapper: principal,
  run-count: 23,
  average-pace: 300           // seconds per km
}
```

### 3. Run Logs

Detailed workout tracking:

```clarity
{
  route-id: 1,
  runner: principal,
  actual-distance: 5200,      // meters
  run-time: 1560,             // seconds (26 minutes)
  heart-rate: 165,            // average BPM
  weather: "sunny",           // "sunny", "cloudy", "rainy", "windy"
  effort-level: 4,            // 1-5 scale
  run-notes: "Great run!",
  run-date: 12345,
  completed: true
}
```

### 4. Route Reviews

Community feedback system:

```clarity
{
  rating: 8,                  // 1-10 scale
  review-text: "Beautiful scenic route",
  surface-quality: "smooth",  // "smooth", "rough", "mixed"
  review-date: 12345,
  solid-votes: 5              // community upvotes
}
```

## Public Functions

### Profile Management

```clarity
;; Update runner username
(update-username (new-username (string-ascii 24)))

;; Set running style preference
(update-run-style (new-run-style (string-ascii 12)))
;; Valid styles: "distance", "speed", "trail", "urban", "casual"
```

### Route Management

```clarity
;; Add new running route
(add-running-route
  (route-name (string-ascii 16))
  (start-point (string-ascii 16))
  (terrain-type (string-ascii 10))
  (distance uint)              ;; meters, minimum 500m
  (elevation uint)             ;; meters
  (traffic-level (string-ascii 6)))
```

### Workout Logging

```clarity
;; Log a running session
(log-run
  (route-id uint)
  (actual-distance uint)       ;; meters
  (run-time uint)              ;; seconds
  (heart-rate uint)            ;; average BPM
  (weather (string-ascii 8))   ;; "sunny", "cloudy", "rainy", "windy"
  (effort-level uint)          ;; 1-5
  (run-notes (string-ascii 50))
  (completed bool))            ;; true for full reward, false for 25%
```

### Community Features

```clarity
;; Write route review
(write-review
  (route-id uint)
  (rating uint)                ;; 1-10
  (review-text (string-ascii 50))
  (surface-quality (string-ascii 6)))

;; Vote review as helpful
(vote-solid
  (route-id uint)
  (reviewer principal))

;; Claim achievement milestone
(claim-milestone
  (milestone (string-ascii 12)))
```

## Read-Only Functions

```clarity
;; Get runner information
(get-runner-profile (runner principal))

;; Get route details
(get-running-route (route-id uint))

;; Get run log
(get-run-log (run-id uint))

;; Get route review
(get-route-review (route-id uint) (reviewer principal))

;; Check milestone status
(get-milestone (runner principal) (milestone (string-ascii 12)))

;; Check token balance
(get-balance (user principal))
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Unauthorized action |
| u104 | err-invalid-input | Invalid input parameters |

## Usage Examples

### 1. Create Your Runner Profile & Add a Route

```clarity
;; Set your username
(contract-call? .urbanrun update-username "SpeedyRunner")

;; Set your running style
(contract-call? .urbanrun update-run-style "distance")

;; Map your favorite route
(contract-call? .urbanrun add-running-route
  "Harbor Trail"
  "Bay Bridge"
  "trail"
  u8000      ;; 8km
  u200       ;; 200m elevation gain
  "medium")

;; Rewards: 3.0 UPT
```

### 2. Log Your Run

```clarity
;; Complete a run on route 1
(contract-call? .urbanrun log-run
  u1           ;; route-id
  u8150        ;; 8.15km actual distance
  u2400        ;; 40 minutes (2400 seconds)
  u162         ;; average heart rate
  "sunny"
  u4           ;; effort level 4/5
  "PR today!"
  true)        ;; completed

;; Rewards: 2.3 UPT
;; Your profile updates with new best pace if you beat your record
```

### 3. Share Your Experience

```clarity
;; Write a route review
(contract-call? .urbanrun write-review
  u1
  u9           ;; 9/10 rating
  "Amazing views, well maintained"
  "smooth")

;; Vote on helpful reviews
(contract-call? .urbanrun vote-solid u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### 4. Claim Milestones

```clarity
;; After 90 runs, claim your milestone
(contract-call? .urbanrun claim-milestone "runner-90")
;; Rewards: 8.7 UPT

;; After mapping 17 routes
(contract-call? .urbanrun claim-milestone "mapper-17")
;; Rewards: 8.7 UPT
```

### 5. Check Your Stats

```clarity
;; View your complete profile
(contract-call? .urbanrun get-runner-profile tx-sender)

;; Check your token balance
(contract-call? .urbanrun get-balance tx-sender)

;; View route statistics
(contract-call? .urbanrun get-running-route u1)
```

## Installation & Testing

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0+
- Stacks blockchain testnet access

### Setup

```bash
# Clone the repository
git clone https://github.com/your-org/urbanrun
cd urbanrun

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

### Sample Test Flow

```clarity
;; 1. Setup: Add routes
(contract-call? .urbanrun add-running-route "Loop 5K" "Stadium" "track" u5000 u0 "low")

;; 2. Log multiple runs
(contract-call? .urbanrun log-run u1 u5100 u1500 u155 "cloudy" u3 "Easy pace" true)
(contract-call? .urbanrun log-run u1 u5000 u1380 u170 "sunny" u5 "Fast!" true)

;; 3. Write review
(contract-call? .urbanrun write-review u1 u8 "Perfect track surface" "smooth")

;; 4. Verify profile updates
(contract-call? .urbanrun get-runner-profile tx-sender)
```

## Use Cases

### For Runners
- Discover new routes mapped by the community
- Track personal running statistics and progression
- Earn rewards for consistent training
- Find routes by terrain type, distance, and traffic level
- Share favorite routes with detailed information

### For Running Clubs
- Map official club routes on-chain
- Track member participation
- Organize challenges around specific routes
- Build reputation through quality route mapping
- Create running groups with shared goals

### For Cities
- Gather data on popular running paths
- Identify areas needing better pedestrian infrastructure
- Promote healthy outdoor activities
- Support local running communities
- Track usage patterns for urban planning

### For Fitness Apps
- Integrate blockchain-verified workout data
- Reward users with UPT tokens
- Provide route recommendations
- Build cross-platform running communities
- Create challenges and competitions

## Pace Calculation

UrbanRun uses a simple and accurate pace formula:

```
Pace (seconds per km) = (run_time * 1000) / actual_distance

Example:
- Run Time: 2400 seconds (40 minutes)
- Distance: 8000 meters (8 km)
- Pace: (2400 * 1000) / 8000 = 300 seconds/km (5:00/km)
```

## Profile Statistics

### Key Metrics Tracked

- **Runs Completed**: Total number of finished runs
- **Routes Mapped**: Total routes contributed
- **Total Distance**: Cumulative meters run
- **Best Pace**: Personal record (seconds per km)
- **Join Date**: Block height when profile was created

### Route Statistics

- **Run Count**: Times the route has been completed
- **Average Pace**: Community average pace for the route
- **Mapper**: Original contributor of the route

## Security Considerations

- Token minting respects max supply cap (49,000 UPT)
- Duplicate milestone claims prevented
- Review spam prevention (one per user per route)
- Input validation on all parameters
- Minimum route distance requirement (500m)
- Effort level validation (1-5 scale)
- Rating validation (1-10 scale)
- Self-voting prevention on reviews

## Future Enhancements

### Phase 2
- [ ] Running challenges and competitions
- [ ] Group runs and social features
- [ ] NFT badges for special achievements
- [ ] Seasonal leaderboards
- [ ] Route difficulty scoring
- [ ] GPS data integration via oracles

### Phase 3
- [ ] Training plans and coaching
- [ ] Race event registration
- [ ] Charity run coordination
- [ ] Strava/Garmin integration
- [ ] Advanced analytics dashboard
- [ ] Virtual race series

### Phase 4
- [ ] DAO governance for route verification
- [ ] Marketplace for running gear
- [ ] Sponsorship opportunities
- [ ] Cross-chain rewards
- [ ] Mobile app with wallet integration

## Contributing

We welcome contributions from the running and blockchain communities!

### Ways to Contribute

1. **Add Routes**: Map your favorite running routes
2. **Write Reviews**: Share your running experiences
3. **Report Issues**: Help improve the platform
4. **Develop Features**: Submit PRs for new functionality
5. **Test**: Help test on testnet

### Development Guidelines

1. Follow Clarity best practices
2. Add comprehensive tests
3. Update documentation
4. Keep functions simple and focused

## Community

- **Discord**: [Join our running community](https://discord.gg/urbanrun)
- **Twitter**: [@UrbanRunWeb3](https://twitter.com/urbanrunweb3)
- **Strava Club**: [UrbanRun Blockchain Runners](https://strava.com/clubs/urbanrun)
- **Email**: hello@urbanrun.io

## License

This project is licensed under the MIT License - see [LICENSE](LICENSE) file for details.

## Acknowledgments

Built with ❤️ for runners worldwide on the Stacks blockchain.

Special thanks to:
- The running community for inspiration
- Stacks blockchain for the infrastructure
- Clarity language for smart contract security

---

**Disclaimer:** This smart contract is provided as-is. Always verify workout data from trusted sources. Consult healthcare professionals before starting any exercise program.
