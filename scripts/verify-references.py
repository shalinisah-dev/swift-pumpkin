#!/usr/bin/env python3
"""Fail if documentation points at code that doesn't exist.

Diagrams, pattern file lists, and README links are written by hand (or by an AI),
so they can drift or be invented. This makes every one of them checkable:

1. Every identifier in a diagram box (PatternDiagram.swift) appears in Swift
   sources outside the diagram file.
2. Every path in a PatternInfo `files:` list exists.
3. Every relative link in README.md resolves to a file.
"""
import pathlib
import re
import sys

root = pathlib.Path(__file__).resolve().parent.parent
swift = [p for p in root.rglob("*.swift") if not any(x in p.parts for x in ("build", ".build"))]
diagram_file = root / "App/Shared/PatternDiagram.swift"
corpus = "\n".join(p.read_text() for p in swift if p != diagram_file)
errors = []

# 1. Diagram identifiers: the first string of each row(("Type", "role")) tuple.
diagram = diagram_file.read_text()
for name in re.findall(r'\(\s*"([^"]+)",\s*"[^"]*"\s*\)', diagram):
    for token in re.findall(r"@?[A-Za-z_][A-Za-z0-9_]*", name):
        if token[0].islower() and not token.startswith("with") and "." not in name:
            continue  # plain words ("memory cache", "store") aren't code references
        if token.startswith("@") or token in {"any", "some", "App", "UI", "app"}:
            continue
        if not re.search(rf"\b{re.escape(token)}\b", corpus):
            errors.append(f"diagram names '{token}' (in \"{name}\"), not found in any Swift source")

# 2. PatternInfo files.
catalog = (root / "App/Shared/PatternCatalog.swift").read_text()
for block in re.findall(r"files:\s*\[([^\]]*)\]", catalog):
    for path in re.findall(r'"([^"]+)"', block):
        if not (root / path).exists():
            errors.append(f"PatternCatalog lists missing file {path}")

# 3. README relative links.
readme = (root / "README.md").read_text()
for target in re.findall(r"\]\(([^)#\s]+)\)", readme):
    if re.match(r"[a-z]+:", target):
        continue
    if not (root / target).exists():
        errors.append(f"README links to missing {target}")

if errors:
    print("\n".join(f"✘ {e}" for e in errors))
    sys.exit(1)
print("✔ diagrams, file lists and README links all resolve")
