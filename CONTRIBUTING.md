# Contributing & CI/CD Workflow — Jewel Cascade

Every change to **Jewel Cascade** (new features, balance tweaks, UI polish, or bug fixes) must follow the full tracked CI/CD pipeline. Direct commits to `main` are blocked by repository branch protection rules.

---

## Mandatory Change Lifecycle

### 1. Create a Tracked Issue
Open a GitHub Issue on `gauthig/newjeweled` using the appropriate template:
- **Bug Fix:** Apply label `bug`
- **New Feature / Enhancement:** Apply label `feature`

```powershell
gh issue create --title "[Bug]: Describe the issue" --label "bug" --body "Details & repro steps..."
# or
gh issue create --title "[Feature]: Describe the feature" --label "feature" --body "Goal & acceptance criteria..."
```

### 2. Create a Fork or Isolated Feature/Bugfix Branch
- **External contributors / separate GitHub accounts:** Fork `gauthig/newjeweled`, clone your fork, and create a descriptive branch (`fix/issue-<N>-short-name` or `feat/issue-<N>-short-name`).
- **Repository owner (`gauthig`):** GitHub does not allow forking a repository into the same personal account; instead, create an isolated branch directly off `main`:
  ```powershell
  git checkout main
  git pull origin main
  git checkout -b fix/issue-<N>-short-name   # or feat/issue-<N>-short-name
  ```

### 3. Implement, Test Locally & Commit
- Make focused changes and add/update automated tests in `tests/run_tests.gd` or `tests/ui_smoke_test.gd`.
- Run both test suites locally before pushing:
  ```powershell
  $godot = "$env:LOCALAPPDATA\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe"
  & $godot --headless --path . --script res://tests/run_tests.gd
  & $godot --headless --path . --script res://tests/ui_smoke_test.gd
  ```
- CI also checks GDScript syntax and reports style findings. To run the same checks locally:
  ```powershell
  pip install -r tools/requirements-lint.txt
  gdparse scripts tests
  gdlint scripts tests
  gdformat --check scripts tests
  ```
- Report security problems privately, as described in [SECURITY.md](SECURITY.md).
- Add user-visible changes to the `Unreleased` section of [CHANGELOG.md](CHANGELOG.md).
- Commit with a clear message referencing the issue (`Fix #12: ...`) and push your branch.

### 4. Open a Pull Request
Open a PR targeting `main` and include `Closes #<N>` in the PR description (required by CI):

```powershell
gh pr create --base main --title "Fix #<N>: Short summary" --body "Closes #<N>..."
```

### 5. Pass the Full CI Pipeline
GitHub Actions automatically runs three required checks on every PR (the `Lint` and `Security` workflows also run):
1. **`Repo Hygiene & Policy Checks`** — Verifies no signing keys/secrets are tracked, `export_presets.cfg` forbids all network permissions (`100% offline`), and the PR links a tracked issue (`Closes #N`).
2. **`Godot Automated Test Suites`** — Runs Godot 4.8 headless import, all 352 core engine unit tests, and all 31 Fold8 UI/layout smoke tests.
3. **`Android Debug APK Build & Permission Audit`** — Compiles `JewelCascade-debug.apk`, verifies APK signing, audits `aapt2 dump permissions` for zero network permissions, and uploads the build artifact.

### 6. Merge & Auto-Close Issue
Once all CI status checks are green:
```powershell
gh pr merge <PR_NUMBER> --squash --delete-branch
```
Merging into `main` automatically closes the linked Issue (`Closes #<N>`) and deletes the temporary branch.

### 7. Shipping a Versioned Release (Optional)
To cut a new release (e.g. `v0.91`), open a PR bumping `version/code` and `version/name`, merge via the pipeline above, then tag `main`:
```powershell
git checkout main && git pull origin main
git tag -a v0.91 -m "Jewel Cascade v0.91"
git push origin v0.91
```
Pushing a `v*` tag triggers `.github/workflows/release.yml`. *(Optional: add `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_ALIAS`, and `ANDROID_KEYSTORE_PASS` as encrypted GitHub Repository Secrets to also build and sign the ARM64 Release APK automatically in CI.)*
