app [main!] { pkg: "../package/main.roc" }

import pkg.Base58

main! = |_args| Ok({})

# Sources of the rules in this file:
# - ROC: the hash text of roc, `src/base58/base58.zig` (encode 39-55, decode
#   59-75) at nightly-2026-11-13-03dce41 and nightly-2026-11-27-f79ae91. The
#   text is base58 of the 32 bytes as one big-endian number, with no leading
#   `1`. The hash 0 is "1". roc reads at most 44 characters.
# - Q658 (Talon DESIGN.md, decided by the user 2026-12-02): one hash has one
#   text, the text that roc writes. A padded text (leading `1`) is refused.
#   Evidence: Talon research/zero-hash/RESULT.md.
# - TW24 proposal: the error tags of encode_hash and decode_hash.

# Test helper: the bytes of hex text (lower case, even length).
hex : Str -> List(U8)
hex = |text| {
	nibble = |c| if (c >= 'a') c - 'a' + 10 else c - '0'
	text.to_utf8().chunks_of(2).map(|pair| nibble(pair.get(0) ?? '0') * 16 + nibble(pair.get(1) ?? '0'))
}

# Real vectors. rocsat 0.0.2: the GitHub asset name and the BLAKE3 of the
# downloaded file (1 zero byte). 4LaiHG: the name that `roc bundle` wrote
# (1 zero byte). NH5EiE: an archive with 2 zero bytes, the name from the roc
# encoder (Talon research/zero-hash/RESULT.md).
rocsat_hex = "00bf460b22e7cba4d50763e85b81f8a287239d735a3cd41f16316641a0851044"

rocsat_name = "3vAUWAXKSUvBxELd63BG4FjmGjgrJoHscu2GVFQTHhu"

one_zero_hex = "00dae20c6ed4040a447857a1636cd99ce3658094ed4d9b377af14618d3c2d787"

one_zero_name = "4LaiHGS8qsmwD2BoCzQ8axZhAknh56U8w6CrYwA28pn"

two_zero_hex = "00006a30039630e110ab39c0a37d2a5efba73078b1c38bfeabbf0e872eb4453b"

two_zero_name = "NH5EiEz8BWQmpwjqFRaZKMPAoQ3XW4qHrvYnKRhLE"

# roc-parser 2.0.0 (no zero byte, 44 characters, tests/roc_hashes.roc)
parser_hex = "5c0e1bdcc3af4d9454007c72e6b1c9d8e1ad80d0f75ba5b467f6560784696d35"

parser_name = "7CLzCK6qUz7zmj6nvBxMEFu11HPwQTnCovKiyWzDSLTW"

all_ff : List(U8)
all_ff = List.repeat(0xFF, 32)

all_ff_name = "JEKNVnkbo3jma5nREBBJCDoXFVeKkD56V3xKrvRmWxFG"

zero : List(U8)
zero = List.repeat(0, 32)

# ROC: a hash with no zero byte is the same text as Base58.encode
expect Base58.encode_hash(hex(parser_hex)) == Ok(parser_name)
expect Base58.decode_hash(parser_name) == Ok(hex(parser_hex))

# ROC: 1 leading zero byte gives no leading `1` (rocsat 0.0.2, 43 characters)
expect Base58.encode_hash(hex(rocsat_hex)) == Ok(rocsat_name)
expect Base58.decode_hash(rocsat_name) == Ok(hex(rocsat_hex))
expect Base58.encode(hex(rocsat_hex)) == "1${rocsat_name}"

# ROC: 1 leading zero byte, the name that roc bundle wrote
expect Base58.encode_hash(hex(one_zero_hex)) == Ok(one_zero_name)
expect Base58.decode_hash(one_zero_name) == Ok(hex(one_zero_hex))

# ROC: 2 leading zero bytes give no leading `1` (41 characters)
expect Base58.encode_hash(hex(two_zero_hex)) == Ok(two_zero_name)
expect Base58.decode_hash(two_zero_name) == Ok(hex(two_zero_hex))
expect two_zero_name.count_utf8_bytes() == 41

# ROC: the all-zero hash is "1", and "1" is the all-zero hash
expect Base58.encode_hash(zero) == Ok("1")
expect Base58.decode_hash("1") == Ok(zero)

# ROC: the hash 1 is "2"
expect Base58.encode_hash(List.repeat(0, 31).append(1)) == Ok("2")
expect Base58.decode_hash("2") == Ok(List.repeat(0, 31).append(1))

# ROC: the all-0xFF hash (2^256 - 1) is the largest, 44 characters
expect Base58.encode_hash(all_ff) == Ok(all_ff_name)
expect Base58.decode_hash(all_ff_name) == Ok(all_ff)

# ROC: 58^43 is a 44-character text with trailing `1`s, accepted
expect Base58.decode_hash("21111111111111111111111111111111111111111111").map_ok(|h| Base58.encode_hash(h)) == Ok(Ok("21111111111111111111111111111111111111111111"))

# Q658: a padded text (leading `1`) is refused, for 0, 1 and 2 zero bytes
expect Base58.decode_hash("1${rocsat_name}") == Err(NotCanonical)
expect Base58.decode_hash("1${one_zero_name}") == Err(NotCanonical)
expect Base58.decode_hash("1${two_zero_name}") == Err(NotCanonical)
expect Base58.decode_hash("11${two_zero_name}") == Err(NotCanonical)
expect Base58.decode_hash("111${two_zero_name}") == Err(NotCanonical)

# Q658: a padded text of a hash with no zero byte (43 characters) is refused
expect Base58.decode_hash("1zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz") == Err(NotCanonical)

# Q658: the all-zero hash has one text, "1"
expect Base58.decode_hash("11") == Err(NotCanonical)
expect Base58.decode_hash(Str.repeat("1", 44)) == Err(NotCanonical)

# ROC: more than 44 characters is refused (also a padded 44-character name)
expect Base58.decode_hash("1${parser_name}") == Err(TooLong(45))
expect Base58.decode_hash(Str.repeat("1", 45)) == Err(TooLong(45))
expect Base58.decode_hash(Str.repeat("2", 1100)) == Err(TooLong(1100))

# ROC: a number of 2^256 or more is refused
expect Base58.decode_hash("JEKNVnkbo3jma5nREBBJCDoXFVeKkD56V3xKrvRmWxFH") == Err(Overflow)
expect Base58.decode_hash(Str.repeat("z", 44)) == Err(Overflow)

# TW24: the empty text is refused
expect Base58.decode_hash("") == Err(Empty)

# ROC: a character outside the alphabet is refused, with its byte index
expect Base58.decode_hash("0") == Err(InvalidChar(0))
expect Base58.decode_hash("2O") == Err(InvalidChar(1))
expect Base58.decode_hash("22I") == Err(InvalidChar(2))
expect Base58.decode_hash("l") == Err(InvalidChar(0))
expect Base58.decode_hash(" ${rocsat_name}") == Err(InvalidChar(0))
expect Base58.decode_hash("${rocsat_name}\n") == Err(InvalidChar(43))
expect Base58.decode_hash("2é") == Err(InvalidChar(1))

# TW24: a list that is not 32 bytes is refused
expect Base58.encode_hash([]) == Err(WrongLength(0))
expect Base58.encode_hash(List.repeat(0, 31)) == Err(WrongLength(31))
expect Base58.encode_hash(hex(parser_hex).take_first(31)) == Err(WrongLength(31))
expect Base58.encode_hash(hex(parser_hex).append(0)) == Err(WrongLength(33))
expect Base58.encode_hash([0].concat(hex(parser_hex))) == Err(WrongLength(33))

# ROC, Q658: round trip, and no leading `1`, for 256 BLAKE3 hashes, each also
# with its first k bytes set to zero (k = 0 to 32). 256 * 33 hashes in all.
expect {
	var $failures = 0
	for i in U64.until(0, 256) {
		digest = Crypto.BLAKE3.hash([i.to_u8_wrap(), (i // 256).to_u8_wrap()]).to_bytes()
		for k in U64.until(0, 33) {
			hash = List.repeat(0, k).concat(digest.drop_first(k))
			ok = match Base58.encode_hash(hash) {
				Ok(text) => Base58.decode_hash(text) == Ok(hash) and (text == "1" or !text.starts_with("1")) and text.count_utf8_bytes() <= 44
				Err(_) => False
			}
			if !ok {
				$failures = $failures + 1
			}
		}
	}
	$failures == 0
}
