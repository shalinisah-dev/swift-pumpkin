#!/usr/bin/env bash
# One command that verifies the repo. Every rule here is mechanical, so nobody
# (human or AI) has to remember or eyeball it.
#
#   scripts/check.sh            full: lint + banned APIs + package tests + app unit/UI tests
#   scripts/check.sh --quick    between iterations: only what changed since the last commit
#                               (lint/banned APIs on changed files, package tests if the
#                               package changed, app unit tests if app code changed, no UI tests)
#   scripts/check.sh --fix      reformat in place first (Google style via swift-format)
#   scripts/check.sh --fast     skip the simulator build and UI tests
#
# Style: Google Swift Style Guide (https://google.github.io/swift/), which is what
# swift-format implements. Config: .swift-format at the repo root.
set -euo pipefail
cd "$(dirname "$0")/.."

FIX=0; FAST=0; QUICK=0
for arg in "$@"; do
  case "$arg" in
    --fix) FIX=1 ;;
    --fast) FAST=1 ;;
    --quick) QUICK=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

SOURCES=(App UITests UnitTests Packages/PumpkinKit/Sources Packages/PumpkinKit/Tests)
existing=(); for d in "${SOURCES[@]}"; do [[ -d "$d" ]] && existing+=("$d"); done

if [[ $QUICK == 1 ]]; then
  # Changed = modified since HEAD plus untracked files.
  changed=$( { git diff --name-only HEAD; git ls-files --others --exclude-standard; } | sort -u)
  if [[ -z "$changed" ]]; then echo "✔ nothing changed since the last commit"; exit 0; fi
  swift_changed=(); while IFS= read -r f; do
    [[ "$f" == *.swift && -f "$f" ]] && swift_changed+=("$f")
  done <<< "$changed"
  echo "changed: $(echo "$changed" | wc -l | tr -d ' ') files, ${#swift_changed[@]} Swift"
  # Only the changed Swift files go through lint and the banned-API scan.
  if [[ ${#swift_changed[@]} -gt 0 ]]; then existing=("${swift_changed[@]}"); else existing=(); fi
  if grep -q '^project.yml$' <<< "$changed"; then xcodegen generate >/dev/null; echo "regenerated project"; fi
fi

step() { printf '\n▶ %s\n' "$1"; }

if [[ $FIX == 1 && ${#existing[@]} -gt 0 ]]; then
  step "Formatting (swift-format, Google style)"
  xcrun swift-format format --in-place --recursive --parallel "${existing[@]}"
fi

step "Lint (swift-format --strict)"
if [[ ${#existing[@]} -gt 0 ]]; then
  xcrun swift-format lint --strict --recursive --parallel "${existing[@]}"
fi

step "Banned APIs (scripts/banned-apis.txt)"
failures=0
while IFS= read -r line; do
  [[ -z "$line" || "$line" == \#* ]] && continue
  pattern="${line%% ||| *}"; rest="${line#* ||| }"; why="${rest%% ||| *}"; source="${rest#* ||| }"
  [[ ${#existing[@]} -gt 0 ]] || continue
  # Skip comments, and lines that are string literals (lesson text that teaches about an API).
  hits=$(grep -rnE --include='*.swift' "$pattern" "${existing[@]}" | grep -vE '^[^:]+:[0-9]+: *(//|#*")' || true)
  if [[ -n "$hits" ]]; then
    printf '✘ %s  (%s)\n%s\n' "$why" "$source" "$hits"
    failures=$((failures + 1))
  fi
done < scripts/banned-apis.txt
[[ $failures == 0 ]] || { echo "$failures banned-API rule(s) failed"; exit 1; }
echo "✔ none"

step "@Observable classes are @MainActor (swiftui-pro data.md)"
missing=$([[ ${#existing[@]} -gt 0 ]] && grep -rn -B2 --include='*.swift' -E '^ *(public |final |private )*(final )?class [A-Za-z]+' "${existing[@]}" \
  | awk '/[-:][0-9]+[-:] *(@[A-Za-z]+ +)*@Observable *$|[-:][0-9]+[-:] *(@[A-Za-z]+ +)*@Observable +(final |public |private )*class /{obs=1} /@MainActor/{ma=1} /class [A-Za-z]+/{ if (obs && !ma) print; obs=0; ma=0 } /^--$/{obs=0; ma=0}' || true)
[[ -z "$missing" ]] || { echo "✘ missing @MainActor:"; echo "$missing"; exit 1; }
echo "✔ all isolated"

step "Unsafe concurrency escape hatches document a SAFETY invariant (swift-concurrency)"
unsafe=$([[ ${#existing[@]} -gt 0 ]] && grep -rnE -B6 --include='*.swift' '@unchecked Sendable|nonisolated\(unsafe\)|@preconcurrency' "${existing[@]}" \
  | grep -vE '"[^"]*(@unchecked Sendable|nonisolated\(unsafe\)|@preconcurrency)' \
  | awk '/SAFETY:/{ok=1} /@unchecked Sendable|nonisolated\(unsafe\)|@preconcurrency/{ if (!ok) print; ok=0 } /^--$/{ok=0}' || true)
[[ -z "$unsafe" ]] || { echo "✘ add a '// SAFETY:' comment (invariant + removal plan) within 6 lines above:"; echo "$unsafe"; exit 1; }
echo "✔ all documented"

step "Licenses: every dependency listed and allowed; notices current (scripts/licenses.py)"
python3 scripts/licenses.py --check

step "References resolve: diagrams, file lists, README links (scripts/verify-references.py)"
python3 scripts/verify-references.py

step "Answers meet the staff rubric (scripts/audit-answers.py, ratchet)"
python3 scripts/audit-answers.py --ratchet --quiet


if [[ $QUICK == 1 ]]; then
  if grep -q '^Packages/' <<< "$changed"; then
    step "Package tests (package changed)"
    (cd Packages/PumpkinKit && swift test --quiet)
  fi
  if grep -qE '^(App|UnitTests|Packages)/|^project.yml$' <<< "$changed"; then
    step "App unit tests only (no UI tests in quick mode)"
    SIM="${SIM:-$(xcrun simctl list devices available | grep -m1 -oE 'iPhone [0-9]+[A-Za-z ]*' | sed 's/ *$//')}"
    xcodebuild test -quiet -project SwiftPumpkin.xcodeproj -scheme SwiftPumpkin \
      -destination "platform=iOS Simulator,name=$SIM" -derivedDataPath build \
      -only-testing:SwiftPumpkinTests
  fi
  echo; echo "✔ quick checks passed (run the full check before major commits)"; exit 0
fi

step "Package tests (swift test, macOS)"
(cd Packages/PumpkinKit && swift test --quiet)

if [[ $FAST == 1 ]]; then echo; echo "✔ fast checks passed"; exit 0; fi

step "App unit + UI tests (iOS Simulator)"
SIM="${SIM:-$(xcrun simctl list devices available | grep -m1 -oE 'iPhone [0-9]+[A-Za-z ]*' | sed 's/ *$//')}"
echo "simulator: $SIM"
xcodebuild test -quiet -project SwiftPumpkin.xcodeproj -scheme SwiftPumpkin \
  -destination "platform=iOS Simulator,name=$SIM" -derivedDataPath build

echo; echo "✔ all checks passed"
