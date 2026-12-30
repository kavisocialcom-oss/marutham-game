# MARUTHAM — Build Status

**Project:** `marutham_mvp/` (Godot 4.3.stable, Mobile renderer, ETC2/ASTC)  
**Target:** Android (`arm64-v8a` signed APK) + PC (Windows/Linux ready)

## Completion Summary

| Category | Files | Status |
| --- | --- | --- |
| Project Config & Git | `.gitignore`, `.gitattributes`, `default_bus_layout.tres`, `project.godot`, `export_presets.cfg` | Complete |
| Autoload Singletons (6) | `game_state.gd`, `time_manager.gd`, `audio_manager.gd`, `progression_manager.gd`, `data_loader.gd`, `quest_manager.gd` | Complete |
| Data Files (CSV + 6 JSON) | `tools/crops_balance.csv`, `data/crops.json`, `data/quests_mvp.json`, `data/npc_routines.json`, `data/dialogues_act1.json`, `data/dialogues_key_scenes.json`, `data/dialogues_act3_climax.json` | Complete (with Tamil Unicode text) |
| Gameplay, World & UI Scripts (31) | All 29 spec scripts + 2 lightweight glue helpers (`touch_action_button.gd`, `shop_station.gd`) | Complete |
| Shaders (2) | `shaders/stylized_foliage.gdshader`, `shaders/kanmoi_water.gdshader` | Complete |
| Balance Pipeline | `tools/csv_to_crops_json.py` | Complete & Verified (`--strict`) |
| Theme & Fonts | `ui/marutham_theme.tres`, `NotoSans-Regular.ttf`, `NotoSansTamil-Regular.ttf` fallback | Complete |
| Scenes (15) | `main_menu.tscn`, `kathir.tscn`, `crop_plot.tscn`, `npc_base.tscn`, `enemy_rowdy.tscn`, `kaattu_panni.tscn`, `kal.tscn`, `rekla_cart.tscn`, `hud.tscn`, `dialogue_box.tscn`, `pause_notebook.tscn`, `santhai_kollan_panel.tscn`, `ending_screen.tscn`, `touch_controls.tscn`, `marutham_mvp.tscn` | Complete |
| App Icon & Procedural Assets | `icon.png` (512×512), `assets/textures/foliage_leaf.png`, 6 BGM/ambience WAV loops, 5 SFX WAVs | Complete |

## Validation Status

- [x] `python3 tools/csv_to_crops_json.py --strict` → `SUCCESS: Exported 8 crops -> data/crops.json`
- [x] `godot --headless --path marutham_mvp --editor --quit` → exited 0 with zero errors after initial asset import
- [x] `godot --headless --path marutham_mvp --quit` → main menu boots cleanly
- [x] Automated headless smoke test verified: 8 crops, 12 main + 6 side quests, 5 NPCs, 12 crop plots, full crop loop (plough → seed → water → compost → grow → harvest), Tamil/English/Tanglish switching, all 3 dialogue JSONs, atomic save/load, all 4 endings, and all secondary scenes
- [ ] Physical Android device playtest (pending user install on arm64-v8a device)

## v2.0.0 — Live Village & Guided Missions Upgrade
- Added `scripts/world/village_decorator.gd`: dirt roads, stone paths, grass meadows, Paattan porch/veranda/kolam/thoranam, farm fences & gate, motor room & well pulley, Tea Kadai thatched awning & boiler steam puffs, 4 colorful Vaara Santhai stalls, multi-tier Mariamman Koil Gopuram & glowing festival serial-light arches, Kollan forge & ember pit, Muthu mechanic shed & Bullet bike, Oor School & Clinic, Oor Bus Stand & TN green town bus, East Aaru riverbed & Ayyanar shrine, glowing gathering props, Check-Dam iron sluice & Singaram white SUV, 24 palm trees, bushes, brass streetlamps, floating 3D landmark signs, circling birds, and drifting golden dust motes.
- Added `scripts/world/village_ambient_ai.gd`: 6 wandering villagers, 2 grazing cows, 3 goats, and 5 pecking chickens.
- Added `scripts/world/quest_interactable.gd` & `scripts/world/live_mission_director.gd`: golden pulsing 3D quest beacon, floating NPC `!` markers, styled named NPCs with labels, pre-ripened starter crop plots, live distance objective tracker, all 12 main missions playable end-to-end (including 3-step Check-Dam breach & Kanmoi flooding), and 3 interactive world side quests (`paatti_samayal`, `meenakshi_pallikoodam`, `kollan_saval`).
- Fixed `GameState.start_quest()` to guard against rewinding already-completed quests.
- Upgraded `kathir.tscn` (added head & hair), `hud.tscn` (wider word-wrapped objective panel & compact mobile hotbar), and `main_menu.tscn` (v2.0 label).

