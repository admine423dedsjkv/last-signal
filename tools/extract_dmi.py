#!/usr/bin/env python3
"""Extract one icon_state frame from a BYOND .dmi file to PNG.

Usage:
  extract_dmi.py <file.dmi> --list
  extract_dmi.py <file.dmi> <icon_state> <out.png> [--dir N] [--frame N]

.dmi files are PNGs whose zTXt "Description" chunk describes the
sheet: width/height of one icon, then per state: dirs and frames.
Frames are laid out left-to-right, top-to-bottom; within a state,
each direction has `frames` consecutive icons.
"""
import argparse
import re
import sys

from PIL import Image


def parse_description(img):
    desc = img.info.get("Description", "")
    width = height = 32
    states = []
    current = None
    for line in desc.splitlines():
        line = line.strip()
        m = re.match(r"width\s*=\s*(\d+)", line)
        if m:
            width = int(m.group(1))
        m = re.match(r"height\s*=\s*(\d+)", line)
        if m:
            height = int(m.group(1))
        m = re.match(r'state\s*=\s*"(.*)"', line)
        if m:
            current = {"name": m.group(1), "dirs": 1, "frames": 1}
            states.append(current)
            continue
        if current is not None:
            m = re.match(r"dirs\s*=\s*(\d+)", line)
            if m:
                current["dirs"] = int(m.group(1))
            m = re.match(r"frames\s*=\s*(\d+)", line)
            if m:
                current["frames"] = int(m.group(1))
    return width, height, states


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dmi")
    ap.add_argument("state", nargs="?")
    ap.add_argument("out", nargs="?")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--dir", type=int, default=0, help="direction index (0=S,1=N,2=E,3=W)")
    ap.add_argument("--frame", type=int, default=0)
    args = ap.parse_args()

    img = Image.open(args.dmi).convert("RGBA")
    w, h, states = parse_description(img)
    if args.list or not args.state:
        print(f"icon {w}x{h}, sheet {img.width}x{img.height}, {len(states)} states")
        for s in states:
            print(f"  {s['name']!r} dirs={s['dirs']} frames={s['frames']}")
        return 0

    index = 0
    cols = max(1, img.width // w)
    for s in states:
        count = s["dirs"] * s["frames"]
        if s["name"] == args.state:
            offset = min(args.dir, s["dirs"] - 1) * s["frames"] + min(args.frame, s["frames"] - 1)
            index += offset
            x = (index % cols) * w
            y = (index // cols) * h
            frame = img.crop((x, y, x + w, y + h))
            if frame.getbbox() is None:
                print(f"warning: state {args.state!r} frame is fully transparent", file=sys.stderr)
            frame.save(args.out)
            print(f"saved {args.out} ({w}x{h}) from {args.dmi} state={args.state!r}")
            return 0
        index += count
    print(f"state {args.state!r} not found; use --list", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
