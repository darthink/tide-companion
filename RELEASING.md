# Releasing Tide Companion

Notes for maintainers (and for future Claude sessions working on this repo).

## Where things live

- **Source of truth:** this repo. The addon sits at the repo root (`TideCompanion.toc`, `Core/`, `Data/`, `Logic/`, `UI/`, `Main.lua`).
- **Game copy:** `World of Warcraft/_forever_/Interface/AddOns/TideCompanion/`. Copy the addon files there to test, without `tests/`, `assets/` or `.git`. After editing, `diff -r -x tests -x assets -x .git <repo> <game folder>` should match.
- **Packaging:** `.pkgmeta` packages everything as a `TideCompanion` folder and ignores `tests`, `assets`, `README.md`, `.gitignore`.
- **CurseForge project:** Tide Companion, linked to this GitHub repo, automatic packaging on **new tagged commits**. It needs a GitHub webhook (repo Settings, Webhooks) pointing at the URL CurseForge shows on the project's Source tab, content type `application/json`.

## Cutting a release

1. Run the tests: `pip install lupa`, then `python tests/run.py` (exit code 0).
2. Bump `## Version:` in `TideCompanion.toc`.
3. Commit and push to `main`.
4. Tag and push the tag. The tag is what triggers CurseForge:
   ```
   git tag v0.5.1
   git push origin v0.5.1
   ```
   - `v0.5.1` is published as a **release**.
   - A tag containing `alpha` or `beta` (for example `v0.5.1-beta`) is a pre-release.
5. Check the project's Files tab on CurseForge for the new build.

## Gotchas

- The game version comes from `## Interface: 16001` in the toc. CurseForge may not recognise Forever's number; if a build is rejected or mislabelled, upload a zip by hand (a `TideCompanion/` folder at the top level, no `tests/` or `assets/`).
- New CurseForge projects do not sync files until a moderator approves them.
- SavedVariables schema changes need a new migration in `Data/Schema.lua` and a spec in `tests/`.
- Out of scope by design: bobber markers or beacons, anything that casts, loots or interacts for the player, and changes to the player's game settings. This addon only records and displays.
