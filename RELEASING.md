# Releasing a new version — step by step

For players: you don't need to do any of this. Installed games (v1.0.0 and
newer) check for updates by themselves and offer them in the main menu.
This file is only for making a new version.

## Before you start

- Work on `main` (or merge a pull request into `main` first).
- The version number lives in **one place**: `config/version` in
  `game/project.godot` (e.g. `"1.0.0"`). The game reads it at startup and
  shows it quietly at the bottom-left of the main menu.
- Version tags look like `v1.0.0`, `v1.0.1`, `v1.1.0` — the `v` is part of
  the tag name. The in-game updater compares these numbers to decide
  "is this newer than what I have?".

## Release steps

1. **Bump the version.** In `game/project.godot` change e.g.
   `config/version="1.0.0"` to `config/version="1.0.1"`.
   (Patch = small fix, minor = new stuff: 1.0.0 → 1.0.1 → 1.1.0.)
2. **Commit and push to `main`:**
   ```sh
   git add game/project.godot
   git commit -m "v1.0.1"
   git push origin main
   ```
3. **Tag and push the tag:**
   ```sh
   git tag v1.0.1
   git push origin v1.0.1
   ```
4. **Watch GitHub Actions** (repo → Actions tab). Pushing a `v*` tag starts
   the release workflow:
   - it runs the test suite in `tools/` (including a fake updater test —
     good download swaps in, bad checksum is rejected);
   - it downloads Godot 4.5.1 + export templates, fetches the Steam
     libraries (`tools/fetch_steam_libs.sh` — they are never committed,
     see the note there), and exports Windows + Linux;
   - it zips each build with `HOW_TO_RUN.txt`, `play.sh` (Linux),
     `GodotSteam-LICENSE.txt` and `LICENSE`, writes `SHA256SUMS.txt`,
     and publishes them on a GitHub **Release** named after the tag.
5. **Check the Release page** (repo → Releases → your new version):
   confirm it has the Windows zip, the Linux zip and `SHA256SUMS.txt`.
   Optionally write release notes there ("What's new") — players see them
   on the web page; the in-game prompt just says a new version is ready.
6. **Tell your players** "update is out" — or don't: anyone still on an
   older version gets asked in the main menu next time they start the game
   ("A NEW SHIFT IS READY — Update now / Later"). Everyone in co-op must
   run the same version, so updating together before a session avoids the
   "version mismatch" problem.

## What players experience during an update

1. Game starts, checks GitHub in the background (offline = game just starts).
2. Menu asks **Update now / Later**. Later = remembered for that version
   only; a newer one will ask again. No download happens until they say yes.
3. Download with progress, then a checksum check. If the checksum fails,
   the download is thrown away and the old version stays — nothing changes.
4. The new files are unpacked next to the game, the game closes, a small
   helper swaps the files in (backing up the old ones first, restoring them
   if anything fails), and the player reopens the game as usual.
5. Saves (`user://save.cfg`) are never deleted, reset or rewritten by an
   update. The "Later" choice is kept separately in `user://updater.cfg`.

## Manual / emergency download

If a player prefers (or auto-update can't reach them), they can always
download the zip from the Releases page and unzip it over their existing
folder. Same folder = same save.

## Notes & honest limits

- Builds older than v1.0.0 have no updater and no version number, so they
  must be replaced by a one-time manual download of v1.0.0 (or newer).
  From then on, updates are automatic.
- The repo is **public** so the updater can check releases with no token
  inside the game. That also means the game code is public — including
  anything hidden in it. Don't put secrets/tokens in the code; they *will*
  be readable.
- Linux native updates are tested end-to-end in CI. The Windows/Proton
  swap helper (`game/mns_update_helper.bat`) follows the same
  wait-backup-swap-rollback logic, but please sanity-check the first real
  Windows/Proton update on a real machine and watch for
  `.mns-update.log` next to the exe if anything looks wrong.
- If a release goes wrong, don't delete the tag. Publish a fix as the next
  patch version (e.g. bad `v1.0.1` → fixed `v1.0.2`) and players will be
  offered that instead.
