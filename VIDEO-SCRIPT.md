# Milestone — demo video script (screen-only, captioned, no face/voice)

**Target length:** ~2:30 (under 3 min). **Format:** 1920×1080 screen
recording + caption overlays, silent (no voiceover, no music required).
**Record AFTER the testnet deploy** — shots 4–6 need the live realm.
**Honest rule:** every amount, address and tx hash on screen must be the
real testnet value. Escrow is in **ugnot** — say so on screen, never GNOT.

## Shot list

| # | Time | Screen | Caption |
|---|---|---|---|
| 0 | 0:00–0:08 | Title card (black, white text) | `Milestone — on-chain freelance escrow on Gno.land` / `Gnome Tavern Hackathon` |
| 1 | 0:08–0:30 | Editor scrolling `milestone.gno` — pause on `CreateJob` + the `OriginSend` + `IsUserCall` pairing, then on `ResolveDispute` | `Client funds the job up front. Funds move only on approval — or arbiter ruling.` / `Receipt is proven: OriginSend + IsUserCall, not trust.` |
| 2 | 0:30–0:50 | Terminal: `bash test-local.sh` running, 8/8 PASS lines visible | `8/8 tests pass — approve, dispute, refund, cancel, render.` |
| 3 | 0:50–1:05 | Terminal: `gnokey maketx addpkg` deploy command + output; highlight the tx hash | `Deployed to Gno testnet — realm gno.land/r/milestone` / `tx: [REAL TX HASH]` |
| 4 | 1:05–1:35 | Terminal: `CreateJob` call with `-send 1500000ugnot` (2 milestones: Design 500000, Build 1000000), output shows job id 1; then `Render 1` output | `Job #1 funded: 1,500,000 ugnot locked in the realm.` |
| 5 | 1:35–2:00 | Terminal: `ApproveMilestone 1 0` (client), then `Render 1` — milestone 0 `released`, 500000ugnot paid | `Client approves milestone 0 — 500,000 ugnot released to the freelancer.` |
| 6 | 2:00–2:18 | Terminal: `OpenDispute 1 1` (freelancer), then `ResolveDispute 1 1 false` (arbiter), then `Render 1` — milestone 1 `refunded` | `Disagreement? Arbiter rules — refunded to the client.` |
| 7 | 2:18–2:30 | End card: repo URL + deployed realm address + `Escrow in ugnot (testnet). No frontend yet — CLI + realm.` | `Milestone — money locked in a realm no party controls.` |

## Recording notes

- Use a clean terminal (large font, no personal paths in the prompt if
  avoidable; `$` prompt only). Hide the wallet key name if it identifies
  the user — show `<key-name>` in captions, not on screen, where possible.
- Amounts: use SMALL testnet amounts for the demo job (the 1,500,000 ugnot
  above is an example — use whatever was actually sent and caption the real
  numbers).
- If the dispute shot cannot be recorded cleanly in one take, record the
  three commands separately and cut between them — do not fake terminal
  output. Every tx hash shown must be a real one from the session.
- Export 1080p, H.264, faststart (YouTube-ready). Upload is Umar's step.

## If the testnet deploy fails

Do NOT record fake deploy output. Record shots 0–2 only (code + tests) and
note in the submission that the deploy is pending — or wait for the deploy.
A realm-only video with real tests beats a video with invented tx hashes.
