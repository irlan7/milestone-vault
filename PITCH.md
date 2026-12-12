# Milestone Vault — Hackathon Pitch & Business Overview

- **Live dApp & Business Console:** [https://milestone.quantumpaychain.org](https://milestone.quantumpaychain.org)
- **Live Backend Quote & Protocol API:** `https://milestone.quantumpaychain.org/api/protocol-summary`
- **Video Demo (YouTube):** [https://youtu.be/P0rg7YZcXD0](https://youtu.be/P0rg7YZcXD0)

## 1. Problem
Cross-border and B2B milestone agreements—such as software delivery, commercial supply tranches, agency retainers, and ecosystem grants—suffer from upfront trust risk, manual invoice reconciliation, and slow dispute handling.

## 2. Solution
**Milestone Vault** provides non-custodial eUTXO milestone escrow on Cardano using Aiken smart contracts (`on-chain/`), TypeScript/MeshJS tooling (`off-chain/`), and a live dApp & API console (`server.mjs` + `web/index.html`), governed by `Settings` (`pause_protocol`) from `@contracts-library/meshjs`.

## 3. Target Segments & Go-To-Market
- **B2B Service & Software Agencies:** Milestone-based client escrow with automated release payouts.
- **Commercial Supply & Procurement Teams:** Tranche-locked settlements tied to delivery milestones and deadlines.
- **Web3 Ecosystems & Grant Operators:** Transparent tranche disbursement with deterministic deadline refund enforcement.

## 4. Business & Monetization Model (Unit Economics)
1. **On-Chain Protocol Take-Rate (`fee_bps` + `min_fee_lovelace`):**
   - **Starter Escrow:** `150 bps` (`1.50%`) with a `2 ADA` floor routed directly to the protocol treasury UTxO upon release.
   - **B2B Team Plan:** `100 bps` (`1.00%`) + `$49/month` SaaS dashboard & webhook notifications.
   - **Enterprise / Grant White-Label:** `50 bps` (`0.50%`) + `$199/month` custom milestone portal & compliance exports.
2. **Illustrative Scale Projection:**
   - `100` active vaults/month averaging `1,000 ADA` (`100,000 ADA` monthly volume) at `150 bps` generates **`1,500 ADA/month` (`18,000 ADA/year`)** in automated on-chain treasury fees, plus recurring B2B SaaS MRR.

## 5. Traction & Preprod Proof
- **On-Chain Test Suite:** `aiken check` passing (`13 checks, 0 errors, 0 warnings`).
- **Off-Chain Test Suite:** Vitest suite passing (`11 passed`).
- **Preprod Transactions:**
  - Create / Lock Tx: `683739a041de67e66cbaf2e94387bfcc8fe908342b82166b478512e4f34058a8`
  - Redeem / Release Tx: `f0d0aaa6f56601829fb1f978f03637ff844a556033f613f107d55e9fd9fa1a0e`
