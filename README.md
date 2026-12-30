# MARUTHAM (மருதம்)

> *Reclaim the soil. Defend the water. Awaken Marutham.*

A stylized 3D open-world Tamil village life-sim, action-adventure, and mystery built with **Godot 4.3 (Mobile renderer, ETC2/ASTC)**.

## Download (v2.0.0 — Live Village & Missions)

- **Google Drive:** https://drive.google.com/file/d/1V6FPT4GA0LtfYBn83nCgZj1SGkWFxA2J/view?usp=drivesdk
- **GitHub Direct Download:** https://github.com/kavisocialcom-oss/marutham-game/raw/main/releases/marutham_arm64.apk

## What's New in v2.0.0

- **Live Populated Village (`village_decorator.gd` + `village_ambient_ai.gd`):** Roads, meadow patches, Paattan veranda/kolam/thoranam, farm fences, Tea Kadai steam boiler, 4 colorful Vaara Santhai stalls, Mariamman Koil gopuram & festival serial lights, Kollan forge & ember pit, Muthu's Bullet bike, Oor School & Bus Stand with green TN bus, East Aaru riverbed & Ayyanar shrine, Check-Dam iron sluice & Singaram's SUV, 24 palm trees, circling birds, golden dust motes, **6 wandering villagers**, **2 cows**, **3 goats**, and **5 chickens**.
- **Guided Live Missions (`live_mission_director.gd` + `quest_interactable.gd`):** Pulsing golden 3D quest beacon, floating NPC `!` markers, distinctive NPC silhouettes with labels, live distance objective tracker, pre-ripened starter crops, all **12 main missions** playable end-to-end (including the 3-step Check-Dam breach & Kanmoi flooding), plus **3 interactive side quests**.

## Project Structure

- `project.godot` — Main configuration (autoloads, physics layers, input map, Mobile renderer)
- `autoload/` — `GameState`, `TimeManager`, `AudioManager`, `ProgressionManager`, `DataLoader`, `QuestManager`
- `data/` — Crops, 12 main + 6 side quests, 5 NPC routines, 3 dialogue files (Tanglish / English / Tamil Unicode)
- `scripts/` — Player, Silambam combat, Enemy/Boar AI, Farming/Livestock/Cooking, Santhai/Kollan economy, Rekla Race, Sand Lorry Stealth, Dialogue, World & UI controllers
- `shaders/` — `stylized_foliage.gdshader`, `kanmoi_water.gdshader`
- `scenes/` — `main_menu.tscn`, `marutham_mvp.tscn`, player, NPCs, threats, crop plots, kal, Rekla cart
- `ui/` — `marutham_theme.tres`, HUD, dialogue box, 5-tab pause notebook, Santhai/Kollan panel, ending screen, mobile touch controls
- `tools/` — `crops_balance.csv` and `csv_to_crops_json.py`
- `builds/marutham_arm64.apk` — Signed Android APK (`arm64-v8a`)

## Controls

- **Mobile / Android:** Floating left-half Touch Joystick (drag past 85% to sprint), right-half drag camera look, bottom-right action buttons (`USE`, `ATK`, `PARRY`, `JUMP`, `Q`, `FLASH`, `SNEAK`), top-right `Menu` button for Notebook/Save/Language/FPS cap.
- **PC:** `WASD` move, `Shift` sprint, `C` crouch, `E` interact, `LMB` Silambam attack/hold thrust, `RMB` Kattu parry/block, `Space` jump (dodge in combat; `Alt` dodge anytime), `Q` Chuzhal Veechu (or cycle seed bag outside combat), `F` Night Torch Flash / headlight toggle, `G` throw distraction stone (`Kal`), `Tab` Pause Notebook, `1-6` Hotbar.

## How to Open, Run & Export

1. Open `marutham_mvp/project.godot` in **Godot 4.3.stable**.
2. Press **F5** to launch into the Main Menu (`scenes/main_menu.tscn`).
3. To re-export crops after editing `tools/crops_balance.csv`:
   ```bash
   python3 tools/csv_to_crops_json.py --strict
   ```
4. To export the Android APK from CLI:
   ```bash
   godot --headless --path . --export-release "Android" builds/marutham_arm64.apk
   ```
5. Install on an Android (`arm64-v8a`) phone by transferring `builds/marutham_arm64.apk` and tapping to install (enable *Install unknown apps*), or via:
   ```bash
   adb install -r builds/marutham_arm64.apk
   ```
