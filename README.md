# Jewel Cascade

**Premium Offline Android Match-3 Jewel Puzzle Game** — crafted specifically for the **Samsung Galaxy Z Fold8** (primary: closed cover screen `1248 × 1972` portrait, up to 120Hz; secondary: responsive unfolded inner display with preserved game progress).

---

## Key Features

- **Classic Match-3 Perfection:** 8×8 board, swipe & tap-to-swap touchscreen controls, match 3/4/5, L- and T-shapes, simultaneous matches, multi-step cascading chain reactions, escalating combo multipliers, invalid-swap bounce-back, zero automatic starting matches, automatic dead-board detection & score-preserving reshuffle, and smart hints.
- **5 Complete Game Modes:**
  1. **Classic** — Relaxed level progression with increasing difficulty and high-score tracking.
  2. **Timed** — Countdown timer with bonus seconds earned from combos & specials and dramatic final-10-second ticks.
  3. **Zen** — Peaceful, endless jewel matching with soothing sanctuary music and zero game-over pressure.
  4. **Challenge** — **35 handcrafted progressive puzzle quests** (target score, clear jewel colors, craft special jewels, multi-objective goals) with 1–3 star ratings.
  5. **Blitz** — High-energy 60-second scoring rush with boosted multipliers.
- **4 Special Jewels & Explosive Special+Special Combos:**
  - **Flame Jewel** (Match 4) — 3×3 fiery blast
  - **Lightning Jewel** (L / T Match) — Full row + column electric cross
  - **Rainbow Prism** (Match 5) — Swap with any gem to wipe all gems of that color
  - **Nova Star** (6+ Cluster) — Massive 5×5 + full cross cosmic shockwave
  - **Combo Swaps** — Swap *any* two adjacent Special Jewels directly (Flame+Flame 5×5 Mega Blast, Flame+Lightning 3-row/3-col Nova Cross, Rainbow+Special board-wide conversion detonation, Rainbow+Rainbow full 64-gem Board Wipe!).
- **Original Luxury Graphics & Audio:**
  - 7 uniquely shaped, 4× supersampled 3D-faceted gemstones (Ruby cushion, Sapphire round, Emerald hexagon, Amethyst triangle, Topaz diamond, Crown Diamond, Aquamarine teardrop) + Rainbow Prism & Nova Star.
  - Original painted backgrounds (`Classic`, `Zen`, `Blitz`) and adaptive Android app icon.
  - 3 seamless looping original music tracks and 21 tactile crystalline sound effects packaged locally.
- **Accessibility & Polish:** Independent Music/SFX sliders, Haptic Feedback toggle, Effects Quality toggle, Reduced Motion option, optional Colorblind Jewel Labels (`R/S/E/A/T/D/Q`), skippable first-time tutorial, and large high-contrast touch targets.
- **100% Offline & Private:** Zero internet permissions (`android.permission.VIBRATE` only), zero ads, zero telemetry, zero accounts. Works fully in Airplane Mode with versioned local auto-save & backup corruption recovery.

---

## Final Build Artifacts

| Artifact | Architectures | Size | Purpose |
| --- | --- | --- | --- |
| [`builds/JewelCascade-release.apk`](builds/JewelCascade-release.apk) | `arm64-v8a` | **35.18 MB** | **Signed Release APK for Samsung Galaxy Z Fold8** (APK Sig v2 & v3 verified) |
| [`builds/JewelCascade-debug.apk`](builds/JewelCascade-debug.apk) | `arm64-v8a`, `x86_64` | **62.49 MB** | Development & Android x86_64 Emulator testing |

- **Package ID:** `com.jewelcascade.game`
- **Requested Permissions (verified via `aapt2 dump permissions`):** `android.permission.VIBRATE` only (no `INTERNET` permission).
- **Release Certificate SHA-256:** `bf1460f28566fdd3035ab19d851896c38ef8405f41f7942648d99707f15e2588`

---

## Documentation

- **[INSTALL_ANDROID.md](INSTALL_ANDROID.md)** — Step-by-step installation onto your Samsung Galaxy Z Fold8 via **USB ADB** (recommended) and **Direct APK via Samsung My Files**, including 2026 Android Developer Verification & Samsung Auto Blocker guidance and data-preserving updates.
- **[BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md)** — Full list of installed tool versions, signing-key backup instructions, running automated tests, regenerating assets, and rebuilding future versions.
- **[DEVELOPMENT_NOTES.md](DEVELOPMENT_NOTES.md)** — Engine selection, modular architecture, core algorithms, Fold8 closed/unfolded responsive strategy, and known limitations.

---

## Verification & Test Results

| Test Suite / Check | Result | Details |
| --- | --- | --- |
| **Core Match-3 Unit Suite** (`tests/run_tests.gd`) | **352 passed, 0 failed** | 50-seed board generation, 3/4/5/L/T/6+ & simultaneous matches, invalid swaps, multi-step cascades, all 4 special creations & detonations, special+special combos & chain reactions, 64-gem Rainbow+Rainbow wipe, scoring/timers, dead-board detection & reshuffle, save/load + corrupted-JSON recovery, all 35 Challenge levels |
| **UI & Fold8 Layout Smoke Test** (`tests/ui_smoke_test.gd`) | **31 passed, 0 failed** | Full `scenes/main.tscn` boot, all 5 modes, Closed Fold8 (`1248 × 1972`) non-overlapping geometry, Unfolded Fold8 (`1856 × 2160`) dynamic adaptation & state preservation, all overlay pages |
| **APK Signature & Offline Audit** (`apksigner` + `aapt2`) | **PASS** | APK Signature Scheme v2 & v3 verified; zero network permissions (`VIBRATE` only) |
| **Live Android 15 Emulator QA** (`fold8_cover`, `1248 × 1972`, Airplane Mode) | **PASS** | Installed, launched with zero crashes, visually verified Main Menu, Tutorial, Live 8×8 Board, Hint, Pause Modal, Auto-Save Continue button, and 5-Mode Selector cleanly framed inside safe areas |
| **Physical Samsung Galaxy Z Fold8 (`SM-F971U1`)** | **INSTALLED & LAUNCHED** | Installed signed `JewelCascade-release.apk` (`arm64-v8a`, Android 17 / SDK 37, `1248 × 1972` @ 420 dpi) via ADB (`Success`) and launched on physical cover display |
