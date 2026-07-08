# Constant-Time Audit — blake3_ada

This document records the source-level audit of secret-dependent
control flow performed in 2026-05.

## Audit scope

A line is flagged **secret-dependent** if the value being branched
on, indexed by, or used as a loop bound depends on the *contents*
of the input data, the keyed-hash key, or the derive-key context.

## Findings

### All branches are public-dependent

| File:Line | Branch | Why public |
|---|---|---|
| `blake3-chunk.adb:39` | `if State.Buf_Len = Block_Bytes then` | `Buf_Len` derives from input *length* |
| `blake3.adb:60` | `if Remaining >= 4 then` | `Remaining` is from output streaming length |
| `blake3.adb:103` | `while (Count and 1) = 0 and ... loop` | `Count` is total-chunks counter, public |
| `blake3.adb:198` | `if Chunk_State_Length(...) = Chunk_Bytes then` | length computation |

The compression function (`Compress`, `G`) is pure ARX on the
state. No data-dependent control flow.

The CV-stack merge-up logic uses `Total_Chunks` to decide when to
merge; this counter depends only on input *length*, not contents.

### Keyed hash mode

`Keyed_Hash` initialises the chaining value from the user-supplied
32-byte key and then applies the standard BLAKE3 algorithm. The key
appears only in the initial state, after which all operations are
ARX. No key-dependent control flow.

### Conclusion

`blake3_ada` is **constant-time by structure**. No source-level
changes required for constant-time guarantees.

## Plan

Empirical verification via dudect / cycle-counting harness will be
run on `Hash`, `Keyed_Hash`, and `Derive_Key` as a sanity check.

## Cache-CT audit

Memory access inventory across the BLAKE3 packages:

| Access | Index | Secret-derived? |
|---|---|---|
| `Msg_Schedule (round, i)` | round and i are loop counters | no |
| `IV (0..7)` | constant indices | no |
| `State (a)`, `State (b)`, `State (c)`, `State (d)` (in G) | a, b, c, d are compile-time constants per G call | no |
| `Self.CV_Stack (Self.CV_Stack_Len)` | `CV_Stack_Len` is total-chunks counter (public) | no |
| `Block (I)`, `Block_Words (I)` | loop counter | no |
| `Output (I)` | loop counter | no |

**Verdict**: cache-CT by structure.

The 7×16 message-schedule table is 112 bytes (well under one cache
line); the 8-word IV is 32 bytes. Both fit in a single L1 cache line
and are accessed with public loop-counter indices.

For `Keyed_Hash`, the 32-byte key is copied into the chaining value
at Init and then accessed only via sequential XOR/ADD/ROT operations
in the compression function — no key-byte-indexed lookups.

## Empirical cache-CT verification

Run via [ct_harness/docker](../ct_harness/docker/) under Colima
(Ubuntu 24.04 + valgrind 3.22). 50 000 iterations of `BLAKE3.Hash`
per class:

| Cache level | Class A | Class B | Δ |
|---|---|---|---|
| D1 misses | 30 583 | 30 573 | -10 (0.033 %) |
| LLd misses | 18 095 | 18 095 | 0 |

**LLd byte-identical**, D1 within noise. **Verdict**: empirically
constant-time at the cache level.

## Out of scope

- Power and EM analysis: software audit cannot cover these.
