"""Serve the module alone, with the homeserver's game-page CSP.

    python3 tests/web/serve.py [port]

For a local look at the web build and for tests/web/smoke.py; the real
check is the homeserver with the module mounted.
"""

import sys
from pathlib import Path

import uvicorn
from fastapi import FastAPI, Request

sys.path.insert(0, str(Path(__file__).resolve().parents[3]))
ROOT = Path(__file__).resolve().parents[2]
CSP = (ROOT / "tests" / "web" / "homeserver_csp.txt").read_text(encoding="utf-8").strip()

app = FastAPI()


@app.middleware("http")
async def csp(request: Request, call_next):
    response = await call_next(request)
    if request.url.path.rstrip("/") == "/game/conquest":
        response.headers["Content-Security-Policy"] = CSP
    return response


def main() -> None:
    import importlib.util

    spec = importlib.util.spec_from_file_location("conquest_router", ROOT / "router.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    app.include_router(mod.router)
    uvicorn.run(app, host="127.0.0.1", port=int(sys.argv[1]) if len(sys.argv) > 1 else 8077, log_level="warning")


if __name__ == "__main__":
    main()
