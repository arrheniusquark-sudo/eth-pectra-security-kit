# eth-pectra-security-kit

Ethereum L1 & Base security showcase by [arrheniusquark-sudo](https://github.com/arrheniusquark-sudo): an EIP-7702 delegation scanner, a minimal ETH vault (`Vault.sol`) and a Base token locker (`BaseLocker.sol`), with Foundry tests.

> **Beta / unaudited.** Not financial advice. No guaranteed earnings. Nothing here is a formal audit — review everything yourself before using it with real funds.

- Payout / payTo wallet: `0xC52A58dd1b94c5d66347ab57760B493bE8598310`

## 1. EIP-7702 scanner

Detect EIP-7702 delegated EOAs and their delegate contracts on Ethereum and Base. A delegated EOA carries the `0xef0100` designator followed by the 20-byte delegate address.

- Live: https://eip7702-guard-x402.arrheniusquark.workers.dev
- `GET /` — free manifest.
- `GET /demo` — free sample. Rollout in progress: free `/demo` is deployed for evm-decoder and abi-selector; the eip7702 `/demo` was not live yet at last check (it still returned 402).
- `GET /scan?address=0x...&chain=ethereum|base` — 0.03 USDC via x402 (Base USDC, `exact` scheme, payTo above).
- Source: [`eip7702-scanner/worker.js`](eip7702-scanner/worker.js), skill notes: [`eip7702-scanner/SKILL.md`](eip7702-scanner/SKILL.md).

Limits: a scan only reads `eth_getCode` at `latest`. It tells you an address is delegated and to what — it cannot tell you whether that delegate is safe.

## 2. Vault.sol

Minimal ETH vault: `deposit()` (payable, rejects zero) and `withdraw(amount)` (balance check, decrement before the external call, `require(ok)`).

- Source: [`vault/Vault.sol`](vault/Vault.sol), tests: [`vault/Vault.t.sol`](vault/Vault.t.sol)
- Tests: 5/5 passing, 100% coverage in the proof repo.
- Proof repo: https://github.com/arrheniusquark-sudo/foundry-vault-practice

## 3. BaseLocker

Beta / unaudited ERC-20 locker for Base: `lock(token, amount, unlockTime)`, `withdraw(id)`, `extend(id, newTime)`. Flat fee of 5 USDC (`FEE = 5_000_000`) per lock, paid in USDC to the fee recipient. No admin withdrawal, no pause, no upgrade path.

- Source: [`baselocker/BaseLocker.sol`](baselocker/BaseLocker.sol), tests: [`baselocker/BaseLocker.t.sol`](baselocker/BaseLocker.t.sol)
- Proof repo: https://github.com/arrheniusquark-sudo/base-locker
- Base Sepolia: `0x9113d8f886B3Ef9292171bF17070244E4c5D909d`
- Frontend: https://base-locker.pages.dev
- Base mainnet: **not deployed** yet.

## x402 services

| Service | Price (USDC) | URL |
| --- | --- | --- |
| evm-decoder-x402 | 0.05 (`/preflight` 0.50) | https://evm-decoder-x402.arrheniusquark.workers.dev |
| abi-selector-x402 | 0.03 | https://abi-selector-x402.arrheniusquark.workers.dev |
| solidity-ai-audit-x402 | 0.05 | https://solidity-ai-audit-x402.arrheniusquark.workers.dev |
| base-price-quote-x402 | 0.02 | https://base-price-quote-x402.arrheniusquark.workers.dev |
| eip7702-guard-x402 | 0.03 | https://eip7702-guard-x402.arrheniusquark.workers.dev |

## MCP

```bash
npx github:arrheniusquark-sudo/mcp-base-x402
```

## Templates and more

- Templates store (5 USDC bundle): https://templates-store.pages.dev/
- Crypto Garden: https://crypto-garden.pages.dev/

## Grant readiness

- Season 3 draft prepared; **nothing submitted** yet.
- Directory PRs: awesome-x402 #2735, awesome-mcp-servers #23848.

## Security notes

- Never share your seed phrase or private key with anyone or any service. None of these tools ever need one.
- Beta / unaudited code. Tests and coverage are not a formal audit.
- Verify delegate contracts, locker addresses and payTo wallets independently before signing or paying.
- Not financial advice; no guaranteed earnings.
