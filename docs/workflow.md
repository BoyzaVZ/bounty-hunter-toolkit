# Hunting Workflow — Smart Contracts & Web2

The deliverable of this workflow is narrow by design: **proven Critical/High findings with a runnable PoC**. Everything else is process waste. Work the phases in order; the early phases exist to kill bad targets cheaply.

## Doctrine

1. A valid bug = reachable path + broken invariant + money impact + realistic preconditions + PoC.
2. "Could potentially…" is not a bug. Prove it or drop it.
3. Golden rule: read **all sibling functions**. If `vote()` has a modifier, check `poke()`, `reset()`, `harvest()`. A missing modifier on a sibling is one of the most reliable Critical patterns there is.
4. Admin-key-required = stop first (Phase 0). Never spend hours on a PoC that triage will auto-reject.

## Step 1 — Pre-dive kill signals (before reading any code)

Skip the target when any of these hold:

- TVL < $500K → payout too small.
- 2+ top-tier audits on this exact version + a simple protocol → surface already picked clean.
- Protocol under ~500 lines with a linear A→B→C flow → surface too thin.
- `max_payout = min(10% × TVL, program_cap)` comes out under ~$10K → skip.

Score the dive (go at ≥ 6/10): TVL > $10M (+2) · top severity pays ≥ $50K (+2) · no top-tier audit of this version yet (+2) · deployed < 30 days (+1) · you have hunted a similar protocol before (+1) · source available with natspec (+1) · upgradeable proxy (+1).

## Step 2 — Phase 0: scope + dedup gate (mandatory, first)

- Read the **out-of-scope list literally**. If the exploit needs `prank(owner)` and the program excludes "admin key / centralisation / governance" issues, that entire bug class is dead. Stop it, pivot to the external-attacker path.
- Self-test: does your draft title read "a compromised owner could…" or "a malicious owner could…"? Yes = needs an admin key = stop.
- Separate **primary** assets (loss of funds = top bounty) from **secondary** (frontend/dApp = low tier). Aim at primary.
- Confirm a real program exists (a `SECURITY.md` plus a listing on a bounty platform). A bare `security@` address with no rewards is a disclosure channel, not a bounty.
- Dedup before diving: GitHub issues/PRs, GitHub advisories, public post-mortems, published audit reports, the changelog. An open PR or post-mortem describing the same bug means do not submit.

## Step 3 — Source acquisition

Pull verified source from the chain explorer API (or the explorer page's embedded source when no API key is available). Keep the exact deployed version — auditing a GitHub `main` branch that differs from deployment is a classic way to waste a day.

## Step 4 — On-chain confirmation (before writing any report)

- Resolve `owner()` and check whether it is an EOA or a contract (`eth_getCode`): empty code = EOA; long bytecode = multisig/timelock. This decides whether privileged-path findings are even plausible.
- **TVL pitfall:** spot RPC balance checks (one or two stablecoins) badly underestimate holdings. Cross-check the address's full token-holdings page on the explorer — that number is authoritative for severity and payout math.
- Confirm the vulnerable code path is actually deployed and reachable in the current version.

## Step 5 — Manual audit: the 10 classes, in order

Audit in this fixed order — it follows observed payout frequency:

1. **Accounting desync** — two values that must stay in sync, where one update path forgets the other (supply vs. balances, shares computed before assets update, early returns that skip accrual). Phantom value lives here.
2. **Access control** — missing modifiers on siblings, existence-vs-ownership confusion (`_requireOwned` checks existence, not ownership), "silent" modifiers that branch instead of reverting, unguarded `initialize()`.
3. **Incomplete paths** — list every state-changing entry (deposit/place/create) and its reverse (withdraw/update/cancel). A forward path whose reverse is missing a check (refund, validation) is a bug.
4. **Off-by-one** — for every `if (A > B)`, ask "what if A == B?" Epoch boundaries, `timestamp == deadline`, `i <= length`, rounding that zeroes a fee.
5. **Oracles** — Chainlink without staleness/positivity checks, Pyth without confidence checks, short-window TWAPs and single-source spot prices (flash-loan manipulable).
6. **ERC-4626** — first-depositor inflation (fix: virtual shares/decimals offset), transfer paths that leave lock records behind.
7. **Reentrancy** — interaction before effect; cross-function and read-only variants; callback surfaces (ERC-777/hooks); transient-storage desync.
8. **Flash loans** — borrow → distort a price the protocol trusts → extract → repay. Target secondary oracles, not a primary Chainlink feed.
9. **Signature replay** — the signed hash must bind nonce + chain ID + contract address. Check every `ecrecover` call site.
10. **Proxy / upgrade** — storage collisions, an implementation that can be initialised directly and then upgraded, `delegatecall` to a user-controlled address.

Bridge addendum (lock–mint designs carry the highest impact): check token whitelisting on deposit/burn, who can call emergency drains and whether a timelock sits behind them, ID replay across chains, and whether the relayer is a single EOA or a validator set.

Grep recipes for each class live in `scripts/class-greps.sh`.

## Step 6 — Static analysis (never rely on it alone)

Run Slither and a build, then hand-prioritise: admin functions → external calls → transfer paths (fee/rebase/non-standard ERC-20 behaviour) → IDs/nonces → rounding direction → modifier coverage. Static tools find candidates; only reading proves them.

## Step 7 — Fork PoC (mandatory)

- One `forge test` run against a fork must prove the finding end-to-end: setup → exploit → assertion on the drained/minted/corrupted state.
- No manual setup steps. If it doesn't run clean from a fresh checkout, it isn't finished.
- A finding without a runnable PoC is dropped, not submitted.

## Step 8 — Validate, then report

Run the candidate through `validation-rubric.md`. Then write the report:

- **Title:** `[Class] in [Contract::function] allows [actor] to [impact] ($X / N users)`
- **Body:** 2–3 sentence summary → copy-paste reproduction steps → PoC code → dollar impact → 1–2 sentence fix.
- Grade severity with the program's own matrix (Critical is usually %-of-TVL based — the same bug pays very differently at $500K vs $500M TVL).
- Multisig > 5 signers + timelock > 48h means a malicious-team claim is weak; don't frame privileged configurations as rug pulls.

## Step 9 — State block + iteration

Keep a per-target STATE block (see `templates/scope-notes-template.md`) and update it as you work. On a failed compile/revert: write a one-line lesson, change the payload, run again — minimum 3 iterations per vector before moving on. If stuck, change function or contract, not goal.

Per-target scaffold:

```
targets/<protocol>/
  scope.md  findings/  evidence/  recon/
```

**The expensive lesson this workflow encodes:** hours have been lost proving an exploit as the contract owner, only to find the program excludes privileged actors. Phase 0 first. PoC later.
