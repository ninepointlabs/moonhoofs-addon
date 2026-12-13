# Forever Druid: research notes for Moonhoof's Addon

Checked 2026-12-12 (CT). Client 1.60.1, Interface 16001, WOW_PROJECT_ID 18. Source keys [S..] are in `sources.md`.
"Unconfirmed" = one source only. "Classic baseline" = only Classic-era pages say it, not confirmed for Forever.
Machine-readable facts: `parts/druid.json`.

## 1. Blizzard sources and timeline

- **Deep dive:** "Class Deep Dives - Hunter and Druid", 2026-09-30, the first deep dive of the series [S1].
- **Beta notes with Druid entries** [S2]: Oct 1 (Tiger's Fury removed, forms immune to Disarm, Shifting Power added, bear crits +75% rage), Oct 8 (mana potions in forms fixed, crit rage +100%, Thorns back to Vanilla base with 6% spell power, bear threat +50%), Oct 15/16 (Faerie Fire in bear makes threat, Shred rank 1 moved to 20, Furor keeps energy through bear, Moonkin Aura and Leader of the Pack raid-wide), beta build in post 1 (Wrath base damage +50%, Mangle renamed Primal Bite, Primal Fury renamed Blood Frenzy).
- **Nov 2 launch / talent rework** [S2 post 9]: Lacerate becomes a Feral talent; Ferocious Bite gets a new rank 1 at 24; bear threat bonus 115% (makes up for Salvation's removal); **Poised** (new passive, 32); Shred 200%, Claw 140%, Ravage 435% weapon damage; Rip, Rake, Bite and Pounce about +25%; Starfire +40%. Feral: Berserk removed, Primal Bite (bear) and Shifting Power (cat) are the two row-7 capstones, Furor and Heart of the Wild swap trees. Resto: Bloom replaces Gift of the Earthmother, Swiftmend needs your own HoT (it does not use it up), Wild Growth 3 s cast. Training 1-60 costs 206-207 g for every class.
- **Druid hotfixes** [S3; dates are the section headers in post 1]:
  - Nov 5: Lotheluum Starbreeze (Zephras Isle) now trains Druids.
  - Nov 6: Bloom heals correctly. Tooltip fixes for Bear Form, Ravage and Swiftmend. Shadowmelded Night Elf Druids could use Ravage and Pounce (fixed).
  - Nov 9: Cooldown Manager no longer shows Berserk and shows Lacerate. Idol of Ferocity tooltip fixed. Feral Charge (Cat) puts you in combat at once. Natural Instinct works with Lacerate and Pounce. Pounce stun now shows as a debuff.
  - Nov 10: Omen of Clarity works after a spec swap. Nature's Swiftness makes Wild Growth instant.
  - Nov 11: Rend and Tear works on the Pounce bleed.
  - Nov 13: Wild Growth can no longer be cast while moving; healing coefficient 6.6% (was 3.3%).
  - Nov 16: Wild Growth ranks go on cooldown. Genesis boosts the Pounce bleed.
  - Nov 23: Feralheart 4-piece gives 4 energy per second for 5 s.
  - Nov 25: Hurricane lands its last hit. Balance: Improved Wrath renamed **Starlight Wrath** (also -0.5 s Starfire); Improved Moonfire renamed **Moon and Stars** (Starfire pushback protection); Improved Starfire 2 points (8/15%), and 3+ points were refunded; Eclipse +7/13/20% Wrath crit; **Moonfury replaced by Dreamstate** (you get part of Innervate's benefit when you cast it on someone else); Moonkin Form +10% Arcane and Nature damage. Genesis now boosts Hurricane and Tranquility.
  - Dec 1: Demoralizing Roar tags mobs. Feral Charge (Cat) no longer breaks Prowl on "No path". All classes: Stamina gives 15 health per point above 20; food, bandage and potion healing +25%; drink mana +25%.
  - Dec 7 (also in [S3b]): Natural Reaction dodge 2-10%; Thick Hide armor per level 1/2/3; Lacerate 20% weapon damage per stack; threat multipliers cut on Maul (1.2), Lacerate (1.5 hit / 2.3 bleed) and Primal Bite (2.1).
  - Dec 8 to Dec 11: no Druid class entries. (Dec 10 lists "Thorns aura" and "Moonfire" on Hyjal Summit bosses. Those are boss abilities, not player spells.)

## 2. Specs in plain words

- **Balance** (ranged caster): Cast Wrath, keep Moonfire and Insect Swarm up, and use Starfire when Eclipse (charges from Wrath) or Clearcasting makes it fast or free [S4, S13]. Moonkin Form (talent, 40) gives the raid 3% crit and +10% Arcane/Nature damage [S8, S3]. Buttons: Wrath, Moonfire, Insect Swarm, Starfire. Shines: ranged damage that is now mana-friendly, raid crit buff [S4, S11]. Leveling: works, but guides call it slower than Feral [S6a, S13, S22].
- **Feral cat** (melee DPS): Build combo points with Claw (Shred from behind), finish with Rip or Ferocious Bite, keep Rake up, and use Shifting Power below 50 energy [S13, S6b]. Buttons: Claw/Shred, Rake, Rip, Ferocious Bite (plus Shifting Power at 40). Shines: solo leveling; Prowl and Dash mean little downtime [S13].
- **Feral bear** (tank): Stack Lacerate to 5, keep Demoralizing Roar up, use Primal Bite on cooldown, then Swipe for groups or Maul for one target [S13]. Buttons: Lacerate, Primal Bite, Swipe, Maul. Shines: armor and health tank; no block or parry [S11]. Bear threat bonus is 115% [S2].
- **Restoration** (healer): Heals over time. Rejuvenation and Regrowth stack between Druids and can crit. Swiftmend is a fast heal that leaves the HoT in place. Wild Growth heals a whole party [S4, S11, S2]. Buttons: Rejuvenation, Regrowth, Swiftmend, Healing Touch (Wild Growth at 40). Shines: dungeon and raid healing. Leveling as Resto is not recommended [S6c, S13].
- **Recommended leveling spec:** Feral (cat) in [S13], [S6b], [S22] and [S23]. Before 10 every Druid casts Wrath, Moonfire and Thorns [S13].

## 3. Forms

| Form | Level | How | Power | Mana cost | Notes |
|---|---|---|---|---|---|
| Bear Form (5487) | 10 | class quest | rage | 55% of base mana [S17, S8] | +AP, +180% armor from items, +health [S17] |
| Aquatic Form (1066) | 16 | class quest | mana | 20% of base mana [S17] | +50% swim speed, water breathing |
| Cat Form (768) | 20 | **class quest (new in Forever)** [S5, S9, S14] | energy, combo points | 55% of base mana [S17, S10c] | Prowl, Claw, Rip come with it |
| Travel Form (783) | 30 | trainer | mana | 20% of base mana [S17, S8] | +40% speed, outdoors only |
| Dire Bear Form (9634) | 40 | trainer | rage | 55% of base mana [S17] | replaces Bear |
| Moonkin Form (24858) | 40 | Balance 31-point talent | mana | 35% of base mana [S8] | raid 3% crit, +10% Arcane/Nature [S8, S3] |
| Tree of Life | - | not in Forever [S12] | | | |

- Each shift triggers the global cooldown. Shifting costs mana from any form; leaving a form for caster form is free [S12]. Shifts break Polymorph and snares [S17].
- In form you can use potions and almost all consumables (rage potions and Thistle Tea included), weapon enchants and procs, doors and objects, and racials such as War Stomp and Shadowmeld [S1, S12]. Forms are immune to Disarm [S2].
- Auto-attack in bear and cat uses your **weapon's DPS**, at a fixed speed of 1.0 or 2.5 s by form [S1]. Weapon speed does not matter for Feral [S6b, S23].
- **Powershifting:** Tiger's Fury is removed. **Furor** (Feral tier 1): cat restores 20% of the energy you had when you left it, plus 2-10 energy per second spent outside bear, up to 20-100 [S10d]. Bear Form still stops energy regen [S2]. The trick is replaced by the **Shifting Power** talent: 40 energy for the cost of Cat Form [S2, S8]. Cooldown is a **conflict** (see below). It can't be used at full energy [S2].
- **Mana while shifted (default UI):** the Forever UI source shows a Druid mana bar under the main bar only when the main power is Lunar Power (the retail Balance resource). Energy and rage are not in that list, so the stock player frame **does not show mana in Cat or Bear Form** [S19 AlternatePowerBar.lua]. The Personal Resource Display shows Druid mana only for spec Balance [S19 ManaAlternatePower.lua]. Druid Power Bars says the same: "Your player frame only shows one power bar at a time" [S20a]. This is our reading of the code; check it in game.
- Idol of Shifting Tides (263411) comes with the Aquatic Form quest chain and cuts shapeshift cost by 40 mana [S8, S13, S6a].

## 4. Trainer spells (first rank level; IDs are rank 1 unless noted) [S9, S13, S17, S8]

- **Balance:** Wrath 1 (5176, default), Moonfire 4 (8921), Thorns 6 (467), Entangling Roots 8 (339; now castable indoors), Nature's Grasp 10 (16689; baseline, works in form and indoors), Teleport: Moonglade 10 (18960, quest), Faerie Fire 18 (770; free in bear and cat, 6 s cooldown there [S1]), Hibernate 18 (2637), Omen of Clarity 20 (16864, baseline passive; Wrath never uses up Clearcasting), Starfire 20 (2912), Soothe Animal 22 (2908), Hurricane 40 (16914; no cooldown), Barkskin 44 (22812; 1 min, works in form). Insect Swarm is a talent: rank 1 is level 20 in [S8] and 25 in [S13] (talent points), ranks 2-5 at 30/40/50/60 [S17].
- **Restoration:** Healing Touch 1 (5185, default), Mark of the Wild 1 (1126), Rejuvenation 4 (774), Regrowth 12 (8936), **Revive 12 (437138, new out-of-combat rez)**, Cure Poison 14 (8946, quest), Rebirth 20 (20484), Remove Curse 24 (2782), Abolish Poison 26 (2893), Tranquility 30 (740; 5 min), Innervate 40 (29166; 6 min, 20 s, +400% mana regen), Gift of the Wild 50 (21849). Swiftmend (18562) and Wild Growth (408120) are talents.
- **Bear:** Bear Form, Growl (6795; 8 s cooldown) and Maul (6807) at 10 from the quest; Demoralizing Roar 10 (99), Enrage 12 (5229; 1 min, 10 instant rage), Bash 14 (5211; 1 min), Swipe 16 (779; 3 targets, scales with AP), Challenging Roar 28 (5209; 10 min), Frenzied Regeneration 36 (22842; 3 min), Dire Bear 40. Talents: Feral Charge 20 (1238122; bear and cat versions), Lacerate (ranks at 34/42/50/58 from the trainer; 414644 = rank 3), Primal Bite (407995 = rank 1, level 40; 6 s cooldown, ranks 2/3 at 50/60).
- **Cat:** Cat Form, Claw (1082), Prowl (5215) and Rip (1079) at 20 from the quest; Shred 20 (5221), Rake 24 (1822), **Ferocious Bite 24 (new rank 1; ID not found; 22568 = rank 2 at 32)**, Dash 26 (1850; 5 min), Cower 28 (8998), Track Humanoids 32 (5225), **Poised 32 (1328829)**, Ravage 32 (6785), Pounce 36 (9005), Feline Grace 40 (20719). Tiger's Fury: removed. Shifting Power (1322605): talent, level 40 [S13].
- **New Forever baseline spells:** Revive, Poised, Nature's Grasp (baseline), Omen of Clarity (baseline), Faerie Fire usable in forms [S1, S2, S9].
- Full rank lists by level are in `parts/druid.json` from [S17].

## 5. Buffs and reagents

- **Mark of the Wild:** ranks at 1, 10, 20, 30, 40, 50, 60 [S17]. Improved Mark of the Wild is baseline [S1].
- **Gift of the Wild:** rank 1 at 50 (21849), learned from **Book: Gift of the Wild** (item 17682) [S8, S9]. Reagent **Wild Berries** (17021). Rank 2 at 60 uses **Wild Thornroot** (17026) [S17, S8]. It hits the whole party and raid, 1 hour [S10b, S17].
- **Thorns:** ranks 6, 14, 24, 34, 44, 54; 10 minutes [S17]. Scales with the caster's spell power at 6% while the caster is nearby [S2].
- **Rebirth:** 30 min cooldown, 2 s cast, 85% of base mana [S17]. Reagent by rank: Maple Seed 17034 (r1, 20), Stranglethorn Seed 17035 (r2, 30), Ashwood Seed 17036 (r3, 40), Hornbeam Seed 17037 (r4, 50), Ironwood Seed 17038 (r5, 60) [S17, S8]. No source says Forever removed or changed a Druid reagent. Item IDs match Classic.
- **Innervate:** 6 min cooldown [S17, S8]. Dreamstate (talent) gives you part of the effect when you cast it on others [S3 Nov 25].
- Teleport: Moonglade: 120 mana, 10 s cast, no cooldown listed, can't be cast while shapeshifted [S8, S17].

## 6. Weapons and armor

- Armor: cloth and leather. Idols in the relic slot. No shields [S11].
- Weapon skills [S11, S13]: staves (default for both factions), daggers (default Alliance; Horde trains with Sayoc in Orgrimmar or Archibald in Undercity), one-handed maces (default Horde; Alliance trains with Buliwyf Stonehand in Ironforge), fist weapons (Ilyenia Moonfire in Darnassus, Buliwyf in Ironforge; Sayoc in Orgrimmar), two-handed maces (Buliwyf in Ironforge; Ansekhwa in Thunder Bluff), **polearms, new for Druids** (from level 20; Woo Ping in Stormwind, Archibald in Undercity).
- Balance and Resto level with staves (Staff of Westfall, Gnarled Necromancer's Staff, Odo's Ley Staff) [S6a, S6c].
- Feral: look only at weapon DPS, stats and effects [S6b, S23]. Two-handers like Ironforge Greathammer, Hammer of Orgrimmar and Manual Crowd Pummeler come up [S6b]. Weapon effects and stones now work in form [S1].
- **Feral attack power on weapons:** no Forever source covers it. Gap.

## 7. Class quests

- **Races:** Night Elf and High Order Skyborne (Alliance), Tauren and Windshaper Skyborne (Horde) [S18, S17, S11].
- **Bear Form, level 10:**
  - Tauren chain: Heeding the Call (trainer) → Moonglade (Turak Runetotem, Thunder Bluff; accepting it teaches Teleport: Moonglade) → Great Bear Spirit (Moonglade) → Body and Heart (Moonkin Stone west of Camp Taurajo, Barrens, about 42,60). Rewards Bear Form, Growl, Maul [S5, S10e, S10f, S16].
  - Night Elf: same chain from Darnassus; Moonkin Stone in a cave east of Auberdine (42,45) [S5].
  - Skyborne: The Great Ursera Spirit (94006, Lotheluum Starbreeze, Valanaar) → Strength and Mercy (94638, kill Ur'endra) [S16]. Teleport for Skyborne comes from the quest "Moonglade" (94914 Stormwind / 94913 Thunder Bluff) [S16].
- **Cure Poison, level 14:** Lessons Anew → The Principal Source → Gathering the Cure → Curing the Sick → Power over Poison. Horde IDs 6126-6130 (Barrens, Tonga Runetotem at the Crossroads); Alliance 6121-6125 (Darkshore) [S15]. High Order Skyborne can do it too [S2].
- **Aquatic Form, level 16:** A Lesson to Learn (27 Horde / 26 Alliance) → Trial of the Lake (28/29) → Trial of the Sea Lion (30/272; Horde halves in Silverpine 29.6,29.5 and Sludge Fen 56.7,8.3) → Aquatic Form (31/5061). Rewards Aquatic Form and the Idol of Shifting Tides [S15, S13, S5]. Icy Veins says to wait until 18-20 [S5].
- **Cat Form, level 20 (new in Forever):** start at the trainer (Turak Runetotem, Thunder Bluff 76.6,27.6) → The Great Cat Spirit (98340 Horde / 98393 Alliance) → Dendrite Starblaze, Nighthaven → The Great Windborne Cat Spirit (98341, Avatar of Saeyleenan, south Moonglade 44,73.5) → second Great Windborne Cat Spirit (98404; three relics in Stormrage Barrow Den, with a stealth buff from the statue) → Blessings of the Great Windborne Cat Spirit (98738) → return to Thunder Bluff. Rewards Cat Form, Claw, Prowl, Rip [S14, S16]. Final quest name and ID: **conflict** (see below).
- **Level 50:** Sunken Temple chain from Thunder Bluff/Darnassus → Un'Goro (Hibernate an elite Devilsaur) → kill Atal'alarion. Three rare rewards, one for each spec [S5].

## 8. Leveling and trainers

- **Tauren:** Mulgore 1-10 → The Barrens 10-25 → Stonetalon 15-25 → Ashenvale 18-30 / Hillsbrad 20-30 → Thousand Needles 25-35 → Desolace 30-40, Arathi or Stranglethorn 30-45 → Dustwallow 35-45, Badlands 35-45 → Tanaris, Feralas, Hinterlands 40-50 → Un'Goro, Felwood, Azshara 45-55 → Burning Steppes, Western/Eastern Plaguelands, Winterspring, Silithus 50-60 [S7, S6b]. Mount Hyjal 60 [S13].
- **Night Elf:** Teldrassil 1-10 → Darkshore 10-20 → Ashenvale 18-30 → Wetlands 20-30 / Duskwood 18-30 → then the same contested zones [S7, S6b].
- **Skyborne:** Zephras Isle 1-12 [S7].
- **Trainers, Horde** [S13]: Gart Mistrunner (Red Cloud Mesa, Mulgore start), Gennia Runetotem (Bloodhoof Village), Hana Lighthoof (Camp Gev'rek, Mulgore; new), Turak Runetotem, Sheal Runetotem and Kym Wildmane (Elder Rise, Thunder Bluff), Jannos Lighthoof (Camp Mojache, Feralas), Loganaar (Moonglade). No Horde Druid trainer in the Eastern Kingdoms.
- **Trainers, Alliance** [S13]: Mardant Strongoak (Shadowglen), Kal (Dolanaar), Mathrengyl Bearwalker, Denatharion and Fylerian Nightwing (Darnassus), Golhine the Hooded (Felwood), Loganaar (Moonglade), Maldryn, Sheldras Moontree and Theridran (Stormwind Park), Alfina Nightgaze (Dalaran; new).
- **Both factions (Zephras Isle):** Xyton Silverwind, Naeluna Swiftmend and Lotheluum Starbreeze [S13, S3].
- Talents start at 10 with gold medals at 11/16/21/31 points; respec at a city trainer; Dual Spec at 40 [S1]. Apprentice Riding at 40 [S13].

## 9. Moonglade

- Teleport: Moonglade at 10 from a quest (above) [S9, S16]. 10 s cast, can't be cast in form, no cooldown listed [S8].
- Getting back: Nighthaven has a faction flight master to Thunder Bluff or Darnassus. A regular flight master in south Moonglade (learn it first) flies to known Kalimdor points. Set your hearthstone before going if you are Tauren or Skyborne [S13, S5].
- Travel Form at 30 is "10 levels earlier than a mount" and lets you gather and pick up quest items without leaving it [S13].

## 10. Addon API notes

- Forever runs Midnight's addon rules: secret values in restricted situations (combat, encounters, PvP) and a restricted combat log [S21].
- `UnitPower` and `UnitPowerMax`: `SecretWhenUnitPowerRestricted` / `SecretWhenUnitPowerMaxRestricted`. Read mana in form with `UnitPower("player", Enum.PowerType.Mana)` and pass it straight to `StatusBar:SetValue` (that accepts secrets). Don't do maths on it in combat [S19 UnitDocumentation.lua, S21]. Formwise says "Forever hides your power values from addons in combat" [S20b, unconfirmed].
- **Combo points are stored on the target** in Forever's UI: `GetComboPoints("player","target")` (secret when power is restricted), and a new `COMBO_TARGET_CHANGED` event fires when points move to a new target [S19 TargetBoundComboPointBar.lua, UnitDocumentation.lua].
- Forms: the stance bar uses `GetNumShapeshiftForms`, `GetShapeshiftFormInfo` and `GetShapeshiftFormCooldown`. Events `UPDATE_SHAPESHIFT_FORM(S)`, `UPDATE_SHAPESHIFT_COOLDOWN` and `UPDATE_SHAPESHIFT_USABLE` exist [S19]. `GetShapeshiftForm` has no generated doc entry, so its secret status is unknown.
- **Energy:** Icy Veins says "10 Energy per second" for cats [S6b]. Rogue research found two sources saying Forever energy is continuous, while some addons still predict 2 s ticks [S25]. No Druid-specific Forever source settles it.
- Use the built-in Cooldown Manager where possible; it tracks Druid spells (Lacerate since Nov 9) [S2, S3].

## Conflicts

1. **Shifting Power cooldown:** 8 s on Icy Veins DB 1322605 and in the Icy Veins overview [S8, S4], vs 16 s base (8 s with Improved Shifting Power) in Blizzard's Oct 1 notes and deep dive [S2, S1]. Improved Shifting Power is not in the current wiki tree [S9]. Read the cooldown from the game.
2. **Cat Form chain start and end:** Icy Veins says pick up The Great Cat Spirit (98340) from the giver in south Moonglade (44,73) [S5]. Warcraft Tavern starts it at the city trainer, hands in to Dendrite, then adds Windborne steps [S14]. The final quest is "Back to Thunder Bluff" 5932 / "Back to Darnassus" 5931 in [S14], but "To Thunder Bluff" (98362) / "To Darnassus" on the wiki [S10a, S9].
3. **Skyborne Bear Form start:** Icy Veins starts at Strength and Mercy (94638) with Urs'endris and says the trainer step is optional [S5]. Warcraft Tavern has The Great Ursera Spirit (94006) from Lotheluum Starbreeze first [S16].
4. **Insect Swarm first level:** 20 [S8] vs 25 [S13]. Both come from talent points; the Legacy "Talented" perk moves talents up to 5 levels earlier [S13].
5. **Revive spell ID:** Warcraft Tavern links 437138 (leveling table) and 1237951 (class guide). Icy Veins DB: 437138 = rank 1 at 12, 1237951 = rank 5 at 60 [S8]. Not a real conflict; use 437138 for rank 1.
6. **Growl ID:** Warcraft Tavern's Skyborne page links 1853, which is a Hunter pet spell [S8]. Druid Growl is 6795 [S8, S13].
7. **Claw 1082:** the Icy Veins DB tooltip says "Rank 1" but its "At a Glance" box says "Rank 3", both at level 20 [S8]. Treat it as rank 1 (level 20, the first rank in [S17]).
8. **Cat Form attack power:** "120 plus Agility" [S17] vs "12 plus Agility" [S10c]. Probably a wiki typo; read the tooltip.
9. **Swiftmend wording:** foreverguide says it "only consumes your own" HoTs [S18]. Blizzard says it needs your own HoT and does not use it up [S2]; the tooltip was fixed Nov 6 [S3].
10. **Energy regen:** continuous vs 2 s ticks (see section 10) [S25, S6b].

## Gaps

- Feral attack power on weapons (Classic "Increases attack power by X in Cat, Bear and Dire Bear forms"): no Forever source.
- Ferocious Bite rank 1 (level 24) spell ID; Lacerate rank 1/2 IDs and the talent level; Primal Bite and Wild Growth trainer IDs other than those listed.
- Horde IDs for Heeding the Call and Great Bear Spirit (Classic baseline would be 5926/5930; not sourced here). Icy Veins uses Alliance IDs (5923, 5921, 5929, 6001) for both factions.
- Whether `GetShapeshiftForm()` and own buff auras are secret in combat.
- Whether Forever energy ticks every 2 s or is continuous for cats.
- Teleport: Moonglade cooldown (none listed anywhere), and whether Forever changed the Nighthaven flight masters.
- Shapeshift mana costs as numbers (only "% of base mana" is sourced).
- The Wowhead Forever druid guides could not be read (WebFetch returned only page chrome).

## Still to test in game

1. Does the default player frame show mana in Cat or Bear Form? (Code says no; confirm on the client.)
2. `UnitPower("player", 0)` in Cat Form: is it secret in combat, open world, dungeon and boss fight?
3. `GetShapeshiftForm()` index order for each race (Bear, Aquatic, Cat, Travel, Moonkin) and whether it is secret in combat.
4. Cat energy: watch `UNIT_POWER_FREQUENT` for 2 s steps of about 20, or a smooth climb.
5. Shifting Power cooldown (8 s or 16 s) and cost with Natural Shapeshifter or the Idol of Shifting Tides.
6. Furor energy back on re-entering Cat Form after bear vs after caster form.
7. Combo points staying when you switch target; whether `COMBO_TARGET_CHANGED` fires.
8. Rebirth reagent per rank (tooltip) and Gift of the Wild learned from the book (17682) vs trainer.
9. Cat Form chain quest names and IDs on a Tauren (98340 → … → final quest).
