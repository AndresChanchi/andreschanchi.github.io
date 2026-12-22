# Descentralized Portfolio

Decentralized portfolio served at andreschanchi.ar.io (ArNS), with versioned
frontend content on Irys (Cascade) and a version registry on IrysVM (Chain ID 3282).

## Repository layout

- contracts/  Foundry project (Solidity 0.9.0, Soldeer)
- frontend/   (planned) static frontend, service worker
- docs/       ADRs, C4, roadmap, engineering standards
- mise.toml   Tool versions (node, pnpm)

## Architecture -- Scream + BCE

contracts/src/version-registry/
  boundary/   VersionRegistry.sol        (public API)
  control/    VersionRegistryLogic.sol   (domain logic)
  entity/     VersionData.sol            (data)

Flow:
Visitor -> andreschanchi.ar.io (ArNS)
        -> Bootstrap (Arweave) + Service Worker
        -> eth_call to VersionRegistry (IrysVM) -> manifestId
        -> Gateway Irys -> serves frontend files

## Stack

- Solidity 0.9.0
- Foundry 1.11.0
- Soldeer (bundled with Foundry)
- Bun 1.4.5
- IrysVM Chain ID 3282
- RPC: https://mainnet-beta-rpc.irys.xyz/v1/execution-rpc

## Quick start

    cd contracts
    forge test

## Context for new chat / new contributor

1. docs/adr/0001-architecture.md
2. docs/roadmap.md
3. docs/engineering-standards.md
4. contracts/src/version-registry/

## Constraints

- main stays as GitHub Pages redirect -- never merge this branch
- Foundry + Soldeer only; never Hardhat/npm tooling
- Solidity 0.9.0 (no older)
