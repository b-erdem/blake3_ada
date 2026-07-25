# Security Policy & Threat Model

## Reporting Vulnerabilities

Report security issues privately via GitHub Security Advisories or email
`brserdem@proton.me`. Do not open public issues for vulnerabilities.

Disclosure SLA: acknowledgement within 7 days, fix or mitigation within 90
days for high-severity issues.

## Supported Versions

| Version | Supported |
|---|---|
| 1.x | ✅ |

## Threat Model

`blake3_ada` is a hash / keyed-hash / key-derivation library. Inputs are
treated as adversarial; the API is designed to safely handle any byte
sequence.

### What SPARK proves (level 2)

All 408 proof obligations are discharged, guaranteeing **absence of**:

| Class | Coverage |
|---|---|
| Buffer overflows | Array index checks on every block, chunk, and output |
| Integer overflows | Modular `Word`/U64 arithmetic, no signed wrap |
| Range violations | Subtype checks on rotation amounts, schedule indices |
| Uninitialized reads | Flow analysis on Hasher state and CV stack |
| Stack overflow | CV stack depth bounded by `Max_Chain_Stack = 54` |

These guarantees hold for **all possible inputs** — not just tested ones.

### Chaining-value stack bound: proved (formerly a `pragma Assume`)

Earlier releases carried one `pragma Assume` after the merge-up loop in
`Add_Chunk_CV` (`Self.CV_Stack_Len < Max_Chain_Stack`). As of 2026-07-07
this is a machine-checked theorem, and the library contains **zero**
`pragma Assume`:

- a ghost popcount model (`Popcount_Below` in `blake3.ads`, plus four
  recursive lemmas in `blake3.adb`) proves the structural invariant
  that the CV stack holds at most one chaining value per set bit of
  the completed-chunk counter (`Well_Formed` in the public spec);
- the merge loop is proved against that model (one value-recursion
  unfold per popped level);
- BLAKE3's 2⁶⁴-byte input cap (C2SP spec §2.1) is now an explicit,
  tool-checked precondition of `Update`
  (`Chunks_Processed (Self) <= Max_Total_Chunks`) rather than a
  documentation-level assumption, so the popcount bound (≤ 54) holds
  by construction for every caller that passes the precondition.

Callers of the incremental API therefore inherit the input cap as a
proof obligation, which is exactly where the BLAKE3 specification
places it.

### Out of scope

#### Constant-time execution

**Static analysis**: see [CT_AUDIT.md](CT_AUDIT.md). All branches in the
public API are public-data-dependent (chunk state machine driven by input
length, message-schedule indexed by round counter). Constant-time by
structure.

**Empirical verification** with [ct_harness](../ct_harness):

| Test | Class A | Class B | Iterations | Welch t | Verdict |
|---|---|---|---|---|---|
| `BLAKE3.Hash` | fixed 256 B | random 256 B | 100 000 | 0.79 | PASS |

The mean of 1.25 µs differed by 0.7 % between classes; within
measurement noise.

**Cache-CT**: audited statically and verified empirically.

| Cache level | Class A | Class B | Δ |
|---|---|---|---|
| D1 misses | 30 583 | 30 573 | -10 (0.033 %) |
| LLd misses | 18 095 | 18 095 | **0** |

50 000 iterations of `BLAKE3.Hash` per class under cachegrind 3.22.
LLd byte-identical. **Verdict**: cache-CT.

**Out of scope:**
- Hardware side channels (power, EM).

#### Cryptographic suitability

BLAKE3 is **not** a FIPS-approved hash function. If your context requires
FIPS approval, use [sha3_ada](../sha3_ada) (FIPS 202) instead.

#### Misuse of the public API

- `Final` is destructive: calling it twice on the same `Hasher` yields the
  same output the second time but the state is in a finalised mode. The API
  doesn't prevent this.
- The library does not zeroise the `Hasher` on destruction. If your threat
  model requires post-use erasure, do it explicitly.

### Runtime hardening

The library GPR enables:
- `-gnato` — overflow checks (defense-in-depth beyond SPARK proofs)
- `-gnatVa` — validity checks on all parameters
- `-fstack-usage` — emits per-function `.su` files (no runtime cost)
  for use with `scripts/stack_summary.sh`.

### Stack budget

Per-function frame sizes (GNAT 15.2, x86_64 macOS, `-O2`), top entries:

| Function          | Frame | Notes                            |
|-------------------|------:|----------------------------------|
| Init_Derive_Key   | 2 032 | one-shot derive-key entry        |
| Keyed_Hash        | 1 984 | one-shot keyed-hash entry        |
| Hash, Derive_Key  | 1 936 | one-shot entries                 |
| Final             |   416 |                                  |
| Update            |   352 |                                  |
| Chunk_State_Update|   176 |                                  |

Worst-case call chain: one-shot API → Update → Chunk_State_Update →
Compress ≈ **2.5 KB**. Run `scripts/stack_summary.sh .` after
`alr build` to regenerate the table.

## Known limitations

- **No SIMD acceleration.** Pure scalar Ada implementation; ~10× slower than
  optimised C BLAKE3 reference. Acceptable for embedded / safety-critical
  use, not for high-throughput data processing.
- **Single-threaded.** The Merkle structure is parallelisable in principle;
  this implementation does not exploit it.
- **No `pragma Inspection_Point` barriers.** See constant-time note above.
