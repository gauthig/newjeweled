# Building Jewel Cascade from Source

This project is 100% reproducible from source on Windows using Godot 4.8-stable and the Android SDK.

---

## 1. Installed Development Dependencies & Versions

The following official components were installed and verified on this development machine:

| Component | Version | Install Location |
| --- | --- | --- |
| **Godot Engine (Standard)** | `4.8-stable` (`4.8.stable.official.6b1d9928d`) | `%LOCALAPPDATA%\Godot\4.8-stable\` |
| **Godot Android Export Templates** | `4.8.stable` | `%APPDATA%\Godot\export_templates\4.8.stable\` |
| **Java Development Kit (OpenJDK)** | `21.0.8` (pre-installed) | `C:\Program Files\Android\openjdk\jdk-21.0.8` |
| **Android CLI** | `1.1.17205650` | `%USERPROFILE%\AppData\AndroidCLI\android.exe` |
| **Android SDK Root** | API 35 & API 36 | `%LOCALAPPDATA%\Android\Sdk` |
| **Android SDK Platform-Tools (ADB)** | `37.0.3` | `%LOCALAPPDATA%\Android\Sdk\platform-tools` |
| **Android SDK Build-Tools** | `36.1.0` (and `35.0.1`) | `%LOCALAPPDATA%\Android\Sdk\build-tools\36.1.0` |
| **Android SDK Platforms** | `android-36`, `android-35` | `%LOCALAPPDATA%\Android\Sdk\platforms\` |
| **Android Emulator** | `37.3.10` | `%LOCALAPPDATA%\Android\Sdk\emulator` |
| **Android x86_64 System Image** | `android-35/default/x86_64` | `%LOCALAPPDATA%\Android\Sdk\system-images\` |
| **Python (Asset Generators)** | `3.14.10` (`Pillow 12.3.0`, `NumPy 2.5.4`) | `C:\Program Files\Python314\python.exe` |

---

## 2. Signing Key Security & Backup

Your personal release signing keystore is stored **outside this source repository** so private keys and passwords are never committed to Git:

- **Release Keystore:** `%USERPROFILE%\.android\jewel_cascade_release.jks`
- **Key Alias:** `jewelcascade`
- **Local Backup Note (outside repo):** `%USERPROFILE%\.android\jewel_cascade_keystore_info.txt`
- **Debug Keystore:** `%USERPROFILE%\.android\debug.keystore`

### Preserving Your Signing Key for Future Updates
1. Back up **both** `jewel_cascade_release.jks` and its password in a secure password manager or encrypted offline backup drive.
2. **Never commit** `*.jks`, `*.keystore`, or `jewel_cascade_keystore_info.txt` to Git (they are excluded by `.gitignore`).
3. If you lose `jewel_cascade_release.jks`, Android will refuse to install future updates over your existing installation without uninstalling first (which would erase local save data).

---

## 3. Running Automated Tests

Run both headless test suites from PowerShell:

```powershell
$godot = "$env:LOCALAPPDATA\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"

# 1. Core match-3 engine, specials, cascades, dead-board, save/load, 35 challenge levels (352 checks)
& $godot --headless --path c:\GitHub\newjeweled --script res://tests/run_tests.gd

# 2. Full UI scene boot, all 5 modes, Closed (1248x1972) & Unfolded (1856x2160) Fold8 layouts (31 checks)
& $godot --headless --path c:\GitHub\newjeweled --script res://tests/ui_smoke_test.gd
```

---

## 4. Regenerating Original Artwork & Audio Assets (Optional)

All generated textures and audio files are already committed in `assets/`. To regenerate the 3D-faceted gem sprites, FX overlays, or synthesized music/SFX from scratch:

```powershell
python c:\GitHub\newjeweled\tools\generate_gems.py
python c:\GitHub\newjeweled\tools\generate_audio.py
```

---

## 5. Building Debug & Signed Release APKs

Use the automated PowerShell build script (runs all tests, exports Debug & Release APKs, verifies the release signature with `apksigner`, and audits requested Android permissions with `aapt2`):

```powershell
cd c:\GitHub\newjeweled
.\tools\build_android.ps1
```

The script prompts securely for your release keystore password (from `%USERPROFILE%\.android\jewel_cascade_keystore_info.txt`) or reads `$env:JEWEL_CASCADE_KEY_PASS`.

### Output Locations
- **Debug APK (`arm64-v8a` + `x86_64`):** `c:\GitHub\newjeweled\builds\JewelCascade-debug.apk`
- **Signed Release APK (`arm64-v8a`):** `c:\GitHub\newjeweled\builds\JewelCascade-release.apk`

---

## 6. Rebuilding Future Versions

To ship a new version (e.g. `1.1.0`) to your Galaxy Z Fold8 without losing progress:

1. Increment `version/code` (e.g. `1` → `2`) and `version/name` (e.g. `"1.0.0"` → `"1.1.0"`) in `export_presets.cfg` (both `[preset.0.options]` and `[preset.1.options]`) and `config/version` in `project.godot`.
2. Run `.\tools\build_android.ps1` using the **same** `jewel_cascade_release.jks` keystore.
3. Install over your existing app via ADB:
   ```powershell
   & "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" install -r "c:\GitHub\newjeweled\builds\JewelCascade-release.apk"
   ```
