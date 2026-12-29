<p align="center"><img src="docs/logo.png" alt="WarpUI" width="520"></p>

<p align="center"><a href="https://discord.gg/feu7Gdr3"><img src="docs/discord.png" alt="Join the WarpUI Discord" width="300"></a></p>

A clean interface for **Warhammer Online: Return of Reckoning**. It replaces the health frames, nameplates, group, cast bar, chat, map, bags and more, and needs no other addon.

![WarpUI in a fight on the Blighted Isle](docs/screenshot.jpg)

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

## Up close

**Your group, warband or scenario.** Class icon, health lost, a warning for whoever is about to die

![Group frames](docs/parts/group.png)

**You and your target,** with what is on them

![Player and target frames](docs/parts/frames.png)

| Loot rolls | Map |
|---|---|
| ![Loot rolls with Need, Greed and Pass](docs/parts/loot.png) | ![Map with status icons](docs/parts/map.png) |
| Left-click an item to need, right-click to greed, middle-click to pass | Mail, queue, war report and more at the side |

| Chat | Rewards |
|---|---|
| ![Chat without a window](docs/parts/chat.png) | ![Renown and XP](docs/parts/rewards.png) |
| No window, only the words | Short and out of the way |

**Buffs and debuffs on you,** with the time left

![Buffs](docs/parts/buffs.png)

**Action bars, class resource, Assist and Guard**

![Action bars](docs/parts/bars.png)

| Morale | Bottom bar: left, middle and right |
|---|---|
| ![Morale](docs/parts/morale.png) | ![Bottom bar](docs/parts/bottom-bar.png) |

## Two styles

The pictures above are Clean. Classic looks like this:

![Classic style](docs/classic.png)

| Settings | Layouts and style |
|---|---|
| ![Settings](docs/settings.png) | ![Layouts](docs/layouts.png) |

The pictures in this part are drawn from the addon's own files outside the game.

## Commands

| Type | To |
|---|---|
| `/warp` | open the settings |
| `/edit` | move and resize frames |
| `/warp layouts` | pick a layout and a style |
| `/warp fix` | open the fixes if something looks wrong |

## Something broken?

Type `/reloadui`, then ask on [Discord](https://discord.gg/feu7Gdr3) or open an [issue](../../issues) and say what you did and what you saw. A screenshot helps most. The file `SavedVariables.lua` in the WarpUI folder under `user/settings` holds a list of errors. It also holds names of players the addon has seen, so look through it before you share it.

## Credits

WarpUI stands on the work of other addon authors:

- **Talvinen** for Amethyst (cast bar timing)
- **Healix** for BuffHead and LibGroup (buff lists, group and distances)
- **Sullemunk** and **Caffeine** for Teather and Tether (the guard line)
- **Computerpunk, Dunnar, Guttsu** and **Caffeine** for WarBoard (bottom bar menu)
- **LM** for Enemy (stagger effects)
- **Grayhoof** for WSCT (combat text)
- **Raidez** for TidyRoll and TidyChat (loot rolls, early chat)
- **Wikki** for Pure and **Philosound** for Effigy (the first health frames)
- the makers of the **VinyUI** pack, where it all started

What came from whom is in [CREDITS.md](CREDITS.md).

WarpUI is a fan project. It is not connected to Games Workshop, Mythic Entertainment, Electronic Arts or the Return of Reckoning team.
