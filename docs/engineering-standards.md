# Engineering Standards

## Architecture
- Scream Architecture: top-level folders shout domain, not framework.
- BCE (Boundary-Control-Entity) inside each bounded context.
- Dependencies point toward entity.
- shared/ only for utilities without business rules.

## Testing (TDD)
Red -> Green -> Refactor. Layers:
- Unit: test/<context>/*.t.sol
- Fuzz: test/<context>/*.fuzz.t.sol
- Fork: test/<context>/*.fork.t.sol
- Integration: script/ + tests
- Mutation: slither-mutate / vertigo-rs

Naming: test_<Behavior>_<Expectation>, testFuzz_<Behavior>_<Expectation>

## Commits
- Conventional Commits (feat, fix, chore, docs, test, refactor, ci)
- Atomic: one logical change per commit
- Scope when useful: refactor(contracts): ...

## Environment
- Foundry (not Hardhat)
- Soldeer (dependencies/ gitignored, lockfiles committed)
- Bun (not npm/pnpm for scripts)
- Solidity 0.9.0+
- mise for tool versions

## Idempotence
- All setup scripts must be safe to re-run
- Check existence before mv/rm

## Documentation
- README.md is the context anchor
- docs/adr/ one file per non-trivial decision
- docs/roadmap.md current phase
- docs/engineering-standards.md this file

## Do NOT
- Merge descentralized-portfolio into main
- Install Hardhat or npm-based Solidity tooling
- Downgrade below Solidity 0.9.0

## Makefile

Common tasks are wrapped in `contracts/Makefile`:

    make build        # compile + sizes
    make test         # unit + fuzz + integration (no fork)
    make test-fork    # fork tests (needs RPC_URL)
    make gas-report   # gas report
    make deploy-testnet / deploy-mainnet

Use `RPC_URL=...` to override the default (Irys testnet).
