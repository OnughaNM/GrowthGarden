# GrowthGarden - Organic Wealth Cultivation Protocol

A Clarity smart contract for the Stacks blockchain that enables disciplined wealth building through a gardening metaphor, where users cultivate their financial future by planting seeds (deposits) and nurturing growth toward harvest goals.

## Overview

GrowthGarden transforms the savings experience into an organic cultivation journey. Users establish personal garden plots where they plant STX seeds, water them regularly, and watch their wealth grow toward harvest goals. The protocol encourages patient cultivation through fertilizer bonuses (rewards) and applies a modest penalty for early harvesting.

## Core Concept

Think of your savings as a garden:
- **Plot**: Your personal savings account
- **Seeds**: STX deposits you plant
- **Watering**: Regular contributions you schedule
- **Harvest Goal**: Your target savings amount
- **Fertilizer**: Bonus rewards from the garden keeper
- **Early Harvest Penalty**: Fee for withdrawing before maturity

## Key Features

- **Personal Garden Plots**: Create customized savings gardens with descriptive names
- **Organic Growth Tracking**: Monitor maturity percentage and remaining growth
- **Scheduled Watering**: Plan regular contribution intervals
- **Cultivation Diary**: Complete history of all planting, harvesting, and fertilizer events
- **Fertilizer Rewards**: Garden keeper can award bonus growth for milestones
- **Fertility Control**: Pause/resume plot to prevent deposits
- **Auto-Compounding**: Optional automatic reinvestment of fertilizer bonuses
- **Early Harvest Penalty**: 1% fee (adjustable) encourages patient cultivation

## Core Functions

### Gardener Functions

#### `establish-garden-plot`
Create your first garden plot to begin cultivation.

**Parameters:**
- `plot-name`: Descriptive name for your garden (up to 50 characters)
- `harvest-goal`: Target amount in microSTX
- `watering-amount`: Planned regular deposit amount
- `watering-frequency-blocks`: Blocks between scheduled waterings
- `compound-nutrients`: Auto-reinvest fertilizer bonuses (true/false)

**Example:**
```clarity
(contract-call? .growth-garden establish-garden-plot 
  "Retirement Garden" 
  u5000000000  ;; 5000 STX goal
  u50000000    ;; 50 STX regular watering
  u1008        ;; ~weekly intervals
  true)        ;; compound bonuses
```

#### `plant-seeds`
Add STX to your garden plot.

**Parameters:**
- `seed-amount`: Amount of STX to plant (in microSTX)

**Returns:** `(ok true)` on success

#### `harvest-crops`
Withdraw STX from your garden (subject to early harvest penalty).

**Parameters:**
- `harvest-amount`: Amount to harvest (in microSTX)

**Returns:** Net amount received after penalty deduction

#### `adjust-harvest-goal`
Modify your target harvest amount.

**Parameters:**
- `new-goal`: Updated harvest goal (in microSTX)

#### `toggle-plot-fertility`
Make your plot dormant or fertile (prevents/allows planting).

**Returns:** New fertility status

### Read-Only Functions

- `inspect-garden-plot`: View complete plot details for any gardener
- `view-gardener-stats`: Check lifetime planting, harvesting, and bonus nutrients
- `assess-growth-progress`: Calculate maturity percentage and remaining growth
- `read-diary-entry`: Access specific cultivation diary entry
- `count-diary-entries`: Get total diary entries for a gardener
- `check-harvest-penalty`: View current early harvest penalty rate
- `check-season-height`: Get current blockchain height

### Garden Keeper Functions

#### `apply-fertilizer-bonus`
Award bonus STX to gardeners who reach cultivation milestones.

**Parameters:**
- `beneficiary`: Gardener address receiving the bonus
- `fertilizer-amount`: Bonus amount (in microSTX)

**Access:** Garden keeper only

#### `modify-harvest-penalty`
Adjust the early harvest penalty rate.

**Parameters:**
- `new-penalty`: Penalty in basis points (max 1000 = 10%)

**Access:** Garden keeper only

## Data Structures

### Garden Plot
```clarity
{
  plot-name: string-ascii 50,
  harvest-goal: uint,
  seeds-planted: uint,
  watering-amount: uint,
  watering-frequency-blocks: uint,
  last-watered-block: uint,
  plot-established-block: uint,
  plot-fertile: bool,
  compound-nutrients: bool
}
```

### Gardener Statistics
```clarity
{
  lifetime-planting: uint,
  lifetime-harvesting: uint,
  bonus-nutrients: uint
}
```

### Cultivation Diary Entry
```clarity
{
  entry-value: uint,
  block-recorded: uint,
  activity-kind: string-ascii 20  // "planting", "watering", "fertilizer"
}
```

## Error Codes

- `u100` (err-keeper-only): Garden keeper operation only
- `u101` (err-plot-not-found): No garden plot exists for this address
- `u102` (err-plot-occupied): Garden plot already exists for this address
- `u103` (err-insufficient-harvest): Not enough seeds planted to harvest
- `u104` (err-invalid-parameters): Invalid input parameter
- `u105` (err-plot-dormant): Plot is not fertile (inactive)
- `u106` (err-access-denied): Unauthorized operation

## Usage Example

```clarity
;; Step 1: Establish your garden plot
(contract-call? .growth-garden establish-garden-plot 
  "Emergency Fund Garden" 
  u1000000000   ;; Goal: 1000 STX
  u100000000    ;; Regular watering: 100 STX
  u1008         ;; Weekly watering schedule
  true)         ;; Auto-compound bonuses

;; Step 2: Plant your first seeds
(contract-call? .growth-garden plant-seeds u200000000)  ;; Plant 200 STX

;; Step 3: Check your growth progress
(contract-call? .growth-garden assess-growth-progress tx-sender)
;; Returns: { maturity-percentage: u2000, growth-remaining: u800000000 }
;; 20% complete (2000/10000), 800 STX remaining

;; Step 4: View your cultivation history
(contract-call? .growth-garden read-diary-entry tx-sender u0)
;; Returns: First diary entry with planting details

;; When ready: Harvest your crops
(contract-call? .growth-garden harvest-crops u100000000)  ;; Harvest 100 STX
;; Returns net amount after 1% penalty
```

## Gardening Philosophy

GrowthGarden encourages healthy financial habits through intuitive metaphors:

- **Patience Pays**: The early harvest penalty rewards those who let their gardens mature
- **Regular Cultivation**: Scheduled watering amounts promote consistent saving behavior  
- **Growth Tracking**: Visual progress toward harvest goals maintains motivation
- **Fertilizer Bonuses**: Milestone rewards celebrate cultivation achievements
- **One Plot Focus**: Single plot per gardener encourages concentrated growth

## Security Considerations

- One garden plot per address ensures focused cultivation
- Early harvest penalties incentivize long-term growth
- Garden keeper privileges limited to fertilizer distribution and penalty adjustment
- All STX transfers leverage Clarity's built-in safety mechanisms
- Plot fertility toggle prevents unwanted deposits
- Comprehensive input validation on all parameters

## Development & Testing

### Testing Checklist
- [ ] Plot establishment with uniqueness validation
- [ ] Planting and harvesting flows with penalty calculations
- [ ] Garden keeper access controls for fertilizer and penalties
- [ ] Growth progress calculation accuracy
- [ ] Cultivation diary integrity and sequencing
- [ ] Plot fertility toggle functionality
- [ ] Edge cases: zero amounts, overflow protection

### Deployment Considerations
- Deploy to Stacks blockchain using Clarinet or similar tooling
- Configure appropriate garden keeper address for fertilizer management
- Consider initial penalty rate based on ecosystem needs
- Plan fertilizer distribution strategy for milestone rewards

## Future Enhancements

Potential features for future versions:
- Multi-plot support per gardener (different gardens for different goals)
- Automated watering triggers based on block height
- Garden plot trading/transfer functionality
- Tiered fertilizer bonuses based on cultivation duration
- Community garden plots with shared ownership
- Seasonal bonus multipliers
- Composting mechanism for reinvesting penalties into fertilizer pool
