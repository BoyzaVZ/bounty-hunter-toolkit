# Scope Notes — <target>

## Program facts

- Program / platform:
- Scope (primary assets — loss-of-funds tier):
- Scope (secondary assets):
- Out of scope (verbatim):
- Severity matrix / payout table:
- Max realistic payout: `min(10% × TVL, program cap)` = $
- Kill-signal score: __/10 → GO / SKIP

## Phase 0 gate

- [ ] Out-of-scope list read literally
- [ ] Privileged-actor classes identified and parked: <list, or "none">
- [ ] Real bounty confirmed (not just a disclosure address)
- [ ] Dedup done: issues/PRs · advisories · post-mortems · audits · changelog
- [ ] Deployed version pinned (commit / contract addresses / block):

## On-chain / live confirmation

- Owner / admin: EOA or contract? Signers / timelock:
- TVL cross-checked via token holdings (not spot RPC): $
- Reachable entry points confirmed live:

## STATE block

```
STATE @ <target> <HH:MM>
findings: <proven + candidates + tier>
invariants: <what must hold>
tested-safe: <vector -> why it failed>
untouched: <not yet covered>
next: <3 moves>
```

## Lessons

<!-- One line per failed attempt: what broke, what changed. Minimum 3 iterations
     per vector before moving on. -->
