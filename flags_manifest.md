# Banana Cat Hub V2 — Verified Headless Flags Manifest (`flags_manifest.md`)

> **Verification Source:** Live read-only runtime inspection on authenticated Potassium client `Qinglongxz` (`PID 18252`, PlaceId `100117331123089` — Sea 3, Banana Cat Hub V2 route `__BANANA_SCRIPT_ROUTE = "mainbf"`). Zero bytecode decompilation performed.

---

## 1. Headless Runtime Control Architecture

Banana Cat Hub V2 (`mainbf`) exposes two synchronized globals in `getgenv()`:
- `getgenv().Options` (`table`, 408 registered UI control descriptors)
- `getgenv().Settings` (`table`, live serialized key-value configuration persisted to `workspace/Banana Cat Hub/<Username>-BloxFruitBNNC.json`)

### Headless Setter Dispatch Table (No Visible UI Interaction)

| Control `type` | Headless Invocation | Effect |
| :--- | :--- | :--- |
| `"toggle"` | `Options[key].FunctionCreate.SetStage(boolVal)` | Updates `Options[key].value`, updates `Settings[key] = boolVal`, fires toggle callback, saves JSON. |
| `"dropdown"` | `Options[key].FunctionCreate.SetValue(strVal)` | Updates `Settings[key] = strVal`, fires dropdown selection callback, saves JSON. |
| `"slider"` | `Options[key].FunctionCreate.SetValue(numVal)` | Updates `Options[key].value = numVal` & `Settings[key] = numVal`, fires slider `callback`. |
| `"multi_toggle"` | `Options[key].FunctionCreate.SetValue(tblOrKey)` | Updates multi-selection table in `Settings[key]`. |
| `"box"` | `Options[key].FunctionCreate.SetValue(strVal)` | Updates input text & fires `callback(strVal)`. |
| `"button"` | `Options[key].callback()` | Fires button action directly (e.g., `"Stop Tween"`, `"Join JobId"`). |

### Base UI ScreenGuis to Lock Hidden (`Enabled = false`) at Frame 0
1. `CoreGui["Nousigi Hub GUI"]`
2. `CoreGui["Nousigi Hub Btn"]`
3. `CoreGui["Nousigi Hub Notification"]`
4. `PlayerGui.ScreenGui` (`getgenv().SCGUI` if Banana Black Screen is unused; `KaitunLevel` uses its own `KaitunLizzarxBlackScreen`)
5. Any `ScreenGui` under `gethui()`, `CoreGui`, or `PlayerGui` (excluding `KaitunLevelUI` and `KaitunLizzarxBlackScreen`) whose name or descendant `TextLabel` contains `"Nousigi"` or `"Banana Cat"`.

---

## 2. Core Farming & Mutual Exclusion Flags (`Page_Name = "Farming"` & `"Setting Farm"`)

| Internal Flag Key (`Options[key]`) | Page / Section | Control Type | Verified Allowed Values / Range | Purpose |
| :--- | :--- | :--- | :--- | :--- |
| `"Start Farm"` | `Farming` / `Setting Farm` | `toggle` | `true`, `false` | **Main Farming Loop Toggle** for `Select Method Farm`. |
| `"Select Method Farm"` | `Farming` / `Setting Farm` | `dropdown` | `"Level Farm"`, `"Farm Bones"`, `"Farm Katakuri"`, `"Farm Tyrant of the Skies"`, `"Aura Farm"` | Selects active primary farm routine. |
| `"Distance Farm Aura"` | `Farming` / `Setting Farm` | `slider` | `0` – `1000` (Standard: `300`) | Radius in studs for `"Aura Farm"`. |
| `"Auto Quest [Katakuri/Bone/Tyrant]"` | `Farming` / `Setting Farm` | `toggle` | `true`, `false` | Picks up repeatable quests during `"Farm Bones"` / `"Farm Katakuri"`. |
| `"Ignore Summon and Attack Katakuri"` | `Farming` / `Setting Farm` | `toggle` | `true`, `false` | Set `false` in `"AutoKatakuri"` so Cake Prince / Dough King is fought. |
| `"Select Weapon"` | `Setting Farm` / `Setting Farm` | `dropdown` | `"Melee"`, `"Sword"`, `"Blox Fruit"` | Active combat weapon category (`"Melee"` for Mastery/Godhuman). |
| `"Bring Mob"` | `Setting Farm` / `Setting Farm` | `toggle` | `true`, `false` | Clusters nearby mobs during farming. |
| `"Auto Turn On Buso"` | `Setting Farm` / `Setting Farm` | `toggle` | `true`, `false` | Keeps Aura / Enhancement Haki active. |
| `"Attack No Animation "` | `Setting Farm` / `Setting Farm` | `toggle` | `true`, `false` | Note trailing space! Disables attack animations for faster DPS. |
| `"Tween Safe if have Items"` | `Setting Farm` / `Setting Farm` | `toggle` | `true`, `false` | Native Banana safe-zone protection when holding rare items/chalices. |
| `"Stop Tween"` | `LocalPlayer` / `Local Player` | `button` | `Options["Stop Tween"].callback()` | Immediately cancels active Banana tween during mode transitions. |

---

## 3. Secondary Loop, Mastery, Boss & Progression Flags

| Internal Flag Key (`Options[key]`) | Page / Section | Type | Role in Orchestrator |
| :--- | :--- | :--- | :--- |
| `"Farm Mastery"` | `Farming` / `Mastery Farm` | `toggle` | Must be `false` during `AuraFarm` / `AutoBone` / `AutoKatakuri` / `FarmMaterial`. |
| `"Farm Material"` | `Farming` / `Farming Material` | `toggle` | Main toggle for `"FarmMaterial"` mode (`"Start Farm"` must be `false`; requires character in the material's valid Sea). |
| `"Select Material"` | `Farming` / `Farming Material` | `dropdown` | Verified 15-item list: `"Vampire Fang"`, `"Fish Tail"`, `"Gunpowder"`, `"Bones"`, `"Mystic Droplet"`, `"Conjured Cocoa"`, `"Dragon Scale"`, `"Leather"`, `"Ectoplasm"`, `"Mini Tusk"`, `"Magma Ore"`, `"Scrap Metal"`, `"Angel Wings"`, `"Radioactive Material"`, `"Demonic Wisp"`. |
| `"Teleport Old World"` | `Shop` / `Misc Shop` | `button` | Headless `callback()` to travel to First Sea. |
| `"Teleport New World"` | `Shop` / `Misc Shop` | `button` | Headless `callback()` to travel to Second Sea (`"TravelSea2"` mode for `Mystic Droplet` / `Magma Ore`). |
| `"Teleport Thid Sea"` | `Shop` / `Misc Shop` | `button` | Note exact Banana spelling `"Thid"`! Headless `callback()` to travel to Third Sea (`"TravelSea3"` mode). |
| `"Auto Load Script"` | `Setting` / `Settings` | `toggle` | Forced `false` by `KaitunLevel` so Banana's internal `queue_on_teleport` does not race `KaitunLevel`'s teleport resume. |
| `"Auto Farm Mastery 600 Melees"` | `Get and Upgrade Items` / `Mastery Weapon` | `toggle` | Must be `false` when `AuraFarm`, `AutoBone`, or `AutoKatakuri` owns the farm loop. |
| `"Auto Trade Bone"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Enabled (`true`) in `"AutoBone"` for Death King rolls (2x EXP / Fragments / Fire Essence). |
| `"Auto New World"` | `Stack Farming` / `Auto World` | `toggle` | Sea 1 -> Sea 2 progression (`"Kaitun"` mode). |
| `"Auto Third World"` | `Stack Farming` / `Auto World` | `toggle` | Sea 2 -> Sea 3 progression (`"Kaitun"` mode). |
| `"Auto Summon Rip Indra"` | `Stack Farming` / `Boss Rip Indra` | `toggle` | Priority #1 boss summon when `AutoRipIndra` enabled. |
| `"Attack Rip Indra"` | `Stack Farming` / `Boss Rip Indra` | `toggle` | Priority #1 boss kill when `rip_indra` is present. |
| `"Auto Touch Pad Haki"` | `Stack Farming` / `Boss Rip Indra` | `toggle` | Activates Legendary Haki pads for `rip_indra`. |
| `"Summon Dough King"` | `Stack Farming` / `Boss Dough King` | `toggle` | Conditional: enabled only when `V4Stage >= 1` and `Mirror Fractal == 0`. |
| `"Attack Dough King"` | `Stack Farming` / `Boss Dough King` | `toggle` | Conditional: attacks Dough King for `Mirror Fractal`. |
| `"Auto Find Mirage"` | `Sea Event` / `Farming` | `toggle` | Hunts Mirage Island when `V4Stage >= 2`, `Mirror Fractal > 0`, and Lever not pulled. |
| `"Auto Pull Lever"` | `Upgrade Race` / `Race V4` | `toggle` | Resonates Blue Gear & pulls Temple of Time lever. |
| `"Auto Turn On V3 Near Door"` | `Upgrade Race` / `Race V4` | `toggle` | Helper toggle for Race V4 door/Mirage ability. |
| `"Auto Upgrade Race V2-V3"` | `Upgrade Race` / `Race Normal` | `toggle` | Automates Alchemist (V2) & Wenlocktoad (V3). |
| `"Auto CDK"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Cursed Dual Katana questline (`"Kaitun"` mode when `Yama` & `Tushita` >= 350). |
| `"Auto Soul Guitar"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Skull Guitar puzzle/craft (`"Kaitun"` mode). |
| `"Auto Tushita"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Tushita questline (`"Kaitun"` mode). |
| `"Auto Yama"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Yama pull (`"Kaitun"` mode). |
| `"Auto Saber"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Saber unlock (`"Kaitun"` mode). |
| `"Auto Buy Haki Color"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Buys Haki colors from dealer (`"Kaitun"` mode). |
| `"Auto Buy Legendary Sword"` | `Get and Upgrade Items` / `Get Items` | `toggle` | Buys Shizu / Oroshi / Saishi (`"Kaitun"` mode). |
| `"Buy Blox Fruit Sniper Shop"` | `Fruit and Raid, Dungeon` / `Devil Fruit` | `toggle` | Buys selected fruits from Normal/Mirage dealer. |
| `"Blox Fruit Sniper Shop"` | `Fruit and Raid, Dungeon` / `Devil Fruit` | `multi_toggle` | Target sniper fruit table. |
| `"Auto Store Fruit"` | `Fruit and Raid, Dungeon` / `Devil Fruit` | `toggle` | Stores rolled/found fruits into inventory. |
| `"Auto Stats"` | `LocalPlayer` / `Local Player` | `toggle` | Allocates stat points automatically. |
| `"Boost Fps"` | `Setting` / `Settings` | `toggle` | Reduces particle/decal overhead. |
| `"Remove Notifications"` | `Setting` / `Settings` | `toggle` | Suppresses in-game spam notifications. |

---

## 4. Fighting Style Shop Toggles (`Page_Name = "Shop"`, `Section_Name = "Fighting Shop"`)

Used to switch/purchase incomplete Melee styles (< 400 Mastery) en route to **Godhuman**:
- `"Black Leg"` (Dark Step — `ItemId 1456`)
- `"Electro"` (Electric — `ItemId 1129`)
- `"Fishman Karate"` (Water Kung Fu — `ItemId 1134`)
- `"Dragon Breath"` (Dragon Claw — `ItemId 1144`)
- `"SuperHuman"` (Superhuman — `ItemId 1162`)
- `"Death Step"` (`ItemId 1184`)
- `"Sharkman Karate"` (`ItemId 1194`)
- `"Electric Claw"` (`ItemId 1198`)
- `"Dragon Talon"` (`ItemId 1225`)
- `"God Human"` (Godhuman — `ItemId 1240`)

---

## 5. Server Hop & Teleport Flags (Gated by Volatile Item Safe Guard)

When any volatile item (`Library Key`, `Hidden Key`, `Flower 1`, `Flower 2`, `Flower 3`, `God's Chalice`, `Sweet Chalice`, `Fist of Darkness`) is detected, **all** of the following toggles MUST be forced `false` and button callbacks blocked:
- `"Auto rejoin Disconnect"`
- `"Hop Find Katakuri"`
- `"Hop Find Dough King"`
- `"Hop Find Darkbeard"`
- `"Hop Server [Trial Or Pull Lever]"`
- `"Hop Server [ Haki color or Legendary Sword]"`
- `"Hop Server Find Boss"`
- `"Hop Server Find Boss Cursed Captain"`
- `"Auto Get Cyborg Hop Collect Chest"`
- `"Hop Server [ Next Night or Near Full Moon > 2m ]"`
- `"Hop Find Tyrant (Risk)"`
- `"Hop Find Less Eyes for Tyrant"`
- `"Teleport To Fruit [ Hop Server ]"`
- `"Auto Chest Hop"`
- `"Farm Observation [ Hop Server ]"`
- `"Random Hop (No Web API)"`
- `"Auto Yoru Mini (Hop Server)"`
- `"Hop Sever Raid"`
- `"Hop Server Secret Quest Side"`
- `"Hop Server Secret Quest Boss"`
- `"Hop Server Elite Hunter\""`
- Button `"Hop Server"` (`callback`)
- Button `"Hop Server Less People"` (`callback`)
- Box `"Input JobId Normal And JobId BananaCat"` + Button `"Join JobId"` (`callback`)

---

## 6. `SetFarmMode(mode)` Mutual Exclusion Matrix

| Mode | Shutdown Phase (First) | Settle Delay | Parameter Setup Phase | Main Activation Toggle |
| :--- | :--- | :--- | :--- | :--- |
| `"OFF"` | Disable `"Start Farm"`, `"Auto Quest [Katakuri/Bone/Tyrant]"`, `"Auto Farm Mastery 600 Melees"`, `"Farm Mastery"`, `"Farm Material"`, all item/boss toggles + `Stop Tween` | `0.5s` | Keep all farm toggles `false` | None (`"Start Farm" = false`) |
| `"AuraFarm"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Select Weapon" = "Melee"`, `"Select Method Farm" = "Aura Farm"`, `"Distance Farm Aura" = 300`, `"Auto Quest [Katakuri/Bone/Tyrant]" = false` | `"Start Farm" = true` |
| `"AutoBone"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Select Weapon" = "Melee"`, `"Select Method Farm" = "Farm Bones"`, `"Auto Quest [Katakuri/Bone/Tyrant]" = true`, `"Auto Trade Bone" = true` | `"Start Farm" = true` |
| `"AutoKatakuri"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Select Weapon" = "Melee"`, `"Select Method Farm" = "Farm Katakuri"`, `"Auto Quest [Katakuri/Bone/Tyrant]" = true`, `"Ignore Summon and Attack Katakuri" = false`, `"Summon Dough King" = true`, `"Attack Dough King" = true` | `"Start Farm" = true` |
| `"FarmMaterial"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Start Farm" = false`, `"Select Weapon" = "Melee"`, `"Select Material" = <target>` | `"Farm Material" = true` |
| `"EquipMelee"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Start Farm" = false`, `"Farm Material" = false` | `Options[<targetStyle.shopFlag>] = true` |
| `"UnlockDragonTalon"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Start Farm" = false`, `"Farm Material" = false` | `"Dragon Talon" = true` |
| `"UnlockGodhuman"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Start Farm" = false`, `"Farm Material" = false` | `"God Human" = true` |
| `"TravelSea2"` / `"TravelSea3"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | Verify `canProceedWithServerChange`, set `__KAITUN_TELEPORT_RESUME = true` | `"Teleport New World"` / `"Teleport Thid Sea"` `callback()` |
| `"Kaitun"` | Full Shutdown Phase + `Stop Tween` | `0.8s` | `"Select Weapon" = "Melee"`, `"Select Method Farm" = "Level Farm"`, enable eligible progression toggles (`Auto New/Third World`, `Auto CDK`, `Auto Soul Guitar`, etc.) | `"Start Farm" = true` (unless exclusive item quest owns loop) |
