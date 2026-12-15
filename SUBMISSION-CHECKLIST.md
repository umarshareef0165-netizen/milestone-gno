# Milestone — submission checklist (Gnome Tavern)

**Event:** Gnome Tavern Hackathon (Gno.land × DoraHacks), $40,000 in GNOT.
**Closes:** Thu Dec 17, 2026, 5:00 PM PT / Fri Dec 18, 6:00 AM PKT.
**Submit target:** Dec 16. **Filing:** DoraHacks
(dorahacks.io/hackathon/gnome-tavern/detail) — needs his final GO.

## Filing order (do NOT push the repo before the deploy)

- [ ] **1. Wallet (HIS step):** create/import a Gno wallet key
      (`gnokey add <name>` or `gnokey import`). NEVER share the mnemonic.
- [ ] **2. Faucet (HIS step):** fund the wallet with testnet GNOT from the
      Gno faucet (URL on the Gnome Tavern DoraHacks page).
- [ ] **3. Testnet deploy (HIS laptop, ~1h):** exact flags verified against
      local `gnokey` help:
      ```bash
      gnokey maketx addpkg <key-name> \
        --pkgpath gno.land/r/milestone \
        --pkgdir ~/workspace/gnome-tavern/milestone \
        --remote <testnet-rpc:26657> --chainid <testnet chain id> \
        --gas-fee 1000000ugnot --broadcast
      ```
      Confirm `--remote` and `--chainid` from the official docs at deploy
      time. Record the deploy tx hash + realm address.
- [ ] **4. Smoke test on testnet:** `CreateJob` with a tiny amount, approve
      one milestone, confirm balances; record tx hashes.
- [ ] **5. Fill the placeholders** in `repo/README.md` (deployed realm
      address + deploy tx hash) with the REAL values.
- [ ] **6. Push the public repo** (only AFTER the deploy):
      ```bash
      # new public repo, e.g. github.com/umarshareef0165-netizen/milestone
      # files: README.md, LICENSE, VIDEO-SCRIPT.md (from repo/),
      #        milestone.gno, milestone_test.gno, gnomod.toml,
      #        test-local.sh (from milestone/)
      ```
      MIT licence. No keys, no mnemonics, no wallet files in the repo.
- [ ] **7. Record the demo video** from `repo/VIDEO-SCRIPT.md` (screen-only,
      captioned; real testnet values only), upload to YouTube (HIS step).
- [ ] **8. DoraHacks filing (HIS final GO):** testnet deployment + public
      repo link + README + demo video, before Dec 17, 5:00 PM PT.

## Already done (verified Dec 11, 2026)

- Realm written, **8/8 tests PASS** (re-verified this session:
  TestCreateAndApprove, TestCreateWrongAmountAborts,
  TestCreateValidationAborts, TestDisputeRefund, TestDisputeRelease,
  TestCancelRefunds, TestCancelAfterApproveAborts, TestRender).
- Public repo content ready in `repo/` (README, LICENSE, VIDEO-SCRIPT.md,
  this checklist) — NOT pushed yet, by design (deploy first).
- Demo video script ready (screen-only, no face/voice).

## Honest limits (stated in the README + submission)

- Escrow is in **ugnot** (native testnet coin), not GNOT tokens.
- No frontend yet — CLI + realm Render output only.
- Retention prizes (up to $30,000) are NOT guaranteed, pay months later.
- Winners need KYC + a Gno.land wallet.

## Update Dec 15, 2026 (verified)
- Tests re-run: 8/8 PASS.
- Repo assembled in repo/ (code + docs together). GitHub push BLOCKED: helper returns 401 Bad credentials — fresh GitHub token needed from Umar (same-device create+paste via secure route).
- Onyx testnet: chainid `onyx-1`, RPC `https://rpc.onyx.testnets.gno.land:443`, faucet https://faucet.gno.land (hCaptcha, human step).
- Deploy path must be address-namespaced: `gno.land/r/<your-g1-address>/milestone` — update gnomod.toml module before addpkg. Cannot redeploy same path.
- Exact user steps: 1) gnokey add milestone (mnemonic offline, never share) 2) gnokey list, copy g1 address 3) faucet.gno.land paste address, select Onyx, submit (repeat after cooldown if needed for storage deposit) 4) set module path, gnokey maketx addpkg -pkgpath gno.land/r/<g1>/milestone -pkgdir . -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 -gas-wanted 5000000 -gas-fee 2000000ugnot -broadcast <key> 5) smoke CreateJob/Approve, record tx hashes 6) fill README placeholders, record video per VIDEO-SCRIPT.md, upload YouTube 7) final GO, DoraHacks filing.
