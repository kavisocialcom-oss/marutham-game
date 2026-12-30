# MARUTHAM — Asset Status

## Supplied / Generated Assets

| Asset Path | Type | Notes |
| --- | --- | --- |
| `icon.png` | PNG (512×512) | Generated hand-painted Marutham app icon (brass key, paddy, oil lamp, kanmoi, temple gopuram) |
| `assets/fonts/NotoSans-Regular.ttf` | TrueType Font | Variable Latin font downloaded from Google Fonts (OFL) |
| `assets/fonts/NotoSansTamil-Regular.ttf` | TrueType Font | Variable Tamil fallback font downloaded from Google Fonts (OFL) |
| `assets/textures/foliage_leaf.png` | PNG (128×128) | Procedural leaf cluster texture for `stylized_foliage.gdshader` |
| `assets/audio/bgm/stem_flute.wav` | WAV (4s loop) | Procedural Mohanam-raga Pullanguzhal flute substitute |
| `assets/audio/bgm/stem_udukkay.wav` | WAV (4s loop) | Procedural Udukkay rhythmic substitute |
| `assets/audio/bgm/stem_stealth.wav` | WAV (4s loop) | Procedural muted Mridangam stealth pulse substitute |
| `assets/audio/bgm/stem_parai.wav` | WAV (4s loop) | Procedural combat Parai drum substitute |
| `assets/audio/bgm/stem_nadhaswaram.wav` | WAV (4s loop) | Procedural climax Nadhaswaram swell substitute |
| `assets/audio/bgm/amb_mazhai_rain.wav` | WAV (4s loop) | Procedural filtered rain ambience bed |
| `assets/audio/sfx/*.wav` | WAV SFX | `step_dry`, `step_mud`, `parry_spark`, `kombhu_drop`, `davara_clink` |

## Greybox 3D Substitutes (Replaceable with Blender `.glb` Models)

All required world structures and characters are rendered with primitive meshes matching the specification palette:
- `PaattanOttuVeedu` (mud walls + pitched terracotta roof)
- `VellaiyanTeaKadai`, `KinaruWell`, `MariammanKoil` (marigold & kumkum gopuram), `CheckDamWall`, `AalamaramTree` (wind-swayed foliage shader), emissive brass streetlamps, `KanmoiWaterPlane` (`kanmoi_water.gdshader`)
- `Kathir` (cotton shirt + kumkum thundu + silambam staff), 5 village NPCs, `EnemyRowdy`, `KaattuPanni`, `CropPlot` (soil color reacts to ploughed/watered/boar-damaged), `ReklaCart`, `LorryMesh`, `Kal` stone.

## Remaining External Production Assets (Future Art Pass)

- Blender `.glb` models listed in Section 1.6 (first 20 assets, LOD0 meshes with `-colonly` colliders)
- Hand-painted 1024×1024 color/trim texture atlases
- Studio-recorded `.ogg` folk audio stems (`Pullanguzhal`, `Udukkai/Morsing`, `Mridangam`, `Parai/Thavil`, `Nadhaswaram`) and ambience beds (`dawn_birds`, `noon_cicadas`, `night_crickets`)
- Optional `marutham_balance_v1.xlsx` spreadsheet (source balance values live in `tools/crops_balance.csv`)
