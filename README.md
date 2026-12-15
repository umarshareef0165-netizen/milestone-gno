# Milestone — on-chain freelance escrow on Gno.land

**Gnome Tavern Hackathon (Gno.land × DoraHacks)** — $40,000 in GNOT
($10,000 upfront across 16 projects + up to $30,000 retention).
**Deployed realm:** `[TO BE FILLED AFTER TESTNET DEPLOY — gno.land/r/<deployer-g1-address>/milestone on Onyx testnet]`
**Testnet tx:** `[TO BE FILLED — deploy tx hash]`
**Network:** Onyx testnet, chainid `onyx-1`, RPC `https://rpc.onyx.testnets.gno.land:443`, faucet https://faucet.gno.land

> **Honest denomination:** this realm escrows **ugnot**, the native testnet
> coin used by `gnokey maketx call -send`. The hackathon prizes are paid in
> GNOT tokens; escrow in ugnot is the hackathon-demo denomination. It is
> **not** a GNOT-denominated escrow, and nothing here claims otherwise.

## What it is

A client funds a freelance job up front and splits it into milestones.
Funds release to the freelancer **only when the client approves a
milestone**. On disagreement, a designated arbiter resolves the dispute.
This is a real, known product (escrow) where the chain property — money
locked in a realm no party controls — is the whole point.

```
Client --funds--> Milestone realm --approves--> Freelancer
                      |  dispute
                      v
                   Arbiter --release/refund-->
```

## Functions

| Function | Who | What it does |
|---|---|---|
| `CreateJob(freelancer, arbiter, title, descs, amounts)` | Client (EOA only), must `-send` exactly the sum of milestone amounts in ugnot | Opens a job, locks the full escrow |
| `ApproveMilestone(jobID, idx)` | Client only | Pays that milestone's amount to the freelancer |
| `OpenDispute(jobID, idx)` | Client or freelancer | Marks a pending milestone disputed |
| `ResolveDispute(jobID, idx, release)` | Arbiter only | `true` pays the freelancer, `false` refunds the client |
| `CancelJob(jobID)` | Client only, while every milestone is still pending | Refunds the whole escrow |
| `Render(path)` | Anyone | `""` lists jobs, `"N"` shows job N (user text sanitized) |
| `JobCount()` / `MilestoneStatus(jobID, idx)` | Anyone | Read-only views |

## Quickstart (testnet)

```bash
# 1. Fund a job of 2 milestones (e.g. 500000 + 1000000 ugnot)
gnokey maketx call --pkgpath gno.land/r/milestone \
  --func CreateJob \
  --args "g1freelancer..." --args "g1arbiter..." \
  --args "Build landing page" \
  --args '["Design","Build"]' --args '[500000,1000000]' \
  --send 1500000ugnot --remote https://rpc.onyx.testnets.gno.land:443 \
  --chainid onyx-1 --gas-fee 1000000ugnot <key-name>

# 2. Approve milestone 0 (client only)
gnokey maketx call --pkgpath gno.land/r/milestone \
  --func ApproveMilestone --args 1 --args 0 \
  --remote https://rpc.onyx.testnets.gno.land:443 --chainid onyx-1 \
  --gas-fee 1000000ugnot <key-name>

# 3. View the job
gnokey query --pkgpath gno.land/r/milestone --func Render --args 1 \
  --remote https://rpc.onyx.testnets.gno.land:443
```

Note: on Onyx, user realms deploy under `gno.land/r/<your-g1-address>/milestone`
(address-namespaced path); set `gnomod.toml` module and `--pkgpath` to that
path at deploy time. A public realm cannot be redeployed at the same path.

## Security (deliberate)

- `CreateJob` pairs `unsafe.OriginSend()` with
  `cur.Previous().IsUserCall()`. OriginSend alone is not proof of receipt
  (an intermediate realm or a `maketx run` ephemeral realm can consume the
  envelope); `IsUserCall()` is true only for a pure EOA caller, where the
  coins provably landed here.
- All mutations authorize on `cur.Previous().Address()` (immediate caller).
- Balances read with single-key `GetCoin`, never `GetCoins()` on a
  caller-supplied address.
- `Render()` sanitizes user text with `sanitize.InlineText`.

## Testing

```bash
bash test-local.sh
# 8/8 PASS — TestCreateAndApprove, TestCreateWrongAmountAborts,
# TestCreateValidationAborts, TestDisputeRefund, TestDisputeRelease,
# TestCancelRefunds, TestCancelAfterApproveAborts, TestRender
```

Why the overlay: `gno test` on a standalone directory fetches
`gno.land/p/...` imports from the chain RPC, which can fail from some
networks (TLS handshake). Inside the gno source tree's `examples/`
workspace the imports resolve from the local clone. `test-local.sh` copies
the canonical files to `gno/examples/gno.land/r/demo/milestone/` (module
rewritten to `gno.land/r/demo/milestone`) and runs the suite there. On a
machine with network access, `gno test ./...` from this directory should
work directly.

## Files

| File | What it is |
|---|---|
| `milestone.gno` | The realm |
| `milestone_test.gno` | 8 tests (happy path, wrong-amount, validation, dispute→refund, dispute→release, cancel, cancel-after-approve, render) |
| `gnomod.toml` | Module `gno.land/r/milestone`, gno 0.9 |
| `test-local.sh` | Re-runs the suite (see "Testing") |

## Demo video

`VIDEO-SCRIPT.md` in this repo — screen-only, captioned, no face/voice.
The recorded video is uploaded to YouTube (link in the DoraHacks submission).

## Honest limits

- Escrow is denominated in **ugnot** (native testnet coin), not GNOT tokens.
- No frontend yet — the demo is CLI + realm Render output. A frontend is a
  future step, not claimed here.
- Retention prizes (up to $30,000) are NOT guaranteed and pay months later.
- Winners need KYC + a Gno.land wallet (per hackathon rules).

## Licence

MIT — see `LICENSE`.
