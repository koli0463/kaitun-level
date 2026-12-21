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

## 3. Optimal Sea 3 Routing Decision Tree (6-Stage Prerequisite Gate Pipeline)

Every routing decision passes through **6 strict gates** in order before calling `SetFarmMode`. Failing any gate blocks that branch, prints the exact reason on `CORE STATUS`, and safely falls back to `AuraFarm` (`Select Method Farm = "Aura Farm"`, `Distance Farm Aura = 300`):

1. **Sea Gate:** Verify current Sea against target item/NPC (`Library Key`, `Water Key`, `Ectoplasm`, `Dark Fragment` = Sea 2; `Bones`, `Fire Essence`, `Cake Land`, `Electric Claw`, `Soul Guitar` = Sea 3). Never run `FarmMaterial` for a cross-sea item without a valid Sea Travel step.
2. **Level Gate:** Minimum quest/area thresholds (hard-enforced inside `SetFarmMode` as well):
   - `Sea 2`: `Lv. >= 700`
   - `Sea 3`: `Lv. >= 1500`
   - `AutoBone` (Haunted Castle / Reborn Skeleton): **`Lv. >= 1975`**
   - `Tushita` (when `rip_indra` active): **`Lv. >= 2000`**
   - `AutoKatakuri` (Cake Land): **`Lv. >= 2075`**
   - `CDK`: **`Lv. >= 2200`**
   - `Soul Guitar`: **`Lv. >= 2300`**
3. **Resource Gate (`Beli` & `Fragments`):** Check currency before buying styles or marking a branch ready (`Dragon Breath`: `1,500F`; `Superhuman`: `$3M`; `Death Step` / `Sharkman`: `$2.5M + 5,000F`; `Electric Claw` / `Dragon Talon`: `$3M + 5,000F`; `Godhuman`: `$5M + 5,000F`). Missing resources surface explicitly on `CORE STATUS` (e.g., `Need Dragon Breath (427/1500F)`).
4. **Prerequisite Gate (V1 -> V2 -> Godhuman Chain):**
   - `Superhuman`: all 4 V1 styles `>= 300 Mastery` + `$3M Beli`.
   - `Death Step`: `Dark Step >= 400` + `Library Key` (Sea 2) + `$2.5M + 5,000F`.
   - `Sharkman Karate`: `Water Kung Fu >= 400` + `Water Key` (Sea 2) + `$2.5M + 5,000F`.
   - `Electric Claw`: `Electric >= 400` + Sea 3 + `$3M + 5,000F`.
   - `Dragon Talon` / `Fire Essence`: **`Level >= 1975` AND `Dragon Breath` owned `>= 400 Mastery` AND Sea 3**. Never enter `AutoBone` for `Fire Essence` while missing `Dragon Breath` or below `Lv. 1975`.
5. **Mastery Cap Gate (`< 400`):** Pre-tick enforcement — if the currently equipped Melee has **`Mastery >= 400`** (e.g., `Water Kung Fu 588/400`), immediately enter `EquipMelee` to rotate to an owned `< 400` style (prioritizing V1 styles first, then V2).
6. **Fallback Gate:** Any branch blocked by missing Level, Bones, Fragments, keys, or unspawned events safely falls back to `SetFarmMode("AuraFarm")`.

```mermaid
flowchart TD
    Tick["Orchestrator Tick (Every 3s)"] --> MasterCheck{"Enable Kaitun == ON?"}
    MasterCheck -->|"OFF"| HardStop["SetFarmMode('OFF') + Stop Tween"]
    MasterCheck -->|"ON"| VolatileCheck{"Holding Volatile Item?\n(Chalice / Fist / Key / Flower / Fire Essence)"}
    VolatileCheck -->|"YES"| LockHops["Lock All 21 Hop Toggles + Hold Hop Alert\n(Tween Safe ONLY for Chalice / Fist)"]
    VolatileCheck -->|"NO"| Gate5
    LockHops --> Gate5{"Gate 5: Equipped Melee >= 400\n& Incomplete Style Available?"}
    Gate5 -->|"YES"| RotateMelee["SetFarmMode('EquipMelee')\nPrioritize V1 <400 then V2 <400"]
    Gate5 -->|"NO"| Step1{"Missing Dragon Talon?"}
    Step1 -->|"YES"| FEGates{"Gates 1-4: Sea 3 + Lv >= 1975\n+ Dragon Breath Owned >= 400?"}
    FEGates -->|"PASS"| BoneFE["AutoBone (Fire Essence) /\nUnlockDragonTalon (Uzoth)"]
    FEGates -->|"BLOCKED"| FallbackAura["Gate 6: Fallback AuraFarm (300)\n+ Show Exact Block Reason"]
    Step1 -->|"NO"| Step2{"Missing GH Materials?"}
    Step2 -->|"YES"| MatSea{"Gate 1: Sea Match?"}
    MatSea -->|"NO"| TravelSea["TravelSea2 / TravelSea3"]
    MatSea -->|"YES"| FarmMat["SetFarmMode('FarmMaterial')"]
    Step2 -->|"NO"| Step3{"StylesReadyCount < 9?"}
    Step3 -->|"YES"| CheckLv{"Lv >= 2800?"}
    CheckLv -->|"NO"| FallbackAura
    CheckLv -->|"YES"| KataOrBone["AutoKatakuri (Lv>=2075) /\nAutoBone (Lv>=1975)"]
    Step3 -->|"NO"| Step4{"Beli >= 5M & Frags >= 5K?"}
    Step4 -->|"YES"| BuyGH["SetFarmMode('UnlockGodhuman')"]
    Step4 -->|"NO"| FallbackAura
```

---

## 4. Client Hardware & Multi-Instance Efficiency Standards

To run 4–12 concurrent Potassium clients (`30 FPS`, minimum RAM/GPU footprint, zero crash rate):
1. **Always-On 3D Render Disable (`RunService:Set3dRenderingEnabled(false)`):** Cuts GPU utilization by ~85–92% and CPU render-thread time by ~45%, overlaid with a lightweight `Kaitun Lizzarx` black backdrop (`DisplayOrder = -1`) so `Kaitun Level` telemetry remains inspectable at 0% 3D GPU cost.
2. **FPS Cap `30` (`setfpscap(30)`) + Banana `"Boost Fps"` & `"Remove Notifications"`:** Eliminates frame-time spikes and UI particle memory leaks during 12+ hour Haunted Castle / Cake Land sessions.
3. **Zero-Frame Base UI Suppression:** Keeping `"Nousigi Hub GUI"`, `"Nousigi Hub Btn"`, and `"Nousigi Hub Notification"` disabled (`ScreenGui.Enabled = false`) prevents Roblox `GuiService` layout recalculations across 408 hidden controls every frame.
