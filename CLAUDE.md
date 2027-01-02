# BallisticBob (Bob The Conqueror) – Hinweise für Claude Code

Godot 4.8 Spiel (Aufbau und Eroberung auf kleinen Planeten), als Web-Build über den Homeserver ausgeliefert (Submodul `modules/conquest` dort, Route `/game/conquest`). Später ggf. iOS-App: `docs/decisions/001-godot-for-web-and-ios.md` beachten (kein web-only Code, Touch zuerst, nur Assets mit passender Lizenz, `docs/credits.md` pflegen).

## Git
- Default-Branch ist `master`. Nie direkt darauf pushen. Immer Branch und Pull Request, Merge nur durch Tom (Merge-Commit, damit der Submodul-Zeiger im Homeserver gültig bleibt).
- Ausnahme Auto-Merge (Homeserver ADR-039): Label `automerge` nur setzen, wenn der PR ausschließlich Doku ändert (`docs/**/*.md`, `README.md`, `CHANGELOG.md`, nur hinzugefügt/geändert, höchstens 10 Dateien und 400 Zeilen), kein `CLAUDE.md`, nichts unter `.github/` oder `.claude/`, kein Code, keine Config, keine Submodul-Zeiger. Bei Zweifeln kein Label. Der Workflow `automerge.yml` merged erst nach grüner CI auf aktuellem `master`; selbst mergen bleibt verboten.
- `web/` nie in einem PR ändern: die CI exportiert es nach dem Merge, committet es auf `master` und der Homeserver-Bot (`bump-conquest.yml`) zieht den Zeiger nach (Wiederherstellen: `git checkout origin/master -- web`). Lokal exportieren (`godot/tools/export_web.sh`) nur zum Testen.
- Versionen: jeder Merge, der das Spiel ändert, wird automatisch ein Patch-Release (`VERSION` zählt der Bot hoch, Tag `vX.Y.Z`). Für Minor/Major (z. B. neuer Meilenstein `0.2.0`) im PR selbst `VERSION` erhöhen. 0.x solange Prototyp.
- Submodul `.ai-toolchain`: nach dem Clone `git submodule update --init --recursive`, dann `bash .ai-toolchain/setup.sh`. Danach die Claude-Code-Sitzung neu starten.

## Prüfung vor jedem Push (Entscheidung von Tom, 2027-01-01)
- Vor jedem Push Lint und die betroffenen Tests lokal ausführen.
- Review: Ändert ein PR mehr als etwa 30 Zeilen produktiven Code (ohne Tests, Doku, generierte Dateien, Submodul-Zeiger), vor dem Öffnen einen unabhängigen Subagenten als Reviewer starten, nur mit Kurzplan und Diff. Rolle: `.ai-toolchain/agents/reviewer.md` (vorher `git submodule update --init .ai-toolchain`). Ist der Agent `reviewer` nicht geladen, einen allgemeinen Subagenten mit dieser Datei als Rolle starten. BLOCKER und MAJOR vor dem PR beheben.
- Security-Review (`.ai-toolchain/agents/security.md`): unabhängig von der Größe, aber nur bei Änderungen an Login, Rechten, Nutzereingaben, Uploads, Datenbank oder Deploy.
- Diese Regel erlaubt ausdrücklich, dafür Subagenten zu starten. Der volle `/feature`-Ablauf ist nicht vorgeschrieben.

## Tests
- Godot: `godot --headless --path godot -s tests/run_tests.gd` (eine Suite: `-- test_economy`)
- Lint: `cd godot && gdlint $(git ls-files '*.gd')`
- CSP: `python3 tests/web/check_csp.py`
- Regeln der Export-Skripte: `python3 -m unittest discover -s tests/release`
- Browser (echter Build, echte CSP): `python3 tests/web/smoke.py` (läuft in der CI auch für PRs)

## AI-Toolchain
Agents und Skills liegen im Submodul `.ai-toolchain` (Symlinks in `.claude/`). Beim Start einer Sitzung ist es oft leer, dann sind Agents und Skills nicht geladen. Das ist kein Hindernis: `git submodule update --init .ai-toolchain`, danach die Dateien direkt lesen.

**Gezielt nutzen (Entscheidung von Tom, 2027-01-02):** Vor der Arbeit nur die Zeilen lesen, die zur Aufgabe passen, Pfade unter `.ai-toolchain/skills/`. Im PR unter „Geprüft“ in einem Satz nennen, welche Anleitung gelesen wurde und was sie geändert hat.

| Aufgabe | Vorher lesen |
| --- | --- |
| Neues oder umgebautes Level, Balance | `game-content/SKILL.md`, `game-content/level-tests.md` (Punkte 2 bis 4 und 9a) |
| Figuren, Gebäude, Gelände, Effekte, Oberfläche | `game-art/SKILL.md`, `game-art/godot.md` |
| Spiel oder Level prüfen und bewerten | `playtest/SKILL.md`, `playtest/rating.md` (besonders 14 bis 20, 27 und 29) |
| Bedienung, HUD, Karten am Handy | `game-content/design-checks.md`, Abschnitte „Feedback“ und „Querformat“ |
| Entwürfe, die Tom vorab sehen soll | `design-sheet/SKILL.md` |
| Musik, Töne, Ladezeit | `game-content/SKILL.md` (Punkte 6 bis 9) |

- Viele Beispiele stammen aus PhysicsGame (Stick, Schub, 2D). Den Gedanken übernehmen, nicht die Zahl. Regeln dieses Repos, `docs/art-style.md` und Toms Vorgaben gehen vor.
- Kleine Fehlerbehebungen und Textänderungen brauchen keine Anleitung. Der volle Ablauf `/feature` läuft nur, wenn Tom ihn verlangt.
