"""
Bob The Conqueror — a settle-and-conquer game on tiny planets.

Self-contained git submodule: router + Godot web export.
Repository: https://github.com/tombo92/BallisticBob

Mounted by the homeserver at ``modules/conquest/``; the game registry
autodiscovers any ``modules/<name>/router.py`` and includes its router.

Routes:
  /game/conquest               the Godot game (a short notice while the
                               web export is missing)
  /game/conquest/play/<file>   Godot web export assets (revalidated)
  /game/conquest/api/health    asset check

The game page needs WebAssembly, so the gateway must send it a CSP whose
script-src contains 'wasm-unsafe-eval'. The page has no inline script
(godot/page/). Every other page keeps the strict policy.

Who may open the game is decided by the gateway's maintenance switch, not
here: while the game is switched off only admins get through.
"""

from __future__ import annotations

import gzip
from pathlib import Path

from fastapi import APIRouter, HTTPException, Request
from fastapi.responses import FileResponse, HTMLResponse, Response

router = APIRouter(prefix="/game", tags=["games"])

_MODULE_DIR = Path(__file__).resolve().parent
_VERSION_FILE = _MODULE_DIR / "VERSION"
_WEB_DIR = _MODULE_DIR / "web"
_GAME_HTML = _WEB_DIR / "conquest.html"
# Relative asset URLs in Godot's page resolve against this.
_PLAY_BASE = "/game/conquest/play/"

# Godot web export files. Anything else in web/ is never served.
_PLAY_FILES = {
    "conquest.js": "application/javascript",
    "conquest.wasm": "application/wasm",
    "conquest.pck": "application/octet-stream",
    "conquest.png": "image/png",
    "conquest.icon.png": "image/png",
    "conquest.apple-touch-icon.png": "image/png",
    "conquest.boot.js": "application/javascript",
    "conquest.music.js": "application/javascript",
    "conquest.board.js": "application/javascript",
    "conquest.loading.jpg": "image/jpeg",
    "conquest.audio.worklet.js": "application/javascript",
    "conquest.audio.position.worklet.js": "application/javascript",
    # The opening film, fetched when it is about to be shown (film_video.gd).
    "film_opening.mp4": "video/mp4",
    "film_opening.webm": "video/webm",
    # Music, fetched by the game after the first tap (godot/scenes/music.gd).
    **{f"music_{track}.ogg": "audio/ogg" for track in ("opening", "menu", "village", "battle", "foe", "moon")},
}
# Pre-compressed copies written by godot/tools/export_web.sh, best first.
# conquest.wasm exists only compressed.
_ENCODINGS = (("br", ".br"), ("gzip", ".gz"))
_REQUIRED = ("conquest.html", "conquest.boot.js", "conquest.js", "conquest.wasm.br", "conquest.wasm.gz", "conquest.pck")

_MISSING_PAGE = """<!doctype html><html lang="de"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Bob The Conqueror</title></head>
<body style="font-family:system-ui,sans-serif;background:#17224a;color:#eef;
display:grid;place-items:center;min-height:100vh;margin:0;text-align:center">
<main><h1>Bob The Conqueror</h1><p>Der Web-Build fehlt noch.</p>
<p><a style="color:#ffd873" href="/game">Zur&uuml;ck zur Arcade</a></p></main></body></html>"""


def _version() -> str:
    try:
        return _VERSION_FILE.read_text(encoding="utf-8").strip()
    except OSError:
        return "0.0.0"


def _missing_assets() -> list[str]:
    return [name for name in _REQUIRED if not (_WEB_DIR / name).is_file()]


@router.get("/conquest", response_class=HTMLResponse)
async def conquest_page():
    """The Godot game, or a short notice while no web export is present."""
    if _missing_assets():
        return HTMLResponse(content=_MISSING_PAGE, status_code=503,
                            headers={"Cache-Control": "no-store"})
    html = _GAME_HTML.read_text(encoding="utf-8")
    # Godot's page loads conquest.js, .wasm and .pck by relative URL.
    html = html.replace("<head>", f'<head>\n<base href="{_PLAY_BASE}">', 1)
    return HTMLResponse(content=html, headers={"Cache-Control": "no-cache"})


@router.get("/conquest/play/{filename}")
async def conquest_play_asset(filename: str, request: Request):
    """Serve the Godot web export, revalidated with a content ETag.

    conquest.wasm is stored only as .br and .gz and sent with the matching
    Content-Encoding (every browser that runs WebAssembly takes both).
    """
    media_type = _PLAY_FILES.get(filename)
    if media_type is None:
        raise HTTPException(status_code=404)
    accepted = {e.split(";")[0].strip().lower()
                for e in request.headers.get("accept-encoding", "").split(",")}
    path, encoding = None, None
    for enc, ext in _ENCODINGS:
        candidate = _WEB_DIR / (filename + ext)
        if enc in accepted and candidate.is_file():
            path, encoding = candidate, enc
            break
    if path is None and (_WEB_DIR / filename).is_file():
        path = _WEB_DIR / filename
    headers = {"Cache-Control": "no-cache", "Vary": "Accept-Encoding"}
    if path is None:
        gz = _WEB_DIR / (filename + ".gz")
        if not gz.is_file():
            raise HTTPException(status_code=404)
        # A client that takes no compression at all: unpack the gzip copy.
        return Response(content=gzip.decompress(gz.read_bytes()),
                        media_type=media_type, headers=headers)
    stat = path.stat()
    etag = f'"{stat.st_size:x}-{stat.st_mtime_ns:x}-{encoding or "identity"}"'
    headers["ETag"] = etag
    if request.headers.get("if-none-match") == etag:
        return Response(status_code=304, headers=headers)
    if encoding:
        headers["Content-Encoding"] = encoding
    return FileResponse(path, media_type=media_type, headers=headers)


def health() -> dict:
    """Hook read by the gateway's arcade hub.

    ``demo``: playable, an early version the arcade marks as a demo
    (Tom, 2026-12-26; before that ``coming-soon``).
    """
    missing = _missing_assets()
    return {
        "ok": not missing,
        "status": "demo" if not missing else "error",
        "detail": None if not missing else f"missing assets: {', '.join(missing)}",
    }


@router.get("/conquest/api/health")
async def conquest_health():
    """Reports whether the module's own assets are present."""
    missing = _missing_assets()
    return {"ok": not missing, "version": _version(), "status": "demo" if not missing else "error", "missing": missing}
