# ADR 0002: EIP-7702 compatibility strategy

## Context
The portfolio may use EIP-7702 to upgrade EOAs to smart accounts (e.g.
Google login via embedded wallet, headless signing). EIP-7702 is a
**transaction-level** primitive, not a contract feature.

## Decision
- Contracts MUST NOT use `tx.origin` for authorization.
- Contracts MUST NOT assume `msg.sender` is an EOA.
- Account abstraction (7702 delegation, paymaster, Google login) lives
  in the frontend/script layer, not in the Solidity contracts.
- The contracts are 7702-compatible by construction: no `tx.origin`
  checks, no `extcodesize` assumptions on callers.

## Consequences
- `VersionRegistry`, `Escrow` and `Donations` can be called by smart
  accounts (7702-delegated EOAs or ERC-4337 accounts) without changes.
- The frontend will handle 7702 authorization signing (e.g. Privy +
  ZeroDev Kernel) and paymaster sponsorship.
