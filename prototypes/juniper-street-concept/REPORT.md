<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Do template-personality neighbors plus a grid studio make one block feel like home? -->
<!-- Date: 2026-12-06 -->

# Concept Prototype Report: Juniper Street

> **Date**: 2026-12-06
> **Prototype Path**: Engine (Godot 4.7.2, GDScript, Compatibility renderer, web export)
> **Concept File**: none in the repo yet; the concept is the "City Life Sim: Ideas Brainstorm" doc

---

## Hypothesis

If the player spends ten minutes on one block chatting with neighbors whose lines come only
from a personality template plus a catchphrase, figuring out their favorite greeting and
gifts, and arranging a tiny studio on a grid, they will feel the cozy "this block is becoming
mine" pull. We will know it is true if a playtester (a) can tell the five neighbors apart by
voice without reading the personality tag, (b) reaches 2+ hearts with at least two neighbors
unprompted, and (c) rearranges the studio more than once, within a 10 to 15 minute session.

---

## Riskiest Assumption Tested

That template dialogue (no personal arcs) plus free CC0 kits is enough to make neighbors feel
like individuals and the block feel like home, and that it all runs in a browser.

- **Runs in a browser:** proven. The Web export (single-threaded, no special server headers)
  boots and plays in Chromium. Download is a 39.5 MB engine file (10 MB gzipped) plus a
  0.9 MB game pack.
- **CC0 kits look like one game:** largely proven for the city and furniture. KayKit's
  buildings, roads and furniture share one palette and read as a bright, cute block
  (see `evidence/`). Characters are the gap (below).
- **Template voices feel like individuals:** not yet tested. It needs a person to play it.

---

## Approach

Built in one session. Everything is generated in code from JSON data so it is quick to tune.

**Path chosen:** Engine
**Reason for path:** the question is about look and feel (does the block feel like home), and
the game ships in Godot; the brainstorm also asked for a look test of the kits side by side.

**Shortcuts taken (intentional):**
- One big `main.gd`; no architecture, no save system, no sound, no menus beyond naming the city
- Characters built from primitive shapes, because the Quaternius character host could not be
  reached from the build machine; KayKit has no modern-people pack
- Corner store freebies in place of money, jobs and shops
- Simple rectangle walk bounds, no physics or pathfinding; neighbors walk in straight lines
- Debug hop keys (F2 to F5) left in for playtest capture

---

## Result

No human has played it yet, so these are build observations from driving the browser build
with scripted input and screenshots, not playtest findings.

- The block reads well from the tilted top-down camera at morning and at night; streetlights,
  the sky color and the sun angle follow the real clock, and the ±6 hour shift works.
- Neighbors follow their schedules: in one session Marv walked from The Larkspur to his park
  bench when the clock moved to morning, and went back home at night.
- Talking works end to end: a loved gift (hot tea for Marv), his favorite greeting (a nod)
  and a chat took him from 0 to 1 heart and 6 of 10 points toward the next, with the toast
  "Marv's friendship grew! 1 heart." Wrong greetings get an in-character correction.
- Lines are distinct by personality on the page: Marv "I don't do much. I watch the weather.
  It's a full-time job." vs Auntie Pearl "Oh! A new face on Juniper Street! Welcome, welcome.
  Eat something, you look thin."
- The 6 x 6 studio fills fast: a futon, lamp, couch and cactus already use 14 of 36 tiles,
  which is the intended "space is a puzzle" feeling.
- Three bugs were found and fixed while building: neighbors froze mid-walk when the player
  passed near them; tall buildings on the south side hid the player from the camera; the
  default font has no heart glyph, so hearts are now drawn as icons.

---

## Metrics

| Metric | Value |
|--------|-------|
| Path used | Engine |
| Iterations to playable | 9 build-and-look rounds |
| Prototype duration | About 1 hour |
| Playtesters | 0 people (scripted browser runs only) |
| Feel assessment | Not assessed: the build machine renders in software at 2 to 3 fps, so movement feel could not be judged |
| Hypothesis verdict | Not tested yet |

---

## Recommendation: NOT ASSESSED — built but nobody has played it

The build answers the technical half of the riskiest assumption (it runs in a browser and the
CC0 city and furniture kits sit together), but the core question is about feeling, and only a
person playing for 10 to 15 minutes can answer it. Play it, then rerun the debrief (Phase 6):
hypothesis check, best moment, worst moment, surprise, and PROCEED, PIVOT or KILL.

Creative director review (CD-PLAYTEST): skipped. No rigor is set, so the review mode is solo,
and there is no written brief with pillars yet.

---

## If Proceeding

What the build already suggests for the design docs:

- **Core tuning values to start from:** walk speed 7 units/s, talk range 3.5, 10 points per
  heart, chat +3 (hourly), right greeting +4 (daily), gifts +9 / +4 / +2 / 0, nickname at
  3 hearts, 3 freebies a day (all in `data/tuning.json`)
- **Assumptions confirmed:** a 6 x 6 studio makes every tile count; one block with a park in
  the middle is enough space for five neighbors to feel present
- **Open risk:** characters. The primitive chibis are readable and cute but plainer than the
  KayKit buildings; the Quaternius base characters (13,000 triangles each) need a side-by-side
  test before committing
- **Emergent mechanics:** neighbors stopping to face you when you walk up made them feel
  aware of you; worth keeping

**Next steps (rigor minimal):** write `design/game-brief.md`, then `/create-stories` and
`/dev-story`. At standard or full rigor: `/design-review`, `/gate-check`, `/map-systems`,
`/design-system`.

---

## If Pivoting

Not decided. If the voices blur together in play, the first lever is more lines per
personality and sub-type (each has about 30 now) before adding personal story arcs.

---

## If Killing

Not decided.

---

## Lessons Learned

- **What assumptions were broken by actually building this?** Tall buildings on both sides of
  a street fight a tilted top-down camera; the south side has to stay low (hedges, park,
  sidewalk), which suits a block with a park at its heart anyway.
- **What surprised us that didn't show up in the brainstorm?** The free asset hosts are not all
  reachable from build machines; KayKit is mirrored on GitHub, Kenney and Quaternius were not
  reachable here. Characters are the asset gap for a modern city.
- **What would we test differently next time?** Play on real hardware from the start, and give
  a playtester the greeting puzzle with no hint to see if it is discoverable.

---

> *Prototype code location: `prototypes/juniper-street-concept/`*
> *This code is throwaway. Never refactor into production.*
