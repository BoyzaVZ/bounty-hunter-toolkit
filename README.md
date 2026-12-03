# Bounty Hunter Toolkit

A field methodology for smart-contract and Web2 bug-bounty hunting that optimises for one thing: **findings that survive triage**. Every candidate bug runs through a scope-and-dedup gate before any deep work, gets confirmed against the live system, and ships only with a runnable proof of concept — prove it, or drop it.

## Features

- **Pre-dive kill signals** — a 60-second scoring pass that stops you burning hours on targets whose maximum payout can't justify the work.
- **Phase 0 scope + dedup gate** — read the out-of-scope list literally, self-test for admin-key-required paths, and check public disclosures before writing a single line of PoC.
- **Fixed audit order** — smart contracts audited in a 10-class sequence (accounting → access control → incomplete paths → off-by-one → oracle → ERC-4626 → reentrancy → flash loans → signature replay → proxy/upgrade), with grep recipes per class.
- **On-chain confirmation** — no report is written until the vulnerable state is verified against the deployed system, with TVL cross-checked via token holdings rather than spot RPC balances.
- **A 100-point validation rubric** — five gates (reachability, guard absence, broken invariant, state trace, fix-inversion) with hard auto-reject rules and an evidence ladder (E0–E4) that caps severity when proof is thin.
- **Templates** — a bug-report template and a scope-notes template that enforce the workflow.

## Structure

```
docs/
  workflow.md            The end-to-end hunting workflow (kill signals → Phase 0 → audit → PoC → report)
  validation-rubric.md   The 5-gate validator, evidence ladder, 15-gate Web2 coverage checklist
templates/
  bug-report-template.md Submission-ready report skeleton
  scope-notes-template.md  Per-target STATE block and scope notes
scripts/
  class-greps.sh         Grep recipes for the 10 smart-contract audit classes
```

## Usage

1. Start every target with `templates/scope-notes-template.md`; fill in the Phase 0 gate before reading code.
2. Follow `docs/workflow.md` in order. Do not skip to the PoC phase.
3. Score every candidate with `docs/validation-rubric.md`. Below the bar means it is a checklist item, not a finding.
4. Write the submission from `templates/bug-report-template.md`.

## Rules that never bend

- A finding ships only with a runnable PoC. No exceptions.
- If the exploit path requires a privileged key and the program excludes privileged actors, that bug class is dead — stop and pivot.
- Evidence is produced in a local sandbox with synthetic data. Never run payloads against live third-party systems.
- Read **all** sibling functions of anything that looks vulnerable. The unguarded sibling is where the money is.

## License

MIT
