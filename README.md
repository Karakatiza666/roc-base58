# roc-base58

Base58 encode and decode for Roc, with the Bitcoin alphabet:

```text
123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz
```

| Function | Type | Result |
| --- | --- | --- |
| `Base58.encode` | `List(U8) -> Str` | The bytes as one big-endian number in base 58. Each leading zero byte is one leading `1`. |
| `Base58.decode` | `Str -> Try(List(U8), [InvalidChar(U64), TooLong(U64)])` | The bytes of the text. Each leading `1` is one leading zero byte. A text of more than 1024 UTF-8 bytes gives `TooLong(length)` (each list of at most 749 bytes encodes to at most 1024 bytes). A byte that is not in the alphabet (also whitespace) gives `InvalidChar(index)`, the index of the first such byte in the UTF-8 bytes of the text. |
| `Base58.encode_hash` | `List(U8) -> Try(Str, [WrongLength(U64)])` | The text that roc writes for a 32-byte hash (the name of a package release asset): base58 of the number, with no leading `1`. A leading zero byte gives no `1`, so the text can have fewer than 44 characters. The hash 0 gives `"1"`. A list that is not 32 bytes gives `WrongLength(length)`. From 0.2.0. |
| `Base58.decode_hash` | `Str -> Try(List(U8), [Empty, TooLong(U64), InvalidChar(U64), Overflow, NotCanonical])` | The 32 bytes of the text that roc writes for a hash. The checks, in order: the empty text gives `Empty`; more than 44 UTF-8 bytes gives `TooLong(length)`; a byte that is not in the alphabet gives `InvalidChar(index)`; a number of 2^256 or more gives `Overflow`; a text that is not the `encode_hash` text of its number (a leading `1`) gives `NotCanonical`. From 0.2.0. |

roc reads a hash text as a number, so it also accepts a text with leading `1`s, but it keys its package cache by the text. `decode_hash` accepts only the one text that roc writes. `encode` and `decode` give one `1` for each zero byte (standard base58), so for a hash with a leading zero byte they do not give the roc text:

| Hash (hex) | `encode` | `encode_hash` |
| --- | --- | --- |
| `00bf460b...0851044` | `13vAUWAXKSUvBxELd63BG4FjmGjgrJoHscu2GVFQTHhu` (44) | `3vAUWAXKSUvBxELd63BG4FjmGjgrJoHscu2GVFQTHhu` (43) |
| `00006a30...eb4453b` | `11NH5EiEz8BWQmpwjqFRaZKMPAoQ3XW4qHrvYnKRhLE` (43) | `NH5EiEz8BWQmpwjqFRaZKMPAoQ3XW4qHrvYnKRhLE` (41) |
| 32 zero bytes | 32 `1`s | `1` |

`roc unbundle` also refuses a file name of fewer than 32 characters (a hash below 58^31, about 1 hash in 2^74). `decode_hash` does not check this length: it reads each text that the roc encoder can write.

## Usage

Add the release to the header of your app, package or platform:

```roc
b58: "https://github.com/Karakatiza666/roc-base58/releases/download/0.2.0/Et5PLHREoFdP2utHnW6UKQUo9F1bfcNZKj6AeP5wTAGP.tar.zst",
```

Then:

```roc
import b58.Base58

expect Base58.encode([0, 0, 1]) == "112"
expect Base58.decode("2g") == Ok([0x61])
expect Base58.decode("2l") == Err(InvalidChar(1))
expect Base58.encode_hash(List.repeat(0, 32)) == Ok("1")
expect Base58.decode_hash("11") == Err(NotCanonical)
```

## Tests

| Layer | Files | Tool |
| --- | --- | --- |
| L0 | `tests/*.roc` | `roc test` |
| L1 | `fuzz/*.roc` (properties: round trip, leading `1`s, canonical text, decode never crashes, the hash text) | [roc-fuzz](https://github.com/lukewilliamboswell/roc-fuzz) 0.7.0 |

`scripts/test.sh [ROC [FUZZ_ROC]]` runs `roc check`, `roc fmt --check`, the L0 tests and the L1 targets. Use the nightly in `.roc-version`. CI (`.github/workflows/ci.yml`) runs the same checks on that nightly.

`tests/bitcoin_vectors.roc` has the test vectors of Bitcoin Core (MIT license, see the file). `tests/hash.roc` tests `encode_hash` and `decode_hash` with real roc hash texts (0, 1 and 2 leading zero bytes). `tests/roc_hashes.roc` has the BLAKE3 digests of Roc package release assets and their base58 names. `scripts/blake3-vectors.sh` computes them again.

## Release

`.github/workflows/release.yml` makes a release with [roc-lang/release-package](https://github.com/roc-lang/release-package): `gh workflow run release.yml --ref main -f release_version=X.Y.Z`. The tag is `X.Y.Z` with no prefix, and the one package asset is `<hash>.tar.zst` from `roc bundle`.

## License

UPL-1.0, see `LICENSE`.
