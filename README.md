# Milestone Vault

Milestone-based escrow and payment settlement protocol on **Cardano** (`Aiken` on-chain + `MeshJS` off-chain + `@contracts-library/meshjs` `Settings` governance), verified on **Cardano Preprod**.

- **Live dApp Console:** [https://milestone.quantumpaychain.org](https://milestone.quantumpaychain.org)
- **Video Demo (YouTube):** [https://youtu.be/P0rg7YZcXD0](https://youtu.be/P0rg7YZcXD0)

## Why Milestone Vault

Traditional freelance, vendor, and B2B project payments suffer from upfront trust risk, manual dispute bottlenecks, and lack of programmable fee/deadline enforcement. Milestone Vault enables milestone-scoped escrow on Cardano with:

- **Configurable Fee & Deadline Terms:** Supports percentage fee (`fee_bps`), minimum fee (`min_fee_lovelace`), and milestone deadline (`deadlinePosix`).
- **Protocol Governance (`pause_protocol`):** Integrated with `@contracts-library/meshjs` `Settings` so operators can pause sensitive actions when needed.
- **Deterministic Payment Credentials:** Uses payment public key hashes (`pubKeyHash`) and enterprise payment credentials (`addr_test1v...` / `addr1v...`) to match validator recipient checks cleanly.

## Preprod Verification Proof

End-to-end Preprod lifecycle verified (`CARDANO_NETWORK=preprod` via Demeter):

- **Create / Lock Tx (`milestone-final-check`, `10,000,000` lovelace):**
  `683739a041de67e66cbaf2e94387bfcc8fe908342b82166b478512e4f34058a8`
- **Redeem / Release Tx:**
  `f0d0aaa6f56601829fb1f978f03637ff844a556033f613f107d55e9fd9fa1a0e`

## Repository Structure

```text
milestone-vault/
├── on-chain/                   # Aiken smart contracts & unit tests
│   └── validators/
│       └── milestone_vault.ak
├── off-chain/                  # TypeScript + MeshJS client, CLI, & tests
│   └── src/
├── web/                        # Milestone Vault dApp UI
│   └── index.html
├── spec/                       # Protocol specifications (milestone_vault.md)
├── blueprint/                  # Compiled CIP-57 Plutus blueprint (plutus.json)
├── devnet/                     # Local Yaci DevKit integration setup
├── PITCH.md                    # Hackathon business & product overview
└── README.md
Quick Start & Testing
1. Run On-Chain Tests (Aiken)
Bash
cd on-chain && aiken check
2. Build & Run Off-Chain Tests (MeshJS / Vitest)
Bash
cd off-chain && npm run build && npm test
3. Off-Chain CLI Usage
Configure off-chain/.env.local with DEMETER_API_KEY and MNEMONIC (do not commit secrets):

Bash
cd off-chain
npx tsx src/cli.ts status
npx tsx src/cli.ts create <milestone-label> <lovelace>
npx tsx src/cli.ts redeem <create-tx-hash>
Protocol Specification & Pitch
See spec/milestone_vault.md, PITCH.md, and the demo video at https://youtu.be/P0rg7YZcXD0.
