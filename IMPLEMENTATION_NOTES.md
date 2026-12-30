# MARUTHAM — Implementation Notes

Authoritative compatibility decisions and minimal resolutions applied while implementing the blueprint faithfully in Godot 4.3.stable:

1. **Autoload Order & Physics Layers (Exact):**
   - `GameState` → `TimeManager` → `AudioManager` → `ProgressionManager` → `DataLoader` → `QuestManager`.
   - Physics layers: 1 = `World`, 2 = `PlayerBody`, 3 = `EnemyBody`, 4 = `PlayerHitbox`, 5 = `EnemyHitbox`.
   - Groups: `crop_plots`, `stealth_enemies`, `village_npcs`.

2. **PDF Formatting Normalization:**
   - Removed page markers (`<!-- Source PDF page X -->`), restored GDScript tab indentation, joined line-wrapped statements, and restored the truncated `_amb_rain_player.play()` call on line 1600 of `autoload/audio_manager.gd`.

3. **Tamil Unicode Support:**
   - Replaced `"paste_unicode_tamil_here"` placeholders across `data/crops.json`, `data/dialogues_act1.json`, `data/dialogues_key_scenes.json`, and `data/dialogues_act3_climax.json` with authentic Tamil Unicode strings.
   - Bundled `NotoSans-Regular.ttf` and `NotoSansTamil-Regular.ttf` in `assets/fonts/`, wired as a `FontVariation` fallback inside `ui/marutham_theme.tres`.

4. **Scene Reference Auto-Wiring Fallbacks:**
   - Godot 4 `.tscn` files do not serialize `Node3D` references inside `Dictionary` exports trivially. Added clean fallbacks in `WorldBootstrap._ready()` (for `FastTravelPoints`, `HotbarUI`, and `RadarOverlay`) and `NpcRoutineController._ready()` (for `village_npcs` and `LocationMarkers`) so Inspector overrides remain respected while default scene startup always succeeds.

5. **Minimal Touch & Station Glue Helpers:**
   - `scripts/ui/touch_action_button.gd`: binds mobile action buttons (`button_down` / `button_up`) directly to `Input.action_press` / `Input.action_release`.
   - `scripts/world/shop_station.gd`: lets players interact with Vaara Santhai stall to open `SanthaiKollanPanel` and start a sell quote.
   - `SanthaiKollanUI.close_panel()`: closes the panel cleanly and restores mouse capture on desktop.
   - `HUD/PauseButton`: gives touch/mobile players a direct button to open `PauseNotebook` alongside `Tab`.

6. **Procedural Audio Substitutes:**
   - `AudioManager._load_default_audio_assets()` automatically loads synthesized `.wav` stems and SFX from `res://assets/audio/` when `@export` stream slots are unassigned, preserving full Inspector override support for final `.ogg` stems.

7. **Scene Geometry Fix:**
   - Used `BoxShape3D` for `GroundTerrain` in `scenes/world/marutham_mvp.tscn`.
   - `export_presets.cfg` uses Godot 4.3 prebuilt Android export templates (`gradle_build/use_gradle_build=false`), `arm64-v8a`, Mobile renderer, ETC2/ASTC texture compression, and debug keystore signing for easy sideload testing.

8. **Known Headless Note:**
   - A benign headless-only exit message (`ObjectDB instances leaked` / `mesh_get_surface_count` dummy renderer notice) may appear under `--headless`; it does not affect runtime execution or Android export.
