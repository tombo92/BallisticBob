"""The exported page must have no inline script (godot/tools/split_inline_script.py).

Run: python3 -m unittest discover -s tests/release
"""

from __future__ import annotations

import importlib.util
import json
import re
import unittest
from pathlib import Path

_ROOT = Path(__file__).resolve().parents[2]
_spec = importlib.util.spec_from_file_location(
    "split_inline_script", _ROOT / "godot" / "tools" / "split_inline_script.py"
)
split_inline_script = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(split_inline_script)

# The shape of Godot 4.8's own page (web_nothreads template).
GODOT_PAGE = """<head></head><body>
<script src="conquest.js"></script>
\t\t<script>
const GODOT_CONFIG = {"args":[],"executable":"conquest","fileSizes":{"conquest.pck":5}};
const GODOT_THREADS_ENABLED = false;
const engine = new Engine(GODOT_CONFIG);

(function () {
\tengine.startGame({});
}());
\t\t</script>
</body>"""


class SplitInlineScript(unittest.TestCase):
    def test_page_has_no_inline_script_afterwards(self):
        page, boot = split_inline_script.split(GODOT_PAGE)
        self.assertIsNone(split_inline_script.INLINE.search(page))
        self.assertIn('<script src="conquest.boot.js"></script>', page)
        self.assertLess(page.index("conquest.js"), page.index("conquest.boot.js"))

    def test_config_and_flag_survive_as_json(self):
        page, boot = split_inline_script.split(GODOT_PAGE)
        config = re.search(r'id="godot-config">(.*?)</script>', page).group(1)
        self.assertEqual(json.loads(config)["executable"], "conquest")
        self.assertIn('id="godot-threads">false</script>', page)
        self.assertIn("new Engine(GODOT_CONFIG)", boot)
        self.assertIn("engine.startGame", boot)

    def test_a_different_godot_page_fails_loudly(self):
        with self.assertRaises(SystemExit):
            split_inline_script.split("<script>\nconst x = 1;\n</script>")


if __name__ == "__main__":
    unittest.main()
