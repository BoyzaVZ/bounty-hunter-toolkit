# [Class] in [Contract::function / Endpoint] allows [actor] to [impact] ($X / N users)

## Summary

<!-- 2–3 sentences. What breaks, who can do it, what they get. No "could potentially". -->

## Scope & dedup check

- Program / scope entry this falls under:
- In-scope confirmation (quote the scope line):
- Dedup searched: GitHub issues/PRs ☐ · advisories ☐ · post-mortems ☐ · published audits ☐ · changelog ☐
- Privileged-actor self-test: does this path require an owner/admin key? **No** (if yes, stop — do not submit)
- Deployed version confirmed on-chain / live: ☐ (version / block / date)

## Steps to reproduce

1. <!-- Copy-pasteable. A fresh reader must reach the impact with no extra knowledge. -->
2.
3.

## Proof of concept

<!-- Runnable PoC is mandatory. Smart contracts: a single `forge test` fork run.
     Web2: a local harness test (see validation-rubric patterns A–D). Paste the exact
     command and the observed output. -->

```bash
# command
```

```
# observed output
```

## Impact

- Invariant broken:
- Funds / state / users affected: $X / N users / % of TVL
- Severity per the program's own matrix: Critical / High / Medium — because:

## Validation

- Validator score (validation-rubric.md): V1 __/20 · V2 __/25 · V3 __/25 · V4 __/15 · V5 __/15 → __/100
- Evidence level: E2 / E3 / E4
- Status: CONFIRMED_VALID
- Fix-inversion: patch below flips the PoC from fail → safe ☐

## Evidence

<!-- file:line references for reachability, guard absence, and impact. Screenshots /
     recordings only as supplements to the PoC, never as substitutes. -->

## Recommended fix

<!-- 1–2 sentences, at the root cause, on the identified line. -->
