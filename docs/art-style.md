# Art style and interface rules

Everything is drawn in code: 3D from sculpted meshes and small shaders, icons
with `draw_*` calls, sounds computed (short ones at start, guns and hits by
`godot/tools/sounds/make.py`). The pictures on surfaces are
painted by a script of ours (`godot/tools/textures/make.py`), never downloaded. The
rules come from the ai-toolchain (`skills/game-art`, design checks of the
`game-designer` agent) and are the same as in PhysicsGame.

## Surfaces
- **One card for everything** (`UiKit.card`): a night-blue surface with a
  hairline of light and a deep soft shadow. No glowing outlines.
- **One button** (`UiKit.button`) with a lower lip it sinks onto. Amber is for
  the main button, at most one per card; everything else is quiet blue.
- **Numbers sit in tinted pills** (`UiKit.pill`) next to their icon. Red
  (`Palette.SHORT`) means missing, never decoration.
- Interface colours live in `scenes/palette.gd`, nowhere else.

## Icons (`scenes/icon_art.gd`)
- Units are half the icon's height. Light from the top left: shadow tone, then
  a smaller copy towards the light in the base tone, then a thin ink outline.
- One polygon per shape. Below 12 px radius the fine parts are left out.
- Look at all of them: `xvfb-run godot --path godot --resolution 1400x720 -s
  tools/icon_sheet.gd -- icons.png`. A test draws each one in three sizes.

## What things are made of
- Everything has a surface: planks with grain, single tiles, masonry with joints,
  riveted plates, woven cloth, bark, straw, cracked rock. `Paint` decides it: a
  colour belongs to a material (`Grain.KINDS`), so a new model gets it for free.
- The ground is grass, forest floor, rock, snow and trodden earth, blended where
  they meet. The pictures are bright and grey enough that the paint sets the hue.
- Leaves, needles, blades and ferns are cards with a cut-out picture. Many small
  plants stand close together, and the small ones stay beside a road.
- Light comes from the sky side: what faces the ground or a corner is darker.
  Moss and snow lie on top of stones.
- Texts and colours come first: a surface never gets so busy that a figure or a
  mark gets lost on it.
- `Stage` steps down on slow phones: a little sharpness and grass, then bumps,
  contours, insects and clouds, then shadows. The pictures themselves always stay.

## The first seconds
- Nobody ever looks at an empty blue screen. The page (`page/shell.html`) shows
  Bob in his rocket and says what happens, and stays until the engine has drawn
  its first pictures. Building a planet blocks the page, so what moves there is
  CSS on transform or opacity only. A start that fails says so, with a button.
- The game then opens on the same picture, the poster of the film, which starts
  by itself without a start button; the first tap adds the sound.
  It comes each time the game is opened; Skip leads to the menu, and only the very
  first time into level 1.
- Up to the crash the film is a video on the web, recorded from the film itself
  (`tools/film/make.sh`); drawn live it stuttered on phones. Words, buttons and
  sounds are not part of it. The landing is live, so it runs into the game
  without a cut. Without the video the whole film is drawn live.
- What is not on screen yet is built later: `Crowd.dress_later()`.

## Language
- English is the language of the game: written in the code and level files, and
  what every new player sees. German is an option in the menu.
- Every new text gets its German line in `game/german.json`; `test_lang.gd` says
  which one is missing. Panels must fit a phone in both.
- Names: Glimmers, Fizzers (German: Rauscher), Baron Entropy (Baron Entropie).

## Planet and backdrop
- The look is **settlers in space**: red tile roofs, timber frames and sandy
  paths, next to glass domes, solar wings, antennas and rockets.
- The ground is one soft surface; biomes flow into each other. The tile grid
  is never drawn, reachable tiles show as discs instead.
- The Glimmer are a mushroom folk (`world/glimmer.gd`): a broad flat cap, under it
  a face in the shadow with two warm lights, a pleated robe. Calm and grown up,
  never cute: no big eyes, no cheeks, no hopping. They walk with even steps.
- Without work they are bored, and then they do absurd things with a straight face
  (`world/pranks.gd`): towers, dominoes, cart races, curling. While Fizzers are
  about, all that is to be seen of them is the cap.
- In level 1 the cap has grown and the robe is brown; whoever has learned a job
  carries a tool bag and a lamp. From level 2 on cap and suit are made of metal.
- The band round the cap, belt and cuffs tell the job. Only warriors have the
  whole top of the cap in their colour, so they stand out from far above.
- Bright cloth and a little light of their own (`Glimmer.LIT`): one often looks at
  them against the sun, and dark clothes drown in a village.
- Bob looks as in his own game (PhysicsGame, `bob_3d.gd`): huge cream head, tiny
  body, arms and legs. Crown and cape come with level 2. He lifts his face
  towards the player, who looks down on him.
- Water is the calmest and clearest colour of the planet: sand, shallow turquoise,
  deep blue, foam at the edge, soft light on the ground, a mirrored sky. Glitter
  only where the sun is.
- The Rauscher planet hangs in the sky above the village, and their ships
  start from there. It stays darker than anything the player owns.
- On the Rauscher planet everything is spiky, violet and lit in red. A
  captured tower turns the blue of the Glimmer and raises their flag.
- Flying between planets is one camera move, never a cut to a loading screen.
- Shapes are round and matte like clay, with a warm key light, one sun shadow
  and light in the windows. Colours for the world live in `world/paint.gd`.
- The backdrop (`scenes/backdrop.gd`) is dark on dark, in the level's own
  colour (`Palette.LOOKS`), and never competes with the planet.
- Marks have one meaning each: white ring = selected, yellow beam = the guide,
  red dots = the attackers' way, red dome = a shield that still holds, turquoise discs = in reach of a watch post.

## Layout
- The planet is the game: panels go to the side and the planet moves over
  (`PlanetView.side_shift`). On phones the wave and guide cards step back while
  the panel is open.
- With ten houses or more the build menu has filters (`BuildFilter`): all,
  mushrooms, food, materials, military, village. A new house needs its group in
  `Names.BUILD_GROUPS`; `test_build_menu.gd` fails without it. The filter is kept
  while the level is played; for a house out of sight the guide points at its filter.
- **Phones** (`UiKit.small`: less than 500 points on the short side) have an
  interface of their own, `PhoneUI` and `PhonePanel`. Tablets and computers never
  see it, and a change for phones belongs there, not into `GameUI`.
  - The stock is one thin line; a tap on it opens the overview, one on the free
    Glimmers their jobs. Nothing else stands in the upper half but the logbook,
    the next step and the wave.
  - The filters stand over the sheet and do not move when another one is tapped.
  - "Build" at the right thumb opens a sheet with big, named houses. Once one is
    picked only a low bar stays, so the planet is free to move the house about.
  - The next step puts the house it asks for into the hand: two taps to build.
  - A tap beside the planet closes what is open. Bob's words fold away once read.
  - What is still too high for Safari's bars is shrunk (`PhoneUI._shrink`), but
    `test_phone.gd` allows that only down to 0.84 at 812×356 design pixels, an
    iPhone 15 Pro in Safari.
  - In the menu the levels are narrower, the time stands without "Best time", and
    the leaderboard lies below the open world. `test_phone.gd` measures that
    nothing overlaps, in both languages.
- Smallest supported screen: 667×375 points. `test_cards_and_panel_fit_a_phone`
  opens every card and panel at that size, the build menu of tablets at 500
  points, the lowest window that gets it.
- Controls are at least 50 points high (45 on phones), text at least 13 design pixels.

## Motion and feedback
- Every tap is answered at once: a ripple on the planet, a sinking button, a
  sound. A choice that does not work can still be tapped and says why.
- Screens change through an iris on Bob's capsule. Things arrive 60 ms apart
  and ease out. Shaking dies away, nothing blinks.
- The world never stands still: smoke, flags, butterflies, clouds, blinking
  eyes, tools that swing in time with the work. Nothing of it takes input.
- Buildings rise out of the ground while they are built, a road rolls out, a
  ready building gets confetti and a won level fireworks before its card.

## Film, music and sound
- The opening film runs once before level 1, can always be skipped and be
  watched again from the menu. It ends in the level without a cut.
- It is told like a film: every shot has one thing to look at, a reason and a
  place in the music. Bob sits in his rocket and reacts to what happens.
- A hit has weight: flash, fireball, pressure wave, debris that keeps flying,
  smoke that stays, and the camera feels it. The ground keeps the marks.
- Every place has its music: menu, village, battle, the other planet. It fades,
  never stops hard, and gets quieter for important sounds.
- Guns sound like guns, never like a synthesizer: a hard crack, a deep push, fire
  that gets darker, an echo. Often heard ones have several takes (`Sfx.TAKES`).
- What you see working you can hear, only near the camera and never in a row at
  the same pitch.

## Contour and depth
- Houses, figures and wares have a thin dark line (never pure black), glowing
  parts have none. Walls get darker towards the ground.
- The crater is the stage of level 1: floor of ash, layers of earth in the wall,
  rays of burnt soil on the meadow, debris that belongs to the ship.

## Three ways to look
- Craft: golden double roofs with dormers, onion towers, striped cloth, flowers.
  Guard: battlements, spikes, armour, palisades, torches. Star: vaults, domes,
  shining rings, crystals.
- A way changes how a building is built, above all its roof, as well as its
  colours. Its place, size, door and tool stay (axe, saw, crane, barrel), so
  each one is still recognised at a glance.

## Metal and energy
- Metal is a cool blue grey, molten metal and fire orange, uranium green, power a
  bright cyan. A colour means the same in the world, on icons and in the panel.
- Energy is something you see: a glow in the core, light that runs along the
  roads to what gets the power, a dome over the village.
- What a player decided stays visible: a steel coat and a twin barrel change the
  post itself. Armoured Rauscher are bigger and wear plates.
- On a phone the stock takes two rows as soon as metal is there, and a panel
  shows a repair before it offers a decision.

## Gameplay rules behind the interface
- Every level asks for a decision that lasts. Each answer has an advantage
  (green, +) and a price (red, −), and the card names both. All answers can win.
  New decisions follow the same rule.
- The guide shows one thing at a time and points at it. It never blocks a player
  who does something else.
- Time is a bonus (third star), never a way to lose.
- Mistakes are cheap: a construction site can be torn down for its full
  material, a building for half.
- Waiting is optional: waves can be called early for a bonus, and the speed
  button lights up once there is nothing left to do.
- If a level cannot be won any more, the game says so and offers a restart; it
  never restarts by itself.
