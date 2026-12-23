#!/usr/bin/env python3
"""Move the inline start-up script out of Godot's exported page.

    split_inline_script.py web/conquest.html

The homeserver's CSP has no 'unsafe-inline' for scripts (ADR-040), but
Godot's page starts the engine from one inline <script>. This rewrites the
page so it has none: Godot's config and threads flag move into inert
application/json blocks and the rest becomes conquest.boot.js next to the
page. Fails loudly if Godot's page looks different, so a Godot update cannot
silently bring the inline script back.
"""
import re
import sys
from pathlib import Path

PATTERN = re.compile(
    r"([ \t]*)<script>\n"
    r"const GODOT_CONFIG = (\{[^\n]*\});\n"
    r"const GODOT_THREADS_ENABLED = (true|false);\n"
    r"(.*?)</script>",
    re.S,
)
INLINE = re.compile(r"<script(?![^>]*\b(?:src|type)=)[^>]*>")
HEADER = (
    "// Starts the game once Godot's engine script has loaded. The page carries\n"
    "// Godot's values as inert JSON blocks, so it has no inline script\n"
    "// (godot/tools/split_inline_script.py, run by export_web.sh).\n"
    "const GODOT_CONFIG = JSON.parse(document.getElementById('godot-config').textContent);\n"
    "const GODOT_THREADS_ENABLED = JSON.parse(document.getElementById('godot-threads').textContent);\n"
)


def split(html: str) -> tuple[str, str]:
    m = PATTERN.search(html)
    if m is None:
        raise SystemExit("split_inline_script: Godot's start-up script looks different; adapt PATTERN")
    blocks = (
        f'{m.group(1)}<script type="application/json" id="godot-config">{m.group(2)}</script>\n'
        f'{m.group(1)}<script type="application/json" id="godot-threads">{m.group(3)}</script>\n'
        f'{m.group(1)}<script src="conquest.boot.js"></script>'
    )
    page = html[:m.start()] + blocks + html[m.end():]
    if INLINE.search(page):
        raise SystemExit("split_inline_script: an inline <script> is left in the page")
    return page, HEADER + m.group(4).rstrip() + "\n"


def main(path: Path) -> None:
    page, boot = split(path.read_text(encoding="utf-8"))
    path.write_text(page, encoding="utf-8")
    (path.parent / "conquest.boot.js").write_text(boot, encoding="utf-8")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
