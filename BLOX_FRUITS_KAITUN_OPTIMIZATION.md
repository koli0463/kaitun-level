# Blox Fruits Kaitun — Agentic Engineering Optimization Blueprint

> **Knowledge Baseline:** Official Blox Fruits Wiki mechanics + live v30+ Sea 3 telemetry (`ItemReplicationService`, `Quests`, `GetCraftPlayerData`).
> **Optimization Triad:** **Minimum Wall-Clock Time** × **Minimum CPU/GPU Overhead** × **Maximum Completion Pass-Rate**.

---

## 1. Current Blox Fruits Progression & Endgame Requirements (Wiki-Verified)

1. **Sea Progression & Level Caps:**
   - **First Sea:** Levels `1 – 699` (Military Detective / Ice Admiral unlock at `Lv. 700` -> Second Sea).
   - **Second Sea:** Levels `700 – 1,499` (Colosseum Bartilo Quest + `rip_indra` Boss fight at `Lv. 1,500` -> Third Sea).
   - **Third Sea:** Levels `1,500 – 2,800` via standard Quest & Mob Grinding (`SubmergedQuest3: Grand Devotee` starts at `Lv. 2,700` and finishes regular quest leveling at **`Lv. 2,800`**).
   - **Absolute Cap (`Lv. 3,000`):** Levels `2,800 -> 3,000` are earned exclusively via the **40 First Sea Island Secrets** (+5 levels each = +200 levels), NOT standard island quest grinding. Therefore, any Sea 3 combat loop MUST treat **`Lv. 2,800`** as the quest-grind ceiling and immediately pivot off pure `"Level Farm"` at `Lv. >= 2,800` so zero hours are wasted grinding capped quests!

2. **Godhuman Complete Prerequisite Tree (Ancient Monk — Floating Turtle):**
   - **9 Fighting Styles at `>= 400 Mastery`** (every style except Combat and Sanguine Art):
     1. **Base V1 Styles (4):** `Dark Step` (`Black Leg`), `Electric` (`Electro`), `Water Kung Fu` (`Fishman Karate`), `Dragon Breath` (`Dragon Claw`).
        - *Trap to Avoid:* `Superhuman` only requires `300 Mastery` on the 4 V1 styles, whereas **`Godhuman` requires `400 Mastery` on all 4 V1 styles as well as all 5 V2 styles**. Optimal Kaitun pushes each V1 style straight to `300` in Sea 1/2 (for Superhuman speed), or finishes the `300 -> 400` delta in Sea 3 where mob Mastery EXP is **4x–7x higher** than Sea 1/2!
     2. **Upgraded V2 Styles (5):** `Superhuman`, `Death Step` (requires `Library Key` from Awakened Ice Admiral), `Sharkman Karate` (requires `Water Key` from Tide Keeper), `Electric Claw` (Previous Hero quest on Floating Turtle), `Dragon Talon` (Uzoth + `Fire Essence` from Death King Bone Gacha).
   - **Currencies:** `5,000,000 Beli` + `5,000 Fragments`.
   - **Crafting Materials (`RF/GetCraftPlayerData -> EtcItems`):**
     - `20x Fish Tail`
     - `20x Magma Ore`
     - `10x Mystic Droplet`
     - `10x Dragon Scale`

3. **Temple of Time (`Pull Lever` / Race V4 Readiness) Critical Path:**
   1. **Race V3:** Alchemist (`Flower 1, 2, 3` + `$500k`) -> Wenlocktoad (`$2M` + race-specific V3 task).
   2. **`rip_indra True Form` + Sealed King (`RaceV4Progress`):** Defeat `rip_indra True Form` in Sea 3, talk to Sealed King (`Stage 0 -> Stage 2`).
   3. **`Mirror Fractal`:** Defeat **Dough King** (`Sweet Chalice` = `God's Chalice` + `10x Conjured Cocoa` + 500 Cake Land mob kills).
   4. **Mirage Island (`MysticIsland`) + Blue Gear:** At **Night**, stand at the highest peak of Mirage Island, look at the Moon, activate **Race V3 Ability** until the **Blue Gear** resonates and spawns, collect it, then pull the lever inside **Temple of Time** (`CheckTempleDoor == true`).

---

## 2. Agentic State-Machine Optimization Architecture

### A. Why Monolithic Kaituns Stall (Root Failure Modes)
1. **Competing Control Loops (Tween Thrashing):** Running an external wrapper loop or `"Aura Farm"` simultaneously with a monolithic base Kaitun causes two loops to fight over quest NPCs and mob clusters, cutting kill rate by >70%.
   - **Solution:** Strict **Single-Owner State Machine (`SetFarmMode`)** with a mandatory **Shutdown -> `Stop Tween` -> `0.8s` Settle -> Parameterize -> Start** transition barrier.
2. **Grinding Low-EXP Mobs for Mastery Early:** Pushing 400 Mastery in Sea 1/2 takes ~3.5x longer than Sea 3 because Mastery EXP scales nonlinearly with enemy level (`Lv. 2,500–2,750` mobs grant massive Mastery per kill).
   - **Solution:** Defer the `300 -> 400` V1 Mastery and `0 -> 400` V2 Mastery sweep to **Sea 3**, pairing it with `"Aura Farm"` while `Level < 2,800` and `"AutoBone"` / `"AutoKatakuri"` once `Level >= 2,800`.
3. **Volatile Item Destruction via Blind Auto-Hop:** Monolithic scripts frequently trigger idle server hops while holding `God's Chalice`, `Sweet Chalice`, `Fist of Darkness`, `Library Key`, `Hidden Key`, or `Flower 1/2/3`, wiping hours of RNG progress in 1 second.
   - **Solution:** Pre-emptive **Volatile Item Safe Guard** that scans `Backpack`, `Character`, and `ItemReplicationService` every cycle; the instant a volatile item appears, all 20 internal hop toggles are locked `false` and `"Tween Safe if have Items"` is engaged.
4. **False-Positive Stash Detection:** Legacy `getgc(true)` scans match configuration tables (`["Mirror Fractal"] = true`) and skip Dough King permanently.
   - **Solution:** Read authoritative item state directly from `ReplicatedStorage.ItemReplicationService:GetItems()` + `ItemConfig.Data.Inventory` + `RF/GetCraftPlayerData`, ensuring `0` owned items always evaluates to `Missing (x0)`.

---

## 3. Optimal Sea 3 Routing Decision Tree (Material-First Godhuman Order)

While executing **any** Godhuman step below, the orchestrator strictly enforces **< 400 Mastery Melee Discipline**: if the currently equipped Melee is already `>= 400 Mastery` (or during Step 1 if `Dragon Breath` is `< 400` and not equipped), it enters the mutually-exclusive `"EquipMelee"` mode (`Start Farm = OFF`, `Farm Material = OFF`, `Fighting Shop` toggle `ON`) until the `< 400 Mastery` style is equipped in `Backpack` / `Character` so zero passive Mastery XP is wasted.

1. **Step 1 — Unlock `Dragon Talon` (`Fire Essence` RNG First):**
   - Because `Fire Essence` from Death King Bone Gacha is pure RNG, **never defer it**: run `SetFarmMode("AutoBone")` (`Auto Trade Bone = true`) first while holding `Dragon Breath` (until `400 Mastery`) or the next `< 400 Mastery` Melee.
   - The moment `Fire Essence` drops (`HOLD_HOP_ONLY_ITEMS` locks all 21 hop toggles without enabling `Tween Safe`), or `Dragon Breath >= 400` + `$3M` + `5,000 Frags` are ready, switch to `"UnlockDragonTalon"` (`Options["Dragon Talon"] = true`) to turn in `Fire Essence` at Uzoth and unlock `Dragon Talon`.
2. **Step 2 — Farm All 4 Godhuman Materials (Sea-Grouped Before Pure Mastery):**
   - Sea 3 materials first while in Sea 3 (`10x Dragon Scale` at Hydra Island, `20x Fish Tail` at Floating Turtle), then a single Sea 2 trip via Banana's `"Teleport New World"` callback for Sea 2 materials (`10x Mystic Droplet` at Forgotten Island, `20x Magma Ore` at Hot and Cold), then return to Sea 3 via `"Teleport Thid Sea"` — holding a `< 400 Mastery` Melee throughout every kill.
3. **Step 3 — Finish Remaining Melee Mastery (`StylesReadyCount < 9`):**
   - `Level < 2,800` -> `SetFarmMode("AuraFarm")` (`Select Method Farm = "Aura Farm"`, `Distance Farm Aura = 300`).
   - `Level >= 2,800` -> missing `Mirror Fractal` or `Spikey Trident` -> `SetFarmMode("AutoKatakuri")`; otherwise -> `SetFarmMode("AutoBone")`.
4. **Step 4 — Buy `Godhuman`:**
   - Once all 9 styles `>= 400 Mastery` and all 4 materials are complete, farm any remaining currency (`5M Beli` / `5K Fragments`) via `"AutoBone"` and switch to `"UnlockGodhuman"` (`Options["God Human"] = true`).

```mermaid
flowchart TD
    Tick["Orchestrator Tick (Every 3s)"] --> MasterCheck{"Enable Kaitun == ON?"}
    MasterCheck -->|"OFF"| HardStop["SetFarmMode('OFF') + Stop Tween"]
    MasterCheck -->|"ON"| VolatileCheck{"Holding Volatile Item?\n(Chalice / Fist / Key / Flower / Fire Essence)"}
    VolatileCheck -->|"YES"| LockHops["Lock All 21 Hop Toggles + Hold Hop Alert\n(Tween Safe ONLY for Chalice / Fist)"]
    VolatileCheck -->|"NO"| EvalGH
    LockHops --> EvalGH{"Lv >= 1500 & Missing Godhuman?"}
    EvalGH -->|"Step 1: Missing Dragon Talon"| Step1["Hold <400 Melee -> SetFarmMode('AutoBone')\n+ Auto Trade Bone -> UnlockDragonTalon"]
    EvalGH -->|"Step 2: Missing GH Materials"| Step2["Sea-Match (TravelSea2 / TravelSea3) ->\nHold <400 Melee -> SetFarmMode('FarmMaterial')"]
    EvalGH -->|"Step 3: Styles < 9 at 400 Mas"| Step3{"Level < 2800?"}
    Step3 -->|"YES"| AuraMode["Hold <400 Melee -> SetFarmMode('AuraFarm')\nMethod='Aura Farm', Dist=300"]
    Step3 -->|"NO (Lv >= 2800)"| CheckKata{"Missing Mirror Fractal\nor Spikey Trident?"}
    CheckKata -->|"YES"| KataMode["Hold <400 Melee -> SetFarmMode('AutoKatakuri')"]
    CheckKata -->|"NO"| BoneMode["Hold <400 Melee -> SetFarmMode('AutoBone')"]
    EvalGH -->|"Step 4: 9/9 Mas + Mats Ready"| BuyGH["SetFarmMode('UnlockGodhuman')"]
    EvalGH -->|"NO (Godhuman Owned / Lv < 1500)"| KaitunMode["SetFarmMode('Kaitun')\nWorld Progression + Rip Indra / Mirage / CDK / SG"]
```

---

## 4. Client Hardware & Multi-Instance Efficiency Standards

To run 4–12 concurrent Potassium clients (`30 FPS`, minimum RAM/GPU footprint, zero crash rate):
1. **Always-On 3D Render Disable (`RunService:Set3dRenderingEnabled(false)`):** Cuts GPU utilization by ~85–92% and CPU render-thread time by ~45%, overlaid with a lightweight `Kaitun Lizzarx` black backdrop (`DisplayOrder = -1`) so `Kaitun Level` telemetry remains inspectable at 0% 3D GPU cost.
2. **FPS Cap `30` (`setfpscap(30)`) + Banana `"Boost Fps"` & `"Remove Notifications"`:** Eliminates frame-time spikes and UI particle memory leaks during 12+ hour Haunted Castle / Cake Land sessions.
3. **Zero-Frame Base UI Suppression:** Keeping `"Nousigi Hub GUI"`, `"Nousigi Hub Btn"`, and `"Nousigi Hub Notification"` disabled (`ScreenGui.Enabled = false`) prevents Roblox `GuiService` layout recalculations across 408 hidden controls every frame.
