# Demo video script — TavernTable (target: 2 minutes)

Record the screen at 1080p. Speak in English (judges) or use on-screen
captions. Every step below must be shown working live — no mockups.
Replace `g1l8x45fsm9xml040gze094p04crh4hcxrk06yct` with the real deployer address once deployed.

## 0:00–0:15 — Hook

- Show the live board home:
  `https://onyx.testnets.gno.land/r/g1l8x45fsm9xml040gze094p04crh4hcxrk06yct/taverntable`
- Say: "Local menu prices go stale and nobody knows who checked them.
  TavernTable is a community menu board that lives in one Gno realm —
  this page is rendered by the contract itself, no backend."

## 0:15–0:40 — The board

- Point at the stats line (spots, items, verifications) and the
  "Freshest spots" ranking table.
- Click a spot → menu table with prices, ✓/⚠ counts, freshness scores.
- Say how freshness works: "+10 per verification, −15 per stale report,
  plus a recency bonus that decays as a price ages."

## 0:40–1:10 — Add a spot and a price (Actions tab)

- Actions → `AddSpot`: name "Kedai Senja", area "Kediri",
  category "coffee", note "best tubruk in town". Submit with the
  browser wallet.
- Actions → `AddItem`: spot ID, "Kopi Tubruk", price `8000`,
  currency `IDR`. Submit.
- Reload the board: the new spot appears under "Newest spots"; open it
  and show the menu row.

## 1:10–1:40 — Community verification

- Switch to a second wallet/account. Actions → `VerifyPrice` on the
  item. Reload: ✓ count and freshness jump, ranking moves.
- Try `VerifyPrice` again with the same account → show the rejection
  ("already verified this price version"). One person, one vote.
- (Optional, if time) `ReportStale` from a third account and show the
  score drop.

## 1:40–2:00 — Price update + close

- Back on the creator account: `UpdatePrice` to `9000`. Reload the
  spot: price changed, version is v2, votes reset to zero — "a changed
  price has to earn trust again."
- Close on the board home + repository: "TavernTable: prices are data,
  never money. The realm holds no coins and has no admin. Code, tests,
  and docs are in the public repo linked in the submission."

## Checklist before recording

- [x] Realm deployed on Onyx and seeded with 3+ spots / 6+ items so the
      ranking table looks alive.
- [x] Two funded testnet accounts ready (creator + verifier).
- [x] Video produced 11 Dec 2026: 1:49, 1920x1080 H.264 + AAC, English
      narration + captions, live board data and real testnet actions
      (AddSpot spot 4, AddItem item 10 tx
      `fJSn8AVErE1ot6cL+zwlA0SVqJ5+SF+LB5ZnwN0uFX0=`, VerifyPrice tx
      `yr7RT+fnEUhEMUFwo25xgtuALwytjSYHWvFUqoY7Qng=`, repeat verify
      rejected, UpdatePrice to IDR 9,000 v2 tx
      `J9Yuf1VkvpXfN+XImV0vJ9ThokIUsmJL7EsQQCZQVXQ=`).
      Stats moved 3/9/4/1 -> 4/10/5/1.
- [ ] Video uploaded unlisted/public and linked in SUBMISSION.md +
      the DoraHacks form.
