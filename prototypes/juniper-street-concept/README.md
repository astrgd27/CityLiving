<!-- PROTOTYPE - NOT FOR PRODUCTION -->
<!-- Question: Do template-personality neighbors plus a grid studio make one block feel like home? -->
<!-- Date: 2026-12-06 -->

# Juniper Street — concept prototype

**Status:** built, waiting for its first human playtest (verdict NOT ASSESSED). See [REPORT.md](REPORT.md).

## Hypothesis

If the player spends ten minutes on one block chatting with neighbors whose lines come only
from a personality template plus a catchphrase, figuring out their favorite greeting and
gifts, and arranging a tiny studio on a grid, they will feel the cozy "this block is becoming
mine" pull. It holds if a playtester (a) can tell the five neighbors apart by voice without
reading the personality tag, (b) reaches 2+ hearts with at least two neighbors unprompted, and
(c) rearranges the studio more than once, in a 10 to 15 minute session.

## What is in it

- **Juniper Street:** one block built from KayKit City Builder Bits (CC0): The Larkspur,
  Victorian Flats, Garden Apts, Cannery Lofts, The Halcyon, a corner store and a pocket park.
- **Five neighbors**, each a mix-and-match chibi built from simple shapes:
  Marv (Chill · Homebody), Auntie Pearl (Sweetheart · Caretaker), Big Sal (Grump · Deadpan),
  Lola Vex (Showoff · Influencer) and Theo (Conspiracist, a rare personality).
  Every line they say comes from their personality in `data/personalities.json`, with their
  catchphrase, the time of day and your friendship level mixed in. No personal story arcs.
- **Friendship:** 0 to 6 hearts. Chat (once an hour), find each neighbor's favorite greeting
  (once a day), and give one gift a day (loved, liked, neutral or disliked). At 3 hearts they
  start using a nickname for you; at 2 and 4 hearts their small talk gets warmer.
- **Schedules:** neighbors move between spots on the block by morning, afternoon, evening and
  night, and go indoors when they are home.
- **Your studio** in The Larkspur: a 6 x 6 floor grid. Press B inside to decorate with 16
  pieces of KayKit Furniture Bits (CC0). Pieces snap to tiles, rugs layer under furniture,
  and you can pick up, move, rotate and put away anything.
- **Real-time clock** from your computer, shiftable up to 6 hours either way, with day,
  golden hour and night lighting and streetlights.
- **The player names the city** at the start (default Port Calliope).
- **Corner store freebies:** 3 random gift items a day, standing in for money and shops.

## Controls

| Key | Does |
|---|---|
| WASD or arrows | Walk |
| E or Space | Talk, open doors, grab freebies |
| B (inside your studio) | Decorate; click furniture on the right, click a tile to place |
| R or right-click | Rotate the piece you are holding |
| Q | Put the held piece away |
| [ and ] | Shift the clock an hour back or forward (up to 6) |
| Esc | Leave a conversation, or stop decorating |
| F2 / F3 / F4 / F5 | Debug hops: your door, the park, the corner store, the next neighbor |

## How to run it

- **In a browser (easiest):** the `Prototype web preview` workflow publishes it to GitHub
  Pages on every push to `main`, once Pages is switched on (Settings, Pages, Source:
  GitHub Actions).
- **In the Godot editor:** install Godot 4.7.2 (free), open
  `prototypes/juniper-street-concept/project.godot`, press F5. For the browser build from the
  editor, install the export templates and use Remote Debug, Run in Browser.
- **From the command line:** `godot --path prototypes/juniper-street-concept`.

## Files

- `scripts/main.gd`: the block, clock, dialogue and UI (one big throwaway file)
- `scripts/neighbor.gd`, `scripts/chibi.gd`: neighbors and the shape-built characters
- `scripts/apartment.gd`: the studio grid and decorating
- `data/*.json`: every tuning value, all dialogue, neighbors, items and furniture
- `assets/`: the KayKit models used (CC0, licenses inside), see `CREDITS.md`
- `evidence/`: screenshots of the browser build running

## Findings

Not yet played by a person. Observations from the build-and-screenshot pass are in
[REPORT.md](REPORT.md).
