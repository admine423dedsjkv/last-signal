#!/usr/bin/env python3
"""Parse a tgstation .dmm map: area bounding boxes, turf/object census.

Usage:
  parse_dmm.py <map.dmm> areas [filter-substring]
  parse_dmm.py <map.dmm> crop <x0> <y0> <x1> <y1>   # dump cells in box (map coords, y from south)
"""
import re
import sys
from collections import Counter, defaultdict


def parse(path):
    text = open(path, encoding="utf-8", errors="replace").read()
    dictionary = {}
    for m in re.finditer(r'"([a-zA-Z]+)"\s*=\s*\((.*?)\)\n', text, re.S):
        key, body = m.group(1), m.group(2)
        atoms = []
        depth = 0
        cur = ""
        for ch in body:
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
            if ch == "," and depth == 0:
                atoms.append(cur.strip())
                cur = ""
            else:
                cur += ch
        if cur.strip():
            atoms.append(cur.strip())
        parsed = []
        for atom in atoms:
            vm = re.match(r"(/[^\s{]+)\s*(?:\{(.*)\})?$", atom, re.S)
            if not vm:
                continue
            vars_ = {}
            if vm.group(2):
                for kv in re.finditer(r'(\w+)\s*=\s*("[^"]*"|[^;\n]+)', vm.group(2)):
                    vars_[kv.group(1)] = kv.group(2).strip().strip('"')
            parsed.append((vm.group(1), vars_))
        dictionary[key] = parsed
    grid = {}
    maxx = maxy = 0
    for m in re.finditer(r"\((\d+),(\d+),(\d+)\)\s*=\s*\{\"([^\"]*)\"\}", text):
        x, y, _z, keys = int(m.group(1)), int(m.group(2)), m.group(3), m.group(4)
        keylen = 3
        # TGM format: (x,1,1) is one column, keys listed north->south.
        rows = [r for r in keys.split("\n") if r.strip()]
        height = len(rows)
        for dy, row in enumerate(rows):
            k = row.strip()[:keylen]
            cx, cy = x, height - dy
            grid[(cx, cy)] = k
            maxx, maxy = max(maxx, cx), max(maxy, cy)
    return dictionary, grid, maxx, maxy


def main():
    path, cmd = sys.argv[1], sys.argv[2]
    dictionary, grid, maxx, maxy = parse(path)
    print(f"map {maxx}x{maxy}, {len(dictionary)} tile types, {len(grid)} cells", file=sys.stderr)
    if cmd == "areas":
        filt = sys.argv[3] if len(sys.argv) > 3 else ""
        areas = defaultdict(list)
        for (x, y), k in grid.items():
            for typ, vars_ in dictionary.get(k, []):
                if typ.startswith("/area/"):
                    areas[(typ, vars_.get("name", ""))].append((x, y))
        for (typ, name), cells in sorted(areas.items(), key=lambda kv: -len(kv[1])):
            if filt and filt not in typ and filt not in name:
                continue
            xs = [c[0] for c in cells]
            ys = [c[1] for c in cells]
            print(f"{len(cells):5d} cells  x{min(xs)}-{max(xs)} y{min(ys)}-{max(ys)}  {typ}  {name!r}")
    elif cmd == "crop":
        x0, y0, x1, y1 = (int(v) for v in sys.argv[3:7])
        turfs, objs = Counter(), Counter()
        for (x, y), k in grid.items():
            if not (x0 <= x <= x1 and y0 <= y <= y1):
                continue
            for typ, vars_ in dictionary.get(k, []):
                if typ.startswith("/turf/"):
                    turfs[typ] += 1
                elif typ.startswith("/obj/") or typ.startswith("/mob/"):
                    objs[typ] += 1
        print("TURFS:")
        for t, c in turfs.most_common():
            print(f"  {c:4d} {t}")
        print("OBJECTS:")
        for t, c in objs.most_common():
            print(f"  {c:4d} {t}")


if __name__ == "__main__":
    main()
