"""The page around the game (godot/page/) fits Godot's export and the CSP.

Run: python3 -m unittest discover -s tests/release
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

_ROOT = Path(__file__).resolve().parents[2]
_PAGE = _ROOT / "godot" / "page"
_SHELL = (_PAGE / "shell.html").read_text(encoding="utf-8")
_BOOT = (_PAGE / "boot.js").read_text(encoding="utf-8")
_EXPORT = (_ROOT / "godot" / "tools" / "export_web.sh").read_text(encoding="utf-8")
_ROUTER = (_ROOT / "router.py").read_text(encoding="utf-8")


class Page(unittest.TestCase):
    def test_no_inline_script(self):
        self.assertIsNone(re.search(r"<script(?![^>]*\b(?:src|type)=)[^>]*>", _SHELL))
        self.assertIsNone(re.search(r"\son[a-z]+=", _SHELL))

    def test_godot_fills_in_what_the_start_needs(self):
        for name in ("$GODOT_CONFIG", "$GODOT_THREADS_ENABLED", "$GODOT_URL", "$GODOT_HEAD_INCLUDE"):
            self.assertIn(name, _SHELL)
        self.assertLess(_SHELL.index("$GODOT_URL"), _SHELL.index("conquest.boot.js"))
        preset = (_ROOT / "godot" / "export_presets.cfg").read_text(encoding="utf-8")
        self.assertIn('html/custom_html_shell="res://page/shell.html"', preset)

    def test_the_script_finds_its_elements(self):
        for name in re.findall(r"getElementById\('([^']+)'\)", _BOOT):
            self.assertIn(f'id="{name}"', _SHELL)

    def test_what_the_page_loads_is_exported_and_served(self):
        for name in ("conquest.boot.js", "conquest.music.js", "conquest.board.js", "conquest.loading.jpg"):
            self.assertIn(name, _SHELL)
            self.assertIn(f"$OUT/{name}", _EXPORT)
            self.assertIn(f'"{name}"', _ROUTER)

    def test_page_and_game_agree_when_the_phone_is_upright(self):
        rule = "(orientation: portrait) and (pointer: coarse)"
        self.assertIn(f"@media {rule} {{", _SHELL)
        self.assertIn(rule, (_ROOT / "godot" / "scenes" / "sideways.gd").read_text(encoding="utf-8"))

    def test_the_film_is_there_small_and_served(self):
        for kind in ("mp4", "webm"):
            film = _ROOT / "godot" / "films" / f"film_opening.{kind}"
            self.assertTrue(film.is_file(), film.name)
            self.assertLess(film.stat().st_size, 6_000_000, "too big for a phone on the road")
            self.assertIn(f'"{film.name}"', _ROUTER)
        self.assertIn("films/film_*.mp4", _EXPORT)
        self.assertIn("#film {", _SHELL)

    def test_what_moves_while_the_engine_blocks_the_page_needs_no_script(self):
        # Only transform and opacity run beside the page's own thread.
        for body in re.findall(r"@keyframes \w+ \{(.*?)\}\s*\n(?=[^\t ])", _SHELL, re.S):
            self.assertEqual(set(re.findall(r"([a-z-]+):", body)) - {"transform", "opacity"}, set())


if __name__ == "__main__":
    unittest.main()
