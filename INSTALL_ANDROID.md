# Installing Jewel Cascade on Samsung Galaxy Z Fold8

**Jewel Cascade** is built for private personal installation directly on your **Samsung Galaxy Z Fold8** — no Google Play publishing, no Google account sign-in, and no internet connection required.

## APK Artifacts

Download the APKs from the [latest release](https://github.com/gauthig/newjeweled/releases/latest)
(release asset names include the version, for example `JewelCascade-v0.90-release.apk`), or
build them yourself with `tools/build_android.ps1`, which writes to `builds/`. The commands
below use the local build names.

- **Recommended for your Galaxy Z Fold8 (ARM64 signed release):**
  `builds\JewelCascade-release.apk`
- **Development / Emulator Debug APK (ARM64 + x86_64):**
  `builds\JewelCascade-debug.apk`

> Always install the **Release APK** (`JewelCascade-release.apk`) for daily play. It is signed with your dedicated stable personal signing key so future updates install cleanly over older versions without losing any saved games, high scores, or Challenge progress.

---

## Important Note on Android Developer Verification & Samsung Auto Blocker (2026)

Modern Android (Android 16/17) and Samsung One UI include two protective layers that affect personal/private APK installations:

1. **Android Developer Verification (2026+):** Android flags APKs whose signing certificate is not registered with a public developer identity when sideloaded through file managers.
   - **Method A (ADB over USB)** is officially designated by Android for personal/developer installs and **bypasses developer-verification prompts completely** without weakening any device security settings. **Method A is the cleanest, most compliant method.**
   - **Method B (Direct APK via Samsung My Files)** remains supported via Android's **Advanced / Install Anyway** verification opt-in prompt (which may require your PIN/biometric confirmation).
2. **Samsung Auto Blocker (One UI):** Enabled by default on Galaxy Z Fold devices. It blocks sideloaded APKs and USB commands when active.
   - Rather than leaving protections permanently disabled, turn off **Auto Blocker** only for the 1 minute needed to install or update the APK, then turn **Auto Blocker** right back **ON** afterward.

---

## Method A: USB Installation via ADB (Recommended)

Installing via ADB is fast, reliable, compliant with Android developer verification, and does not require granting install permissions to any file manager app.

### 1. Enable Developer Options & USB Debugging on Galaxy Z Fold8
1. Open **Settings** > **About phone** > **Software information**.
2. Tap **Build number** 7 times and enter your lock screen PIN/password when prompted.
3. Return to **Settings** > **Developer options** (near the bottom).
4. Enable **USB debugging**.
5. *(If USB commands are blocked by Samsung security)* Temporarily go to **Settings** > **Security and privacy** > **Auto Blocker**, toggle **Off** while installing, and turn it back **On** immediately after installation completes.

### 2. Connect Your Galaxy Z Fold8 to Your Windows PC
1. Connect the phone using a USB-C data cable.
2. Unlock the phone screen.
3. When the **"Allow USB debugging?"** dialog appears, check *Always allow from this computer* (optional) and tap **Allow**.

### 3. Verify Device Connection (PowerShell)
Open PowerShell on this Windows PC and run:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb devices
```

You should see your Galaxy Z Fold8 listed with status `device` (for example, `R3CW...    device`). If it says `unauthorized`, check your phone screen and approve the USB debugging prompt.

### 4. Install the Signed Release APK
```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb install "builds\JewelCascade-release.apk"
```

Wait for `Success`.

### 5. Launch Jewel Cascade
Tap the **Jewel Cascade** icon in your app drawer, or launch it directly from PowerShell:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb shell monkey -p com.jewelcascade.game -c android.intent.category.LAUNCHER 1
```

### 6. Updating Later Without Losing Saved Progress
When you build a newer version signed with the **same release keystore** (`%USERPROFILE%\.android\jewel_cascade_release.jks`), update in-place with `-r`:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb install -r "builds\JewelCascade-release.apk"
```

Because the package ID (`com.jewelcascade.game`) and signing key match, Android preserves 100% of your local save file (`jewel_cascade_save.json`), high scores, statistics, settings, and Challenge progress.

*(After installation, remember to re-enable **Auto Blocker** if you paused it, and you may optionally disable USB debugging until your next update.)*

---

## Method B: Direct APK Installation (Samsung My Files)

If you prefer installing directly on the phone without ADB:

### 1. Transfer the APK to Your Galaxy Z Fold8
- Connect via USB (MTP / File Transfer) and copy `builds\JewelCascade-release.apk` into your phone's `Download` folder, **or** transfer it via Samsung Quick Share / local storage.

### 2. Locate the APK in Samsung My Files
1. Open the **My Files** app on your Galaxy Z Fold8.
2. Open **Downloads** (or **Internal storage > Download**).
3. Tap `JewelCascade-release.apk`.

### 3. Handle Samsung Auto Blocker & Per-App Install Permission
1. If Samsung **Auto Blocker** blocks the install:
   - Go to **Settings** > **Security and privacy** > **Auto Blocker**.
   - Temporarily toggle **Auto Blocker** **Off** (you will turn it back **On** right after install).
2. If Android asks to allow **My Files** to install unknown apps:
   - Tap **Settings** on the prompt and enable **Allow from this source** *only* for **My Files** (do not enable it globally for browsers or messaging apps).
3. If Android displays an **Unverified Developer / Play Protect** notice for your personal unsigned-by-Google-Play APK:
   - Choose **More details** > **Install anyway** (or follow Android's advanced local-install confirmation with your PIN/fingerprint).

### 4. Install, Re-Lock Security, and Launch
1. Tap **Install**, then **Open** to launch **Jewel Cascade**.
2. Return to **Settings** > **Security and privacy** > **Auto Blocker** and turn **Auto Blocker** back **On**.
3. Optionally disable *Install unknown apps* for **My Files** until you install a future update.

---

## Verifying Offline Operation on Your Phone
1. Enable **Airplane Mode** on your Galaxy Z Fold8.
2. Launch **Jewel Cascade** and play any mode (Classic, Timed, Zen, Challenge, Blitz).
3. Confirm under **Settings > Apps > Jewel Cascade > Permissions** that **zero network/internet permissions** are requested (`VIBRATE` only, for optional haptics).
