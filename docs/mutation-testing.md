# Mutation Testing

Mutation testing verifies that our test suite actually catches bugs. A mutation
tool flips operators, negates conditions, swaps variables, and then runs tests.
If any test still passes with a mutation, the tests have a gap.

## Options for Foundry projects

### Option A: slither-mutate (Python)

Part of slither-analyzer. Requires Python.

    # 1. Install Python via mise
    mise use python@3.13

    # 2. Install slither
    pip install slither-analyzer

    # 3. Run mutation testing
    cd contracts
    slither-mutate src --test-cmd "forge test --no-match-contract Fork"

### Option B: vertigo-rs (Rust)

A Foundry-native mutation tester. Requires Rust.

    # 1. Install Rust via mise
    mise use rust@stable

    # 2. Install vertigo
    cargo install vertigo

    # 3. Run mutation testing
    cd contracts
    vertigo src test --forge

## Current test coverage

| Layer      | Location                              | Count |
|------------|---------------------------------------|-------|
| Unit       | test/version-registry/*.t.sol         | 4     |
| Fuzz       | test/version-registry/*.fuzz.t.sol    | 5     |
| Integration| test/version-registry/*.integration.t.sol | 5 |
| Fork       | test/version-registry/*.fork.t.sol    | 3     |

Mutation testing is the next layer. Target: 90% mutation kill rate on
`contracts/src/version-registry/`.

## CI note

Fork tests require `IRYS_RPC_URL` and skip if unset. Mutation tools are slow
(minutes per run) and should be run manually or on a scheduled workflow, not
on every push.

## Quick run

    mise install          # installs python
    pip install slither-analyzer
    cd contracts
    make mutate
