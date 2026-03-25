# Aurora Protocol -- Comprehensive Documentation Summary

*Compiled from 100 documentation files at doc.aurora.dev. Focused on information relevant to security researchers auditing Aurora smart contracts.*

---

## 1. Aurora Overview

### What is Aurora?

Aurora is an **EVM-compatible blockchain** implemented as a **smart contract on the NEAR Protocol**. It is not a rollup or sidechain -- it is a smart contract (`aurora.near`) deployed on NEAR that interprets and executes EVM transactions. This gives it unique properties:

- **1-second block time** (inherited from NEAR)
- **220+ validators** (inherited from NEAR)
- **~$0.003 per transaction** (gas price is constant at 0.07 GWei)
- **~1,000 TPS** baseline, up to 10k during peaks, theoretically unlimited via NEAR sharding
- **ETH is the base token** on Aurora Mainnet
- Solidity smart contracts work identically to Ethereum

### Architecture

Aurora's architecture consists of:

1. **Aurora Engine** -- The core EVM implementation (a NEAR smart contract written in Rust, compiled to Wasm). Powered by **SputnikVM**. Source: [github.com/aurora-is-near/aurora-engine](https://github.com/aurora-is-near/aurora-engine)
2. **Aurora Relayer** -- A JSON-RPC server (v2.0 written in Go) that wraps EVM transactions into NEAR transactions, submits them on-chain, and returns results. Uses BadgerDB (embedded key-value store). Source: [github.com/aurora-is-near/relayer2-public](https://github.com/aurora-is-near/relayer2-public)
3. **Aurora Refiner** -- Processes NEAR blocks and produces Ethereum-compatible blocks, transactions, and logs. Source: [github.com/aurora-is-near/borealis-engine-lib](https://github.com/aurora-is-near/borealis-engine-lib)
4. **Rainbow Bridge** -- Cross-chain bridge connecting Ethereum, NEAR, and Aurora

### Key Relationship: Aurora <-> NEAR

Every Aurora transaction is a NEAR transaction under the hood. The relayer encapsulates EVM transactions into NEAR transactions, signs them with a NEAR account, and submits them. The NEAR account pays for NEAR gas, and the EVM user pays for EVM gas (in ETH or custom token).

There is an **implicit mapping** between NEAR account IDs and Aurora (EVM) addresses: `near_account_to_evm_address(account_id)` derives an EVM address by hashing the NEAR account ID.

---

## 2. Core Technology

### Aurora Engine

- Written in **Rust**, compiled to **WebAssembly (Wasm)**, deployed as a NEAR smart contract
- Uses **SputnikVM** as the EVM backend
- The Engine uses an `IO` trait abstraction for state access, enabling the same codebase to be used for both the on-chain smart contract (Wasm target) and the off-chain indexer/standalone engine (native target with RocksDB)
- The Aurora Engine is deployed on the NEAR account `aurora` (mainnet) and `aurora` (testnet)

### Opcode Differences from Ethereum

Four opcodes behave differently:

| Opcode | Behavior on Aurora |
|---|---|
| **BLOCKHASH** | Does NOT return real block hash. Returns `sha256(0x00 \|\| chain_id \|\| account_id \|\| block_height)` for the most recent 256 blocks; 0 otherwise. |
| **COINBASE** | Returns the EVM address of the Aurora Engine. On mainnet (`aurora` account): `0x4444588443C3a91288c5002483449Aba1054192b` |
| **DIFFICULTY** | Always returns **0** (no difficulty concept on NEAR/Aurora). Future: may return NEAR randomness per EIP-4399. |
| **GASLIMIT** | Always returns **2^256 - 1** (`0xfff...fff`) |

### Precompiles

Aurora supports all standard Ethereum precompiles (0x01-0x09) plus additional NEAR-specific precompiles:

| Address | Name | Description |
|---|---|---|
| `0xc104f4840573bed437190daf5d2898c2bdf928ac` | **randomSeed** | Returns per-block random seed from NEAR |
| `0x723ffbaba940e75e7bf5f6d61dcbf8d9a4de0fd7` | **predecessorAccountId** | Returns the NEAR predecessor account ID |
| `0x0a3540f79be10ef14890e87c1a0040a68cc6af71` | **getPromiseResults** | Returns Borsh-serialized vector of PromiseResult from NEAR promises |
| `0x536822d27de53629ef1f84c60555689e9488609f` | **prepaidGas** | Returns prepaid NEAR gas value |
| `0xe9217bc70b7ed1f598ddd3199e80b093fa71124f` | **exitToNear** | Transfers ETH/ERC-20 from Aurora to NEAR as NEP-141. **Only callable from Engine-deployed NEP-141 mapped ERC-20 contracts** (via `deploy_erc20_token`). |
| `0xb0bd02f6a392af548bdf1cfaee5dfa0eefcc8eab` | **exitToEthereum** | Transfers ETH/ERC-20 from Aurora to Ethereum via Rainbow Bridge. **Same restriction as exitToNear.** |

**Security note:** The `exitToNear` and `exitToEthereum` precompiles can only be invoked through the NEP-141 to ERC-20 contract deployed via the Engine's `deploy_erc20_token` function -- not directly by arbitrary contracts. Some precompiles currently have gas cost of 0, noted as temporary.

### Gas Model

**Critical for auditors:** Aurora has a dual gas system:

- **EVM gas**: Charged to users in ETH (or custom base token). Gas price on mainnet is constant at **0.07 GWei**.
- **NEAR gas**: The actual computational cost. The relayer pays NEAR gas and charges users EVM gas.

**Key relationship:** Approximately **1.22 x 10^8 NEAR gas per EVM gas** (empirically determined). The NEAR transaction gas limit is **300 Tgas**.

**Edge case (security-relevant):** A transaction can run out of NEAR gas before running out of EVM gas. This causes the transaction to **fail on Aurora** even though it would have succeeded on Ethereum if the EVM gas limit was sufficient. This occurs for EVM transactions exceeding approximately **2.5 million EVM gas** on the main trendline. Storage-heavy transactions (e.g., contract deployments) have a different ratio and can achieve higher EVM gas values.

### Transaction Status Codes

The Aurora Engine returns status codes in NEAR transaction results:
- `00` -- Succeed
- `01` -- Revert
- `02` -- OutOfGas
- `03` -- OutOfFund
- `04` -- OutOfOffset
- `05` -- CallTooDeep

### NEP-141 Mapped ERC-20 Contracts

All bridged ERC-20 tokens are NEAR NEP-141 fungible tokens under the hood. The Aurora Engine automatically deploys a mapped ERC-20 contract when `deploy_erc20_token` is invoked, allowing users to access NEP-141/Ethereum ERC-20 tokens as ERC-20 on Aurora.

---

## 3. Aurora Cloud & Virtual Chains

### Virtual Chains (formerly "Aurora Chains" / "Silos")

Virtual Chains are **dedicated instances of the Aurora Engine** deployed as separate smart contracts on NEAR. Each Virtual Chain:

- Inherits NEAR's 220+ validators and 1s block time
- Gets a unique **Chain ID**, **RPC URL**, and **Block Explorer**
- Is fully EVM-compatible
- Can interoperate with Aurora Mainnet, NEAR, and other Virtual Chains via Rainbow Bridge and XCC

### Configurable Features

- **Base token**: Any ERC-20 (ETH, AURORA, USDC, USDT, custom tokens)
- **Gas mechanics**: Usage-based, fixed fee per transaction, or fully gasless for users
- **Permissions**: Public, Permissioned (whitelist-based), or Private
- **Gas price**: Configurable via `set_fixed_gas_cost` on the Engine contract

### Access Control (Silo/Chain Module)

The Engine's `silo` module implements access control via four whitelist types:

| Kind | Value | Purpose |
|---|---|---|
| `Admin` (0x0) | NEAR accounts | Admin role: can edit whitelists, deploy EVM code |
| `EvmAdmin` (0x1) | EVM addresses | Can deploy EVM code |
| `Account` (0x2) | NEAR accounts | Can submit transactions (relayer accounts) |
| `Address` (0x3) | EVM addresses | Can submit transactions |

Whitelists can be enabled/disabled independently. When disabled, they do not restrict access. The `is_allow_deploy` and `is_allow_submit` functions check both NEAR account and EVM address whitelists in pairs.

**Security note:** Admin functions (`assert_admin`) check both that the caller is in the Admin whitelist AND is the owner of the Engine contract.

### Gas Abstraction (Borealis Business)

The Rule Engine manages gas-free transactions through "Customer Deals" with parameters:
- **FROM**: All addresses or specific EOA whitelist
- **TO**: Specific contract address
- **DEAL**: Unlimited or capped transaction count

Anti-abuse rules can limit transactions per minute/day. When a transaction matches multiple deals, dApp deals take precedence over Aurora Pass deals. Aurora Pass uses AUTH tokens instead of address-based FROM parameters.

### Permissions API

Two whitelist types for Virtual Chains:
1. **Transaction Access Whitelist**: Enable EOAs to execute transactions
2. **Deployment Access Whitelist**: Enable EOAs to deploy contracts

Both are optional and managed via API.

### KYC/KYB Integration

Permissioned chains can integrate with any KYC provider. After KYC verification, the user's wallet address is added to the whitelist via API.

---

## 4. Cross-Chain Communication

### Aurora <-> NEAR: Cross-Contract Calls (XCC)

The **Aurora Contracts SDK** enables bidirectional cross-contract calls:

**Aurora to NEAR (Solidity SDK):**
```solidity
import "@auroraisnear/aurora-sdk/aurora-sdk/AuroraSdk.sol";
using AuroraSdk for NEAR;
// Call a NEAR contract
PromiseCreateArgs memory call = near.call(nearAccountId, "method", data, attachedNear, nearGas);
call.transact();
```

**NEAR to Aurora (Rust SDK):**
```rust
use aurora_sdk::{CallArgs, FunctionCallArgsV1};
// Call an Aurora contract from NEAR
aurora_sdk::aurora_contract::ext(aurora_account).call(call_args);
```

**Key XCC details for auditors:**
- XCC creates a **sub-account on NEAR** for the Solidity contract (e.g., `<hex_address>.aurora`). First-time XCC costs **2 NEAR** for sub-account creation.
- The callback caller address is `AuroraSdk.nearRepresentitiveImplicitAddress(address(this))` which is **different from `address(this)`**. This is a known "gotcha" -- contracts may need to "approve themselves" for token spending in callbacks.
- NEAR gas must be explicitly specified when making cross-contract calls. Transaction gas limit on NEAR is 300 Tgas; block gas limit is 1000 Tgas.

### Chain Signatures

Enables Aurora smart contracts to sign transactions on external blockchains (Bitcoin, Ethereum, Ripple, BNB, TRON, Polkadot, etc.) via NEAR's MPC contract.

Key contracts:
- **Chain Signatures Signer**: Deployed on Aurora Mainnet at `0xF7607CD922804DaA9D54D21349Dd6F9467098dDE` and Testnet at `0x7e4F22F1eE20e01719ff1D986D116B04aBB2EE3f`
- Uses XCC to call the MPC `sign` method on NEAR
- Derivation path is `addressToString(msg.sender)` ensuring ownership preservation

### Aurora <-> Ethereum: Rainbow Bridge

- **Ethereum to Aurora**: ~10 minutes, requires Approve + Confirm for ERC-20 tokens
- **Aurora to Ethereum**: Up to 16 hours (12 average), requires two transactions (initiate + finalize after ~16hr wait)
- Bridge status page: rainbowbridge.app/status
- Token deployment for new tokens available via bridge UI
- Transfers cannot be cancelled

### Forwarder (CEX Integration)

A NEAR smart contract that generates unique NEAR deposit addresses per Aurora address. When tokens (USDT, USDC, NEAR) are sent from CEXes (Binance, Coinbase, OKX, etc.) to these addresses, they are automatically forwarded to the target Virtual Chain.

---

## 5. Smart Contracts & Development

### Contract Deployment

Deploying contracts on Aurora is identical to Ethereum -- use Hardhat, Truffle, Foundry, or Remix with Aurora RPC endpoints. The only difference is the RPC URL.

### Hardhat Configuration Example

```javascript
networks: {
  testnet_aurora: {
    url: 'https://testnet.aurora.dev',
    accounts: [`0x${AURORA_PRIVATE_KEY}`]
  },
  mainnet_aurora: {
    url: 'https://mainnet.aurora.dev',
    accounts: [`0x${AURORA_PRIVATE_KEY}`]
  }
}
```

### Truffle Configuration

```javascript
aurora: {
  provider: () => setupWallet('https://testnet.aurora.dev'),
  network_id: 0x4e454153,
  gas: 10000000,
  from: 'YOUR_ADDRESS'
}
```

### Aurora Contracts SDK

- npm: `@auroraisnear/aurora-sdk`
- GitHub: [github.com/aurora-is-near/aurora-contracts-sdk](https://github.com/aurora-is-near/aurora-contracts-sdk)
- Integration tests use `aurora-sdk-integration-tests` crate with sandbox environment

---

## 6. Security

### Audits

The audits page at `doc.aurora.dev/audits` was empty at crawl time. The FAQ states: "Aurora constantly engage with top tier blockchain security firms to audit existing and new developments. The full list of audit reports can be found at aurora.dev/audits"

### Known Security Considerations

1. **NEAR gas exhaustion edge case**: Transactions can fail on Aurora (succeed on Ethereum) when NEAR gas runs out before EVM gas. Affects transactions exceeding ~2.5M EVM gas. The Aurora team is working on an EVM-to-Wasm compiler to improve efficiency.

2. **XCC callback address mismatch**: `nearRepresentitiveImplicitAddress(address(this))` is NOT the identity function. Contracts using XCC callbacks need explicit wNEAR approvals for the callback address.

3. **BLOCKHASH is not a real block hash**: It is a deterministic computation, not a real block hash. Contracts relying on BLOCKHASH for randomness or chain-specific logic may behave differently.

4. **COINBASE returns Aurora Engine address**: Not a miner/validator address.

5. **DIFFICULTY always returns 0**: Contracts using this for randomness or logic will get unexpected values.

6. **GASLIMIT returns 2^256-1**: Not a meaningful gas limit.

7. **exitToNear/exitToEthereum precompile access restriction**: Only callable from Engine-deployed ERC-20 contracts. Direct calls will fail.

8. **eth_estimateGas returns a fixed value**: Currently 6,721,975 (Truffle default). Not an actual gas estimate.

9. **eth_getProof (EIP-1186) is unsupported**: Merkle proof verification is not possible.

10. **No uncle blocks**: Uncle-related RPC methods return null/zero.

11. **Token burning**: OpenZeppelin's ERC20 blocks transfers to address(0). Use `0x000000000000000000000000000000000000dEaD` instead.

12. **Whitelist bypass**: When whitelists are disabled (default for public chains), all access control is bypassed. The `is_allow_deploy` and `is_allow_submit` functions return true when the corresponding whitelist is not enabled.

### Admin Controls

- Engine owner can set fixed gas cost (`set_fixed_gas_cost`)
- Engine owner can manage whitelists (add/remove entries, enable/disable)
- Admin whitelist entries can edit other whitelists
- Virtual Chain owners manage gas collection, permissions, and chain configuration via Aurora Cloud Console

---

## 7. Tooling & Infrastructure

### Development Tools

| Tool | Support |
|---|---|
| **Hardhat** | Full support, examples at aurora-is-near/aurora-examples |
| **Truffle** | Full support |
| **Foundry/Forge** | Supported |
| **Remix** | Full support via MetaMask + Injected Web3 |
| **MetaMask** | Full support, add network manually or via aurora.dev/start |
| **Aurora Pass** | Mobile wallet with 50 free tx/month, WalletConnect v2 |
| **thirdweb** | For deploying ERC-20 tokens via UI |

### Block Explorers

- **Mainnet**: explorer.aurora.dev (Blockscout-based)
- **Testnet**: explorer.testnet.aurora.dev
- **Virtual Chains**: Each gets its own Blockscout explorer (e.g., `<chainid>.explorer.aurora-cloud.dev`)
- API and GraphQL available for querying

### Oracles

- **Pyth Oracle**: Accessible from Virtual Chains via XCC to Aurora Mainnet. Cloud Oracle deployed on each Virtual Chain provides same interface. Also supports CoinGecko price feeds.

### Indexers

- **Covalent**: Full archival data for Aurora. REST API with free tier (100k credits/month). Supports balances, NFTs, transactions, security (token approvals), log events.

### Running Your Own Node

The standalone-rpc installation script deploys:
1. `nearaurora/srpc2-relayer` -- JSON-RPC server + indexer
2. `nearaurora/srpc2-refiner` -- Aurora Refiner
3. `nearaurora/reverseproxy` -- Nginx
4. `containerrr/watchtower` -- Auto-updater

Two modes: **nearcore** (runs full NEAR node, ~800GB-6TB storage) or **nearlake** (reads from AWS S3 NEAR data lake, less storage).

---

## 8. Key Addresses & Endpoints

### Network Configuration

| Network | Engine ID | Chain ID | RPC URL | Explorer |
|---|---|---|---|---|
| **Mainnet** | `aurora` | **1313161554** (0x4e454152) | `https://mainnet.aurora.dev` | explorer.aurora.dev |
| **Testnet** | `aurora` | **1313161555** (0x4e454153) | `https://testnet.aurora.dev` | explorer.testnet.aurora.dev |
| **Localnet** | `aurora.test.near` | 1313161556 (0x4e454154) | `http://localhost:8545` | -- |

**WebSocket endpoints:**
- Mainnet: `wss://mainnet.aurora.dev`
- Testnet: `wss://testnet.aurora.dev`

### Key Addresses

| Item | Address |
|---|---|
| **COINBASE (Mainnet)** | `0x4444588443C3a91288c5002483449Aba1054192b` |
| **Chain Signatures Signer (Mainnet)** | `0xF7607CD922804DaA9D54D21349Dd6F9467098dDE` |
| **Chain Signatures Signer (Testnet)** | `0x7e4F22F1eE20e01719ff1D986D116B04aBB2EE3f` |
| **exitToNear precompile** | `0xe9217bc70b7ed1f598ddd3199e80b093fa71124f` |
| **exitToEthereum precompile** | `0xb0bd02f6a392af548bdf1cfaee5dfa0eefcc8eab` |
| **randomSeed precompile** | `0xc104f4840573bed437190daf5d2898c2bdf928ac` |
| **predecessorAccountId precompile** | `0x723ffbaba940e75e7bf5f6d61dcbf8d9a4de0fd7` |
| **getPromiseResults precompile** | `0x0a3540f79be10ef14890e87c1a0040a68cc6af71` |
| **prepaidGas precompile** | `0x536822d27de53629ef1f84c60555689e9488609f` |
| **Aurora Engine NEAR account (Mainnet)** | `aurora` (on NEAR) |
| **Aurora Innovation Chain (demo)** | `aurora-silo-dev.near` |

### Gas Costs

- **Mainnet gas price**: 0.07 GWei (constant)
- **Coin transfer cost**: ~0.0000015 ETH (~$0.006)
- **ERC-20 deployment cost**: ~0.00005 ETH (~$0.2)
- **Transaction cost (approx)**: ~$0.02

### Key GitHub Repositories

| Repository | Description |
|---|---|
| [aurora-engine](https://github.com/aurora-is-near/aurora-engine) | Core EVM engine (Rust) |
| [relayer2-public](https://github.com/aurora-is-near/relayer2-public) | JSON-RPC server (Go) |
| [standalone-rpc](https://github.com/aurora-is-near/standalone-rpc) | Node setup scripts |
| [aurora-contracts-sdk](https://github.com/aurora-is-near/aurora-contracts-sdk) | XCC SDK (Solidity + Rust) |
| [chain-signatures-signer](https://github.com/aurora-is-near/chain-signatures-signer) | Chain Signatures Solidity contract |
| [chain-signatures-js](https://github.com/aurora-is-near/chain-signatures-js) | Chain Signatures JS tools |
| [borealis-engine-lib](https://github.com/aurora-is-near/borealis-engine-lib) | Aurora Refiner |
| [aurora-examples](https://github.com/aurora-is-near/aurora-examples) | Example projects |

---

## 9. Tutorials & Guides Summary

The documentation includes the following tutorials:

- **Getting Started with Aurora**: Account setup, MetaMask configuration, Hardhat project creation, contract deployment and interaction
- **Counter/Incrementer**: Simple contract deployment on Aurora Testnet with Hardhat
- **ERC-20 Token (Hardhat)**: Deploy, transfer, approve, transferFrom with WatermelonToken
- **ERC-721 NFT (Truffle)**: Deploy and manage NFT lifecycle (mint, transfer, burn, redistribute) using CovidVaccineToken
- **MetaMask + Remix**: Deploy ERC-20 via Remix IDE with MetaMask on Aurora Testnet
- **XCC Local Testing**: Integration tests for Aurora-to-NEAR cross-contract calls using sandbox
- **XCC Callbacks**: Handling refund tokens in XCC with the wNEAR approval pattern
- **Tic Tac Toe Game**: Full-stack dApp using Aurora (Solidity), NEAR (Rust), and BOS (JavaScript)
- **Transaction Debugging**: Converting Aurora tx hashes to NEAR, reading error codes
- **EVM Gas vs NEAR Gas**: Empirical analysis of the gas relationship
- **Token Burning**: Best practices for ERC-20 token burns
- **Virtual Chain Creation**: End-to-end: create custom token, bridge to NEAR, deploy chain, fund accounts, execute transactions, collect gas
- **SpeedrunEthereum on Virtual Chain**: Deploy NFT contracts and frontend to a custom Virtual Chain
- **Safe Wallet + Bitcoin**: Control Bitcoin accounts from a Safe multisig on Aurora via Chain Signatures
- **Running Your Own Node**: Setting up standalone-rpc with relayer, refiner, and nginx

---

*End of summary. Source: 100 markdown files crawled from doc.aurora.dev on 2026-03-25.*
