# Out of Scope

## Known Issues / Accepted Risks

- None specified by the program at this time.

## In-Scope Impacts (Smart Contracts Only)

Only the following attack impacts are eligible:

**Critical (up to $300,000, capped at 10% of affected TVL):**
- Any governance voting result manipulation
- Direct theft of any user funds, whether at-rest or in-motion, other than unclaimed yield
- Permanent freezing of funds
- Insolvency

**High (up to $100,000):**
- Theft of unclaimed yield
- Permanent freezing of unclaimed yield
- Temporary freezing of funds

**Medium (up to $10,000):**
- Smart contract unable to operate due to lack of funds
- Block stuffing for profit
- Griefing (no profit motive for attacker, but damage to users or protocol)
- Theft of gas
- Unbounded gas consumption

**Low (up to $1,000):**
- Smart contract fails to deliver promised returns, but doesn't lose value

## Out of Scope: Everything Else

Any impact or vulnerability type not listed above is out of scope, including but not limited to:

- Incorrect data supplied by third-party oracles (oracle manipulation/flash loan attacks are NOT excluded)
- Basic economic governance attacks (e.g. 51% attack)
- Lack of liquidity
- Best practice critiques
- Sybil attacks
- Centralization risks
- Admin key / trusted role issues (AdminControlled owner privileges are by design)
- Issues in OpenZeppelin library code (lib/openzeppelin-contracts/)
- Issues in forge-std test library (lib/forge-std/)
- Denial of service without fund impact
- Gas optimization issues
- Informational / best practice findings
- Aurora Engine precompile behavior differences vs Ethereum (documented: BLOCKHASH, COINBASE, DIFFICULTY, GASLIMIT)
- Vulnerabilities only exploitable on testnets or requiring mainnet state manipulation beyond forking
- Issues requiring access to the admin role

## Program Rules

- PoC required for all severities
- KYC required
- 100 reputation points required on HackenProof
- Testing on local forks only (no mainnet/testnet interaction)
- No testing with pricing oracles or third-party smart contracts
- No social engineering attempts
- No denial of service attacks
- No automated testing generating significant traffic
- No public disclosure of unpatched vulnerabilities
- Triaged by HackenProof
- Aurora may pay rewards in AURORA tokens (locked, 1-year linear unlock)
- Max reward: min(10% TVL, severity cap)
