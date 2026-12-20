# Kaitun Level — Headless State-Machine Wrapper (Banana Cat Hub V2)

- **[KaitunUI.lua](./KaitunUI.lua)**: Standalone Roblox Luau Glass UI (`Showing` / `Manual` tabs, exclusive `CORE STATUS` + live active flags banner, 6 Core Hero cards, 15-card Melee Mastery / Economy / Stash verification grid, Wrench minimize toggle).
- **[KaitunLevel.lua](./KaitunLevel.lua)**: Headless orchestrator over Banana Cat Hub V2 (`__BANANA_SCRIPT_ROUTE = "mainbf"`):
  - **Master `Enable Kaitun` Toggle** (#1 in `Manual`, Always ON at startup; hard-stops all Banana loops & tweens when OFF).
  - **Always-On `Disable Rendering (Black Screen)`** (`RunService:Set3dRenderingEnabled(false)` + `"Kaitun Lizzarx"` overlay).
  - **Zero-Frame Base UI Blocker**: Suppresses `"Nousigi Hub GUI"`, `"Nousigi Hub Btn"`, and `"Nousigi Hub Notification"` before frame 1.
  - **Authoritative Stash & Mastery Reader**: Uses `ItemReplicationService`, `ItemConfig.Data.Inventory`, `RF/GetCraftPlayerData`, `getInventoryWeapons`, and live `Backpack`/`Character` tools — zero `getgc` or cache false-positives.
  - **Mutual-Exclusion `SetFarmMode(mode)`**: Supports `"OFF"`, `"Kaitun"`, `"AuraFarm"` (`Distance: 300`), `"AutoBone"`, and `"AutoKatakuri"` with mandatory shutdown-first + `0.8s` settle delay.
  - **Volatile Item Safe Guard**: Holds all server hops/rejoins when holding `Library Key`, `Hidden Key`, `Flower 1/2/3`, `God's Chalice`, `Sweet Chalice`, or `Fist of Darkness`.
- **[KAITUN_CONSTITUTION.md](./KAITUN_CONSTITUTION.md)**: Wrapper architecture rules & hard bans.
- **[flags_manifest.md](./flags_manifest.md)**: Live-verified Banana Cat Hub V2 internal flags & headless setter reference.
- **[BLOX_FRUITS_KAITUN_OPTIMIZATION.md](./BLOX_FRUITS_KAITUN_OPTIMIZATION.md)**: Official Blox Fruits Wiki progression & Godhuman mastery optimization blueprint.

## One-Line Execution

```lua
getgenv().Key = "64f00fbe7611e284be4acb47"
loadstring(game:HttpGet("https://raw.githubusercontent.com/koli0463/kaitun-level/main/KaitunLevel.lua"))()
```
