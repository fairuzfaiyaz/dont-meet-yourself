# Don't Meet Yourself

A co-op Roblox horror game for 1 to 4 players. Every time the night rewinds, copies of you repeat exactly what you just did. **If one sees you, you're caught.**

![Rough preview of the rooms. The lighting looks different in Roblox.](docs/preview-v2.png)

## Play it

1. Download the newest file in [`builds`](builds).
2. Double-click it to open it in Roblox Studio.
3. Press **F5** to play and **Shift+F5** to stop.

## How a round works

1. Stand on a mat in the break room to vote for the video store or the hotel.
2. Carry each glowing item to the place with the same name.
3. When the tape ends, the night rewinds and your copies appear.
4. Stay out of their sight. If a friend gets stuck in static, hold the button to rescue them.
5. Survive all three tapes.

## What's in here

| Folder | What it holds |
| --- | --- |
| `builds` | Finished game files, one per version |
| `src` | The game's code. Start with `Config.luau`, which has the numbers for speed, time and difficulty |
| `tools` | Scripts that build the rooms, pack the game file and test it with simulated players |
| `preview` | Draws rough pictures of the rooms without Roblox |

The game file is made from `src` and `tools`. Changes you make inside Roblox Studio don't come back here by themselves.

## Build and test

These steps need [Lune](https://github.com/lune-org/lune). Run them from this folder.

```
lune run tools/build v2     # makes builds/Dont Meet Yourself v2.rbxl
lune run tools/verify       # checks that the file opens and its scripts compile
lune run tools/test 1 1     # simulated rounds: random seed, then place (1 store, 2 hotel)
```
