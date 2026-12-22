# Roadmap

## Phase 0 -- Contracts foundation (current)
- [x] Soldeer setup, Solidity 0.9.0, Foundry 1.11.0
- [x] BCE structure for version-registry
- [x] Unit tests (4) for VersionRegistry
- [x] Fuzz tests for VersionRegistry
- [ ] Mutation testing (slither-mutate / vertigo-rs)
- [ ] Fork tests against IrysVM mainnet
- [ ] Deploy VersionRegistry to IrysVM
- [ ] irys-content bounded context for upload scripts (Bun)

## Phase 1 -- Frontend bootstrap and service worker
- [ ] Bootstrap HTML/JS on Arweave (via ArNS)
- [ ] sw.js queries VersionRegistry via eth_call
- [ ] Serve files from Irys gateway, keep domain visible
- [ ] Deep-link fallback
- [ ] Reject tampered bytes (verify descriptorHash)

## Phase 2 -- Irys Cascade and payments
- [ ] Upload helper with term ledgers (30d / 1y / permanent)
- [ ] Optional payments bounded context

## Phase 3 -- Documentation and i18n
- [ ] README.es.md
- [ ] C4 diagrams
- [ ] ADRs
