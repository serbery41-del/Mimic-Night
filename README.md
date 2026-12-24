# Mimic: Night Shift

A horror night-shift game made with Godot 4.5.1 (GDScript, GL Compatibility
renderer). Work the night shift, deal with the customers, and mind the sanity
meter. 1-4 player co-op over Steam room codes or your local Wi-Fi.

**Current version:** 1.0.0 · **License:** MIT (see `LICENSE`) ·
**Engine:** Godot 4.5.1 (MIT) · **Steam add-on:** GodotSteam (MIT)

> This README has no spoilers. The `HOW_TO_RUN.txt` file inside each download
> zip has the full player notes.

## Download & install

Go to the [Releases page](https://github.com/serbery41-del/Mimic-Night/releases)
and grab the zip for your system. There are two:

### Windows
1. Unzip `MimicNightShift-vX.Y.Z-Windows.zip` somewhere.
2. Unzip keeps everything together in one folder — keep all the files together.
3. Run `MimicNightShift.exe`.

**Windows build on Linux / Steam Deck (Proton):**
1. Unzip the Windows zip.
2. Steam → Games → Add a Non-Steam Game → Browse → `MimicNightShift.exe`.
3. Right-click it → Properties → Compatibility → force a Proton version.
4. Play. If the screen stays black, set the launch option
   `PROTON_USE_WINED3D=1 %command%`.

### Linux (native, recommended — lighter than Proton)
```sh
unzip MimicNightShift-vX.Y.Z-Linux.zip
cd MimicNightShift-vX.Y.Z-Linux   # or wherever you unzipped it
./play.sh
```
`play.sh` runs the game with the OpenGL (Compatibility) renderer, through
`gamemoderun` if you have it installed.

### Which one should I pick?
- **Strong PC:** either works; native Linux is the lightest option on Linux.
- **Small/low-memory laptop (e.g. 4 GB RAM):** use the **native Linux** build
  via `./play.sh`, and close your web browser first (it's usually the biggest
  memory user). The game picks Low graphics itself on machines with under
  6 GB of RAM — you can change it in Settings → Graphics.

Every release zip also contains `SHA256SUMS.txt` with SHA-256 checksums.

## Updates

From v1.0.0 on, the game checks GitHub for a newer release when it starts
(in the background — if you're offline it just starts as normal). If an update
is ready, the main menu asks **Update now / Later**. Updates:

- show download progress and verify the SHA-256 checksum before anything changes;
- finish by closing the game, swapping the files, and keeping the old version
  if anything fails;
- **never touch your save** (`user://save.cfg`). Old saves keep loading.
  The updater also never needs a GitHub token — releases are public.

To update manually, download the newer zip from Releases and unzip it over
your old folder (same folder = same save, saves live outside the game folder).

## Controls

| Key | Action |
|-----|--------|
| WASD | Move |
| SHIFT | Sprint |
| CTRL | Crouch |
| E | Use (hold for some jobs) |
| F | Flashlight |
| TAB | Job list |
| B | Book |
| G | Drop what you hold (walk up and press E to pick it back up) |
| 1 (or R) / 2 / 3 / 4 | Sword / Camera / Flare gun / Hot sauce |
| Left click | Use what you're holding |
| ESC | Pause |
| T, then 1–6 | Co-op chat |
| A / D (on the radio) | Tune the radio |
| V (outside) | Scooter — SHIFT goes faster |
| Truck: W/S/A/D, E | Gas, brake/reverse, steer, get out |

A blue arrow points to where to go next (can be turned off in Settings).
Sanity wears down over the night: low sanity and you'll start seeing things.
Step outside, or buy food and drinks at the store across the road.

**Microphone:** the game asks on first start. Nothing is recorded or saved.
Playing alone it only measures how loud you are (The Listener reacts to it).
In co-op with the mic on, the other players hear your voice — the closer
you are, the louder it is. Saying no is fine; it will only hear your
footsteps. You can change your mind in Settings.

## Co-op (1–4 players)

1 host + up to 3 friends. **Everyone needs the same version of the game**
(keep all files from the zip together in one folder). Only the host's
progress is saved.

### Room code (any network, uses Steam)
Everyone: open Steam and log in, each on your own account.
1. Host: **CO-OP → HOST WITH CODE**. A 5-letter code appears.
2. Friends: **CO-OP → type the code → JOIN CODE**.
3. Host starts the night once everyone is in. Late joiners can still join.

Steam will show you as playing “Spacewar” — that's Valve's public test app
(app ID 480) used for the room-code connection.

### Same Wi-Fi (no Steam)
Host: **CO-OP → HOST ON WI-FI**. Friends: type the host's IP address →
**JOIN IP**. Allow UDP port 24567 if a firewall asks
(`sudo ufw allow 24567/udp`).

## Building from source

You need **Godot 4.5.1** (standard build, not .NET) and its export templates.

1. Clone this repo and open `game/` in Godot (project: `game/project.godot`).
2. Get the Steam libraries (one-time):
   ```sh
   ./tools/fetch_steam_libs.sh
   ```
   This downloads the pinned GodotSteam 4.24 release, verifies its SHA-256,
   and copies Valve's `steam_api64.dll` / `libsteam_api.so` into
   `game/addons/godotsteam/`. They are deliberately **not committed** to this
   public repo (see the note in that script) — a built game ships them, the
   source repo doesn't carry the bare Valve binaries.
3. Export with the **Windows** / **Linux** presets in `game/export_presets.cfg`
   (PCK embedded in the executable, output to `build/windows` /
   `build/linux`), or just push a version tag and let CI do it (below).

Player notes for a build are in `HOW_TO_RUN.txt`; tests are in `tools/`
(run each with `godot --headless --path game -s <file>`; `coop4.gd` needs
4 copies with `ROLE=host,1,2,3`, `coop6.gd` needs 2 with `ROLE=host,friend`).

## Releasing a new version (maintainers)

Full step-by-step is in `RELEASING.md`. Short version:

1. Bump `config/version` in `game/project.godot` (e.g. `1.0.0` → `1.1.0`).
2. Commit, push to `main`.
3. Tag it: `git tag v1.1.0 && git push origin v1.1.0`.
4. GitHub Actions tests the game, builds Windows + Linux, and publishes a
   GitHub Release with both zips and `SHA256SUMS.txt`.
5. Installed games on older versions will offer the update at next start.

## Credits

- Sound sources are listed in `game/sfx/CREDITS.txt` (CC0).
- Engine: Godot 4.5.1 (MIT). Steam add-on: GodotSteam (MIT,
  `game/addons/godotsteam/license.md`). The Steamworks library is © Valve and
  ships inside the built games under the Steamworks SDK agreement.
- Game code and content: MIT, see `LICENSE`.
