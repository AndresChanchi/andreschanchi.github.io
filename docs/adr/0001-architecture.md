# ADR 0001: Architecture for the decentralized portfolio

## Context
The portfolio must be served at `andreschanchi.ar.io` (ArNS) without exposing
Irys TxIDs, with frontend versioning and the ability to offer paid services.

## Decision
- **Version registry** on IrysVM (Chain ID 3282) using Solidity BCE.
- **Frontend content** stored on Irys (Cascade: 30d, 1y, permanent).
- **Bootstrap + Service Worker** on Arweave/ArNS.
- **Off-chain scripts** in Bun for Irys uploads.

## Consequences
- `andreschanchi.ar.io` remains stable; updates only change the registry.
- Programmable Data is not required; the contract only stores `manifestId`.
