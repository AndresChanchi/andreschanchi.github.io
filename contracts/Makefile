# Foundry + Soldeer Makefile for contracts/
# Usage: make <target> [RPC_URL=...]

SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

RPC_URL ?= $(IRYS_TESTNET_RPC_URL)
DEPLOY_SCRIPT := script/DeployVersionRegistry.s.sol

.PHONY: help build test test-fork gas-report size deploy-testnet deploy-mainnet clean fmt

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-18s %s\n", $$1, $$2}'

build: ## Compile contracts and show sizes
	forge build --sizes

test: ## Run unit + fuzz + integration tests (excludes fork)
	forge test --no-match-contract Fork

test-fork: ## Run fork tests against RPC_URL (default: Irys testnet)
	forge test --match-contract Fork -vv

gas-report: ## Run tests with gas report
	forge test --gas-report

size: ## Show contract sizes (24576-byte limit)
	forge build --sizes

deploy-testnet: ## Deploy to Irys testnet (requires PRIVATE_KEY, IRYS_TESTNET_RPC_URL)
	forge script $(DEPLOY_SCRIPT) --rpc-url $(IRYS_TESTNET_RPC_URL) --broadcast

deploy-mainnet: ## Deploy to Irys mainnet (requires PRIVATE_KEY, IRYS_RPC_URL)
	forge script $(DEPLOY_SCRIPT) --rpc-url $(IRYS_RPC_URL) --broadcast

clean: ## Remove build artifacts
	forge clean

fmt: ## Format Solidity files
	forge fmt

mutate: ## Run mutation testing (slither-mutate)
	slither-mutate src --test-cmd 'forge test --no-match-contract Fork'
