<p align="center"><img src="docs/logo.png" alt="WarpUI" width="520"></p>

A clean interface for **Warhammer Online: Return of Reckoning**. It replaces the health frames, nameplates, group, cast bar, chat, map, bags and more, and needs no other addon.

![Classic style](docs/classic.png)

## Install

1. Close the game completely.
2. Download the ZIP from [Releases](../../releases), or use **Code → Download ZIP**.
3. Copy the `Interface` folder into your Return of Reckoning folder.
4. Start the game and type `/warp`.

A new character is ready to play right away. The screen is arranged for your class at the first login.

## What you get

- **Two styles.** Clean is modern and flat. Classic is round, close to the game's own frames. Switch at any time, nothing moves.
- **Health frames** for you, both targets, party, warband and scenario groups, in class colors if you like
- **Nameplates** with buffs above your target
- **Tank tools:** a line to the ally you guard, with the distance, and buttons for Assist and Guard
- **Click casting** and marks for what you can cleanse
- **Cast bar, class resource, stun timer and combat text**
- **Chat without a window, map with status icons, battlefield and quest list**
- **Bags, character window, ability list, loot rolls and scoreboard**
- **Made for big fights.** Frames update when something happens instead of checking all the time.

Every part can be switched off.

| Clean | Settings | Layouts |
|---|---|---|
| ![Clean style](docs/clean.png) | ![Settings](docs/settings.png) | ![Layouts](docs/layouts.png) |

The pictures are drawn from the addon's own files outside the game.

## Commands

| Type | To |
|---|---|
| `/warp` | open the settings |
| `/edit` | move and resize frames |
| `/warp layouts` | pick a layout and a style |
| `/warp fix` | open the fixes if something looks wrong |

## Something broken?

Type `/reloadui`, then open an [issue](../../issues) and say what you did and what you saw. A screenshot helps most. The file `SavedVariables.lua` in the WarpUI folder under `user/settings` holds a list of errors. It also holds names of players the addon has seen, so look through it before you share it.

## Thanks

WarpUI builds on ideas from many addon authors. See [CREDITS.md](CREDITS.md).

WarpUI is a fan project. It is not connected to Games Workshop, Mythic Entertainment, Electronic Arts or the Return of Reckoning team.
