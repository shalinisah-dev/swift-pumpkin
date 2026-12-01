#!/usr/bin/env python3
"""Licenses for SwiftPumpkin: check them and generate the notices.

    python3 scripts/licenses.py           regenerate THIRD_PARTY_NOTICES.md and App/Resources/Licenses.json
    python3 scripts/licenses.py --check   fail if anything is unlicensed, disallowed, or the generated files are stale

Source of truth: licenses.json. Every remote Swift package (project.yml, Package.swift, Package.resolved)
must be listed there with an allowed license and its license text in LICENSES/<name>.txt.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
MANIFEST = json.loads((ROOT / "licenses.json").read_text())
NOTICES = ROOT / "THIRD_PARTY_NOTICES.md"
APP_JSON = ROOT / "App/Resources/Licenses.json"


def remote_packages() -> set[str]:
    """Names of remote Swift packages the app depends on."""
    names = set()
    project = (ROOT / "project.yml").read_text()
    for url in re.findall(r"url:\s*(\S+)", project):
        names.add(url.rstrip("/").split("/")[-1].removesuffix(".git").lower())
    for manifest in ROOT.glob("Packages/*/Package.swift"):
        for url in re.findall(r'\.package\(\s*url:\s*"([^"]+)"', manifest.read_text()):
            names.add(url.rstrip("/").split("/")[-1].removesuffix(".git").lower())
    for resolved in ROOT.rglob("Package.resolved"):
        if "build" in resolved.parts or ".build" in resolved.parts:
            continue
        data = json.loads(resolved.read_text())
        for pin in data.get("pins", []) or data.get("object", {}).get("pins", []):
            names.add((pin.get("identity") or pin.get("package", "")).lower())
    return names


def problems() -> list[str]:
    found = []
    project = MANIFEST["project"]
    code = (ROOT / project["code"]["file"]).read_text()
    if not code.startswith("MIT License") or f"Copyright (c) {project['year']} {project['holder']}" not in code:
        found.append(f"{project['code']['file']}: expected MIT with 'Copyright (c) {project['year']} {project['holder']}'")
    content = (ROOT / project["content"]["file"]).read_text()
    if "CC BY-NC 4.0" not in content or project["holder"] not in content:
        found.append(f"{project['content']['file']}: expected CC BY-NC 4.0 held by {project['holder']}")
    listed = {entry["name"].lower(): entry for entry in MANIFEST["thirdParty"]}
    for name in sorted(remote_packages()):
        if name not in listed:
            found.append(f"remote package '{name}' isn't listed in licenses.json")
    for name, entry in listed.items():
        if entry.get("license") not in MANIFEST["allowedLicenses"]:
            found.append(f"{name}: license {entry.get('license')!r} isn't allowed {MANIFEST['allowedLicenses']}")
        if not (ROOT / "LICENSES" / f"{entry['name']}.txt").exists():
            found.append(f"{name}: missing LICENSES/{entry['name']}.txt")
    return found


def render() -> tuple[str, str]:
    project = MANIFEST["project"]
    lines = [
        "# Licenses and third-party notices",
        "",
        f"SwiftPumpkin is provided by {project['holder']}.",
        "",
        f"- Code: MIT ([LICENSE](LICENSE)), copyright {project['year']} {project['holder']}.",
        f"- Lessons and interview content: CC BY-NC 4.0 ([CONTENT-LICENSE.md](CONTENT-LICENSE.md)).",
        "",
        "## Third-party code",
        "",
    ]
    if MANIFEST["thirdParty"]:
        for entry in MANIFEST["thirdParty"]:
            lines.append(f"- **{entry['name']}** ({entry['license']}): {entry.get('url', '')}. Full text in `LICENSES/{entry['name']}.txt`.")
    else:
        lines.append("None. The app uses only Apple frameworks and its own local package, PumpkinKit.")
    lines += ["", "## Notes", ""] + [f"- {note}" for note in MANIFEST["notes"]]
    lines.append("")
    app = {
        "holder": project["holder"],
        "year": project["year"],
        "code": project["code"]["license"],
        "content": "CC BY-NC 4.0",
        "contentURL": project["content"]["url"],
        "thirdParty": [{"name": e["name"], "license": e["license"], "url": e.get("url", "")} for e in MANIFEST["thirdParty"]],
    }
    return "\n".join(lines), json.dumps(app, indent=1) + "\n"


def main() -> int:
    issues = problems()
    notices, app = render()
    if "--check" in sys.argv:
        if NOTICES.read_text() != notices if NOTICES.exists() else True:
            issues.append("THIRD_PARTY_NOTICES.md is stale: run python3 scripts/licenses.py")
        if APP_JSON.read_text() != app if APP_JSON.exists() else True:
            issues.append("App/Resources/Licenses.json is stale: run python3 scripts/licenses.py")
    else:
        NOTICES.write_text(notices)
        APP_JSON.write_text(app)
    for issue in issues:
        print(f"✘ {issue}")
    if not issues:
        print(f"✔ licenses: {len(MANIFEST['thirdParty'])} third-party packages, all allowed; notices up to date")
    return 1 if issues else 0


if __name__ == "__main__":
    sys.exit(main())
