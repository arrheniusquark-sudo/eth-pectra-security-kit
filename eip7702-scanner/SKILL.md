# EIP-7702 Scanner Skill

Detect EIP-7702 delegated EOAs and their delegate contracts on Ethereum and Base.

## When to use

- Before signing a transaction or authorization for an address you do not fully control.
- When checking whether an EOA has been delegated (`0xef0100` designator) and to which contract.
- As a pre-flight check in agent workflows that touch user wallets.

## Endpoint

- Live: https://eip7702-guard-x402.arrheniusquark.workers.dev
- `GET /` — free manifest.
- `GET /demo` — free sample (rollout in progress; at last check the live `/demo` still returned 402 — evm-decoder and abi-selector demos are deployed, eip7702 `/demo` is not live yet).
- `GET /scan?address=0x...&chain=ethereum|base` — 0.03 USDC via x402.

## Payment (x402)

- Scheme: `exact`, network: Base, asset: USDC `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913`.
- Price: `30000` (0.03 USDC, 6 decimals).
- payTo: `0xC52A58dd1b94c5d66347ab57760B493bE8598310`.
- Unpaid requests return HTTP 402 with the `accepts` array; retry with the `X-PAYMENT` header.

## Response

```json
{
  "address": "0x...",
  "chain": "base",
  "delegated": true,
  "delegate": "0x...",
  "code": "0xef0100...",
  "note": "EIP-7702 delegation designator found (0xef0100). Review the delegate contract before signing."
}
```

## Limits and safety

- Beta / unaudited. Not a formal audit, not financial advice, no guaranteed earnings.
- A scan only reads `eth_getCode` at `latest`; it cannot tell whether a delegate is safe.
- Never share a seed phrase or private key with this or any service; a scan never needs one.
- Always verify the delegate contract independently before signing an authorization.

## Source

`worker.js` in this folder is a reference implementation composed from the live manifest.
