#!/usr/bin/env python3
"""Convert Surge/Clash-style Rule/*.list to sing-box rule-set JSON + .srs.

Mapping:
  DOMAIN / HOST              -> domain
  DOMAIN-SUFFIX              -> domain_suffix
  DOMAIN-KEYWORD/HOST-KEYWORD-> domain_keyword
  DOMAIN-WILDCARD            -> domain_regex
  IP-CIDR / IP-CIDR6         -> ip_cidr
  AND,((...),(...))          -> logical and
Unsupported (skipped, reported): IP-ASN, USER-AGENT, others.
Each match type is its own rule object (fields in one object are ANDed).
"""
import json, os, re, subprocess, sys
from pathlib import Path

FIELD = {
    "DOMAIN": "domain", "HOST": "domain",
    "DOMAIN-SUFFIX": "domain_suffix",
    "DOMAIN-KEYWORD": "domain_keyword", "HOST-KEYWORD": "domain_keyword",
    "IP-CIDR": "ip_cidr", "IP-CIDR6": "ip_cidr",
}

def wildcard_regex(v: str) -> str:
    return "^" + re.escape(v).replace(r"\*", ".*") + "$"

def parse(path: Path):
    buckets: dict[str, list[str]] = {}
    logical, skipped = [], []
    total = 0
    for raw in path.read_text(encoding="utf-8", errors="replace").splitlines():
        line = raw.strip()
        if not line or line.startswith(("#", "//")):
            continue
        total += 1
        if line.startswith("AND,"):
            subs = re.findall(r"\(([A-Z][A-Z0-9-]*),([^)]+)\)", line)
            rules = []
            for t, v in subs:
                if t in FIELD:
                    rules.append({FIELD[t]: [v.strip()]})
            if len(rules) == len(subs) and rules:
                logical.append({"type": "logical", "mode": "and", "rules": rules})
            else:
                skipped.append(line)
            continue
        parts = [p.strip() for p in line.split(",")]
        t, v = parts[0].upper(), parts[1] if len(parts) > 1 else ""
        if t == "DOMAIN-WILDCARD":
            buckets.setdefault("domain_regex", []).append(wildcard_regex(v))
        elif t in FIELD and v:
            if FIELD[t] == "domain_suffix":
                v = v.lstrip(".")
            buckets.setdefault(FIELD[t], []).append(v)
        else:
            skipped.append(line)
    rules = []
    counts = {}
    for field in ("domain", "domain_suffix", "domain_keyword", "domain_regex", "ip_cidr"):
        vals = sorted(set(buckets.get(field, [])))
        if vals:
            rules.append({field: vals})
            counts[field] = len(vals)
    rules.extend(logical)
    if logical:
        counts["logical_and"] = len(logical)
    return {"version": 1, "rules": rules}, total, counts, skipped

def main():
    src = Path(sys.argv[1] if len(sys.argv) > 1 else "Rule")
    out = Path(sys.argv[2] if len(sys.argv) > 2 else "singbox")
    out.mkdir(parents=True, exist_ok=True)
    sing_box = os.environ.get("SING_BOX", "sing-box")
    for lst in sorted(src.glob("*.list")):
        doc, total, counts, skipped = parse(lst)
        js = out / (lst.stem + ".json")
        js.write_text(json.dumps(doc, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        subprocess.run([sing_box, "rule-set", "compile", str(js), "-o", str(out / (lst.stem + ".srs"))], check=True)
        kept = sum(counts.values())
        print(f"{lst.name}: in={total} kept={kept} {counts} skipped={len(skipped)} {skipped if skipped else ''}")

if __name__ == "__main__":
    main()
