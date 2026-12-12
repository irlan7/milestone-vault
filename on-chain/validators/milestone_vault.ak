use aiken/collection/dict
use aiken/collection/list
use aiken/interval.{Finite, IntervalBound, after}
use cardano/address.{Address, from_verification_key}
use cardano/assets.{AssetName, PolicyId, ada_asset_name, ada_policy_id, from_asset, lovelace_of}
use cardano/transaction.{Input, Output, OutputReference, Transaction, placeholder}
use helpers.{
  mock_input, mock_output_reference, test_policy_id, test_settings_policy,
  test_settings_token_name, test_token_name, with_settings,
}
use protocol_settings

/// Redeemer for the one-shot milestone receipt minting policy.
pub type ReceiptAction {
  MintReceipt
  BurnReceipt
}

/// Datum stored with a locked milestone UTxO.
/// - `client_pkh`: depositor / project client verification key hash
/// - `payee_pkh`: contractor / milestone recipient verification key hash
/// - `treasury_pkh`: protocol fee recipient verification key hash
/// - `fee_bps`: basis points fee (e.g. 75 = 0.75%, max 1000 bps = 10%)
/// - `min_fee_lovelace`: minimum ADA fee on ADA release
/// - `deadline_posix`: earliest POSIX timestamp (ms) eligible for client refund
pub type MilestoneDatum {
  client_pkh: ByteArray,
  payee_pkh: ByteArray,
  treasury_pkh: ByteArray,
  fee_bps: Int,
  min_fee_lovelace: Int,
  deadline_posix: Int,
}

/// Redeemer for spending a locked milestone UTxO.
pub type VaultAction {
  ReleaseMilestone
  RefundClient
}

fn has_signature(tx: Transaction, pkh: ByteArray) -> Bool {
  list.has(tx.extra_signatories, pkh)
}

fn lower_bound_posix(tx: Transaction) -> Option<Int> {
  when tx.validity_range.lower_bound.bound_type is {
    Finite(ts) -> Some(ts)
    _ -> None
  }
}

fn paid_to_pkh_lovelace(outputs: List<Output>, pkh: ByteArray) -> Int {
  let target_addr: Address = from_verification_key(pkh)
  list.foldl(
    outputs,
    0,
    fn(out, acc) {
      if out.address == target_addr {
        acc + lovelace_of(out.value)
      } else {
        acc
      }
    },
  )
}

fn compute_fee_lovelace(
  gross_lovelace: Int,
  fee_bps: Int,
  min_fee_lovelace: Int,
) -> Int {
  let bps_fee = gross_lovelace * fee_bps / 10000
  if bps_fee > min_fee_lovelace {
    bps_fee
  } else {
    min_fee_lovelace
  }
}

/// One-shot receipt minting policy tied to a spent seed UTxO.
validator vault_receipt(token_name: ByteArray, utxo_ref: OutputReference) {
  mint(rdmr: ReceiptAction, policy_id: PolicyId, tx: Transaction) {
    let Transaction { inputs, mint, .. } = tx
    expect [Pair(asset_name, amount)] =
      mint
        |> assets.tokens(policy_id)
        |> dict.to_pairs()
    when rdmr is {
      MintReceipt -> {
        expect Some(_seed_in) =
          list.find(inputs, fn(inp) { inp.output_reference == utxo_ref })
        amount == 1 && asset_name == token_name
      }
      BurnReceipt -> amount == -1 && asset_name == token_name
    }
  }

  else(_) {
    fail
  }
}

/// Milestone escrow spending validator gated by `contracts-library` Settings
/// and enforcing protocol settlement fee on release.
validator vault_escrow(
  token_name: ByteArray,
  policy_id: PolicyId,
  settings_policy: PolicyId,
  settings_token_name: AssetName,
) {
  spend(
    datum_opt: Option<MilestoneDatum>,
    redeemer: VaultAction,
    input_ref: OutputReference,
    tx: Transaction,
  ) {
    let settings =
      protocol_settings.read(tx, settings_policy, settings_token_name)
    expect !settings.pause_protocol

    expect Some(datum) = datum_opt
    expect datum.fee_bps >= 0 && datum.fee_bps <= 1000
    expect datum.min_fee_lovelace >= 0

    // Ensure the matching receipt token is burned in this settlement tx.
    expect [Pair(burned_name, burned_qty)] =
      tx.mint
        |> assets.tokens(policy_id)
        |> dict.to_pairs()
    expect burned_name == token_name && burned_qty == -1

    expect Some(own_input) =
      list.find(tx.inputs, fn(inp) { inp.output_reference == input_ref })
    let locked_lovelace = lovelace_of(own_input.output.value)

    when redeemer is {
      ReleaseMilestone -> {
        // Authorized by client or payee signature.
        let authorized =
          has_signature(tx, datum.client_pkh) || has_signature(tx, datum.payee_pkh)
        let fee_required =
          compute_fee_lovelace(locked_lovelace, datum.fee_bps, datum.min_fee_lovelace)
        let net_payee_required =
          if locked_lovelace > fee_required {
            locked_lovelace - fee_required
          } else {
            0
          }
        let treasury_paid = paid_to_pkh_lovelace(tx.outputs, datum.treasury_pkh)
        let payee_paid = paid_to_pkh_lovelace(tx.outputs, datum.payee_pkh)

        authorized && treasury_paid >= fee_required && payee_paid >= net_payee_required
      }
      RefundClient -> {
        expect has_signature(tx, datum.client_pkh)
        expect Some(lower_ts) = lower_bound_posix(tx)
        let deadline_reached = lower_ts >= datum.deadline_posix
        let client_paid = paid_to_pkh_lovelace(tx.outputs, datum.client_pkh)
        deadline_reached && client_paid >= locked_lovelace
      }
    }
  }

  else(_) {
    fail
  }
}

// --------------------------------- UNIT TESTS ---------------------------------

fn sample_datum() -> MilestoneDatum {
  MilestoneDatum {
    client_pkh: #"11111111111111111111111111111111111111111111111111111111",
    payee_pkh: #"22222222222222222222222222222222222222222222222222222222",
    treasury_pkh: #"33333333333333333333333333333333333333333333333333333333",
    fee_bps: 75,
    min_fee_lovelace: 500_000,
    deadline_posix: 1_800_000_000_000,
  }
}

fn mock_vault_input(ref: OutputReference, lovelace_amt: Int, datum: MilestoneDatum) -> Input {
  let base = mock_input(ref)
  Input {
    ..base,
    output: Output {
      ..base.output,
      value: from_asset(ada_policy_id, ada_asset_name, lovelace_amt),
      datum: transaction.InlineDatum(datum),
    },
  }
}

fn mock_payment_output(pkh: ByteArray, lovelace_amt: Int) -> Output {
  Output {
    address: from_verification_key(pkh),
    value: from_asset(ada_policy_id, ada_asset_name, lovelace_amt),
    datum: transaction.NoDatum,
    reference_script: None,
  }
}

test success_mint_and_burn_receipt() {
  let seed_ref = mock_output_reference(0)
  let mint_tx =
    Transaction {
      ..placeholder,
      inputs: [mock_input(seed_ref)],
      mint: from_asset(test_policy_id, test_token_name, 1),
    }
  let burn_tx =
    Transaction {
      ..placeholder,
      mint: from_asset(test_policy_id, test_token_name, -1),
    }
  vault_receipt.mint(test_token_name, seed_ref, MintReceipt, test_policy_id, mint_tx) && vault_receipt.mint(
    test_token_name,
    seed_ref,
    BurnReceipt,
    test_policy_id,
    burn_tx,
  )
}

test success_release_milestone_with_fee() {
  let d = sample_datum()
  let vault_ref = mock_output_reference(1)
  // 100 ADA locked -> 0.75% = 0.75 ADA (750_000 lovelace) fee, 99_250_000 to payee
  let tx =
    Transaction {
      ..placeholder,
      inputs: [mock_vault_input(vault_ref, 100_000_000, d)],
      outputs: [
        mock_payment_output(d.treasury_pkh, 750_000),
        mock_payment_output(d.payee_pkh, 99_250_000),
      ],
      mint: from_asset(test_policy_id, test_token_name, -1),
      extra_signatories: [d.client_pkh],
    }
      |> with_settings(False)

  vault_escrow.spend(
    test_token_name,
    test_policy_id,
    test_settings_policy,
    test_settings_token_name,
    Some(d),
    ReleaseMilestone,
    vault_ref,
    tx,
  )
}

test fail_release_when_paused() fail {
  let d = sample_datum()
  let vault_ref = mock_output_reference(1)
  let tx =
    Transaction {
      ..placeholder,
      inputs: [mock_vault_input(vault_ref, 100_000_000, d)],
      outputs: [
        mock_payment_output(d.treasury_pkh, 750_000),
        mock_payment_output(d.payee_pkh, 99_250_000),
      ],
      mint: from_asset(test_policy_id, test_token_name, -1),
      extra_signatories: [d.client_pkh],
    }
      |> with_settings(True)

  vault_escrow.spend(
    test_token_name,
    test_policy_id,
    test_settings_policy,
    test_settings_token_name,
    Some(d),
    ReleaseMilestone,
    vault_ref,
    tx,
  )
}

test fail_release_insufficient_fee() fail {
  let d = sample_datum()
  let vault_ref = mock_output_reference(1)
  let tx =
    Transaction {
      ..placeholder,
      inputs: [mock_vault_input(vault_ref, 100_000_000, d)],
      outputs: [
        mock_payment_output(d.treasury_pkh, 100_000),
        mock_payment_output(d.payee_pkh, 99_900_000),
      ],
      mint: from_asset(test_policy_id, test_token_name, -1),
      extra_signatories: [d.client_pkh],
    }
      |> with_settings(False)

  vault_escrow.spend(
    test_token_name,
    test_policy_id,
    test_settings_policy,
    test_settings_token_name,
    Some(d),
    ReleaseMilestone,
    vault_ref,
    tx,
  )
}

test success_refund_after_deadline() {
  let d = sample_datum()
  let vault_ref = mock_output_reference(1)
  let tx =
    Transaction {
      ..placeholder,
      inputs: [mock_vault_input(vault_ref, 50_000_000, d)],
      outputs: [mock_payment_output(d.client_pkh, 50_000_000)],
      mint: from_asset(test_policy_id, test_token_name, -1),
      extra_signatories: [d.client_pkh],
      validity_range: after(1_850_000_000_000),
    }
      |> with_settings(False)

  vault_escrow.spend(
    test_token_name,
    test_policy_id,
    test_settings_policy,
    test_settings_token_name,
    Some(d),
    RefundClient,
    vault_ref,
    tx,
  )
}

test fail_refund_before_deadline() fail {
  let d = sample_datum()
  let vault_ref = mock_output_reference(1)
  let tx =
    Transaction {
      ..placeholder,
      inputs: [mock_vault_input(vault_ref, 50_000_000, d)],
      outputs: [mock_payment_output(d.client_pkh, 50_000_000)],
      mint: from_asset(test_policy_id, test_token_name, -1),
      extra_signatories: [d.client_pkh],
      validity_range: after(1_700_000_000_000),
    }
      |> with_settings(False)

  vault_escrow.spend(
    test_token_name,
    test_policy_id,
    test_settings_policy,
    test_settings_token_name,
    Some(d),
    RefundClient,
    vault_ref,
    tx,
  )
}
