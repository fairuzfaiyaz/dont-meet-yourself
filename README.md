# Don't Meet Yourself

![Launch art for Don't Meet Yourself](marketing/thumbnail-1-video-store.png)

A co-op Roblox horror game for 1 to 4 players. Every time the night rewinds, copies of you repeat exactly what you just did. **If one sees you, you're caught.**

### [▶ Play it on Roblox](https://www.roblox.com/games/112290659732176/Dont-Meet-Yourself)

## Pictures

<img src="marketing/icon.png" alt="Game icon: half you, half your red-eyed copy" width="256">

![Launch art: three copies in the hotel hallway](marketing/thumbnail-2-hotel.png)

![Rough preview of the rooms. The lighting looks different in Roblox.](docs/preview-v2.png)

The first three pictures on this page are launch art, not screenshots. The last one is a rough preview of the rooms.

## Open it in Roblox Studio

Use this if you want to look inside the game or change it.

1. Download the newest file in [`builds`](builds).
2. Double-click it to open it in Roblox Studio.
3. Press **F5** to play and **Shift+F5** to stop.

## How a round works

1. Stand on a mat in the break room to vote for the video store or the hotel.
2. Carry each glowing item to the place with the same name.
3. When the tape ends, the night rewinds and your copies appear.
4. Stay out of their sight. If a friend gets stuck in static, hold the button to rescue them.
5. Between tapes, pick a curse card. Harder curses pay more.
6. On the last tape one copy glitches. If it sees you, it leaves its route and chases you.
7. Survive all three tapes.

## What's in here

| Folder | What it holds |
| --- | --- |
| `builds` | Finished game files, one per version |
| `src` | The game's code. Start with `Config.luau`, which has the numbers for speed, time and difficulty |
| `tools` | Scripts that build the rooms, pack the game file and test it with simulated players |
| `marketing` | The icon, thumbnails, game description and portfolio text |
| `preview` | Draws rough pictures of the rooms without Roblox |

The game file is made from `src` and `tools`. Changes you make inside Roblox Studio don't come back here by themselves.

## Build and test

These steps need [Lune](https://github.com/lune-org/lune). Run them from this folder.

```
lune run tools/build v3     # makes builds/Dont Meet Yourself v3.rbxl
lune run tools/verify       # checks that the file opens and its scripts compile
lune run tools/test 1 1     # simulated rounds: random seed, then place (1 store, 2 hotel)
                            # add a group size (1, 2 or 4) to test only that
```
