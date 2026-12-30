# MARUTHAM (மருதம்)

> *Reclaim the soil. Defend the water. Awaken Marutham.*

An original, copyright-free 3D Tamil village farm-life, action-adventure, and mystery game built with **Godot 4.3 (Mobile / Vulkan, ETC2/ASTC)**.

## Download (v3.0.0 — Village Farm Life & Missions)

- **Google Drive:** https://drive.google.com/file/d/1V6FPT4GA0LtfYBn83nCgZj1SGkWFxA2J/view?usp=drivesdk
- **GitHub Direct Download:** https://github.com/kavisocialcom-oss/marutham-game/raw/main/releases/marutham_arm64.apk

## What's New in v3.0.0 (100% Original & Copyright-Free)

- **Drivable `Marutham Tractor` (`tractor_controller.gd`):** Mount/dismount with `USE`/`[E]`, steer with touch joystick or `WASD`, toggle headlights (`F`/`FLASH`), and **auto-plough, auto-plant, auto-water, and auto-harvest** simply by driving over crop plots.
- **24 Crop Plots & Barn Expansion (`farm_expansion_builder.gd`):** Red-roofed Farm Barn, brass-banded Grain Silo Tower, Irrigation Water Tower, Compost Bin, Wooden Livestock Paddock (bought animals visibly appear inside!), Wooden Village Cart, Farm Shop station, and **12 extra plots** (`plot_13`–`plot_24`, **24 total** with vibrant crop colors and ripe glow).
- **5-Tab Marutham Farm Hub (`farm_sim_ui.gd` + HUD `FARM` button):** Buy seeds for all 8 crops, buy Organic Uram compost, unlock Acres 2–5, upgrade irrigation/vehicles, sell harvested crops/eggs/milk/fish/herbs/ore from your Silo, buy/sell/feed livestock, collect eggs & milk, load compost, cook/eat Tamil recipes, **Water All**, **Harvest All**, **Next Day** sleep, **Wait +3h**, **Weather cycler**, and **Tractor toggle**.
- **Smart One-Tap Farming:** Tapping `USE` on any crop plot runs the natural next step (plough → plant → water → compost → harvest).
- **Live Populated Village & All 12 Guided Missions:** Roads, Tea Kadai steam, 4 Vaara Santhai stalls, Mariamman Koil & festival serial lights, Kollan forge, Classic Cruiser Bike, Oor School, green town bus, Aaru river & Ayyanar shrine, 24 palm trees, circling birds, golden dust motes, 6 villagers, cows/goats/chickens, golden quest beacon, NPC `!` markers, and 3-seal Check-Dam finale.
- **Original / Copyright-Free IP Audit:** See `LICENSE_AND_IP.md` (zero third-party trademarks, brands, copyrighted models, or sampled audio).

## Controls

- **Mobile / Android:** Floating left-half Touch Joystick (drag past 85% to sprint), right-half drag camera look, `FARM` button for the 5-tab Farm Hub, `Menu` button for the 5-tab Notebook/Save/Language/FPS cap, and bottom-right action buttons (`USE`, `ATK`, `PARRY`, `JUMP`, `Q`, `FLASH`, `SNEAK`).
- **PC:** `WASD` move/steer tractor, `Shift` sprint, `C` crouch, `E` interact/mount tractor, `LMB` Silambam attack/hold thrust, `RMB` parry/block, `Space` jump (dodge in combat; `Alt` dodge anytime), `Q` Chuzhal Veechu (or cycle seed outside combat), `F` headlight/Night Torch Flash, `G` throw distraction stone (`Kal`), `Tab` Pause Notebook, `1-6` Hotbar.

## Open, Run & Export

1. Open `marutham_mvp/project.godot` in **Godot 4.3.stable**.
2. Press **F5** to launch into `scenes/main_menu.tscn`.
3. Export signed Android APK:
   ```bash
   godot --headless --path . --export-release "Android" builds/marutham_arm64.apk
   ```
