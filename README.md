# Moonhoof's Addon

A lean Druid buff bar for **World of Warcraft: Forever** (`Interface: 16001`, `WOW_PROJECT_CAMELOT = 18`).

Two draggable buttons side by side — **Mark of the Wild** and **Thorns**:

- If the buff is **expired or missing on you** (or has `<= refreshSeconds` left), clicking casts it on **you** (`@player`) without changing your target.
- If the buff is **active on you**, clicking casts it on the **closest eligible friendly player** in range across `raid1..40` / `party1..4`, `mouseover`, `target`, `focus`, and visible friendly `nameplate1..40` (and friendly pets if enabled with `/moonhoof pets`).
  - `Mark of the Wild` counts both **Mark of the Wild** and **Gift of the Wild** as active.
  - Dead, offline, hostile, unassistable, out-of-range, and already-buffed units are skipped.
  - Units seen through multiple tokens are deduplicated by GUID (preferring direct group/frame tokens over nameplates).
- **Solo drive-by fallback:** When solo and no eligible ally is visible via mouseover, target, or friendly nameplates, clicking runs `/targetfriendplayer` and casts on them (out of combat). In a group where everyone in range is already buffed, the button stays idle instead of changing your target.
- **Force self-refresh:** `Shift+Click` (configurable modifier) always casts on you.

> **Tip:** Turn on **Friendly Player Nameplates** (`Shift+V` by default) in the open world so Moonhoof's Addon can pick the exact closest passerby and display their name on the button.

## Combat & WoW Forever notes

- WoW Forever uses Midnight-era addon restrictions: no combat log for addons, secret values may hide aura/range data in combat, and secure button attributes cannot change during `InCombatLockdown()`.
- All API reads are `pcall`-wrapped and `issecretvalue`-guarded. During combat, buttons fall back cleanly to their last safe macro (or `@player` for nameplate targets).

## Slash commands

`/moonhoof` (aliases: `/moonhoofs`, `/druid`)

- `/moonhoof` or `/moonhoof status` — print current Mark & Thorns plans
- `/moonhoof show` | `hide` | `toggle` — show/hide the bar
- `/moonhoof lock` | `unlock` — lock/unlock dragging
- `/moonhoof reset` — reset bar position
- `/moonhoof driveby` — toggle solo `/targetfriendplayer` fallback
- `/moonhoof pets` — toggle buffing friendly pets
- `/moonhoof refresh <seconds>` — refresh threshold (`0`–`1800`, default `0`)
- `/moonhoof motw [toggle|key <KEY>|clear|shift|ctrl|alt|<KEY>]`
- `/moonhoof thorns [toggle|key <KEY>|clear|shift|ctrl|alt|<KEY>]`
- `/moonhoof debug` — toggle debug printing

## Keybinds

Bind in **Options → Keybindings → AddOns → Moonhoof's Addon** (`Smart Mark of the Wild`, `Smart Thorns`) or with `/moonhoof motw key F` / `/moonhoof thorns key G`. Override bindings refuse `Super`/`Meta` keys.

## Install

### With OmaForge (Linux)

```sh
omaforge install -c forever github:ninepointlabs/moonhoofs-addon
omaforge update -c forever          # later versions
```

## Development

Copy into your WoW Forever AddOns folder:

```bash
./tools/install-dev.sh
```

Run the headless Lua 5.1 test suite:

```bash
lua5.1 tests/run.lua
```
