# TavernTable — 3-minute judge guide

**What it is:** a community menu board in one Gno realm. Anyone adds a
local food spot and its menu prices; neighbours verify prices they
checked in person or report them stale; spots rank by a freshness score.
Prices are data, never money — the realm holds no coins and has no admin.

## Minute 1 — see it live (no wallet)

- **Judge path:** https://cheynax.github.io/taverntable/ — reads the
  board live from the realm in your browser (public Onyx RPC, read-only),
  with the demo video embedded.
- **Live realm (Onyx testnet):**
  https://onyx.testnets.gno.land/r/g1l8x45fsm9xml040gze094p04crh4hcxrk06yct/taverntable
  — the same board served by the realm's own `Render`. Open a spot page
  (e.g. `…/taverntable:spot/5`) for menu, votes and per-item freshness;
  the Actions tab shows the call forms.
- **Board state, 14 Dec 2026:** `spots=10 items=28 verifications=16
  staleReports=3` across five Indonesian cities (Kediri, Surabaya,
  Malang, Yogyakarta, Semarang), still growing daily until judging.
  Seed spots are clearly labelled "(Demo)" — no real business listings
  are claimed.

## Minute 2 — watch it work

- **Demo video (1:49, English narration + captions):**
  https://youtu.be/ZJ3i7YAybvU — real testnet actions with tx hashes,
  including a repeat verification being **rejected on chain**.
- **Repo:** https://github.com/CheynaX/taverntable — one 573-line realm
  (`taverntable.gno`), 15 tests (`gno test .`), lint clean, MIT.

## Minute 3 — verify the claims

Realm `gno.land/r/g1l8x45fsm9xml040gze094p04crh4hcxrk06yct/taverntable`,
deployed 11 Dec 2026, chain `onyx-1`:

| Action | Height | Tx hash |
|--------|--------|---------|
| Realm deployed | 1784168 | `ZPVhqIWqJZNmrlN7/tQoMoKP2GmNJfn5huuwQhTwR7U=` |
| Demo: AddItem (item 10) | 1784275 | `fJSn8AVErE1ot6cL+zwlA0SVqJ5+SF+LB5ZnwN0uFX0=` |
| Demo: VerifyPrice from opposing key | 1784276 | `yr7RT+fnEUhEMUFwo25xgtuALwytjSYHWvFUqoY7Qng=` |
| Demo: UpdatePrice → v2, votes reset | 1784279 | `J9Yuf1VkvpXfN+XImV0vJ9ThokIUsmJL7EsQQCZQVXQ=` |
| AddSpot Soto Ayam Pagi (Demo) | 1804851 | `p1aBnIIu3xeepDqHQJlDkGj/oPr5hL/fRpilJL6j7tU=` |
| AddSpot Bakso Sapi Malam (Demo) | 1804856 | `5eMXJcx4W7XtTkM7i3NJzFGr1OOjaIqouuyqMfKGMgY=` |
| VerifyPrice item 12 | 1804955 | `UfZuWAUi0x8MHASQAcB0KuAYdhhAhshJNTzAXVzFFhU=` |
| ReportStale item 16 | 1804967 | `afJrRFIa7mMlU2ONoqd0KHD/qDp7S1vOK0YZIJyN3K0=` |
| AddSpot Rawon Pagi Surabaya (Demo) | 1820316 | `3x2FGY6U0QNMuxucYp/n1d90FDEP+V31Ql5yPm2BOVk=` |
| VerifyPrice item 17 | 1820331 | `331thBHbPBIeV+IFAFFSVCU5l8xvzFfUX1Q47QkQEmI=` |
| AddSpot Bakso Malang Kota (Demo) | 1820785 | `btGYibml0JJA81wTQsk5gcBUttoka5ia2NZUeWk854M=` |
| AddSpot Gudeg Pagi Yogyakarta (Demo) | 1836755 | `1/9vyRxR+4vU8b9HCujWa1IjMPc9GPJV26qxzBn5diQ=` |
| VerifyPrice item 23 | 1836764 | `yv5xV/c7kh/lLD1KfdMFEp3Y+dPtHTE6Jg7CSX1UL+Q=` |
| AddSpot Lumpia Semarang (Demo) | 1845031 | `RX2RKq3gGCTpd2jGBacGX2cAoHGnX/zqbC+m9FDR/9A=` |
| VerifyPrice item 26 | 1845041 | `Y1u8hBT7FGnnFUh8dg7+/XEjUfibsYeHa5UI/SeWezo=` |
| UpdatePrice item 25 → v2, votes reset | 1845047 | `Uafy5ZcJEftlNJvxSS2sEgPc8MAkPZ6dBhoLi0dnTmY=` |

### What the chain rejects (rules enforced by the realm, not a ToS)

- **Self-vote:** an item's creator cannot `VerifyPrice` or `ReportStale`
  their own price — caller identity is the runtime-validated
  `cur.Previous().Address()`, not a parameter.
- **Double-vote:** one vote per address per price version; verifying and
  stale-reporting the same version are mutually exclusive. A repeat
  verify aborts with "already verified this price version" (in the video).
- **Stale trust:** `UpdatePrice` (item/spot creator only) bumps the price
  version and resets both vote counts to zero — a changed price must earn
  the community's trust again.
- **Duplicates & junk:** duplicate spot name+area (case-insensitive) and
  duplicate items are rejected; prices must be > 0 whole units with a
  3-letter currency code; string length limits everywhere; all user text
  is escaped via `sanitize.InlineText` / `sanitize.TableCell` before
  `Render` (markdown-injection safe, with a dedicated test).
- **No custody, no admin:** nothing moves coins; nobody can edit or
  delete entries. Worst case is a wrong price, flaggable in one tx.
  Sybil resistance is economic: stale reports (−15) outweigh
  verifications (+10), so a small honest minority can flag a gamed price.

### How freshness is computed

```
freshness(item) = 10 × verifications − 15 × stale reports + recency bonus
recency bonus   = +10 if price version < 10,000 blocks old
                  +5  if < 50,000 blocks, +2 if < 200,000, else 0
spot score      = sum of its items' freshness
```

So a price verified by two neighbours today outranks a month-old
unverified one, and one stale report cancels 1.5 verifications. Try the
calculator on the judge path.

## Retention roadmap (3–6 months, ambitious not promised)

- **Month 1:** mainnet deployment under a registered namespace; 50+ real
  spots across a few Indonesian cities with first community verifiers;
  minor-unit prices; area pages in `Render`.
- **Month 2:** lightweight map/list web client reading realm state and
  `chain.Emit` events; photo links per spot; "price changed" feed.
- **Month 3:** first retention checkpoint — monthly releases, ~50 unique
  addresses, ~500 direct transactions, ~20 MAU, 2 public updates/month.
- **Months 4–6:** spot-owner claims, verifier reputation from lifetime
  accuracy, other realms embedding TavernTable prices; scale toward
  ~100 unique addresses, ~1,500 transactions, ~50 MAU.

Full details, API table, local run and deploy instructions: [README.md](README.md).
