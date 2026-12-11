# DoraHacks submission draft — TavernTable

> Draft for the Gnome Tavern Hackathon submission form. Replace every
> `<placeholder>` with the real link before submitting. Do not submit
> with placeholders.

## Project name

TavernTable

## Short description (required)

A community menu board on Gno.land: add local food spots and menu
prices, let neighbours verify them on chain, and rank spots by how
fresh their prices are. One realm, no backend, no custody — prices are
data, never money.

## Long description

Local food prices go stale fast and nobody keeps an accountable record
of who checked what, and when. TavernTable turns that record into a
single Gno realm that behaves like a tavern chalkboard the whole
neighbourhood can write on — with every claim signed.

Anyone can add a spot (`AddSpot`) and its menu items with prices
(`AddItem`). Other people verify a price they checked in person
(`VerifyPrice`, one vote per address per price version, never on your
own item) or report it stale (`ReportStale`). When a price changes, the
item or spot creator updates it (`UpdatePrice`); the version bumps and
the votes reset, so the new price has to earn trust again. A freshness
score (10 × verifications − 15 × stale reports + a decaying recency
bonus) ranks spots on the board's front page, served as Markdown by the
realm's own `Render` on gnoweb — no backend, no separate frontend.

The realm holds no coins and has no admin keys, so there is nothing to
steal and nobody who can quietly edit history. Every action emits an
event for future indexers and clients, and all user text is escaped
through the standard markdown sanitizer before rendering. The code is
covered by 15 tests: voting rules, panic cases, price-update resets,
ranking order, freshness decay, and Markdown-injection escaping.

Roadmap: mainnet deployment, seeded real-world spots, a map client
reading realm events, spot-owner claims, and verifier reputation —
shipping monthly toward the retention checkpoints.

## Links

- **GitHub repository (public):** https://github.com/CheynaX/taverntable
- **Live testnet deployment (Onyx):** https://onyx.testnets.gno.land/r/g1l8x45fsm9xml040gze094p04crh4hcxrk06yct/taverntable
- **Demo video:** recorded 11 Dec 2026 (1:49, 1080p, English narration + captions, real testnet actions) — `<placeholder: upload URL, added before submitting>`
- **Realm path:** `gno.land/r/g1l8x45fsm9xml040gze094p04crh4hcxrk06yct/taverntable` (block 1784168, tx `ZPVhqIWqJZNmrlN7/tQoMoKP2GmNJfn5huuwQhTwR7U=`)

## What to try (for judges, 2 minutes)

1. Open the testnet link — the board home shows stats, freshest spots,
   and newest spots, rendered by the realm itself.
2. Click a spot to see its menu, prices, vote counts, and freshness.
3. In the **Actions** tab, call `VerifyPrice` on an item, then reload:
   the score and ranking move. Try verifying twice — the realm rejects
   the second vote.
4. Call `AddSpot` + `AddItem` to pin your own local spot on the board.

## Team

Solo builder (pseudonymous). Payout/KYC details are provided by the
winner through the organizer's process if selected.
