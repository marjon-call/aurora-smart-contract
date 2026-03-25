# PoC Guide — Aurora Smart Contract Bug Bounty

## Overview

Aurora is an EVM-compatible blockchain implemented as a smart contract on NEAR Protocol. The in-scope Solidity contracts are bridged ERC-20 token wrappers (EvmErc20, EvmErc20V2) deployed on the Aurora chain, along with their supporting contracts (AdminControlled, IExit) and test utilities.

## PoC Template

Use `test/PoC.t.sol` as the starting point for all exploits. It is pre-configured with:

- **Aurora mainnet fork** (RPC hardcoded: `https://mainnet.aurora.dev`, chain ID 1313161554)
- **4 deployed EvmErc20 token instances**: USDC.e, USDT.e, DAI, WBTC
- **Shared admin address**: `0x4444588443C3a91288c5002483449Aba1054192b`
- **Aurora Engine precompile addresses**: exitToNear, exitToEthereum
- **Minimal IEvmErc20 interface** covering ERC20 + AdminControlled + IExit functions

## Running Tests

```bash
forge test --match-contract PoCTest -vvv
```

No environment variables are needed — the RPC URL is hardcoded.

## Key Contract Details

### AdminControlled
- `admin` address has full control: mint, pause, arbitrary sstore, delegatecall, send ETH
- `paused` is a bitmask; `pausable` modifier checks `(paused & flag) == 0 || msg.sender == admin`
- `adminSstore(key, value)` allows writing to ANY storage slot
- `adminDelegatecall(target, data)` allows arbitrary delegatecall

### EvmErc20 / EvmErc20V2
- ERC20 tokens with admin-gated `mint()` and `setMetadata()`
- `withdrawToNear()` and `withdrawToEthereum()` burn tokens and call Aurora precompiles
- **Key difference V1 vs V2**: V2's `withdrawToNear` includes `msg.sender` in the precompile calldata; V1 does not

### Aurora Precompiles (Important Caveat)
- `exitToNear` (`0xE9217BC70B7ED1f598ddD3199e80b093fA71124F`) and `exitToEthereum` (`0xb0bD02F6a392aF548bDf1CfAeE5dFa0EefcC8EaB`) are handled by the Aurora Rust engine, NOT EVM bytecode
- In fork tests, precompile calls are **no-ops** — the call succeeds but does nothing. The token burn logic still works.
- These precompiles can only be invoked from Engine-deployed ERC-20 contracts (deployed via `deploy_erc20_token`)

## Deployed Token Addresses (Aurora Mainnet)

| Token | Address | Decimals |
|-------|---------|----------|
| USDC.e | `0xB12BFcA5A55806AaF64E99521918A4bf0fC40802` | 6 |
| USDT.e | `0x4988a896b1227218e4A686fdE5EabdcAbd91571f` | 6 |
| DAI | `0xe3520349F477A5F6EB06107066048508498A291b` | 18 |
| WBTC | `0xF4eB217Ba2454613b15dBdea6e5f22276410e89e` | 8 |

All tokens share admin: `0x4444588443C3a91288c5002483449Aba1054192b`. No proxy pattern — direct deployments.

## Bug Bounty Program Rules

- Source: HackenProof (Aurora Smart Contract program)
- Bounty range: $500 — $300,000
- Severity: Critical up to $300k, High up to $100k, Medium up to $10k, Low up to $1k
- Max reward capped at 10% of affected TVL: `maxReward = min(10% TVL, maxSeverityBudget)`
- **POC required** for all submissions
- **KYC required**
- **100 reputation points required** on HackenProof

### In-Scope Impacts
- Governance voting manipulation
- Direct theft of user funds (at-rest or in-motion)
- Permanent/temporary freezing of funds
- Insolvency
- Theft/freezing of unclaimed yield
- Block stuffing for profit
- Griefing
- Theft of gas / unbounded gas consumption

### Out of Scope
- Incorrect third-party oracle data (oracle manipulation/flash loans NOT excluded)
- 51% attacks
- Lack of liquidity
- Best practice critiques
- Sybil attacks
- Centralization risks

### Prohibited Activities
- No mainnet/public testnet testing — use private testnets or fork tests only
- No social engineering
- No DoS attacks
- No public disclosure before fix
