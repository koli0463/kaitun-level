# Kaitun Level — UI Library & Blox Fruits Controller (Banana `kaitunbf` Integrated)

- **`KaitunUI.lua`**: Standalone Roblox Luau UI Library (`gethui()` stealth parenting, Blue Dragon floating glass window, centered `Showing` / `Manual` tabs, Wrench Hide/Show button, horizontal Core Status + Items grid with green/red circular status dots).
- **`KaitunLevel.lua`**: Integrated Banana `kaitunbf` (`FpsCap = 30`, `Kabucha = true`, auto-resolves `verified_key.txt` if `getgenv().Key` is empty) + Priority Extension Engine (`rip_indra` + Sealed King Stage 0→3 priority #1, conditional `Dough King`, Auto Race V3, Mirage Blue Gear & Pull Lever, `PlayerGui` inventory fallback, SafeZone Chalice Guard, and `queue_on_teleport` persistence).

## One-Line Usage

```lua
getgenv().Key = "" -- Để trống nếu đã có sẵn verified_key.txt trong workspace
loadstring(game:HttpGet("https://raw.githubusercontent.com/koli0463/kaitun-level/main/KaitunLevel.lua"))()
```
