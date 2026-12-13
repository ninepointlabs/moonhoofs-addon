# Druid and shapeshift addons: survey for Moonhoofs

Survey done 2026-12-12 (CT). Client on this machine: Forever 1.60.1.71346, Interface 16001 (`omaforge clients`).

Method: `omaforge search -c forever --json -n 25` for 21 terms (druid, shapeshift, form, bear, cat, moonkin, feral,
powershift, mana, energy, tick, combo, buff, reminder, mark of the wild, thorns, innervate, rebirth, moonglade,
consumable, druid mana, form bar). That gave 863 results across CurseForge, WoWInterface and GitHub; about 50 are
Druid-specific and updated in 2026. GitHub search inside omaforge hit its rate limit from the "druid mana" query on
(it resets 19:24 UTC), so GitHub coverage is partial. No Classic Era client is installed, so Era addons came from
`-c retail` searches and the web. On the web: the CurseForge pages of 45 addons and one WoWInterface page (pages
only, no source read). Dates are each page's "Last Update". Licenses only where a page lists one ("n/v" = not
verified). No code was copied. About half of these addons are All Rights Reserved, so only ideas are taken.

What authors say about Forever's API (their words, not verified by us; check in game):

- **Power is hidden in combat.** Formwise: "Forever hides your power values from addons in combat." It keeps its bars,
  shift icons and five-second sweep working "without doing maths on hidden values". CompactDruidBar: "Forever hides
  health, power and auras from addons in combat". There, the game draws the bars itself and the shift counter
  uses "game-side curves". So a mana bar works in combat if the value goes straight into a StatusBar, but
  "shifts left = mana / cost" in Lua probably does not. Forever Mana Tick: gain and loss text is unavailable "when
  the client restricts power values".
- **Mana while shifted is readable, at least out of combat.** Every Forever mana-bar addon (Simple Druid Mana,
  MiniDruidMana, Forever_DruidManaBar, DruidForeverManaBar and others) shows real mana in Cat and Bear. None of them
  estimates it the way DruidBarClassic does on Era. Druid Power Bars and Formwise read shift costs "live from the
  game", so talent reductions count.
- **Own auras in combat: mixed.** Opcow's Buff Reminder: Forever "hides most aura data from addons during combat".
  It falls back on the Cooldown Manager, Blizzard's aura button and pre-pull timers. Druid Proc Tracker says Eclipse
  and Clearcasting use the "native aura display system", with real stacks and durations. Druid HUD lets you choose
  "real in-combat auras, or timers from your casts". CompactDruidBar times Rake, Rip, Tiger's Fury and party buffs
  from your own casts.
- **Other players' auras and casts are hidden in combat.** Wildly greys rows with "?" because "the game hides buff
  data in combat". Innervate Please and ForeverCDs say other players' casts and the combat log are hidden. They
  share cooldowns by addon message, and those messages may be held back until a boss fight ends. Click-to-buff works
  out of combat only (CompactDruidBar, Druid Buffs Forever, Minbaris Buff Watcher).
- **Form detection lags after a powershift.** ShiftBar: the client "briefly reports 'no form' after a powershift".
  Form Shift Control: form abilities are unusable for 2 to 3 s, and Feral Charge acts as if you are in caster form,
  "a delay in the game recognizing your form". ShiftBar's fix is a `/click` in your macro. **Conflict:** our Shaman
  notes say Forever has no `/click`. Test in game.
- **Furor is reworked.** Formwise: Cat Form "gives back Energy you had when you left it, plus Energy over time spent
  out of form". Since 15 Oct it also keeps that Energy through Bear Form. Below rank 5, Bear Rage is a chance.
  A secondary guide (epiccarry) says the Energy is lost on entering Bear, which is the pre-15 Oct behaviour.
- **Energy ticks vs constant regen: still unresolved.** Forever Mana Tick, Energy rage ticks Forever, Bar Energy and
  CompactDruidBar still draw a 2 s tick spark. Thousand Knives (Rogue survey) says regen is constant. Recheck in game.
- **Combo points** appear in many Forever HUDs (Formwise, Catnip, nameplate pips). None says they are secret, but
  SliceReminder (Rogue survey) says they can be protected.

| Addon | Link | Updated | Forever | What it does | Fits Forever's API | License | Ideas worth taking |
|---|---|---|---|---|---|---|---|
| Formwise - Druid Form Bars | curseforge.com/wow/addons/formwise-druid-form-bars | 2026-12-09 | yes (210k dl) | Rage, Energy and Mana each other form would give you, Furor included; shifts left per form; combo points; 5 s sweep | built for it, no maths on hidden values | MIT | other-form resource preview; shift-count icons on Bear, Cat, Travel and Moonkin; `/fw log` compares the last 20 predictions with what happened out of combat |
| Simple Druid Mana | curseforge.com/wow/addons/simpledruidmana | 2026-11-25 | yes (103k) | mana bar under the player frame in Bear and Cat | own power only | GPLv3 | keep it on the default frame |
| MiniDruidMana | curseforge.com/wow/addons/minidruidmana | 2026-12-02 | yes (92k) | mana bar in Cat, Bear and Moonkin | own power only | ARR | use cases: stealth drinking, mana to shift out and back, off-heals |
| Forever_DruidManaBar | curseforge.com/wow/addons/forever-druidmanabar | 2026-11-28 | yes (35k) | mana bar beneath the form resource; hides in caster form | own power only | ARR | follows the player frame when it moves |
| Druid HUD | curseforge.com/wow/addons/druid-hud | 2026-12-09 | yes (17k) | one display per form with buffs, HoTs, cooldowns, range, Clearcasting; levelling layout | real auras or cast timers, user's choice | ARR | per-form layout; a levelling layout |
| DruidForeverManaBar | curseforge.com/wow/addons/druidforevermanabar | 2026-11-28 | yes (14k) | mana in all forms, 5 s rule timer that only mana spends reset | own power only | ARR | 5 s timer ignores Energy and Rage spends |
| Miao Litter | curseforge.com/wow/addons/miao-litter | 2026-12-09 | yes (11k) | form-aware resource bar, combo points, shift counter, Clearcasting, cat hints, CDM cooldown rows | Cooldown Manager | GPL-2.0 | does nothing on other classes; reuse Blizzard's Cooldown Manager instead of timing |
| Wildly | curseforge.com/wow/addons/wildly | 2026-12-10 | yes | MotW, GotW and Thorns rows per group: missing count, lowest time, colour; click to buff | grey "?" in combat, no guessing | MIT | missing count and lowest time per buff; Thorns targets (tanks, self, all, none); "?" instead of a guess |
| DruidResources | curseforge.com/wow/addons/druidresources | 2026-11-06 | yes | form-aware bars, 5th combo point highlight, MotW/Thorns timers, Clearcasting, cooldowns per form | n/v | ARR | red pulse when your own MotW or Thorns is missing |
| Forever Mana Tick | curseforge.com/wow/addons/forever-mana-tick | 2026-11-21 | yes | tick spark, 5 s countdown, separate energy and mana timers in Cat | says values can be restricted | MIT | separate mana timer while in Cat |
| LauStance | curseforge.com/wow/addons/laustance | 2026-11-30 | yes | current form as an icon, works in combat | n/v | ARR | big form icon (small value) |
| Druid Proc Tracker | curseforge.com/wow/addons/druid-proc-tracker | 2026-11-19 | yes | Eclipse, Clearcasting icons; "not in Moonkin" reminder in combat | native aura display | ARR | in-combat "wrong form" reminder |
| ShiftBar | curseforge.com/wow/addons/shiftbar | 2026-11-28 | yes | pages ActionButton1-12 by form, Prowl page, holds page through a powershift | Blizzard paging; `/click` in a macro | GPLv3 | nothing new (Blizzard pages by form); note the "no form" blip |
| Druid Action Bar Pager | curseforge.com/wow/addons/formpager | 2026-11-22 | yes | bar page per form | n/v | n/v | as above |
| EzWoW - Druid Forms | curseforge.com/wow/addons/ezwow-druid-forms | 2026-12-12 | yes | one key: Aquatic in water, Travel outdoors, Cat indoors, chosen form in combat; button shows next press | macro conditions | GPLv3 | "what this press will do" preview; one form key from `[swimming]`/`[outdoors]`/`[indoors]` |
| ThornsMeter | curseforge.com/wow/addons/thornsmeter | 2026-12-11 | yes | Thorns damage per pull from the Damage Meter after combat; missing or weak buff alerts | after combat only | ARR | "weak rank" warning; pre-pull Thorns check |
| Druid Buffs Forever | curseforge.com/wow/addons/druid-buffs-forever | 2026-12-09 | yes | text "Name: Mark of the Wild"; each press buffs the next player; Gift when many need it | out of combat only | MIT | name and buff on screen; Gift threshold |
| Minbaris Druid Buff Watcher | curseforge.com/wow/addons/minbaris-druid-buff-watcher | 2026-12-08 | yes | MotW and Thorns banners per player, click queue, pets get Thorns only | out of combat clicks; confirms before warning | ARR | confirm a missing buff twice before warning; never Mark on pets |
| CompactDruidBar | curseforge.com/wow/addons/compactdruidbar | 2026-11-20 | yes | shift counter, Clearcasting, bleed timers, food reminder, party buffs | game draws bars; own-cast timers | ARR | let the game draw values it hides |
| Catnip | curseforge.com/wow/addons/catnip | 2026-11-25 | yes | feral HUD: shifts left, OoC with internal cooldown, swing timer, Rake/Rip timers | n/v | MIT | (later: feral timers) |
| Blood in the Water | curseforge.com/wow/addons/blood-in-the-water | 2026-12-04 | yes | Cat energy, combo points, Rake/Rip, Tiger's Fury, Berserk | lists which retail parts don't exist on Forever | ARR | show only in Cat in combat |
| Bear Tank Overlay | curseforge.com/wow/addons/bear-tank-overlay | 2026-12-12 | yes | next-ability numbers, Maul queued mark, Enrage on Blizzard bars | n/v | ARR | "Maul queued" check mark |
| Druid Mana Forever | curseforge.com/wow/addons/druid-mana-forever | 2026-12-10 | yes | mana on player frame; shifts-left count on each stance button; Clearcasting overlay | n/v | MIT | count drawn on the stance bar buttons |
| Druid Power Bars | curseforge.com/wow/addons/druid-power-bars | 2026-11-24 | yes | other-form bars; shift-cost line and multiples on the mana bar; colour when you can't afford | live shift cost | MIT | cost tick marks on the mana bar (game draws, no maths) |
| Druid Energy FUROR bar | curseforge.com/wow/addons/druid-energy-furor-bar | 2026-11-22 | yes | predicted Cat energy while out of Cat | n/v | ARR | (Formwise does it better) |
| Regenesis | curseforge.com/wow/addons/regenesis | 2026-12-03 | yes | regen indicators, "can afford spell" timers, 5 s rule, Innervate and Thorns alerts | n/v | ARR | "you can afford X in N s" |
| Innervate Please | curseforge.com/wow/addons/innervate-please | 2026-12-08 | yes | request Innervate, druids' CDs, thank-you; druid sees mana users | addon messages; "confirmed facts only" | MIT | own Innervate CD; 360 s default when unknown |
| ForeverCDs | curseforge.com/wow/addons/forevercds | 2026-11-17 | yes | party CDs (Innervate, Rebirth, LoH) as ready / assumed ready / counting | addon messages, never combat log | MIT | "assumed ready" state |
| druid-assistant | curseforge.com/wow/addons/druid-assistant | 2026-12-11 | yes | form bars, combo count, quick travel key, threat nameplates, mana bar, Clearcasting vines | n/v | ARR | Clearcasting effect around the character |
| ToppedOff Forever | curseforge.com/wow/addons/toppedoff-forever | 2026-12-08 | yes | buff, food, reagent, durability, bag reminders; vendor restock with cost shown first | n/v | MIT | reagent restock at vendors (Wild Berries, Thornroot, Seeds) |
| Opcow's Buff Reminder | curseforge.com/wow/addons/opcows-buff-reminder | 2026-12-12 | yes | missing, expiring or low-stack buffs; shows how well each can be tracked in combat | CDM, aura button, pre-pull timers | MIT | label each reminder with how well it can be tracked in combat |
| BuffReminders | curseforge.com/wow/addons/buffreminders | 2026-12-12 | yes (2.1M) | missing buffs, click to cast, consumables | n/v | PolyForm Shield 1.0.0 | nothing new |
| SmartBuff | curseforge.com/wow/addons/smartbuff-retail-burning-crusade-classic | 2026-12-01 | yes | one key buffs self, group and pets | n/v | ARR | (one buff per press only) |
| NugEnergy | curseforge.com/wow/addons/nugenergy | 2026-11-05 | yes | energy/rage bar, Classic tick predictor | player power | ARR | (see Rogue survey) |
| DruidBarClassic | curseforge.com/wow/addons/druid-bar-classic | 2026-09-17 | no (Era, TBC) | estimated mana while shifted; split player mana bar | Era only | GPLv3 | hide in form at full mana |
| DruidPowerShift Classic | curseforge.com/wow/addons/druidpowershift-classic | 2025-02-07 | no | form icon and shifts left; out-of-mana alert | Era | ARR | out-of-mana-for-shift alert |
| HelloDruid | curseforge.com/wow/addons/hellodruid | 2026-09-08 | no (Era) | form bars, next-press advice, powershift advice | Era | MIT | powershift advice gate: low energy, enough mana, Furor 5, no Clearcasting |
| Shifty | curseforge.com/wow/addons/shifty | 2026-08-05 | no (Era, TBC) | powershift macros with Maul built in and a mana safety stop | macros that decide for you | ARR | (not taken: automation) |
| NeedToKnow | curseforge.com/wow/addons/need-to-know | 2025-10-11 | no | fixed timer bars for buffs, debuffs, CDs | own auras | GPLv3 | fixed slots and colours |
| Buffwatch++ | curseforge.com/wow/addons/buffwatch | 2024-08-05 | no | party buff grid, click to recast | reads others' auras | ARR | skip |

Not verified (in search results, page not read): Epic Druid Mana Bar, Druid Form Mana, Druid Mana, Skinwalker, Forever
Druid Mana Bar (Zeroa), PowerShiftBar, ForeverComboBar, Combo Points Forever, Legion Style Combo Points, Nameplate
Combo Points Forever, Minbaris Druid Combo Tracker, ActiveHots, Omen Vines Overlay, Pawprint UI, Druid Buff Auras,
DruidBuffDownranker, WellMet, FeralHud, Outplayed Combat: Druid, MaxDps Druid, SmartHeal LindaLuna, PP Forever,
DruidPlan/AllClassPlan, Ruthe's MountSelector, ZenBuffs (retail, 32 dl), EnergyWatch, any GitHub-only Druid addon.

Ideas worth taking for a young Druid (ranked by value in play):

1. **Mana bar in Cat, Bear, Travel and Aquatic** on the default player frame, fed straight into a StatusBar so it
   keeps drawing in combat (Simple Druid Mana, Forever_DruidManaBar, CompactDruidBar). Hide in caster form and,
   optionally, at full mana (DruidBarClassic).
2. **Shifts left per form**, shown as a number on the stance bar buttons (Druid Mana Forever, Formwise), using the
   cost the game reports (Druid Power Bars). Out of combat, work it out in Lua. In combat, show shift-cost ticks on
   the mana bar and let the game draw them. Don't do maths on secret values.
3. **Own Mark of the Wild and Thorns reminder** with a red pulse and a click to rebuff out of combat (DruidResources,
   Minbaris). Silent in combat, when dead or on a taxi. Never Mark on pets.
4. **Five-second rule sweep** on the mana bar that only mana spends reset (DruidForeverManaBar, Formwise). It matters
   for drinking and for Moonfire or Healing Touch between pulls.
5. **One smart form key**: Aquatic in water, Travel outdoors, Cat indoors, a chosen form in combat. Use macro
   conditions on a secure button, rebuilt only out of combat, with an icon showing what the next press does (EzWoW,
   druid-assistant Quick Travel).
6. **Other-form resource preview** (Formwise): in caster form, show what Cat Energy (Furor) and Bear Rage you'd get.
   Mark it as an estimate and log it against the real result out of combat.
7. **Clearcasting alert** (Druid Proc Tracker, Druid Mana Forever overlay): an icon or glow, using Blizzard's
   aura display or overlay so it keeps working in combat.
8. **Group Mark/Thorns helper out of combat** (Wildly, Druid Buffs Forever): missing count and lowest time per buff,
   name shown on screen, one press buffs one player, Thorns only on tanks by default, "?" in combat instead of a guess.
9. **Reagent counts** for Gift of the Wild and Rebirth (Wild Berries, Wild Thornroot, Maple Seed and later ranks).
   Verify the Forever item IDs first. Add a restock prompt at vendors (ToppedOff).
10. **Own Innervate and Rebirth cooldown display**, with an optional addon-message share (ForeverCDs, Innervate
    Please). Label it "assumed ready" when unknown.

Not taken:

- **Energy tick spark** (Forever Mana Tick, Energy rage ticks Forever, CompactDruidBar). Ticks vs constant regen is
  still unresolved. Settle it in game first.
- **Powershift macros that decide for you** (Shifty: Maul inside the macro, mana safety stop). This is more than one
  action per press, and it is decision automation.
- **Form Shift Control's press/release split** (cancel form on key down, shift on key up). One physical press makes
  two actions, which goes against our "one press, one action" rule even if Blizzard allows it.
- **Group buff state in combat, or other druids' Innervate seen in combat** (Buffwatch, Wildly's in-combat rows). Other
  units' auras and casts are secret in combat.
- **Thorns damage per pull** (ThornsMeter). It needs damage data we can't get without the combat log or the Damage
  Meter after combat. Fun, but not for a young Druid.
- **Next-ability advice and rotation overlays** (Bear Tank Overlay, MaxDps, HelloDruid, Miao Litter cat hints). These
  need target state that may be secret, and they push towards automation. Maybe later as passive hints only.
- **Action bar paging by form** (ShiftBar, Druid Action Bar Pager). Blizzard already pages the bar by form. ShiftBar's
  powershift fix needs `/click`, which may not exist on Forever.
- **Threat-coloured nameplates, aggro or stealth range** (druid-assistant). Out of scope, and they read creature data
  that is secret in instances.

Ideas left for later: Rake, Rip and Tiger's Fury timers from your own casts; a combo point display with a 5th-point
highlight; feral swing timer and Maul queue mark; a levelling layout per form (Druid HUD).
