# Hungry Cars

A one-minute road hunt for [Minit Games](https://minit.studio), made with Defold.

Every car on the road has a power level. The rectangle under each car tells you
what it is relative to yours: white for you, green to eat, red to avoid. Eating
green cars raises your power; hitting red cars knocks it back down. Each run
also picks a level type - open road, trains, kamikaze, UFOs or a boss - and a
seeded set of player/enemy car models and paints.

## How to play

The round starts immediately: drag anywhere on the screen left or right to
steer. The car only moves sideways. Let go to coast. Green cars are weaker and
add their power to your score; red cars are stronger and cost you power. Score
is the power you gained in 60 seconds. First-time players get three short
in-game hints (steer, eat, avoid); returning players skip them.

## Project map

- `main/game.script` - round flow, power, score, input, HUD and tutorial.
- `main/traffic.lua` - spawning, movement and collisions for every hazard.
- `main/cars.lua` - the curated car catalogue and the seeded run loadout.
- `main/cars/*.go` - one model prototype per car. `main/game.go` has one
  on-demand factory per model, so only the selected five load at runtime.
- `main/main.collection` - 3D road/water scenery plus the HUD and tutorial.
- `minit_platform/` - the Minit SDK glue. Its render script is adapted here for
  a perspective 3D pass followed by the usual 2D overlay; the audio and layout
  modules are unchanged.
- `assets/` - car and scenery GLBs, fonts, sound effects, music and the 1x1 UI
  pixel atlas.
- `meta.json` - store description, controls, logic and config values.

## Build and upload

1. Open `game.project` in Defold and let it fetch the Minit SDK dependency.
2. Build or Build HTML5 to play. Audio unlocks on the first tap.
3. Describe/configure the game in `meta.json` (`round_seconds`, `seed`).
4. In Defold choose **Project > Minit: Package for Upload**, then upload the ZIP
   from `dist/` at [minit.studio](https://minit.studio).

Note: Defold 1.14.1 names the HTML5 bundle folder after the sanitized project
title, while the Minit packager looks for the raw title. Keep `title` in
`game.project` free of spaces and punctuation (here it is `HungryCars`), or
packaging fails with `index.html does not load the engine`. The player-facing
name can be changed on minit.studio after the first upload.

See the [meta.json reference](https://minit.studio/docs/meta-json-reference),
[writing your description](https://minit.studio/docs/writing-your-description)
and [limits & constraints](https://minit.studio/docs/limits-and-constraints).
