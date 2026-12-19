<p align="center"><img src="assets/logo.png" width="160" alt="Tide Companion logo"></p>

# Tide Companion

A fishing companion addon for World of Warcraft: Forever. It tracks what you catch and shows it back to you. It does not play the game for you.

## Features

- **Catch tracking** for your session and all time: catches, catches per fishing hour, and how many casts landed, got away or weren't hooked.
- **Collection** of every fish you've caught, with item-rarity borders and mastery tiers (Bronze 50, Silver 100, Gold 500, Platinum 1,000, Diamond 2,000).
- **Spots**: ranked fishing spots by value per hour, per catch or most catches, built only from your own catches.
- **Value** from vendor prices, and from Auctionator if you have it installed.
- **History**: personal bests, longest streak and past sessions.
- **Lure reminder**, low-bag warning and rare-catch alert.
- **Mini tracker** with your fishing skill bar, lure time, free bags and optional value.
- **Item tooltips** showing how many you've fished up and your mastery progress.

Everything is learned from your own catches. The addon ships no zone or fish database.

## What it doesn't do

Tide Companion only reads game events and displays information. It doesn't cast, loot or interact for you, doesn't change your game settings, and doesn't mark or highlight your bobber.

## Install

Copy this folder into `World of Warcraft/_forever_/Interface/AddOns/` and name it `TideCompanion`. Then `/reload`.

## Commands

| Command | What it does |
|---|---|
| `/tide` or `/tidec` | Open the window |
| `/tide stats` | Print your stats |
| `/tide mini` | Show or hide the mini tracker |
| `/tide reset` | Start a new session |
| `/tide reset all` | Erase all data (asks you to confirm) |

## Data

Saved in `WTF/Account/<account>/SavedVariables/TideCompanion.lua`. It's account-wide, and deleting the `WTF` folder deletes it.

## Tests

The addon runs against a stand-in WoW API:

```
pip install lupa
python tests/run.py
```

## Releasing

See [RELEASING.md](RELEASING.md).

## License

MIT. See [LICENSE](LICENSE).
