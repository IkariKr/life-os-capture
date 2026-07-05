# Contracts

This directory stores pre-implementation and implementation-facing contracts for structured outputs.

## Files

- `phase-1-taxonomy-contract.md`
  Contract for `get-life-os-taxonomy.ps1`.
- `phase-1-policy-contract.md`
  Contract for `get-life-os-policy.ps1`.
- `phase-2-destination-decision-contract.md`
  Contract for `get-life-os-destination-decision.ps1`.
- `phase-3-controlled-write-contract.md`
  Contract for `invoke-life-os-controlled-write.ps1`.
- `phase-4-capture-enhancement-contract.md`
  Contract for `invoke-life-os-capture-preview.ps1`.

## Principles

- Contracts should stay stable enough for later phases to consume directly.
- Example payloads should prefer placeholders over machine-specific paths.
- If a later phase needs to extend a contract, update the contract before updating the caller.
