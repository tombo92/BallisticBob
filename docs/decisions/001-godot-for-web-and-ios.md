# 001: One Godot project for the web arcade and a possible iOS app

## Status

Accepted

## Date

2026-12-19

## Context

Bob The Conquerer starts in the homeserver arcade as a web game (`/game/conquest`).
Tom wants to keep the option to publish it later as an iOS app. The planet is a
sphere the player turns with a finger, with many small animated parts in the
style of Die Siedler, so the game needs real-time 3D on a phone in both places.
Decisions made now are cheap; switching engine or rewriting input and saves
later is not.

## Decision

1. **Engine and export.** One Godot 4.8 project (`godot/`) is the only source.
   The web build uses a slim web template with 3D (`engine/`, the same build
   PhysicsGame uses for its 3D chapters). iOS uses Godot's own iOS export
   (Xcode project, needs a Mac and an Apple developer account when the time
   comes); the preset is already in `godot/export_presets.cfg`.
2. **Renderer.** `gl_compatibility` (WebGL 2) for now, because the web needs it.
   Materials stay simple (vertex colours, `StandardMaterial3D`, no custom
   shaders that only one backend can run), so the iOS build can switch
   `rendering_method.mobile` to the Mobile renderer on Metal without changing
   the scenes.
3. **No web-only code in the game.** No `JavaScriptBridge`, no page tricks.
   Anything that differs by platform goes behind one small autoload when it
   is first needed. The simulation (`godot/sim/`) has no nodes at all.
4. **Touch first.** Every control works with one finger (drag to turn, tap to
   choose) and two fingers (pinch to zoom); the mouse is the emulation, not
   the other way round. Touch targets at least 44 pt; the HUD keeps clear of
   the iPhone's notch and home bar (safe area). Landscape only.
5. **Performance budget.** 60 fps on an iPhone 11 class phone and in a mid-range
   laptop browser. Repeated decoration goes through `MultiMesh`; meshes are
   primitives built in code; no real-time shadows until measured; the
   simulation runs on a fixed 10 Hz tick, separate from rendering.
6. **Saves.** Local only, in `user://` (IndexedDB in the browser, the app
   sandbox on iOS), as versioned JSON. The game never needs the homeserver to
   be playable; arcade scores are an optional extra on the web.
7. **Store requirements kept in mind.** No ads, no tracking, no account, no
   in-app purchases in the MVP, so the App Store privacy label stays at "Data
   not collected". A native export with the full game, not a web wrapper
   (App Store guideline 4.2).
8. **Assets and licences.** Only material that may ship commercially in an app
   store: made in code, made for this game, or under licences like OFL or CC0.
   No GPL, non-commercial or share-alike assets. Every third-party file is
   listed in `docs/credits.md` (Godot itself is MIT and named there too).

## Consequences

- The iOS port is an export and a store submission, not a rewrite.
- Some web conveniences (reading the page URL, browser storage APIs) are off
  limits in game code.
- Visual effects have to work on WebGL 2; anything heavier waits until it is
  measured on a phone.
- Credits and licences are kept up to date with every asset that is added.
