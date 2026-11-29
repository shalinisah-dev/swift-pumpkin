#!/usr/bin/env python3
"""Audit learner-facing answers against the ios-staff-taste rubric.

A staff answer isn't a senior answer with more boxes: it explains a mechanism,
names what each choice costs, says when (or when not) to use it, and avoids
slogans. This script checks the signals a machine can see, so a human (or an
agent running the ios-staff-taste skill) only has to judge the flagged ones.

Checked answers:
  30s    PatternCatalog.swift  interviewLine    (the "explain it in 30 seconds" card)
  card   InterviewCards.json   answer           (interview Q&A cards)
  prep   InterviewPrep.swift   answer           (prioritized interview questions)
  deeper GoDeeper.swift        follow-up text   ("what bites you in practice?")

Usage:
  scripts/audit-answers.py              report; exit 0
  scripts/audit-answers.py --strict     exit 1 if any answer fails
  scripts/audit-answers.py --show-all   list passing answers too
  scripts/audit-answers.py --ratchet    exit 1 if more answers fail than the baseline
                                        (scripts/answer-audit-baseline.txt); lower it as you fix
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Word-count bounds per answer type: long enough to explain, short enough to say.
BOUNDS = {"30s": (40, 85), "card": (30, 95), "prep": (55, 160), "deeper": (25, 90)}

# Rubric signals, phrased the way people actually talk about trade-offs.
SIGNALS = {
    # Names a price, a risk or a limit, not just benefits.
    "cost": r"\b(cost|costs|price|trade-?off|downside|risk|overkill|ceremony|boilerplate|catch|gotcha|"
    r"bites?|leaks?|race|races|breaks?|fails?|hurts?|slow|slower|expensive|noise|bugs?|crash(es)?|"
    r"traps?|stale|drifts?|duplicat\w*|twice|lose|loses|lost|harder|hard to|problem|pain|mistake|wrong|"
    r"coupling|invisible|god object|untestable|blocks?|retain cycle|never calls|out of sync|grows|"
    r"box|boxes|boxing|overhead|indirection|allocat\w*|re-?renders?|explodes?|you pay|pay in|"
    r"piles? up|carry for years|lock-?in|red flag)\b",
    # A decision rule: when to use it, when not, or what to do instead.
    "decision": r"\b(when|unless|only|instead|default|prefer|skip|avoid|wouldn't|don't|never|until|if|"
    r"rather than|first question|start with|reach for|pull out|split|use it for)\b"
    r"|\bi(?:'d)? (use|keep|move|pull|put|start|prefer|reach|default|add|go|pick|choose|split|wrap|inject|bridge|enforce|skip)\b"
    # Imperative advice ("Keep it to…", "Map them at the boundary") is a decision rule too.
    r"|(?:^|[.!?:]\s+)(keep|move|use|map|mark|inject|split|scope|turn|define|give|expose|wrap|model|ask|"
    r"compare|put|start|separate|default)\b",
    # A mechanism: why it works, not just that it does.
    "mechanism": r"\b(because|so|which|means|since|that's why|by|through|via|makes|lets|keeps|"
    r"turns|so that|that way|otherwise|becomes?|removes?|avoids?|ensures?|guarantees?)\b|→|:",
}

# Which signals each answer type must show. Tuples mean "any one of these".
REQUIRED = {
    "30s": ["mechanism", "decision", "cost"],
    "prep": ["mechanism", "decision", "cost"],
    "card": ["mechanism", ("cost", "decision")],
    "deeper": ["mechanism", ("cost", "decision")],
}

# Phrases that read junior or hand-wavy when they carry the answer.
WEAK = [
    r"\bbest practices?\b",
    r"\bclean code\b",
    r"\bit depends\b(?![^.]*\b(on|whether)\b)",
    r"\bsimply\b",
    r"\bjust use\b",
    r"\bseparation of concerns\b(?![^.]*\b(so|because|which)\b)",
    r"\bindustry standard\b",
    r"\bscalable\b(?![^.]*\b(because|so|by)\b)",
]


def swift_strings(text: str, key: str) -> list[str]:
    """String literals following `key:` (handles multi-line literals split by the formatter)."""
    pattern = re.compile(key + r":\s*\n?\s*\"((?:[^\"\\]|\\.)*)\"")
    return [m.group(1).replace('\\"', '"') for m in pattern.finditer(text)]


def collect() -> list[tuple[str, str, str]]:
    """(kind, label, answer) for every learner-facing answer."""
    out: list[tuple[str, str, str]] = []
    catalog = (ROOT / "App/Shared/PatternCatalog.swift").read_text()
    for m in re.finditer(r'title: "([^"]+)".*?interviewLine:\s*"((?:[^"\\]|\\.)*)"', catalog, re.S):
        out.append(("30s", m.group(1), m.group(2)))

    cards = json.loads((ROOT / "App/Resources/InterviewCards.json").read_text())
    for pattern, deck in cards.items():
        for card in deck:
            out.append(("card", f"{pattern}: {card['question'][:60]}", card["answer"]))

    prep = (ROOT / "App/Shared/InterviewPrep.swift").read_text()
    for m in re.finditer(
        r'question: "([^"]+)",\s+expected: "[^"]*",\s+answer:\s+"((?:[^"\\]|\\.)*)"', prep
    ):
        out.append(("prep", m.group(1)[:60], m.group(2)))

    deeper = (ROOT / "App/Shared/GoDeeper.swift").read_text()
    for m in re.finditer(r'case \.(\w+):\s*\n\s*"((?:[^"\\]|\\.)*)"', deeper):
        out.append(("deeper", m.group(1), m.group(2)))
    return out


def audit(kind: str, answer: str) -> list[str]:
    problems = []
    words = len(answer.split())
    low, high = BOUNDS[kind]
    if words < low:
        problems.append(f"too short ({words} words; slogans don't explain, aim {low}-{high})")
    elif words > high:
        problems.append(f"too long ({words} words; hard to say or scan, aim {low}-{high})")
    lowered = answer.lower()
    for requirement in REQUIRED[kind]:
        names = requirement if isinstance(requirement, tuple) else (requirement,)
        if not any(re.search(SIGNALS[name], lowered) for name in names):
            problems.append("no " + " or ".join(names) + " signal")
    for regex in WEAK:
        if m := re.search(regex, lowered):
            problems.append(f'weak phrase "{m.group(0)}"')
    return problems


def main() -> int:
    strict = "--strict" in sys.argv
    ratchet = "--ratchet" in sys.argv
    quiet = "--quiet" in sys.argv
    show_all = "--show-all" in sys.argv
    answers = collect()
    failures = 0
    by_kind: dict[str, list[int]] = {}
    for kind, label, answer in answers:
        problems = audit(kind, answer)
        tally = by_kind.setdefault(kind, [0, 0])
        tally[0] += 1
        if problems:
            tally[1] += 1
            failures += 1
            if not quiet:
                print(f"✘ [{kind}] {label}\n    " + "; ".join(problems))
        elif show_all:
            print(f"✔ [{kind}] {label}")

    summary = ", ".join(f"{k}: {t - f}/{t} pass" for k, (t, f) in sorted(by_kind.items()))
    print(f"\n{len(answers) - failures}/{len(answers)} answers meet the rubric ({summary})")
    if failures:
        print("Next: judge the flagged answers with the ios-staff-taste checklist; fix or justify each.")
    if ratchet:
        baseline_file = ROOT / "scripts/answer-audit-baseline.txt"
        baseline = int(baseline_file.read_text().strip())
        if failures > baseline:
            print(f"✘ {failures} answers fail the rubric, up from {baseline}. Fix the new ones.")
            return 1
        if failures < baseline:
            print(f"✔ down to {failures} from {baseline}: lower scripts/answer-audit-baseline.txt")
    return 1 if strict and failures else 0


if __name__ == "__main__":
    sys.exit(main())
