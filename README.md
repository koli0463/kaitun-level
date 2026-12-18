# Kaitun Level — UI Library & Blox Fruits Controller

- **`KaitunUI.lua`**: Standalone Roblox Luau UI Library (Blue Dragon floating glass window, centered `Showing` / `Manual` tabs, Wrench Hide/Show button, horizontal Core Status + Items grid with green/red circular status dots).
- **`KaitunLevel.lua`**: Personal Kaitun controller with `FpsCap = 30`, `Kabucha`, `rip_indra` priority #1, conditional `Dough King`, `PlayerGui` inventory fallback, and idle-only level farming.

## Usage (after pushing to GitHub)

```lua
getgenv().KAITUN_UI_URL = "https://raw.githubusercontent.com/<YOUR_USER>/<YOUR_REPO>/main/KaitunUI.lua"
getgenv().Key = ""
getgenv().ENABLE_BANANA_KAITUN = true
loadstring(game:HttpGet("https://raw.githubusercontent.com/<YOUR_USER>/<YOUR_REPO>/main/KaitunLevel.lua"))()
```
