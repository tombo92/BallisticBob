"""Browser check of the real web build under the homeserver's CSP.

    python3 tests/web/smoke.py [--url https://tombra.ddns.net] [--shots DIR]
                                [--browser webkit]   (the engine of Safari on iPhone)

Without --url it serves the module locally (tests/web/serve.py). Opens the
game on a landscape phone and a desktop window, checks that the loading page
says what happens and stays until the opening film has something to show, starts
the film and level 1, and fails on any console error or CSP violation. An upright
phone has to be asked to turn. Also loads the page with the engine missing: it has to say so and offer another try.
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
from playwright.sync_api import TimeoutError as PlaywrightTimeout

HERE = Path(__file__).resolve().parent
VIEWPORTS = {"phone-landscape": (844, 390), "desktop": (1280, 720)}
# A fresh save starts with the opening film, which runs by itself. The first tap
# goes into the film and turns the sound on, the second one skips it into level 1,
# so the slim engine also runs the film,
# the level's shaders, panels, sounds and music.
TAPS = {
    "phone-landscape": {"film": (422, 200), "level": (802, 33)},
    "desktop": {"film": (640, 400), "level": (1240, 36)},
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


# Share of a picture that is not simply the blue of an empty canvas.
DRAWN = """async (png) => {
  const img = new Image();
  img.src = 'data:image/png;base64,' + png;
  await img.decode();
  const c = document.createElement('canvas');
  [c.width, c.height] = [img.width, img.height];
  const ctx = c.getContext('2d');
  ctx.drawImage(img, 0, 0);
  const d = ctx.getImageData(0, 0, c.width, c.height).data;
  let drawn = 0;
  for (let i = 0; i < d.length; i += 4)
    if (Math.max(d[i], d[i + 1]) > 110) drawn++;
  return drawn / (d.length / 4);
}"""


def share_drawn(browser: Browser, shot: bytes) -> float:
    page = browser.new_page()
    try:
        return page.evaluate(DRAWN, base64.b64encode(shot).decode())
    finally:
        page.close()


def check_without_video(browser: Browser, url: str) -> list[str]:
    """When the film does not come as a video, it is drawn live."""
    page = browser.new_page(viewport={"width": 844, "height": 390})
    try:
        page.route("**/film_opening.*", lambda r: r.abort())
        page.goto(url)
        page.wait_for_selector("#status", state="detached", timeout=90000)
        poster = page.screenshot()
        page.wait_for_timeout(9000)
        if page.locator("#film").count():
            return ["a video that never came is still in the page"]
        if share_changed(browser, poster, page.screenshot()) < 0.1:
            return ["without its video the film does not start"]
        return []
    finally:
        page.close()


def check_upright(browser: Browser, url: str) -> list[str]:
    """Held upright, a phone is asked to turn and the game waits; then it goes on."""
    upright, sideways = {"width": 390, "height": 844}, {"width": 844, "height": 390}
    page = browser.new_page(viewport=upright, has_touch=True, is_mobile=True)
    problems = []
    try:
        page.goto(url)
        page.wait_for_timeout(6000)
        if not page.locator("#status").count():
            problems.append("the game is built while the phone is upright")
        if not page.locator("#turn").is_visible():
            problems.append("an upright phone is not asked to turn")
        if page.evaluate("() => document.getElementById('film')?.currentTime ?? 0") > 0.5:
            problems.append("the film runs behind the request to turn the phone")
        page.set_viewport_size(sideways)
        page.wait_for_selector("#status", state="detached", timeout=90000)
        page.wait_for_timeout(1000)
        if page.locator("#turn").is_visible():
            problems.append("the request to turn the phone stays when it is turned")
        before = page.screenshot()
        page.wait_for_timeout(8000)
        if share_changed(browser, before, page.screenshot()) < 0.1:
            problems.append("the game does not go on after the phone is turned")
        return problems
    finally:
        page.close()


def check_failed_start(browser: Browser, url: str) -> list[str]:
    """Without the engine the page must say so, not stay blue for ever."""
    page = browser.new_page(viewport={"width": 844, "height": 390})
    try:
        page.route("**/conquest.wasm", lambda r: r.fulfill(status=404, body=""))
        page.goto(url)
        page.wait_for_selector("#status-again", state="visible", timeout=30000)
        return []
    except PlaywrightTimeout:
        return ["a start that failed shows no message and no button"]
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
                if not page.locator("#status-label").is_visible():
                    problems.append(f"{name}: the loading page does not say that it loads")
                # The loading page goes once the engine has drawn something.
                page.wait_for_selector("#status", state="detached", timeout=90000)
                poster = page.screenshot()
                if share_drawn(browser, poster) < 0.02:
                    problems.append(f"{name}: an empty screen follows the loading page")
                page.wait_for_timeout(4000)
                page.screenshot(path=str(shots / f"{name}.png"))
                before = page.screenshot()
                if share_changed(browser, poster, before) < 0.1:
                    problems.append(f"{name}: the film does not start by itself")
                # WebKit on Linux may lack the codecs; then the film is drawn live.
                film = page.evaluate("() => document.getElementById('film')?.currentTime ?? 0")
                if args.browser == "chromium" and not film > 0.5:
                    problems.append(f"{name}: the film does not run as a video ({film} s)")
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
            problems += check_without_video(browser, base + "/game/conquest")
            problems += check_upright(browser, base + "/game/conquest")
            problems += check_failed_start(browser, base + "/game/conquest")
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
