# Mandatory Development & CI/CD Workflow (Jewel Cascade)

Whenever a user requests ANY change, enhancement, or bug fix in this repository (`gauthig/newjeweled`), you **MUST** follow the full GitHub CI/CD lifecycle — **NEVER commit or push directly to `main`**:

1. **Create a GitHub Issue First:**
   - Use `gh issue create` on `gauthig/newjeweled`.
   - Tag every issue with either `feature` (new features, UI/UX enhancements, polish) or `bug` (defects, crashes, regressions).
2. **Isolate the Work on a Fork / Branch:**
   - Note: GitHub prevents forking `gauthig/newjeweled` into the same `gauthig` account. When acting under `gauthig`, always create a dedicated branch off up-to-date `main`: `feat/issue-<N>-<slug>` or `fix/issue-<N>-<slug>`. (External contributors use a fork + branch.)
3. **Implement & Verify Locally:**
   - Implement the fix/feature and add or update automated tests in `tests/run_tests.gd` and/or `tests/ui_smoke_test.gd`.
   - Run both Godot 4.8 headless test suites locally and verify 0 failures before pushing.
   - Preserve 100% offline operation (never add `INTERNET` or network permissions) and never commit keystores (`*.jks`, `*.keystore`) or passwords.
4. **Open a Pull Request:**
   - Push the branch and create a PR into `main` via `gh pr create`.
   - Include `Closes #<N>` in the PR body so the issue links and auto-closes on merge.
5. **Wait for Full CI Pipeline to Pass:**
   - Monitor GitHub Actions (`gh pr checks --watch`) until **all** required checks succeed:
     - `Repo Hygiene & Policy Checks`
     - `Godot Automated Test Suites`
     - `Android Debug APK Build & Permission Audit`
   - If any check fails, fix on the same branch and push until green.
6. **Merge into `main` & Close the Issue:**
   - Merge the PR (`gh pr merge <PR> --squash --delete-branch`), confirm the linked issue is `CLOSED`, and switch local workspace back to `main` (`git checkout main && git pull`).
7. **Rebuild & Install on Device (when requested):**
   - Rebuild the signed release APK locally via `tools/build_android.ps1` and install via `adb install -r builds/JewelCascade-release.apk`.
