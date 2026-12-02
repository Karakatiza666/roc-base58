app [target] {
	fuzz: platform "https://github.com/lukewilliamboswell/roc-fuzz/releases/download/0.7.0/HBigHQhVZWEF2EkLxpYK35u8P6UNsAmPYxpNFTxXK1Br.tar.zst",
	pkg: "../package/main.roc",
}

import fuzz.Fuzz
import pkg.Base58

alphabet : List(U8)
alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz".to_utf8()

# The input: a hash of 0 to 32 zero bytes, then random bytes (cut to 32), and
# a text of 0 to 4 `1`s, then 0 to 46 alphabet characters (each random byte b
# gives the character at b % 58).
Input := { zeros : U8, bytes : List(U8), ones : U8, digits : List(U8) }.{
	parser_for : _
	encoder_for : _

	generator_for : Fuzz.FuzzEncoding -> Fuzz.Generator(Input)
	generator_for = |_| { zeros: Fuzz.u8_in(0, 32), bytes: Fuzz.list(Fuzz.u8, 32), ones: Fuzz.u8_in(0, 4), digits: Fuzz.list(Fuzz.u8, 46) }.Fuzz
}

## ROC (roc src/base58/base58.zig), Q658: for each 32-byte hash, encode_hash
## gives a text with no leading `1` (except "1" for the hash 0) of at most 44
## characters, and decode_hash gives the hash back. For each text of alphabet
## characters, decode_hash gives Ok only for the one text of encode_hash, and
## never crashes.
test : Input -> Fuzz.Outcome
test = |input| {
	z = input.zeros.to_u64()
	full = input.bytes.concat(List.repeat(0x5A, 32)).take_first(32)
	hash = List.repeat(0, z).concat(full.drop_first(z))
	match Base58.encode_hash(hash) {
		Ok(text) if text.count_utf8_bytes() <= 44 and (text == "1" or !text.starts_with("1")) and Base58.decode_hash(text) == Ok(hash) => {}
		_ => crash "encode_hash and decode_hash do not agree"
	}
	chars = List.repeat('1', input.ones.to_u64()).concat(input.digits.map(|b| alphabet.get((b % 58).to_u64()) ?? '1'))
	text = Str.from_utf8(chars) ?? ""
	match Base58.decode_hash(text) {
		Ok(h) => if (Base58.encode_hash(h) == Ok(text)) Fuzz.keep else crash "decode_hash accepted a text that is not canonical"
		Err(_) => Fuzz.keep
	}
}

target = Fuzz.target_with({
	examples: [],
	name: "hash",
	generator: Input.generator_for(Default),
	test,
	show: |input| Str.inspect(input),
})
