# blake3_ada

[![CI](https://github.com/b-erdem/blake3_ada/actions/workflows/ci.yml/badge.svg)](https://github.com/b-erdem/blake3_ada/actions/workflows/ci.yml) [![License: GPL-3.0-only / commercial](https://img.shields.io/badge/license-GPL--3.0--only%20%7C%20commercial-blue.svg)](COMMERCIAL-LICENSE.md) [![SPARK: 482/482 proved](https://img.shields.io/badge/SPARK%20proof-482%2F482%20VCs%2C%200%20assume-brightgreen.svg)](SECURITY.md)

A BLAKE3 hash implementation for Ada 2022, formally verified with
[SPARK](https://www.adacore.com/about-spark).

Implements the [C2SP BLAKE3 specification](https://github.com/BLAKE3-team/BLAKE3-specs/)
in all three modes (hash, keyed hash, key derivation), with the compression
function, G function, byte conversions, and CV-stack Merkle assembly proved
**100% type-safe at SPARK level 2**.

## Key properties

- **Formally verified** — 482 proof obligations, 0 unproved
- **Three modes**: `Hash`, `Keyed_Hash`, `Derive_Key`
- **Incremental API**: `Init` / `Update` / `Final`
- **Extensible output** — any length from 1 to 2⁶⁴ bytes per call
- **No heap allocation** — `pragma Pure`, stack-only
- **Zero dependencies** — Ada standard library only
- **18 official C2SP test vectors pass** — all three modes, sizes 0 .. 8192
  bytes, plus extended-output and incremental tests

## Status

| Property | Status |
|---|---|
| Type safety (overflow, range, bounds) | ✅ Proved (SPARK level 2, 482/482 VCs) |
| Functional correctness vs C2SP spec | ✅ Tested against 18 official vectors |
| Constant-time execution | ✅ Empirically verified (`BLAKE3.Hash`, Welch *t* = 0.79, cache-CT byte-identical) |
| FIPS validation | ⚠️ N/A — BLAKE3 is not a FIPS-approved hash. Use only outside FIPS contexts |

## Installation

```bash
alr with blake3~1.0.1
```

## Quick start

### One-shot hash

```ada
with BLAKE3;

procedure Demo is
   Data   : constant BLAKE3.Byte_Array (0 .. 4) := [104, 101, 108, 108, 111];
   Digest : BLAKE3.Byte_Array (0 .. 31);
begin
   BLAKE3.Hash (Data, Digest);
end Demo;
```

### Keyed hash (MAC)

```ada
Key : constant BLAKE3.Byte_Array_32 := ...;
BLAKE3.Keyed_Hash (Key, Data, Digest);
```

### Key derivation

```ada
BLAKE3.Derive_Key (Context  => "myapp 2026 file-encryption",
                   Material => Master_Secret,
                   Result   => Subkey);
```

### Incremental

```ada
H : BLAKE3.Hasher;
BLAKE3.Init (H);
BLAKE3.Update (H, First_Chunk);
BLAKE3.Update (H, Second_Chunk);
BLAKE3.Final (H, Digest);
```

## Building & testing

```bash
alr build
cd tests && alr build && ./obj/test_blake3
```

## Formal verification

```bash
alr exec -- gnatprove -P blake3_ada.gpr -j0 --level=2
```

Expected: 482/482 checks proved, 0 unproved, **zero `pragma Assume`**.
The former assumption about the chaining-value stack depth is now a
machine-checked theorem: a ghost popcount model proves the stack holds
at most one CV per set bit of the chunk counter, and `Update`'s
precondition enforces BLAKE3's 2**64-byte input cap explicitly
(`Chunks_Processed (Self) <= Max_Total_Chunks`). See
[SECURITY.md](SECURITY.md).

## License

Dual-licensed:

- **GPL-3.0-only** — see [LICENSE](LICENSE). Free for open-source use;
  distributed derivative works must be GPL-licensed too.
- **Commercial license** for proprietary/closed-source products —
  see [COMMERCIAL-LICENSE.md](COMMERCIAL-LICENSE.md) or contact
  <brserdem@proton.me>.
