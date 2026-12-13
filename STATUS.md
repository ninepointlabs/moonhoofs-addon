# Status: v0.1.0 (2026-12-12)

Built on branch `feature/v0.1.0`; not merged, tagged or released. Tim merges.

## Checks run

- `lua5.1 tests/run.lua`: 40 passed, 0 failed (same under `luajit`).
- `luac5.1 -p` on every `.lua` file: clean.
- `python3 tools/build_data.py --check`: Data/*.lua up to date; data rules pass (every record cited, no em dashes or
  emoji, nothing stale).
- Not tested in game. Nothing was installed into the live AddOns folder.

## Decisions (and why)

- **Feature set** follows the survey (`research/ADDON-SURVEY.md`, ideas 1, 2, 3, 7, 8, 9, 10) and what Forever
  changed: the Form HUD (mana in forms is the most asked-for Forever Druid addon; Blizzard's frame shows one power
  bar), shifts left and a can't-shift-back warning, the buff button, cooldowns, consumables with Rebirth seeds,
  reminders, a trainer note, Learn the Druid.
- **Form buttons off by default:** Blizzard's stance bar already holds the forms.
- **No energy tick spark:** sources disagree on ticks vs continuous energy (conflict 10).
- **No Omen of Clarity reminder:** on Forever it's a baseline passive at 20, not a buff you recast.
- **Feral gets a stone, casters an oil:** Forever bear and cat auto-attacks use weapon DPS and weapon stones work in
  form (deep dive). Polearms count as sharp.
- **Buff button ranks:** a rank lands only if it is at most 10 levels above the target; your own Mark casts by name.
  Gift of the Wild counts as Mark. The button never aims at strangers or nameplates, and never re-aims in combat.
- **Hints read only your own state** (Clearcasting, combo points, mana, Shifting Power ready). No rotation advice.
- **Combo points** come from `GetComboPoints("player", "target")` (Forever's UI binds them to the target), with the
  power type as a fallback.
- **Class quests:** "done" is read from quest IDs where the research has them; otherwise **Mark done** by hand. The Cat
  Form chain's final quest is in conflict, so both candidate IDs (98362, 5932) count. The Alliance Cat Form chain has no
  final ID; it's marked by hand.
- **Skyborne races:** the client's race token isn't sourced, so any race name containing "Skyborne" matches the
  Skyborne quests, and the faction filter does the rest.
- **Trainer note:** rank 1 of quest, book and talent spells is left out (the trainer only teaches later ranks); quest
  and talent forms are left out.
- **Leveling routes, gear lists and talents** stay in `research/NOTES.md` (same trim as Forever Rogue v0.2.0).
- **`research/fetch.py` and `research/ivdb.py`** are kept: they are the research agent's page readers and only write
  into the gitignored `research/raw/`.

## Conflicts (shown in Settings > About the data, not decided)

1. Shifting Power cooldown: 8 s (Icy Veins) vs 16 s base, 8 with the talent (Blizzard notes).
2. Cat Form chain: where it starts and the final quest (Warcraft Tavern vs Icy Veins vs the wiki).
3. Skyborne Bear Form first step (The Great Ursera Spirit vs straight to Strength and Mercy).
4. Insect Swarm first level: 20 or 25.
5. Claw 1082 rank label on Icy Veins (rank 1 vs rank 3).
6. Cat Form attack power: 120 or 12 plus Agility.
7. Energy: continuous or 2 s ticks.
8. Swiftmend wording (consumes your HoT or not; Blizzard says not).
9. Revive and Growl IDs on Warcraft Tavern vs Icy Veins.

## Gaps

- Feral attack power on weapons; Ferocious Bite rank 1 and Lacerate rank 1 and 2 spell IDs.
- Horde quest IDs for Heeding the Call and Great Bear Spirit; Alliance Cat Form final quest ID.
- Whether `GetShapeshiftForm()` and your own auras are hidden from addons in combat.
- Shapeshift costs as numbers (only "% of base mana" is sourced; the addon reads the live cost from the game).
- Teleport: Moonglade cooldown.
- The Wowhead Forever Druid guides couldn't be read.

## Check in game (Moonhoof, Tauren)

1. Load with everything on, then everything off (Settings > Features): no Lua errors, nothing left on screen.
2. Bear and Cat Form: the Form HUD shows mana, rage or energy, combo points on a target; shifts left matches what you
   can actually cast. In combat (open world, then a dungeon): do the numbers say "hidden", and do the bars still move?
3. Does Blizzard's own player frame show mana in Cat or Bear Form? If yes, the HUD still helps with shifts left.
4. `GetShapeshiftForm()` order and spell IDs per form (the HUD title should name the right form after every shift and
   after a quick powershift).
5. Buff button: casts on you first, then a low-level party member at the right rank (check the rank in the combat
   text); does nothing in combat beyond the last aimed cast; Gift of the Wild counts as Mark.
6. Consumables bar: the right stack for health, drink (right-click), healthstone; a sharpening stone or weightstone as
   Feral and a spell oil as Restoration land on the main hand; the Rebirth seed count matches your bags.
7. Cooldown cells: Innervate and Rebirth show time left after a cast.
8. Reminders: Mark of the Wild missing after it falls off; quiet in combat and on a flight path; seeds low.
9. Class quests: after finishing Body and Heart and the Cat Form chain, are they marked done? (If not, the IDs are
   wrong; Mark done works meanwhile.)
10. Trainer note at 20, 26 and 30 lists what the trainer actually offers.
11. Keys: bind the buff button in Settings and confirm the key casts it; a Super/Meta key is refused.
12. Energy: watch for 2 s steps vs a smooth climb (decides the tick spark for a later version).
