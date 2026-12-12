# Milestone Vault Protocol Specification

## Overview

**Milestone Vault** is a milestone-based escrow and payment release protocol on Cardano built with Aiken (`on-chain/`) and MeshJS (`off-chain/`), governed by a protocol `Settings` instance (`pause_protocol`) from `@contracts-library/meshjs`.

Funds (lovelace) are locked for a named milestone along with escrow terms (`client`, `payee`, `treasury`, `fee_bps`, `min_fee_lovelace`, and `deadline`). Funds can be released upon milestone completion (distributing fee to treasury and net amount to payee while burning the receipt token) or refunded to the client after the deadline, subject to the protocol not being paused.

## Actors

| Actor | Role |
|---|---|
| Client / Depositor | Locks milestone funds under agreed terms and can reclaim funds after deadline if unreleased. |
| Payee / Contractor | Receives net milestone payout upon valid release. |
| Treasury | Receives protocol fee (`max(gross * fee_bps / 10_000, min_fee_lovelace)`). |
| Admin / Operator | Initializes and manages `Settings` (`pause_protocol`) and off-chain workflows. |

## Core Invariants

1. **Pause Protection:** Release/redemption operations fail when `Settings.pause_protocol` is `True`.
2. **Fee Enforcement:** Protocol fee payout must satisfy configured `fee_bps` and `min_fee_lovelace` rules.
3. **Recipient & Address Matching:** Payouts must match expected payment credentials / enterprise addresses enforced by the validator.
4. **Deadline Enforcement:** Refund paths enforce deadline timing constraints (`deadlinePosix`).
5. **Receipt Token Integrity:** Receipt minting/burning matches the milestone lifecycle.
