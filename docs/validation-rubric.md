# Validation Rubric — 5-Gate Validator, Evidence Ladder, Web2 Coverage Gates

A scoring layer that sits on top of the hunting workflow. Its job is to stop weak candidates from becoming reports. Score every Web2/API candidate with the five gates, check the evidence ladder, and let the decision bands — not optimism — decide what ships.

Two standing rules:

- **CRITICAL requires an executed reproduction.** Without one, severity caps at HIGH.
- **Evidence is produced only in a local sandbox** with synthetic data and stubs. Never run payloads against live third-party systems.

---

## 1. The 5-gate validator (100 points)

| Gate | Weight | Pass (evidence in code) | Fail (0) |
| :--- | ---: | :--- | :--- |
| **V1 Reachability & entry point** | 20 | Wired to a live HTTP route, GraphQL resolver, server action, webhook receiver, or queue consumer an actor can reach | Dead code, unexported helper, test-only utility, unexposed admin CLI |
| **V2 Full-stack guard absence** | 25 | Verified across global middleware → route decorator → controller → service → ORM/DB schema that no guard blocks the path | An unread upstream layer, or a layer containing a blocking check |
| **V3 Broken invariant & impact** | 25 | Breaks a concrete security/business invariant (cross-tenant read/write, unauthorised balance/state mutation, privilege escalation) | Style/lint issue or minor defect with no impact on confidentiality, financial state, or access control |
| **V4 Step-by-step state trace** | 15 | Complete line-by-line variable trace, or a local test demonstrating state corruption with no guessing. **15 = executed local reproduction (E3/E4); max 8 = complete static trace only; max 5 = partial trace** | Gaps in the trace, unread function hops, or dependence on input types the runtime parser would never accept |
| **V5 Fix-inversion proof** | 15 | A patch at the root cause makes the V4 test/trace fail safely. **15 = executed, flips fail → safe; max 10 = argued against the invariant without running; 0 = generic advice** | Generic recommendation that doesn't sever the vulnerable path at the identified line |

### Decision bands

| Total score | Status | May enter a report? |
| :---: | :--- | :--- |
| ≥ 85 | `CONFIRMED_VALID` | Yes, as a finding — only if the §2 evidence checklist is complete |
| 60–84 | `HOLD_NEEDS_CONTEXT` | Only as a verification checklist item, not a finding |
| < 60 | `DISMISSED_FALSE_POSITIVE` | No (optionally: appendix + reason) |

A score ≥ 85 with incomplete evidence **drops** to `HOLD_NEEDS_CONTEXT`. A score is only valid if the evidence behind it exists.

### Auto-reject — straight to `DISMISSED_FALSE_POSITIVE` at any score

1. **Upstream schema rejection** — the input is already rejected before business logic by a schema validator (Zod/Joi/Pydantic/class-validator) or GraphQL scalar typing.
2. **Implicit ORM / RLS tenant scoping** — the DB connection enforces row-level security, or a global ORM client extension auto-adds `tenant_id` from the session. **Exception:** do NOT auto-reject when the vulnerable path uses a service role, a `BYPASSRLS` role, a raw SQL connection, or an explicit extension opt-out — note the bypass and keep scoring.
3. **Compensating database constraint** — the schema enforces a `UNIQUE INDEX`, `FOREIGN KEY`, or `CHECK (balance >= 0)` that rolls the transaction back on violation. The constraint must cover the exact invariant violated (a `UNIQUE` index does not stop concurrent partial refunds that each pass individually; an aggregate `CHECK` or a row lock does).
4. **Benign idempotent side effect** — concurrency/replay only touches a non-sensitive `updated_at` timestamp or a read-only cache warm-up.

Read the guard layers first (global middleware, ORM extensions, RLS, DB constraints) before ever claiming "no auth".

---

## 2. Evidence ladder E0–E4 + decision procedure

### Candidate lifecycle

| State | Meaning |
| :--- | :--- |
| `HYPOTHESIS` | Pattern/heuristic hit only. Nothing proven. Not a candidate. |
| `CANDIDATE` | Complete `Source → Hops → Sink` trace exists. Not yet validated. Not a finding. |
| `CONFIRMED_VALID` | Passed the validator: 0 auto-rejects, score ≥ 85, evidence complete. |
| `HOLD_NEEDS_CONTEXT` | Plausible, but an unread guard/schema/external component, or incomplete evidence. |
| `DISMISSED_FALSE_POSITIVE` | Auto-reject triggered, unreachable, or score < 60. |

A pattern hit is not a candidate. A candidate is not a finding. "Probably / likely" is never evidence.

### Evidence item types (each item: `type`, `location` file:line or command, `statement`, `method` static/executed/reasoned)

| Type | Counts | Does not count |
| :--- | :--- | :--- |
| `reachability` | file:line where the route/resolver/action/webhook/consumer is registered and actor-reachable | A function merely existing; dead/unexported code |
| `guard_absence` | Every guard checked, each with file:line + result: global middleware, router, controller, schema validation, ORM extension/RLS, DB constraints (max 2 hops) | "No decorator visible"; reading only the handler |
| `impact` | The exact invariant broken + the concrete data/state affected, matched to the severity matrix | Generic statements like "could lead to data leak" |
| `reproduction` | A test executed in a sandbox: command + observed output (patterns A–D in §5, or a finding-specific test) | A test that is only described; a test against a live third-party system |
| `fix_inversion` | Patch + the same test flipping fail → safe (`executed`), or an argument against the invariant (`reasoned`) | Generic recommendations |

### Evidence levels

| Level | Meaning |
| :--- | :--- |
| E0 | Pattern hit only |
| E1 | Trace read, guards not fully read |
| E2 | Trace read + every guard on the path read (reachability, guard_absence, impact documented) |
| E3 | E2 + reproduction of the extracted logic, executed in an isolated harness |
| E4 | E2 + reproduction using the repo's own handler/test suite locally (with the owner's authorisation) |

Rules: `CONFIRMED_VALID` needs at least E2. `CRITICAL` needs E3/E4 with an executed reproduction; otherwise severity caps at `HIGH`. E0/E1 can never be confirmed.

### Decision procedure

```text
if any auto-reject condition (§1)            -> DISMISSED
elif V1 == 0 (unreachable)                   -> DISMISSED
elif total < 60                              -> DISMISSED
elif total >= 85
     and evidence has reachability + guard_absence + impact
     and evidence level in {E2, E3, E4}
     and claims are backed (V4 > 8  -> executed reproduction required;
                            V5 > 10 -> executed fix-inversion required;
                            V5 > 0  -> a fix_inversion item must exist)
                                             -> CONFIRMED_VALID
else                                         -> HOLD_NEEDS_CONTEXT (record missing_evidence)
severity cap: CRITICAL without executed reproduction -> HIGH
```

If the proof needs something you cannot run, record it in `missing_evidence` and stay at `HOLD_NEEDS_CONTEXT` — never promote to a finding because the score looks high.

---

## 3. The 15 Web2 coverage gates

One mandatory invariant per gate; breaking the invariant makes a *candidate* (it still has to pass §1 + §2 before it is a finding). CWE and OWASP ASVS chapter references are starting points, not authority — cite standards only at the granularity you have verified, and never invent requirement numbers.

**How to apply by target type:**

- **Source-available target** (you hold the repo): full scoring — trace `Source → Hops → Sink`, read every guard layer, prove with the §5 harnesses.
- **Black-box target**: checklist-only transfer — each gate's invariant becomes an API/UI test-case generator (two accounts, two tenants, request replay, boundary values), with no source trace and no `guard_absence` claims from source. The evidence level follows what can actually be proven from outside; do not borrow V2/V4 scores as if the source had been read.

| # | Gate | Mandatory invariant (one line) | CWE | ASVS |
| :---: | :--- | :--- | :--- | :---: |
| 1 | Attack surface & config | Every non-public endpoint sits behind an authenticated router with explicit origin/method restrictions (no exposed internal/debug routes, no CORS origin reflection with credentials) | 306, 942, 200 | V13 |
| 2 | Auth & session lifecycle | Every credential or privilege mutation immediately invalidates active session tokens or bumps `token_version` | 287, 384 | V6, V7 |
| 3 | Multi-tenancy & BOLA/BFLA | Every `SELECT/UPDATE/DELETE` on a tenant-scoped model binds `tenant_id` from the authenticated session context — including bulk ops (ownership checked on ALL items, not just the first) and async export jobs | 639, 285 | V8 |
| 4 | Business logic & precision math | `sum(line_items) - discount + tax == total_payable` in integer minor units or strict `Decimal`, with `quantity > 0` (no floats, no floor that zeroes a fee, no negative/fractional quantities) | 682 | V2 |
| 5 | Payment gateway & webhooks | An order transitions to `PAID` only if `HMAC(rawBody)` is valid, `event_id` was never processed, `currency` matches, and `amount >= order.total` | 345, 294, 837 | V4, V11 |
| 6 | Post-transaction refunds & ledger | `SUM(refunds.amount) <= order.captured_amount` enforced inside an atomic DB transaction with monotonic state transitions (row lock / atomic conditional update) | 362, 372, 837 | V2 |
| 7 | Background workers & queues | Every state-changing job enforces an `idempotency_key` and re-verifies current DB state inside a transaction/lock (never trusts stale payload attributes) | 367, 837 | V15 |
| 8 | Server actions & full-stack RPC | Every server action / RPC procedure authenticates the caller independently, validates input against a schema, and returns DTOs free of secrets | 306, 200, 285 | V4, V8 |
| 9 | Embedded AI / RAG & vector isolation | Every vector retrieval query enforces a hard metadata filter `tenant_id == session.tenant_id`, and every AI tool/function call verifies the caller's authorisation | 639, 285 | V8, V14 |
| 10 | Exceptional conditions & fail-open | All security, quota, and billing checks fail closed on exception; multi-step mutations have idempotent compensating rollbacks | 755 | V16 |
| 11 | OAuth/OIDC linking & token claims | Account linking requires `email_verified == true` on both sides or explicit re-authentication; the JWT verifier pins the allowed algorithm, `iss`, and `aud` | 287 | V10, V9 |
| 12 | GraphQL nested resolvers & batching | Every nested field resolver and DataLoader key forwards + enforces the authenticated `tenant_id`; cost/depth limits apply per operation (aliasing/batching cannot bypass quota) | 639, 770 | V4, V8 |
| 13 | Outbound webhooks & SSRF | The outbound HTTP client restricts scheme to `https`, resolves DNS once, and blocks loopback/link-local/private ranges at socket level | 918 | V1 |
| 14 | Mass assignment & privileged field injection | The persistence layer accepts fields only from an explicit DTO allowlist (strict schema); role, tenant, ownership, verification, and money columns are never taken from request input; the target row is bound to the caller's tenant/owner | 915, 639 | V2, V8 |
| 15 | Unsafe sinks, secrets & supply chain | No request-controlled string reaches a SQL/command/path/deserialiser sink except via parameterisation or an allowlist; no live credentials in source; dependencies pinned and covered by an integrity-hashed lockfile | 89, 78, 22, 502, 798, 829 | V1, V13 |

Gate 15 note: an obvious placeholder secret (`EXAMPLE`, `changeme`, `test`, `xxxx`) or one sitting in a test fixture = dismiss; a secret finding needs a plausible live format plus reachable use.

---

## 4. Citation discipline

1. Cite ASVS at **chapter level** unless you have read the exact requirement text in the official list. Never invent a requirement number.
2. Distinguish verified sources from secondary ones; if a standard cannot be verified, write **"not verified"** in the report — do not guess.
3. CWE: do not cite IDs MITRE marks as categories rather than weaknesses (e.g. CWE-16, CWE-840); map through the resulting behaviour instead. For session/token lifecycle flaws prefer CWE-287 or CWE-384.
4. Refresh your source register when new VRT/CWE/ASVS/OWASP versions ship, or quarterly, and before publishing any report that cites a standard's version.

---

## 5. Local test-harness patterns A–D (essential shapes)

All patterns: extract the logic into an isolated harness with in-memory mock state, run the vulnerable scenario **and** its fixed version in the same test — the fixed version flipping to safe doubles as the fix-inversion material (V5). This is the Web2 counterpart of a fork PoC.

### Pattern A — Concurrency barrier (Gates 5, 6, 7) · TypeScript/Vitest

Shape: a mock repository with async delays on read and write (simulating the race window), a vulnerable check-then-write service with no lock, then two parallel calls via `Promise.all`; assert the invariant breaks.

```typescript
// repo.order = { paidAmount: 10000, refundedAmount: 0, status: 'PAID' }
// findById: await delay(10ms); return {...order}          // read window
// recordRefund: await delay(10ms); refundedAmount += amt  // write without lock
async function processRefundVuln(repo, id, amount) {
  const o = await repo.findById(id);
  if (o.refundedAmount + amount > o.paidAmount) throw new Error('exceeds');
  await repo.recordRefund(id, amount);
}
await Promise.all([processRefundVuln(repo, id, 10000), processRefundVuln(repo, id, 10000)]);
expect(repo.order.refundedAmount).toBe(20000); // 20000 > 10000 -> invariant broken
```

The fix: a row lock (`SELECT ... FOR UPDATE`) or an atomic conditional update inside a transaction — the same test must end with the second call rejected.

### Pattern B — Boundary, precision & currency matrix (Gate 4) · TypeScript/Vitest

Shape: a vulnerable calculator (IEEE-754 float + `Math.floor` on the fee) vs. a fixed one (integer basis points + `Math.ceil`, quantity must be a positive integer), run over a boundary-value matrix.

```typescript
// vuln: fee = Math.floor(subtotal * 0.029)  -> micro-fee truncated to 0
calculateTotalVuln(10000, 0.001); // fractional qty passes: subtotal 10, fee 0
// fixed: non-integer/<=0 qty -> throw; fee = Math.ceil(subtotal * 290 / 10000) > 0
expect(() => calculateTotalFixed(10000, 0.001)).toThrow();
expect(calculateTotalFixed(30, 1).platformFee).toBeGreaterThan(0);
```

Mandatory matrix cases: quantity 0 / negative / fractional, micro amounts (fee floored to 0), and currency/unit mismatches.

### Pattern C — Cross-tenant context swap (Gates 3, 8, 9, 12) · Python/Pytest

Shape: a two-tenant fixture, a `SessionContext` belonging to tenant B, a vulnerable function that filters only on a query parameter vs. a fixed one that also binds `tenant_id` from the session; assert leakage, then isolation. The pack example uses RAG retrieval; the same shape applies to ordinary BOLA queries and DataLoader keys.

```python
chunks = [
  {"id": "vec_1", "tenant_id": "tenant_A", "topic": "payroll", "text": "Executive salary ledger"},
  {"id": "vec_2", "tenant_id": "tenant_B", "topic": "payroll", "text": "Tenant B public policy"},
]
session_b = SessionContext(user_id="usr_b", tenant_id="tenant_B")
leaked = vulnerable_retrieve(chunks, session_b, "payroll")   # filters on topic only
assert any(c["tenant_id"] == "tenant_A" for c in leaked)     # invariant broken
safe = fixed_retrieve(chunks, session_b, "payroll")          # + tenant_id == session filter
assert all(c["tenant_id"] == "tenant_B" for c in safe)       # fix-inversion passes
```

### Pattern D — Webhook replay, amount/currency & raw-body HMAC (Gate 5) · TypeScript/Vitest

Shape: three checks in one harness — (1) HMAC is verified over the exact raw bytes the provider signed, not re-serialised JSON; (2) a vulnerable handler that records no `event.id` and checks no order/amount/currency; (3) a fixed handler with a processed-event set + match checks.

```typescript
signRaw(raw) = createHmac('sha256', secret).update(raw).digest('hex')
verifyRaw(raw, sig): timingSafeEqual(Buffer.from(signRaw(raw)), Buffer.from(sig)) // over rawBody
verifyReserialized(raw, sig) = verifyRaw(JSON.stringify(JSON.parse(raw)), sig)   // BUG: false for a validly signed body
// vuln handler: processEvent twice with the same event -> walletBalance credited 2x (10000)
// fixed handler: event.id already seen -> throw; currency != order.currency -> throw;
//                amountPaid < order.total -> throw; orderId mismatch -> throw; balance stays 5000
```

For Gate 13 (SSRF), use the same pattern with a stubbed HTTP client: call with an internal address and observe the stub being invoked — never make a real network call.
