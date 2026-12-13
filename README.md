# Moonhoof's Addon

What a young Druid uses while playing **World of Warcraft: Forever**: your mana while you're in Bear or Cat Form, energy,
combo points and rage, how many shifts you have left, a buff button for Mark of the Wild and Thorns, your long
cooldowns, a consumables bar that also counts Rebirth seeds, reminders, a trainer note, and Learn the Druid (specs,
forms, class quests, buffs and reagents). **Every feature has its own on/off switch** (Settings > Features). It works
for every Druid race (Tauren, Night Elf and both Skyborne) and both factions. The test character is **Moonhoof**, a
Tauren Druid of Mulgore.

It's a sibling of [Andric's Addon](https://andricsaddon.myazerothlife.com) (Priest),
[Parzelle's Addon](https://parzelles-addon.myazerothlife.com) (Mage),
[Tristan's Addon](https://tristans-addon.myazerothlife.com) (Paladin),
[Tazu's Addon](https://tazus-addon.myazerothlife.com) (Shaman),
[Forever Rogue](https://github.com/ninepointlabs/forever-rogue) and
[Gunnar's Addon](https://github.com/ninepointlabs/gunnars-addon) (Hunter), from the makers of
[My Azeroth Life](https://myazerothlife.com).

> **Status:** v0.1.0, not released yet. See `STATUS.md` for decisions, open questions and the in-game checklist.

- WoW Forever only (`WOW_PROJECT_ID 18`), Interface `16001`. No Ace3; Blizzard API only. MIT.

## Install

### With OmaForge (Linux)

Once a release exists:

```sh
omaforge install -c forever github:ninepointlabs/moonhoofs-addon
omaforge update -c forever          # later versions
```

### By hand (any OS)

Download the zip from [GitHub Releases](https://github.com/ninepointlabs/moonhoofs-addon/releases) and unzip it so the
folder is `World of Warcraft/_forever_/Interface/AddOns/MoonhoofsAddon`. From a checkout, `tools/install-dev.sh <AddOns
folder>` copies only the files WoW needs. Then `/reload` and `/moonhoof`.

## Getting started

1. Type `/moonhoof` (the only slash command).
2. Pick a spec: Balance, Feral or Restoration. Under level 10 there are no talents, so pick what you plan to level as.
   The suggestion: **level as Feral**, then at 40 dual spec **Feral (A) + Restoration (B)**.
3. Drag the **Druid bar** (buff button, cooldowns) and the **consumables bar** somewhere handy. Keys are optional and
   unbound by default.
4. Turn off what you don't want in **Settings > Features**. Off means off: no events, no frames, no reminders.

## Features

Screens: **Home** · *Druid:* Learn (Your specs, Forms, Class quests, Buffs & reagents) · Settings (Features, Specs,
About the data, About).

| Switch | What it does | Default |
|---|---|---|
| Form HUD | your mana in Bear, Cat, Travel and Aquatic Form (Blizzard's frame shows only one power bar), energy and combo points in Cat, rage in Bear, shifts left per form, a warning when you can't afford to shift back, a short hint (Clearcasting, 5 combo points, low mana); optional sound at 5 combo points | on |
| Buff button (Druid bar) | one press casts Mark of the Wild or Thorns on the next one who needs it: you, your group, then your friendly target, at a rank that lands on them; out of combat only | on |
| Form buttons (Druid bar) | one button per form you know, with its cost and shifts left | off (Blizzard's stance bar has your forms) |
| Cooldowns (Druid bar) | Innervate, Rebirth, Barkskin, Tranquility, Nature's Swiftness, Dash: ready or time left, each can be hidden; never casts | on |
| Consumables bar | food and drink, healing and mana potions, healthstone, bandage, buff food, elixir, and a weapon stone (Feral) or spell oil (Balance, Restoration): the best one you carry for your level, that exact stack; plus your Rebirth seed count | on |
| Reminders | Mark of the Wild missing, Thorns (off by default), Rebirth seeds low, your next class quest; quiet in combat, when dead and on a flight path | on |
| Trainer note at level up | a short note when new spells or ranks wait at your trainer (quest and talent spells left out) | on |
| "Your specs" guide | Balance, Feral (cat and bear) and Restoration in plain words: role, how it plays, weapons by level, key buttons | on |
| "Forms" guide | every form: level, how you get it, cost, what it uses, plus tips | on |
| Class quests and buffs list | your class quests by level for your race and faction (with Mark done), Mark of the Wild, Thorns, Gift of the Wild and Rebirth ranks with reagents, Moonglade | on |
| Minimap button | opens the window | on |

## What it can't do (and why)

Forever gives addons no combat log, and other units' health, casts and auras are secret in combat. Inside instances
names and GUIDs are secret too. Secure buttons only change out of combat, and every action needs your click or key
press: the buff button aims itself between fights and stays put during one. When Forever hides your mana or energy in
combat, the bars still draw (the game fills them) but the numbers and shifts left say "hidden"; the addon never
guesses. There's no energy tick timer, because sources disagree on whether Forever energy comes in ticks.

## Where the information comes from

Blizzard (the Hunter and Druid class deep dive, the beta and launch development notes, the hotfix thread), Icy Veins
guides and database, warcraft.wiki.gg, Warcraft Tavern, endgametools (game tooltips), and the Forever UI source for API
facts. Every fact carries its source and check date in game. Conflicts between sources are shown in Settings > About
the data, not decided. See `research/NOTES.md`, `research/sources.md` and the addon survey in
`research/ADDON-SURVEY.md`.

## For developers

```sh
python3 tools/build_data.py          # research/parts/*.json -> Data/*.lua (--check fails if stale or rules break)
lua5.1 tests/run.lua                 # headless tests against the strict WoW mock (luajit works too)
```

`research/raw/` (archived pages) stays local. `research/fetch.py` and `research/ivdb.py` are the helpers the research
used to read Wowhead-style and Icy Veins database pages into `research/raw/`.

## License and credits

MIT, Nine Point Labs. Moonhoof's Addon is an unofficial fan project, not affiliated with or endorsed by Blizzard
Entertainment. World of Warcraft and Warcraft are trademarks of Blizzard Entertainment, Inc.
