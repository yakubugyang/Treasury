# Treasury Management Protocol

A decentralized treasury with algorithmic fund deployment capabilities built on the Stacks blockchain. This protocol enables users to deposit assets into a managed treasury, earn yields through algorithmic strategies, and provides instant allocation facilities for advanced fund management.

## 🌟 Features

- **Treasury Deposits**: Users can deposit STX assets into the managed treasury
- **Treasury Bonds**: Tokenized representation of treasury asset shares
- **Algorithmic Allocation**: Flash loan-style mechanism for fund deployment strategies
- **Management Fees**: 0.05% fee on all allocation operations
- **Strategy Integration**: Support for various algorithmic trading strategies
- **Controller Access**: Treasury controller manages operations and strategies

## 📊 Contract Overview

### Constants
- **Management Fee**: 5 basis points (0.05%)
- **Treasury Controller**: Contract deployer with administrative privileges
- **Error Codes**: 500-510 range for treasury-specific errors

### Key Variables
- `treasury-assets`: Total STX assets under management
- `yield-generated`: Total management fees and yields collected
- `treasury-online`: Operational status of the treasury
- `allocation-active`: Reentrancy guard for allocation operations

## 🚀 Core Functions

### For Asset Holders

#### `deposit-treasury-assets`
```clarity
(deposit-treasury-assets (amount uint))
```
Deposit STX assets into the treasury and receive treasury bonds representing your proportional ownership.

**Parameters:**
- `amount`: Amount of STX to deposit into treasury

**Returns:** `(response bool uint)`

#### `redeem-treasury-bonds`
```clarity
(redeem-treasury-bonds (bonds uint))
```
Burn treasury bonds to withdraw proportional STX assets plus generated yields.

**Parameters:**
- `bonds`: Amount of treasury bonds to redeem

**Returns:** `(response uint uint)`

### For Fund Managers & Algorithms

#### `execute-algorithmic-allocation`
```clarity
(execute-algorithmic-allocation (amount uint) (recipient principal) (algorithm-contract principal))
```
Execute an algorithmic fund allocation. Allocated funds must be returned with management fee within the same transaction.

**Parameters:**
- `amount`: STX amount to allocate for strategy
- `recipient`: Address to receive the allocated STX
- `algorithm-contract`: Contract address for the algorithmic strategy

**Returns:** `(response bool uint)`

#### `return-allocation-proceeds`
```clarity
(return-allocation-proceeds (amount uint))
```
Return the allocated amount plus management fee and any generated profits.

**Parameters:**
- `amount`: Original allocated amount (fee calculated automatically)

**Returns:** `(response bool uint)`

### Read-Only Functions

#### `get-holder-assets`
Get STX assets deposited by a specific holder.

#### `get-holder-bonds`
Get treasury bonds held by a specific holder.

#### `get-treasury-assets`
Get total STX assets under management.

#### `get-yield-generated`
Get total yields and fees generated.

#### `calculate-management-fee`
Calculate management fee for a given allocation amount.

#### `get-treasury-balance`
Get current STX balance in the treasury contract.

#### `is-treasury-online`
Check if treasury operations are currently active.

## 🔐 Administrative Functions

### `set-treasury-operations`
```clarity
(set-treasury-operations (online bool))
```
Toggle treasury operations (controller only).

### `withdraw-yield`
```clarity
(withdraw-yield (amount uint))
```
Withdraw generated yields and fees (controller only).

### `emergency-treasury-evacuation`
```clarity
(emergency-treasury-evacuation (amount uint))
```
Emergency function to withdraw funds (controller only).

## 💡 Usage Examples

### Treasury Investor Workflow
```clarity
;; Deposit 8000 STX into treasury
(contract-call? .treasury-protocol deposit-treasury-assets u8000000000) ;; 8000 STX in microSTX

;; Check treasury bonds received
(contract-call? .treasury-protocol get-holder-bonds tx-sender)

;; Redeem bonds for assets + yields
(contract-call? .treasury-protocol redeem-treasury-bonds u4000000000) ;; Redeem using bonds
```

### Algorithmic Strategy Execution
```clarity
;; Execute algorithmic trading strategy
(contract-call? .treasury-protocol execute-algorithmic-allocation 
  u15000000000 ;; 15000 STX
  'SP2EXAMPLE...ALGORITHM ;; Algorithm contract
  'SP2EXAMPLE...ALGORITHM)

;; Algorithm contract must return funds with profit
(contract-call? .treasury-protocol return-allocation-proceeds u15000000000)
```

### Yield Generation Strategy
```clarity
;; 1. Allocate funds for yield generation
(contract-call? .treasury-protocol execute-algorithmic-allocation 
  u20000000000 ;; 20000 STX
  tx-sender 
  .yield-algorithm)

;; 2. Deploy to yield-generating protocol
(contract-call? .defi-protocol stake u20000000000)

;; 3. Harvest yields and return with management fee
(contract-call? .defi-protocol harvest)
(contract-call? .treasury-protocol return-allocation-proceeds u20000000000)
```

## ⚠️ Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 500 | ERR-CONTROLLER-ONLY | Only treasury controller can perform this action |
| 501 | ERR-TREASURY-DEPLETED | Insufficient assets available in treasury |
| 502 | ERR-DEPLOYMENT-FAILED | Algorithmic allocation failed or wasn't returned |
| 503 | ERR-INVALID-ALLOCATION | Invalid allocation amount (zero or negative) |
| 504 | ERR-STRATEGY-ERROR | Algorithmic strategy execution failed |
| 505 | ERR-TREASURY-FROZEN | Reentrancy protection triggered |
| 506 | ERR-INSUFFICIENT-BONDS | User doesn't have enough treasury bonds |
| 507 | ERR-TREASURY-OFFLINE | Treasury operations are paused |
| 508 | ERR-BOND-CALCULATION-ERROR | Error in treasury bond calculation |
| 509 | ERR-INSUFFICIENT-YIELD | Not enough yield to withdraw |
| 510 | ERR-ALLOCATION-BLOCKED | Allocation operation blocked |

## 🔒 Security Features

1. **Reentrancy Protection**: `allocation-active` flag prevents recursive calls
2. **Access Control**: Administrative functions restricted to treasury controller
3. **Pause Mechanism**: Treasury can be taken offline during maintenance
4. **Fee Validation**: Management fees are calculated and enforced
5. **Asset Verification**: All operations verify sufficient treasury assets
6. **Strategy Validation**: Algorithmic strategies must return funds with fees

## 📈 Economics

### Fee Structure
- **Management Fee**: 0.05% on all algorithmic allocations
- **Performance Fee**: Additional fees may be collected from profitable strategies
- **Yield Distribution**: Generated yields benefit all treasury bond holders

### Treasury Bond Mechanics
- Treasury bonds are minted proportionally to assets deposited
- Bond value increases as yields are generated and reinvested
- Redeeming bonds withdraws proportional assets + accumulated yields

### Algorithmic Strategies
- **Automated Trading**: Deploy funds to algorithmic trading strategies
- **Yield Optimization**: Automatically allocate to highest-yield opportunities
- **Risk Management**: Diversify treasury assets across multiple strategies
- **Arbitrage Capture**: Exploit arbitrage opportunities with treasury funds

## 🏛️ Use Cases

### For Individual Investors
- **Passive Income**: Deposit assets and earn yields from algorithmic strategies
- **Professional Management**: Access to sophisticated fund management algorithms
- **Diversification**: Benefit from diversified treasury strategies

### For Fund Managers
- **Algorithm Deployment**: Deploy and test algorithmic trading strategies
- **Capital Access**: Access larger capital pools for strategy execution
- **Performance Tracking**: Track strategy performance and optimization

### For Institutions
- **Treasury Management**: Professional management of institutional treasuries
- **Yield Enhancement**: Enhance treasury yields through algorithmic strategies
- **Risk Mitigation**: Diversify treasury holdings across multiple strategies

### For DeFi Protocols
- **Protocol Treasury**: Manage protocol treasuries algorithmically
- **Revenue Optimization**: Optimize protocol revenue through yield strategies
- **Strategic Reserves**: Maintain strategic reserves while generating yields

## 🤖 Algorithmic Strategy Framework

### Strategy Requirements
```clarity
;; Example algorithmic strategy interface
(define-trait strategy-trait
  (
    ;; Execute strategy with allocated funds
    (execute-strategy (uint) (response uint uint))
    
    ;; Return funds with profits/losses
    (return-funds (uint) (response bool uint))
    
    ;; Get strategy performance metrics
    (get-performance () (response {profit: uint, risk-score: uint} uint))
  )
)
```

### Strategy Categories

#### 1. Yield Farming Algorithms
- Automatically rotate between highest-yield DeFi protocols
- Compound yields and reinvest earnings
- Manage yield farming positions across multiple protocols

#### 2. Arbitrage Algorithms
- Detect and exploit price differences across DEXs
- Cross-chain arbitrage opportunities
- Statistical arbitrage strategies

#### 3. Market Making Algorithms
- Provide liquidity to DEX pools
- Dynamic fee optimization
- Impermanent loss mitigation

#### 4. Risk Management Algorithms
- Hedge treasury positions
- Diversification algorithms
- Stop-loss and take-profit automation

## 🛠️ Integration Guide

### For Algorithm Developers
```clarity
;; Example algorithmic strategy contract
(define-public (my-yield-strategy)
  (begin
    ;; 1. Receive allocation from treasury
    (try! (contract-call? .treasury-protocol execute-algorithmic-allocation 
      allocation-amount 
      (as-contract tx-sender)
      (as-contract tx-sender)))
    
    ;; 2. Execute yield strategy
    (try! (contract-call? .yield-farm deposit allocation-amount))
    (try! (contract-call? .yield-farm compound-rewards))
    
    ;; 3. Harvest and return with management fee
    (let ((harvest-amount (try! (contract-call? .yield-farm harvest))))
      (contract-call? .treasury-protocol return-allocation-proceeds allocation-amount))
  )
)
```

### For Frontend Applications
```javascript
// Monitor treasury performance
const treasuryMetrics = {
  totalAssets: await callReadOnlyFunction({
    contractName: 'treasury-protocol',
    functionName: 'get-treasury-assets'
  }),
  
  yieldGenerated: await callReadOnlyFunction({
    contractName: 'treasury-protocol', 
    functionName: 'get-yield-generated'
  }),
  
  bondPrice: totalAssets / totalBonds // Calculate bond price
};

// Track allocation performance
const allocationHistory = await getContractEvents({
  contractName: 'treasury-protocol',
  eventName: 'allocation-executed'
});
```

## 📊 Performance Metrics

### Key Performance Indicators
- **Annual Percentage Yield (APY)**: Total yield generated / treasury assets
- **Sharpe Ratio**: Risk-adjusted returns of algorithmic strategies
- **Maximum Drawdown**: Largest peak-to-trough decline
- **Win Rate**: Percentage of profitable allocations

### Risk Metrics
- **Value at Risk (VaR)**: Potential losses under normal market conditions
- **Volatility**: Standard deviation of treasury returns
- **Correlation**: Correlation with broader market movements
- **Liquidity Ratio**: Available liquidity / total assets

### Strategy Performance
- **Strategy Alpha**: Excess returns generated by algorithms
- **Information Ratio**: Consistency of strategy outperformance
- **Calmar Ratio**: Annual return / maximum drawdown
- **Sortino Ratio**: Downside risk-adjusted returns

## 🚨 Risk Considerations

- **Smart Contract Risk**: Algorithmic strategies may contain bugs or vulnerabilities
- **Strategy Risk**: Poor-performing algorithms may lose treasury assets
- **Market Risk**: Adverse market conditions may impact all strategies
- **Centralization Risk**: Treasury controller has significant control
- **Liquidity Risk**: Large redemptions may require strategy unwinding
- **Algorithmic Risk**: Algorithms may behave unexpectedly in extreme conditions

## 🔍 Monitoring & Analytics

### Real-Time Monitoring
- Track active allocations and their performance
- Monitor treasury balance and bond prices
- Alert system for strategy failures or losses

### Historical Analysis
- Performance attribution by strategy type
- Risk metrics over different time periods
- Correlation analysis between strategies

### Predictive Analytics
- Machine learning models for strategy selection
- Risk forecasting and scenario analysis
- Optimal allocation sizing algorithms

## 🎯 Roadmap

### Phase 1: Core Treasury (Current)
- Basic treasury deposit/withdrawal functionality
- Simple algorithmic allocation mechanism
- Management fee collection

### Phase 2: Advanced Strategies
- Multiple algorithmic strategy support
- Performance-based fee structures
- Risk management integration

### Phase 3: AI Integration
- Machine learning strategy optimization
- Automated risk assessment
- Predictive yield forecasting

### Phase 4: Cross-Chain Treasury
- Multi-blockchain asset management
- Cross-chain algorithmic strategies
- Unified treasury dashboard
