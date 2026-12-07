# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.1] - 2026-12-07

- Fail the known-answer runner on digest mismatches.
- Remove the prebuilt test executable from the source distribution.

## [1.0.0] - 2026-05-06

First stable release. The public API contract is now stable; future
1.x releases will preserve backward compatibility per SemVer.

This release rolls up the v0.2.0 entry below. Net additions vs.
v0.1.0:

- `gnatprove --level=2` in CI (408/408 obligations discharged at
  level 2; v0.1.0 documented level 1 only).
- `-fstack-usage` GPR switch + `scripts/stack_summary.sh`. Worst-
  case stack ~2.5 KB documented in SECURITY.md.

### Changed
- `tests/test_blake3.gpr`: dropped the `SDK_Type` scenario variable.
  The `-L` to the macOS Command Line Tools SDK is now emitted
  unconditionally; on Linux the directory is harmless (the linker
  silently ignores nonexistent `-L` paths). Override with
  `-XSDK_LIB=/path` if needed. Matches the sha2_ada test gpr style.

### Stale-doc cleanup
- README and SECURITY.md updated from "level 1" to "level 2" to
  match what CI has been running since v0.2.0.
- README "Constant-time" row updated from ❌ to ✅ (empirical
  verification was already documented in SECURITY.md and
  CT_AUDIT.md).

### Verified
- 408/408 SPARK level=2 obligations, zero unproved VCs, one
  justified `pragma Assume` (BLAKE3 algorithm-level invariant —
  see SECURITY.md).
- 18 official C2SP test vectors pass.

### No breaking changes from v0.1.0.

## [0.2.0] - 2026-05-06

### Added

- **CI workflow** running build + tests + `gnatprove --level=2` on
  every push/PR.
- **`-fstack-usage`** GPR switch + `scripts/stack_summary.sh`. Stack
  budget now documented in SECURITY.md (worst-case ~2.5 KB through
  one-shot APIs).

### Changed

- CI bumped from gnatprove `--level=1 --no-axiom-guard` to
  `--level=2` (the deprecated --no-axiom-guard switch removed).

## [0.1.0] - 2026-05-06

Initial release.

### Added

- **G function** (quarter-round) with C2SP rotation constants 16, 12, 8, 7.
- **Compression function** — 7 rounds, column + diagonal mixing,
  `chaining_value | message_block | counter | block_len | flags` input,
  finalised by XOR-merging the upper and lower halves of the state.
- **Three modes**:
  - `Hash` — unkeyed, standard hash with C2SP IV.
  - `Keyed_Hash` — 32-byte key as initial CV, `KEYED_HASH` flag.
  - `Derive_Key` — two-phase context-then-material derivation.
- **Incremental API** — `Init`, `Init_Keyed`, `Init_Derive_Key`, `Update`,
  `Final`. Supports streaming arbitrary-length input.
- **Extensible output** — any length from 1 byte upward, via counter-based
  re-compression for outputs longer than 64 bytes.
- **CV-stack Merkle assembly** — depth 54 (sufficient for 2⁶⁴ bytes input).
  Merge-up rule (pop and merge when chunk count has trailing zero bit)
  implemented and proved structurally sound.
- **18 official C2SP test vectors** — all three modes, sizes 0..8192 bytes,
  extended-output (131-byte), and incremental (split Update calls).
- **`pragma Pure`** — stateless, no global state, no heap allocation.
- **SPARK level 1 proof** — 408/408 proof obligations discharged
  (CVC5 100% / Trivial). One justified `pragma Assume` for the BLAKE3
  CV-stack depth invariant (see [SECURITY.md](SECURITY.md)). Zero unproved
  VCs.

### Status of out-of-scope items

- Constant-time execution: not empirically verified. See
  [SECURITY.md](SECURITY.md).
- SIMD acceleration: not implemented (scalar Ada only).
- Multi-threaded hashing: not implemented.

[0.1.0]: https://github.com/b-erdem/blake3_ada/releases/tag/v0.1.0
