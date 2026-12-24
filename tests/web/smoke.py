"""Browser check of the real web build under the homeserver's CSP.

    python3 tests/web/smoke.py [--url https://tombra.ddns.net] [--shots DIR]
                                [--browser webkit]   (the engine of Safari on iPhone)

Without --url it serves the module locally (tests/web/serve.py). Opens the
game on a landscape phone and a desktop window, waits until the engine has
drawn the planet, starts level 1, and fails on any console error or CSP violation.
Needs: pip install playwright fastapi uvicorn, and a Chromium
(CHROMIUM_PATH=/path/to/chrome to use one that is already installed).
"""

import argparse
import base64
import os
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

from playwright.sync_api import Browser, sync_playwright

HERE = Path(__file__).resolve().parent
VIEWPORTS = {"phone-landscape": (844, 390), "desktop": (1280, 720)}
# Into level 1 (the only one open in a fresh save): the first tap starts the
# opening film, the second one skips it, so the slim engine also runs the film,
# the level's shaders, panels, sounds and music.
TAPS = {
    "phone-landscape": {"film": (185, 210), "level": (765, 33)},
    "desktop": {"film": (205, 376), "level": (1190, 36)},
}
# Godot logs these at start in every browser; they are not errors of the game.
IGNORED = ("AudioContext", "audio", "WebGL: INVALID_ENUM: getParameter",
           # The browser asks for a favicon on its own; the arcade page has none either.
           "favicon.ico",
           # Logged alongside the HTTP line above, which names the URL.
           "Failed to load resource")


# Runs in a blank page, so the comparison needs no image library in Python.
COMPARE = """async (shots) => {
  const [a, b] = await Promise.all(shots.map(async (png) => {
    const img = new Image();
    img.src = 'data:image/png;base64,' + png;
    await img.decode();
    const c = document.createElement('canvas');
    [c.width, c.height] = [img.width, img.height];
    const ctx = c.getContext('2d');
    ctx.drawImage(img, 0, 0);
    return ctx.getImageData(0, 0, c.width, c.height).data;
  }));
  let changed = 0;
  for (let i = 0; i < a.length; i += 4)
    if (Math.abs(a[i] - b[i]) + Math.abs(a[i + 1] - b[i + 1]) + Math.abs(a[i + 2] - b[i + 2]) > 75) changed++;
  return changed / (a.length / 4);
}"""


def share_changed(browser: Browser, a: bytes, b: bytes) -> float:
    """Share of the pixels that clearly differ between two screenshots."""
    page = browser.new_page()
    try:
        return page.evaluate(COMPARE, [base64.b64encode(p).decode() for p in (a, b)])
    finally:
        page.close()


def wait_for(url: str, seconds: float = 20.0) -> None:
    end = time.time() + seconds
    while time.time() < end:
        try:
            urllib.request.urlopen(url, timeout=2)  # noqa: S310 - feste lokale Adresse
            return
        except Exception:
            time.sleep(0.3)
    raise SystemExit(f"server at {url} did not come up")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", default="")
    ap.add_argument("--shots", default="/tmp/conquest-shots")  # noqa: S108 - feste Ausgabe für Screenshots
    ap.add_argument("--browser", choices=("chromium", "webkit"), default="chromium")
    args = ap.parse_args()
    server = None
    base = args.url.rstrip("/")
    if not base:
        server = subprocess.Popen([sys.executable, str(HERE / "serve.py"), "8077"])
        base = "http://127.0.0.1:8077"
        wait_for(base + "/game/conquest/api/health")
    shots = Path(args.shots)
    shots.mkdir(parents=True, exist_ok=True)
    problems: list[str] = []
    try:
        with sync_playwright() as p:
            if args.browser == "webkit":
                browser = p.webkit.launch()
            else:
                exe = os.environ.get("CHROMIUM_PATH") or None
                browser = p.chromium.launch(executable_path=exe, args=[
                    "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
            for name, (w, h) in VIEWPORTS.items():
                page = browser.new_page(viewport={"width": w, "height": h})
                errors: list[str] = []
                page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)
                page.on("pageerror", lambda e: errors.append(str(e)))
                page.on("response", lambda r: errors.append(f"HTTP {r.status} {r.url}") if r.status >= 400 else None)
                music: list[str] = []
                page.on("request", lambda r: music.append(r.url) if "music_" in r.url else None)
                page.goto(base + "/game/conquest")
                page.wait_for_selector("#canvas")
                # The status overlay disappears once the engine has started.
                page.wait_for_function(
                    "() => { const s = document.getElementById('status');"
                    " return !s || getComputedStyle(s).visibility === 'hidden' || s.style.display === 'none'; }",
                    timeout=60000)
                page.wait_for_timeout(4000)
                page.screenshot(path=str(shots / f"{name}.png"))
                before = page.screenshot()
                if music:
                    problems.append(f"{name}: music is loaded before the first tap")
                for step, (x, y) in TAPS[name].items():
                    page.mouse.click(x, y)
                    page.wait_for_timeout(4000)
                    page.screenshot(path=str(shots / f"{name}-{step}.png"))
                    after = page.screenshot()
                    if share_changed(browser, before, after) < 0.1:
                        problems.append(f"{name}: the tap to the {step} changed nothing")
                    before = after
                if not music:
                    problems.append(f"{name}: no music was asked for")
                for e in errors:
                    if not any(i in e for i in IGNORED):
                        problems.append(f"{name}: {e}")
                page.close()
            browser.close()
    finally:
        if server:
            server.terminate()
    for prob in problems:
        print("FAIL", prob)
    print("ok" if not problems else f"{len(problems)} problem(s)", "- screenshots in", shots)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
