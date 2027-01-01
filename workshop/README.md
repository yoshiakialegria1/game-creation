# Workshop: how the games are made

You only need this folder to change the games, not to play them. It runs on Linux with Python 3.13. Pictures and the browser tests also need Node with Playwright.

## Change the Roblox game
Once, in a fresh copy of the repository:
```bash
bash setup.sh
```
Build the game into `out/`:
```bash
bash mk.sh
```
Test it. This plays the whole game many times in a stand-in for Roblox, alone and together, and takes about three minutes:
```bash
bash runall.sh
```
Put it where the player opens it:
```bash
cp out/TheLastExamination.rbxl ../the-last-examination-roblox/
```

### Test it inside the real Roblox Studio
The stand-in cannot know everything. So there is a robot in `studio` that plays the whole game by itself inside Roblox Studio, writes down every mistake, and shows a report at the end. Only the test copy has it, never the game itself, and outside Studio it does nothing. Make the test copy, and try the robot here first:
```bash
tools/bin/lune run studio/build.luau
tools/bin/lune run studio/try.luau alone
```
Then open `out/TheLastExamination-test.rbxl` in Studio, press **Play**, and leave its window in front for three to ten minutes, depending on how fast the computer is. With **Server & Clients** instead of **Test**, two or three robots play the night together. At the end, the page can be copied, and the same words are in the Output window.

### What is where
`source` means `../the-last-examination-roblox/source`.

| To change | Edit |
|---|---|
| Walking, doors, light, menus, playing together, saving, and the part in 1958 | the scripts in `source` |
| What happens in the rest of the story | `part_*.luau`, `patch_story.py`, `patch_story2.py`, `patch_story3.py` |
| Papers, evidence, objectives, questions | `data.py`, and `more_data.py` for the cellar and 1958 |
| What Daniel, Nell and Theo say and can do | `family_text.py` |
| The robot that tests it in Studio | `studio` |
| The things in the rooms | `details.luau` |
| The car park, the cellar, 1958 | `outside.luau`, `below.luau` |
| Sounds | `sounds.json` |

Do not edit `Story.luau`, `Text.luau`, `Layout.luau` or the `img_` files in `source` by hand: the build writes them. `Starts.luau` is written by `tools/bin/lune run play.luau walk snap`.

`world.json` and the `low_` files are the rooms and the simple figures, taken from the browser game. The browser game scatters its small things by chance, so these files cannot be made again exactly. Keep them.

### Look at it without Roblox
A room, seen from one point toward another, both as x, y, z in metres, then which rooms are lit and how wide the view is:
```bash
./shot.sh a "hide=fireOpen wait" 200 "0 0" '[[-0.4,1.62,-2.2,-4,1,-6,"A",60]]' a.png
```
The menus. The numbers are the screens listed in `ui5.luau`, and each becomes `ui_02.png` and so on:
```bash
tools/bin/lune run ui5.luau && node uione.js 02
```

## Change a person
Get the free MakeHuman bodies first (CC0, about 100 MB), and the people as they stand in the browser game:
```bash
bash bodies/fetch.sh && node extract.js
```
Then, for one of the family (`Daniel`, `Nell` or `Theo`), and build the game again:
```bash
python3 bodies/family.py Nell && python3 mesh.py Nell && bash mk.sh
```
- Mrs. Vane is `bodies/vane.py`, then `mesh.py Vane`.
- Ruth, Dr. Ward, Officer Bennett and the browser game's Daniel are `bodies/bake.py`, which writes into the browser game. Then `extract.js`, and `mesh.py Ruth`, `Hand`, `Ward`, `WardStanding` or `Bennett`.
- The morgue sheets, the pillow and the blanket are `bodies/vane.py`, `node sheets.js`, `python3 sheets.py`, then `mesh.py SheetBody`, `SheetFlat`, `SheetPillow` or `SheetVane`.

## Test the browser game
```bash
node browser/play.js full
```
The word is the ending to play for: `full`, `open`, `hand`, `false`, `official` or `unproven`. `browser/reach.js` checks that everything can be walked to.
