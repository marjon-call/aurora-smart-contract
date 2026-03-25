# Aurora Smart Contract — Security Review

Bug bounty security review of Aurora's Solidity smart contracts from the [HackenProof Aurora Smart Contract](https://hackenproof.com/programs/aurora-smart-contract) program.

## Scope

Aurora Engine ERC-20 bridged token contracts deployed on Aurora (NEAR EVM, chain ID 1313161554):

- `src/AdminControlled.sol` — Admin control, pause, arbitrary sstore/delegatecall
- `src/EvmErc20.sol` — ERC-20 bridged token with cross-chain withdrawal (v1)
- `src/EvmErc20V2.sol` — ERC-20 bridged token with cross-chain withdrawal (v2)
- `src/IExit.sol` — Interface for withdrawal functions
- `src/test/` — Test utility contracts (Random, StateTest, Tester, TesterV2)

Source: [aurora-is-near/aurora-engine/etc/eth-contracts](https://github.com/aurora-is-near/aurora-engine/tree/master/etc/eth-contracts)

## Build

```bash
forge build
```

## Test

```bash
forge test --match-contract PoCTest -vvv
```

## Documentation

- `aurora-docs-summary.md` — Comprehensive summary of Aurora protocol documentation
- `poc.md` — PoC writing guide with contract details and bounty rules
- `docs/` — Raw crawled documentation from doc.aurora.dev
