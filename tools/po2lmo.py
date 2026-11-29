#!/usr/bin/env python3
"""Compile a .po file into a LuCI .lmo catalog (singular messages only).

Usage: po2lmo.py input.po output.lmo
"""
import ast
import struct
import sys

MASK = 0xFFFFFFFF


def sfh(data: bytes) -> int:
    """SuperFastHash as used by LuCI to look up message ids."""
    if not data:
        return 0

    def get16(i):
        return data[i] | data[i + 1] << 8

    def signed(b):
        return b - 256 if b > 127 else b

    h = len(data)
    rem = len(data) & 3
    i = 0
    for _ in range(len(data) >> 2):
        h = (h + get16(i)) & MASK
        tmp = ((get16(i + 2) << 11) ^ h) & MASK
        h = ((h << 16) ^ tmp) & MASK
        i += 4
        h = (h + (h >> 11)) & MASK

    if rem == 3:
        h = (h + get16(i)) & MASK
        h ^= (h << 16) & MASK
        h ^= (signed(data[i + 2]) << 18) & MASK
        h = (h + (h >> 11)) & MASK
    elif rem == 2:
        h = (h + get16(i)) & MASK
        h ^= (h << 11) & MASK
        h = (h + (h >> 17)) & MASK
    elif rem == 1:
        h = (h + signed(data[i])) & MASK
        h ^= (h << 10) & MASK
        h = (h + (h >> 1)) & MASK

    h ^= (h << 3) & MASK
    h = (h + (h >> 5)) & MASK
    h ^= (h << 4) & MASK
    h = (h + (h >> 17)) & MASK
    h ^= (h << 25) & MASK
    h = (h + (h >> 6)) & MASK
    return h


def parse_po(path):
    messages, current, field = [], {}, None
    with open(path, encoding="utf-8") as f:
        for number, line in enumerate(f, 1):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            if line.startswith(("msgid ", "msgstr ")):
                field, line = line.split(" ", 1)
                if field == "msgid" and current:
                    messages.append(current)
                    current = {}
                current[field] = ""
            elif not line.startswith('"') or field is None:
                sys.exit(f"{path}:{number}: unsupported line: {line}")
            current[field] += ast.literal_eval(line)
    if current:
        messages.append(current)
    # the empty msgid is the header
    return [(m["msgid"], m["msgstr"]) for m in messages if m["msgid"] and m.get("msgstr")]


def build(messages):
    body, index = bytearray(), []
    for msgid, msgstr in messages:
        value = msgstr.encode("utf-8")
        index.append((sfh(msgid.encode("utf-8")), 1, len(body), len(value)))
        body += value + b"\0" * (-len(value) % 4)
    if len({entry[0] for entry in index}) != len(index):
        sys.exit("duplicate message hash")
    table = b"".join(struct.pack(">IIII", *entry) for entry in sorted(index))
    return bytes(body) + table + struct.pack(">I", len(body))


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    msgs = parse_po(sys.argv[1])
    with open(sys.argv[2], "wb") as out:
        out.write(build(msgs))
    print(f"{sys.argv[2]}: {len(msgs)} messages")
