# BallisticBob (Bob The Conqueror) – Hinweise für Claude Code

Godot 4.8 Spiel (Aufbau und Eroberung auf kleinen Planeten), als Web-Build über den Homeserver ausgeliefert (Submodul `modules/conquest` dort, Route `/game/conquest`). Später ggf. iOS-App: `docs/decisions/001-godot-for-web-and-ios.md` beachten (kein web-only Code, Touch zuerst, nur Assets mit passender Lizenz, `docs/credits.md` pflegen).

## Git
- Default-Branch ist `master`. Nie direkt darauf pushen. Immer Branch und Pull Request, Merge nur durch Tom (Merge-Commit, damit der Submodul-Zeiger im Homeserver gültig bleibt).
- Ausnahme Auto-Merge (Homeserver ADR-039): Label `automerge` nur setzen, wenn der PR ausschließlich Doku ändert (`docs/**/*.md`, `README.md`, `CHANGELOG.md`, nur hinzugefügt/geändert, höchstens 10 Dateien und 400 Zeilen), kein `CLAUDE.md`, nichts unter `.github/` oder `.claude/`, kein Code, keine Config, keine Submodul-Zeiger. Bei Zweifeln kein Label.
- `web/` nach jeder Spieländerung mit `godot/tools/export_web.sh` neu bauen und im selben PR committen.
- Submodul `.ai-toolchain`: nach dem Clone `git submodule update --init --recursive`, dann `bash .ai-toolchain/setup.sh`. Danach die Claude-Code-Sitzung neu starten.

## Tests
- Godot: `godot --headless --path godot -s tests/run_tests.gd` (eine Suite: `-- test_economy`)
- Lint: `cd godot && gdlint $(git ls-files '*.gd')`
- Browser (echter Build, echte CSP): `python3 tests/web/smoke.py`

## AI-Toolchain
Agents und Skills liegen im Submodul `.ai-toolchain` (Symlinks in `.claude/`). Ablauf: `/feature <Aufgabe>`, Spiele zusätzlich `game-designer`, `game-content`, `game-art`, `playtest`.
