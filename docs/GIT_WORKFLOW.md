# Rentley — Git & GitHub Workflow (Windows PowerShell)

All 4 team members contribute to **one shared repository** containing `rentley_app/` (1 Big Phase = 1 Member Contribution).
Every member **must** use their own GitHub account, configure their own Git identity, work on their assigned feature branch, and merge via Pull Requests into `develop`.

---

## Branching Model (4 Phases = 4 Members)
- `main` — stable release branch (updated only via PR from `develop` after Phase 4 QA)
- `develop` — active integration branch (Phase 1 baseline starts here)
- **Phase 1 — Member 2:** `feature/tenant-frontend` (Tenant Frontend Base)
- **Phase 2 — Member 1:** `feature/owner-frontend` (Complete Owner Frontend)
- **Phase 3 — Member 3:** `feature/auth-owner-backend` (Shared Auth + Owner Backend + Rules)
- **Phase 4 — Member 4:** `feature/tenant-nid-lease-backend` (Tenant Backend + NID OCR + Biometrics + Lease Link + QA)

---

## 1. Initial Repository Setup (Run Once by Project Lead)
Run inside `d:\mobile app\rentley`:
```powershell
git init -b main
git add rentley_app/ .gitignore
git commit -m "chore: initial Phase 1 Rentley workspace baseline"
git branch develop

# Add your GitHub remote and push main + develop:
git remote add origin https://github.com/<YOUR-ORG-OR-USERNAME>/rentley.git
git push -u origin main
git push -u origin develop
```

Then for **Member 2 (Phase 1 — Tenant Frontend)**:
```powershell
git checkout -b feature/tenant-frontend develop
git add rentley_app/
git commit -m "feat(tenant-ui): Phase 1 owner-proof & backend-proof tenant frontend base"
git push -u origin feature/tenant-frontend
```

---

## 2. Start or Sync Your Feature Branch (Each Member)
Replace `<your-branch>` with your assigned branch name (`feature/owner-frontend`, `feature/tenant-frontend`, `feature/auth-owner-backend`, or `feature/tenant-nid-lease-backend`):
```powershell
# Always sync develop first
git checkout develop
git pull origin develop

# First time only — create your branch from develop:
git checkout -b <your-branch>

# On later days — switch to your branch and merge latest develop:
git checkout <your-branch>
git merge develop
```

---

## 3. Daily Commit & Push Checklist
Before every commit, run static analysis and tests inside `rentley_app`:
```powershell
cd rentley_app
flutter analyze
flutter test
cd ..

# Check only YOUR owned files changed
git status

# Stage only your files (avoid "git add ." if untracked local files exist)
git add <path-to-your-modified-files>
git commit -m "feat(scope): short description of what you built"
git push -u origin <your-branch>
```

### Recommended Commit Prefixes
- `feat(tenant-ui): ...` (Phase 1 — Member 2)
- `feat(owner-ui): ...` (Phase 2 — Member 1)
- `feat(auth-backend): ...` (Phase 3 — Member 3)
- `feat(nid-lease): ...` (Phase 4 — Member 4)
- `fix(tenant-ui): ...`
- `test(...): ...`

---

## 4. Opening a Pull Request (GitHub)
1. Open your repository on GitHub → **Pull requests → New pull request**.
2. Set **base:** `develop` ← **compare:** `<your-branch>`.
3. Summarize what you built, what tests passed, and assign at least **1 teammate** as reviewer.
4. Do **not** merge your own PR until it is reviewed and `flutter analyze` + `flutter test` pass.
5. Never fabricate commits or commit on behalf of another teammate.
