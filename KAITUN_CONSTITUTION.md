# Kaitun Wrapper Constitution (Banana Cat Hub V2)

## 1. Core Role & Architecture
- **Role:** You are ONLY building a headless state-machine orchestrator/wrapper that toggles existing flags from Banana Cat Hub V2 (`__BANANA_SCRIPT_ROUTE = "mainbf"`).
- **Mutual Exclusion (`Mode` Switching):** Never run overlapping farm loops. Always enforce a single active mode (`"OFF"`, `"Kaitun"`, `"AuraFarm"`, `"AutoBone"`, `"AutoKatakuri"`):
  1. Disable all toggles belonging to the previous mode FIRST + trigger `"Stop Tween"` callback.
  2. Wait `0.5s – 1.0s` (`0.8s` default settle window).
  3. Set target mode parameters via verified headless setters (`getgenv().Options[flag].FunctionCreate`).
  4. Enable the new mode's main farming toggle (`"Start Farm"`).
- **Reference Source:** Only use verified flags documented in `flags_manifest.md`.

## 2. Hard Bans (No Improvisation)
- **NO Custom Movement / Combat Logic:** Do NOT create, modify, or inject any `Tween`, `TweenService`, `Teleport`, `BTP`, `MoveTo`, direct `HumanoidRootPart.CFrame` assignment, or raw combat `FireServer` calls outside the base script's flag layer.
- **Missing Flag Policy:** If a required flag, internal key name, or main toggle is missing from `flags_manifest.md` or the codebase, **STOP immediately** and output `[MISSING_FLAG]: <name/reason>`. Do NOT guess or write a workaround.

## 3. Headless UI Constraint (No Base UI Popup)
- Keep the original Banana Cat Hub V2 UI **hidden at all times** (`ScreenGui.Enabled = false`, `Visible = false`), including `"Nousigi Hub GUI"`, `"Nousigi Hub Btn"`, `"Nousigi Hub Notification"`, and any `"Banana Cat"` splash/container ScreenGuis.
- Intercept at bootstrap frame 0 via `ChildAdded` / `DescendantAdded` and property-change locks (`GetPropertyChangedSignal("Enabled")`) so zero 3-second UI flash occurs on execution.
- Do NOT show, enable, bring to front, or simulate mouse clicks on the visible original UI.
- All flag/mode switches must run silently via `getgenv().Options` headless callbacks (`FunctionCreate.SetStage`, `FunctionCreate.SetValue`, `callback`).
- If a feature cannot be triggered without exposing the base UI, **STOP** and report `[MISSING_HEADLESS_FLAG]: <name/reason>`.

## 4. Safe Guard & Execution Policy
- **Rare/Volatile Item Protection (Split Into 2 Groups):** Continuously monitor `Backpack`, `Character`, and `ItemReplicationService` before any `ServerHop`, `Join JobId`, or `Rejoin`:
  - **`TWEEN_SAFE_ITEMS`** (`God's Chalice`, `Sweet Chalice`, `Fist of Darkness`): **HOLD** all hopping/rejoining, force all 21 Banana server-hop toggles to `false`, enable Banana's native `"Tween Safe if have Items"`, and surface a `[HOLD HOP]` alert on `CORE STATUS`.
  - **`HOLD_HOP_ONLY_ITEMS`** (`Library Key`, `Hidden Key`, `Flower 1`, `Flower 2`, `Flower 3`, `Fire Essence`): **ONLY** force all 21 Banana server-hop toggles to `false` and surface a `[HOLD HOP]` alert on `CORE STATUS`. Do **NOT** enable `"Tween Safe if have Items"`.
- **Running Guard (Passive Read-Only):** Before launching Kaitun, passively check whether Banana Cat Hub V2 is already running (`Options` contains `"Start Farm"` & `"Select Method Farm"`, or `Settings` exists with `__BANANA_SCRIPT_ROUTE == "mainbf"`, or `"Nousigi Hub GUI"` / `"Nousigi Hub Btn"` / `"Nousigi Hub Notification"` exists in `CoreGui` / `PlayerGui`). If detected, `warn` and `return` immediately without overriding.
- **No Unapproved MCP Execute:** Do NOT call MCP execution/test tools on a live Roblox client unless explicitly authorized by the user for a designated client PID.

## 5. Pre-Finish Self-Audit (Mandatory)
Before finalizing any edit, scan the diff and confirm:
1. Zero new `CFrame`, `TweenService`, `MoveTo`, or raw `FireServer` calls exist outside the base flag layer.
2. Zero `Enabled = true` or `Visible = true` calls target the base Banana Cat Hub V2 UI.
3. Every mode switch strictly disables the previous mode and waits `0.5s – 1.0s` before enabling the new mode.
4. Any unconfirmed flag is reported as `[MISSING_FLAG]` or `[MISSING_HEADLESS_FLAG]`.
