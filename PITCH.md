
Milestone Vault — Hackathon Pitch & Business Overview
1. Problem
Cross-border and B2B milestone agreements—such as software delivery, industrial supply milestones, agency retainers, and grant tranches—often rely on manual invoicing or centralized intermediaries with high fees and slow settlement.

2. Solution
Milestone Vault provides programmable milestone escrow on Cardano using Aiken smart contracts and TypeScript/MeshJS tooling, paired with protocol-level Settings (pause_protocol) controls and explicit fee/deadline parameters.

3. Target Users & Market
B2B Service & Delivery Teams: Agencies, engineering contractors, and clients releasing funds per verified deliverable.

Grant & Ecosystem Programs: Tranche-based funding with clear milestone and deadline rules.

Cardano Builders: Developers integrating milestone escrow and contracts-library governance into dApps.

4. Business & Monetization Model
Protocol Take Rate: Configurable basis-point fee (fee_bps) with a floor (min_fee_lovelace) routed to the protocol treasury upon successful milestone release.

Enterprise / White-Label Tooling: Custom milestone workflows, indexing/webhooks, and audit/compliance reporting for commercial teams.

5. Traction & Preprod Proof
On-Chain Test Suite: aiken check passing across giftcard and milestone_vault scenarios (fee enforcement, pause guard, deadline refund rules).

Off-Chain Test Suite: Vitest suite passing (11 passed).

Preprod Transactions:

Create Tx: 683739a041de67e66cbaf2e94387bfcc8fe908342b82166b478512e4f34058a8

Redeem Tx: f0d0aaa6f56601829fb1f978f03637ff844a556033f613f107d55e9fd9fa1a0e
