# Decisions

Append only. Newest last. One line each: date — decision — why — who decided.

Decisions D-001 to D-071 from before the playbook retrofit are in `docs/archive/decisions-log.md`.
They still hold unless a line below overturns one.

- 2026-11-30 — The vault playbook (`/Users/kianmalakooti/Documents/RobloxVault`) replaces the in-repo playbook, the nine domain agents and the phase ledger — one source for how to build; the game's idea stays — owner.
- 2026-11-30 — Project moved from `~/Downloads/raid-night` to `~/Code/raid-night`; code stays out of the vault — the vault's rule, and Downloads is not a durable home — Claude, delegated.
- 2026-11-30 — Phase 2 (`preview/phase2`) and its ledger merged into local `main`; work happens on `main`, one agent at a time, no worktrees or stacked pull requests (overturns D-001, D-058, D-067) — the playbook's pipeline is sequential — Claude, delegated.
- 2026-11-30 — The Higgsfield image pipeline, its prompts and generated images removed; assets now come from the sources in playbook note 25 and are tracked in `assets/LEDGER.md` (overturns D-040, D-057's credit plan) — the owner said the assets are not fixed; the licence was never checked — owner and Claude.
- 2026-11-30 — Every feature starts with `passes: false`, including built ones — no feature has playbook evidence yet, and several were never run with two clients or at phone size — Claude, delegated.
- 2026-11-30 — Folder names stay `src/Server`, `src/Client`, `src/Shared` — renaming would churn 649 tests for no gain; the playbook's layout is marked synthesis — Claude, delegated.
