#!/usr/bin/env python3
"""License-free preflight checks for the Snowfall 3D Unity project."""

from pathlib import Path
import json
import sys

ROOT = Path(__file__).resolve().parents[2]
REQUIRED_FILES = (
    "Assets/Editor/SnowfallProjectSetup.cs",
    "Assets/Editor/SnowfallBuild.cs",
    "Assets/Scripts/SnowfallBootstrap.cs",
    "Assets/Scripts/SnowfallPlayerController.cs",
    "Assets/Scripts/SnowfallCameraFollow.cs",
    "Assets/Scripts/SnowfallCameraTouchLook.cs",
    "Assets/Scripts/SnowfallWeatherController.cs",
    "Assets/Scripts/SnowfallCabinInteraction.cs",
    "Assets/Scripts/SnowfallAudioManager.cs",
    "Assets/Scripts/SnowfallMobileControls.cs",
    "Assets/Scripts/SnowfallProgress.cs",
    "Assets/Scripts/SnowfallBonusSnowflake.cs",
    "Packages/manifest.json",
    "ProjectSettings/ProjectVersion.txt",
)

def code_without_comments_or_strings(source: str) -> str:
    """Mask comments and literals so delimiters inside them are ignored."""
    out = []
    i = 0
    state = "code"
    verbatim = False

    while i < len(source):
        ch = source[i]
        nxt = source[i + 1] if i + 1 < len(source) else ""

        if state == "code":
            if ch == "/" and nxt == "/":
                state = "line"
                out.extend("  ")
                i += 2
                continue
            if ch == "/" and nxt == "*":
                state = "block"
                out.extend("  ")
                i += 2
                continue
            if ch == '"':
                verbatim = i > 0 and source[i - 1] == "@"
                state = "string"
                out.append(" ")
                i += 1
                continue
            if ch == "'":
                state = "char"
                out.append(" ")
                i += 1
                continue
            out.append(ch)
            i += 1
            continue

        if state == "line":
            if ch == "\n":
                state = "code"
                out.append("\n")
            else:
                out.append(" ")
            i += 1
            continue

        if state == "block":
            if ch == "*" and nxt == "/":
                out.extend("  ")
                i += 2
                state = "code"
            else:
                out.append("\n" if ch == "\n" else " ")
                i += 1
            continue

        if state == "string":
            if verbatim and ch == '"' and nxt == '"':
                out.extend("  ")
                i += 2
            elif ch == '"':
                out.append(" ")
                i += 1
                state = "code"
            elif not verbatim and ch == "\\":
                out.extend("  ")
                i += 2
            else:
                out.append("\n" if ch == "\n" else " ")
                i += 1
            continue

        if state == "char":
            if ch == "\\":
                out.extend("  ")
                i += 2
            elif ch == "'":
                out.append(" ")
                i += 1
                state = "code"
            else:
                out.append("\n" if ch == "\n" else " ")
                i += 1

    if state in ("block", "string", "char"):
        raise ValueError("unterminated comment or literal")
    return "".join(out)

def check_delimiters(path: Path, source: str) -> None:
    cleaned = code_without_comments_or_strings(source)
    pairs = {")": "(", "]": "[", "}": "{"}
    stack = []
    for line_number, ch in enumerate(cleaned, start=1):
        if ch in "([{":
            stack.append(ch)
        elif ch in ")]}":
            if not stack or stack.pop() != pairs[ch]:
                raise ValueError(f"{path.relative_to(ROOT)}: mismatched delimiter near line {line_number}")
    if stack:
        raise ValueError(f"{path.relative_to(ROOT)}: unclosed delimiter(s): {''.join(stack)}")

def main() -> int:
    missing = [item for item in REQUIRED_FILES if not (ROOT / item).is_file()]
    if missing:
        print("Missing required project files:")
        for item in missing:
            print(f"  - {item}")
        return 1

    version_text = (ROOT / "ProjectSettings/ProjectVersion.txt").read_text(encoding="utf-8")
    if "m_EditorVersion: 2022.3.62f1" not in version_text:
        print("Unexpected Unity Editor version. Expected 2022.3.62f1.")
        return 1

    try:
        json.loads((ROOT / "Packages/manifest.json").read_text(encoding="utf-8"))
        checked = 0
        for folder in (ROOT / "Assets/Scripts", ROOT / "Assets/Editor"):
            for path in sorted(folder.rglob("*.cs")):
                source = path.read_text(encoding="utf-8")
                check_delimiters(path, source)
                checked += 1
    except (OSError, UnicodeError, json.JSONDecodeError, ValueError) as exc:
        print(f"Project validation failed: {exc}")
        return 1

    print(f"Preflight passed: {len(REQUIRED_FILES)} required files, valid package JSON, and {checked} C# files with balanced delimiters.")
    print("This is a source/configuration check, not a Unity compile or Android device test.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
