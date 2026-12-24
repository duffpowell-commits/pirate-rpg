#!/usr/bin/env python3
"""Checks a finished build carries its own set of Salt's carved art, all of it, and none of the other.
Usage: tools/test_export_sets.py <game.apk | index.pck> <hi | lo>
Godot names every imported file after the md5 of its source path, and those names sit unpacked in both
an APK and a PCK, so this reads the build itself and not the export settings."""
import hashlib
import pathlib
import sys

build, mine = sys.argv[1], sys.argv[2]
other = {"hi": "lo", "lo": "hi"}[mine]
data = pathlib.Path(build).read_bytes()
root = pathlib.Path(__file__).resolve().parent.parent


def packed(art):
    files = sorted(p for p in (root / "assets/salt" / art).iterdir() if p.suffix in (".glb", ".png"))
    assert files, "no art in assets/salt/" + art
    inside = [p.name for p in files
              if hashlib.md5(f"res://assets/salt/{art}/{p.name}".encode()).hexdigest().encode() in data]
    return len(files), inside, [p.name for p in files if p.name not in inside]


total, inside, missing = packed(mine)
spare_total, spare, _ = packed(other)
print(f"{build}: {len(data):,} bytes, {len(inside)}/{total} of {mine}, {len(spare)}/{spare_total} of {other}")
if missing: print("missing:", ", ".join(missing[:8]))
if spare: print("shouldn't be here:", ", ".join(spare[:8]))
print("EXPORT SETS " + ("FAIL" if missing or spare else "PASS"))
sys.exit(1 if missing or spare else 0)
