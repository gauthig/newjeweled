# Jewel Cascade — Development Notes & Architecture

## 1. Technology Stack Selection

- **Engine:** Godot Engine **4.8-stable** (official Windows x64 build + official Android export templates)
- **Language:** GDScript (typed, modular, decoupled from UI)
- **Renderer:** Godot GL Compatibility (OpenGL ES 3.0) — chosen intentionally over Vulkan Mobile for:
  - Near-instant cold startup (no Vulkan PSO compilation hitching)
  - Consistent 60–120 FPS performance on Samsung Galaxy Z Fold8 Adreno GPUs
  - Lower memory footprint and reduced battery draw on OLED displays
  - Reliable compatibility across Android emulators (SwiftShader/ANGLE) and physical devices
- **Android Toolchain:** Android CLI (`1.1.17205650`), OpenJDK 21 (`21.0.8`), Android SDK Platform-Tools (`37.0.3`), Build-Tools (`36.1.0` & `35.0.1`), Platforms (`android-36`, `android-35`), Android Emulator (`37.3.10`)
- **Asset Generation Pipeline:**
  - Original high-resolution backgrounds and app icon created via AI image generation (`assets/images/app_icon.png`, `bg_classic.png`, `bg_zen.png`, `bg_blitz.png`)
  - Original 4× supersampled 3D-faceted gemstone sprites (`assets/images/gems/*.png`) rendered via Python + NumPy + Pillow (`tools/generate_gems.py`) for exact facet symmetry, consistent lighting, distinct colorblind-friendly silhouettes, and clean alpha channels
  - Additive glow/sparkle/shockwave FX (`assets/images/fx/*.png`); their generator is not in the repository
  - Original studio audio library — 3 seamless looping stereo music tracks (`music_classic.wav`, `music_zen.wav`, `music_blitz.wav`) and 21 tactile crystalline SFX (`sfx_*.wav`) synthesized via Python + NumPy (`tools/generate_audio.py`)

---

## 2. Modular Architecture

The codebase strictly separates pure deterministic game rules from visual presentation and platform services:

```
scripts/
├── core/                      # Pure RefCounted logic — ZERO UI/animation dependencies
│   ├── gem_types.gd           # Enums (7 colors, 4 specials, 5 modes) & metadata
│   ├── gem_data.gd            # Tile model (id, color, special) + JSON serialization
│   ├── match_finder.gd        # Horizontal/vertical run scanning, BFS cluster merging
│   │                          # (L/T/4/5/6+ classification), valid-move discovery
│   ├── board_model.gd         # 8x8 deterministic engine (seeded RNG, zero-pre-match
│   │                          # generation, special/combo resolution, chain reactions,
│   │                          # gravity + refill log, dead-board detection & reshuffle)
│   ├── scoring_system.gd      # Match/combo scoring, cascade multipliers, level curves,
│   │                          # Timed bonus-seconds & active palette progression
│   └── challenge_levels.gd    # 35 handcrafted Challenge quests + objective evaluator
├── systems/                   # Godot Autoload Singletons
│   ├── save_manager.gd        # Versioned JSON persistence (user://) with a
│   │                          # backup copy (.bak) & corrupted-file recovery
│   ├── audio_manager.gd       # Independent music/SFX volumes, polyphonic SFX pool,
│   │                          # seamless WAV looping, Android audio-focus pause/resume
│   └── haptics_manager.gd     # Android vibration wrapper honoring user settings
└── ui/                        # Responsive Presentation Layer
    ├── theme_builder.gd       # Royal Sapphire & Burnished Gold StyleBoxFlat factory
    ├── layout_adapter.gd      # Galaxy Z Fold8 Closed (1248x1972) & Unfolded responsive
    │                          # safe-area layout engine
    ├── gem_visual.gd          # Animated gem node, special overlays, diamond glints,
    │                          # colorblind symbol badges, squash-and-stretch landing
    ├── fx_layer.gd            # Sparkle bursts, shockwaves, lightning bolts,
    │                          # rainbow prism beams, floating score popups, screen shake
    ├── board_view.gd          # Interactive 8x8 touchscreen controller (swipe + tap-swap,
    │                          # input lock during resolution, async step playback)
    ├── main_menu.gd           # Zero-scroll Main Menu (closed & unfolded layouts)
    ├── mode_select_screen.gd  # 5-Mode selector + 35-level Challenge picker grid
    ├── game_screen.gd         # Full gameplay HUD, timers, objectives, tutorial, modals
    ├── overlays_screen.gd     # High Scores, Statistics, Settings, Help & Guide
    └── app_controller.gd      # Screen router, fold/unfold resize hooks, Android back/pause
```

---

## 3. Core Algorithms & Design Decisions

### Deterministic Separation of Logic & Animation
When a player swaps two tiles, `BoardModel.try_swap()` executes the **entire** move deterministically (including all special detonations, chain reactions, gravity falls, refills, subsequent cascades, and dead-board reshuffling) and returns an immutable ordered `steps` array. `BoardView` plays back each recorded step asynchronously using tweens and FX, followed by a final `_ensure_visual_sync()` pass. This guarantees that:
- Animations can **never** corrupt game state or cause tile desynchronization.
- Unit tests verify 100% of game rules deterministically in headless mode with seeded RNGs.

### Special Jewel Rules & Special+Special Combos
- **4-in-a-row** → **Flame Jewel** (3×3 fiery blast)
- **L-shape or T-shape** → **Lightning Jewel** (full row + full column cross blast)
- **5-in-a-row** → **Rainbow Prism** (swap with any gem to wipe all gems of that color)
- **6+ connected cluster** → **Nova Star** (5×5 + full cross cosmic shockwave)
- **Direct Special + Special Swaps** (valid without a color match):
  - Flame + Flame → 5×5 Mega Blast
  - Flame + Lightning / Lightning + Lightning → 3-Row & 3-Column Cross Storm
  - Rainbow + Flame / Lightning / Nova → Converts all gems of that color into that Special and chain-detonates them all
  - Rainbow + Rainbow → Complete 64-gem Board Wipe Supernova
  - Nova + Flame / Lightning / Nova → 5×5 + 3-wide Cross Storm

### Samsung Galaxy Z Fold8 Responsive Strategy
- Viewport base resolution matches the closed cover screen: `1248 × 1972` with `stretch/mode="canvas_items"` and `stretch/aspect="expand"`.
- `LayoutAdapter` reads `DisplayServer.get_display_safe_area()` (mapped into logical viewport coordinates with ergonomic floor/ceiling clamps) so camera punch-holes, rounded corners, and gesture navigation bars never clip controls.
- When `safe_width / safe_height < 0.76` (**Closed Cover Screen**): portrait vertical layout maximizes the 8×8 board (`~1184 × 1184 px`, `~145 px` per tile) with compact top HUD and one-handed bottom bar.
- When `safe_width / safe_height >= 0.76` (**Unfolded Inner Screen**): switches seamlessly on `viewport.size_changed` to a two-column layout — square, unstretched board on the left; expanded Score HUD, live Session Statistics, Special Jewel quick-reference, and controls on the right — while auto-saving and preserving 100% of live game state.

### Local Persistence & Corruption Resilience
- `SaveManager` stores versioned JSON (`version: 1`) at `user://jewel_cascade_save.json` (private app internal storage — requires zero external storage permissions).
- Before overwriting, the previous valid save is copied to `user://jewel_cascade_save.bak`. If the primary file is truncated or corrupted (e.g., sudden power loss), `load_all()` automatically recovers from `.bak`, or falls back safely to clean defaults without crashing.
- Auto-save triggers on: every completed move, Pause, Fold/Unfold resize, `NOTIFICATION_APPLICATION_PAUSED`, `NOTIFICATION_APPLICATION_FOCUS_OUT`, and exit.

---

## 4. Known Issues & Limitations

- **Physical device coverage:** Layouts are checked by automated tests and were validated on an Android 15 emulator at the Fold8 cover resolution. The v0.90 release was installed and launched on a physical Galaxy Z Fold8 cover display. Hinge fold/unfold transitions, 120Hz feel, haptic tuning and cutout alignment on hardware are not recorded as verified.
- **Audio Asset Format:** Music and SFX are packaged as local PCM WAV assets imported by Godot (`assets/audio/`). This guarantees zero external codec dependencies and instantaneous offline playback while keeping the ARM64 release APK compact.
- **Android 16/17 Sideload Friction:** Because this app is intentionally private and unpublished on Google Play, installing via Samsung My Files triggers Samsung Auto Blocker or Android's unverified-developer confirmation; installing via ADB (`INSTALL_ANDROID.md` Method A) avoids this friction entirely.
