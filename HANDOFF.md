# Bad Juju — handoff (Nov 26, 2026)

**What it is:** Bad Juju is a co-op zombie survival game made in Godot 4.7.2 (GDScript). It ships as a web build (threads, COOP/COEP) and an Android build. The game opens on a forest main menu. Clicking Campaign pans the camera into a night swamp, then the story starts: Old Man Jones (OMJ), the watch, and the camp. Day and night waves, loot, building and co-op follow.

**Where this repo came from:** a box reset on Nov 26 wiped the original working copy. GDRE Tools 2.7.4 rebuilt the project from the demo export (commit `e5fbf44`), and the work since then is on top of it. Because of that:
- the scripts are decompiled, so all comments are gone;
- 18 character and weapon FBX sources were lost, so GDRE `.glb` copies stand in for them;
- some textures are converted copies.

## Folder layout
- `project.godot`: the main scene and autoloads.
- `scenes/`, `scripts/`: game code. Main entry point is `scripts/main.gd`.
  - Menu forest and swamp: `scripts/menu/menu_forest.gd` and `scripts/map/thick_forest.gd`.
  - Animations: `scripts/anim/` (roles, library, retarget).
  - Story: `scripts/story/`.
  - 3TD props: `scripts/env/td3_dressing.gd`.
- `assets/`: models, textures, audio, and the animation libraries `assets/anim/*.res`.
  - Third-party credits: `CREDITS/ASSETS.md`.
  - License notes: `LICENSES/` and `assets/env/3td/LICENSE_NOTE.md`.
- `tools/`:
  - `web_lite_textures.py`: web-only texture cap.
  - `mixamo_wire.gd`: retargets Mixamo FBX clips into `assets/anim/player.res`.
- `web/bad_juju_shell.html`: custom HTML shell for the web export.
- `export_presets.cfg`: the **Web** preset (threads, S3TC desktop, cross-origin isolation headers, custom shell). The exclude filter keeps tools, tests and the admob mobile binaries out of the build.
- Not in git: `.godot/` (the import cache, rebuilt on first open), `*.import`, `*.fbx`, and `_mixamo-src/` (raw Mixamo downloads; re-download from mixamo.com and drop them there to re-run `tools/mixamo_wire.gd`).

## Open it
1. Install Godot **4.7.2-stable** and its export templates.
2. `git clone <this repo>`, then run `git lfs pull` (harmless if there is nothing in LFS).
3. Open the folder in Godot. The first import takes a few minutes.
4. Headless import: `godot --headless --path . --import`.

## Web export (keep the pck under 150 MB)
```
python3 tools/web_lite_textures.py apply --all
godot --headless --path . --export-release "Web" build-out/web/index.html
python3 tools/web_lite_textures.py restore
```
`--all` caps every 3D texture at 512 px for the web build only, and also the menu-zombie PNGs and the forest HDRI (the HDRI is imported uncompressed, so the plain VRAM cap missed it). Without the cap the pck is about 158 MB; with it, about 104 MB before the load-time cuts below.

## Load time (`forge/load-time`, do not merge)
The web preset excludes files nothing loads: `assets/cc0/models/*/textures/` (the glTF files already embed those images), `assets/items/melee/bat.glb` (the bat is built in code), and `assets/env/models/furniture/pillow.glb`. `assets/cc0/web_1k` is a different material set from `assets/cc0/materials`, not a lower-res copy, so the full materials stay. Every `assets/chars/custom/*.glb` is preloaded. The forest menu no longer waits on `world.build_async`, the player, defenses, or the shader warm-up; that work runs when Campaign, continue, or co-op start is pressed, behind the existing loading screen. `bjGameReady()` is unchanged. One web export with `--all` applied produced `index.pck` of 97356280 bytes.

Second pass on the same branch: `player.res` and `zombie.res` are keyframe-optimized and compressed at 120 fps (the glb scenes have no animation player; those libraries are the clips the game plays). Near zombie textures stay full size (`web_lite --all` skips `assets/chars/custom`); past 12 m a copy uses 256px textures. The menu shows first, then town files load on a thread, the town builds, and the full shader warm-up runs. Campaign, Resume, and co-op start stay dimmed with a small progress bar until that finishes. Latest web `index.pck` is 97149112 bytes.

Phone layout uses the real viewport (canvas_items, expand). Menus, the difficulty dialog, the loading tip, and the portrait HUD stay inside 412×915. Quick Join uses `wss://badjuju.nsgnetwork.org/ws` from `CoopSession.LIVE_WSS_URL`. A page on `demo.nsgnetwork.org` used to dial `wss://demo.nsgnetwork.org/ws`; that upgrade does not answer (the read timed out). `wss://badjuju.nsgnetwork.org/ws` returns `101 Switching Protocols`. A join that never connects shows "Could not reach the game server. Retry." The voice panel stays off the menu. New solo and co-op games start at the forest camp. Until the player walks through the ruined school, only the forest is built, closed by a fence line and an invisible wall; passing the school saves `school_passed` and loads the swamp. The camera lerps, ignores a small drag, clamps pitch, and pulls in when a wall is in the way. Look sensitivity and invert Y stay in Settings. Settings is six tabs (Controls, Camera, Graphics, Audio, Game, Voice). Each option is saved in `user://settings.cfg` and applied (volumes, mute, render scale, shadows, view distance, FPS cap, vsync, touch size and opacity, joystick dead-zone, difficulty on the current run, push-to-talk, mic gain, mute). This export's `index.pck` is 97177280 bytes, sha256 `60ad375dfdca37653227af06ac453c96b9c6cbf91603a8d6d6bfa60090d71a62`.

The custom round-5 forest dressing is gone. Trees are the old pine grid again (`EnvNature.build_forest`). The playable forest is about 250 by 185 m (`Rect2(-370, -145, 250, 185)`), sealed, with camp `(-250, -70)`, the woods spawn, and the ruined school inside. The workbench and the generator are not spawned. The spawn is a fire pit campsite (`stone_fire_pit`, `nature/log`, `folding_wooden_stool`). There is no tent or lantern model in the repo. Overgrown ground uses `assets/env/3td/field_grass.glb` with `field_grass.png`. Barren ground uses stood-up `assets/env/pbr/dead_tree_trunk_02/model.glb`. Loading tips, the intro card, story lines, and mission text use word wrap and a font clamped to about 28–34 px on a phone, with no device-pixel multiplier. The eyes-open wake (`WakeIntro`) and the original Old Man Jones Q&A (`OmjIntro`) run first again. The radiation line is gone. Forest story v1 (`scripts/story/forest_story.gd`, lines in `data/forest_story.json`) starts after that Q&A: Agent Jones (the existing survivor) offers a pistol or fists, then a generator repair on `factory/machine.glb`, five `furniture/radio.glb` parts, and a hold-to-repair at the existing tower (`-378, -24`) dressed with fences and crates. Solo repair is about 18 seconds and nearby co-op players speed it up. Damage resets the bar. A short tower cutscene ends on the placeholder objective "Follow the signal". Progress is saved on `run.forest_story`. Old saves skip it. The kick crack is the `aa4b4ca` version again (`scripts/menu_backdrop.gd` and `shaders/menu_glass_crack.gdshader`). The photographed overlay and its credit are removed. The watch-receive shot uses `survivor_m` with the watch on `RightHand`. The main-menu Leaderboard is a local table (`user://leaderboard.json` via `NightBoard`): rank, name, nights survived, date, best run per player, one tab each for Normal, Hard, and Nightmare. A score is saved when a run ends by death or quit-to-menu. Google Play leaderboard ids in `Services` are blank, so nothing is sent online. The Story QA button is the debug jump menu and stays hidden unless `--story-qa` is passed. This export's `index.pck` is 97220920 bytes, sha256 `4bc824b503f54aad5a9fd67c45943ec19b71b1a79c3c9ac6d8b617b915b623de`.

## Demo deploy (summary, no hosts or secrets)
The demo site is internal and has no QA gate. Live stays on v1.0.1 and must not be touched without Brandon's yes. A demo deploy works like this:
1. Build the web export at a commit.
2. Copy it to the deploy machine.
3. Build a bundle: web files from this commit, plus the server binary and APK reused from e212333.
4. Write SHA256SUMS and a PASS.json with kind `demo-no-qa`.
5. Run the site's `demo-deploy.sh --demo-no-qa`.
6. Check that `games.json` shows the new commit and that the served `index.pck` sha256 matches.

Always read `games.json` first so the demo never rolls back.

Current demo commit: see `games.json` on the demo site (last set by this branch tip).

## Open items
- **Swamp still needs a forest pass.** Brandon: "placement is bad it needs to appear like a forest not just leaves". There should be visible trunks at the near, mid and far bands, nothing dark in the lens mid-pan, and no bright grass band.
- **Mixamo clips aren't checked in-game:**
  - player idle, walk, run, sprint and crouch walk;
  - bat idle and swing;
  - OMJ Old Man Idle and Walk;
  - Talking and Yelling;
  - pickup, and the held "give" pose.
- **OMJ walk:** Old Man Walk measures 0.34 m/s; OMJ now walks at 0.55 m/s and keeps the measured clip pace (was 1.3 m/s, 4-7x slide). Check in-game.
- Crouch idle is still the old rifle clip.
- 3TD fence, wagon, windmill and forest props are placed but not reviewed in a render. The windmill spin axis is auto-detected.

## Picking this up from a new Grok Bot account
1. Connect GitHub to the new account.
2. Clone this private repo and run `git lfs pull`.
3. Install Godot 4.7.2 and its templates, then run the headless import.
4. Read this file and `CREDITS/ASSETS.md`.
5. Work on a branch off `atlas/rebuild-1`.

Rules from Brandon:
- No new or procedural models; placement and taste only, with free downloaded assets.
- Don't waste usage.
- Keep the web pck under 150 MB.
- Never touch live without his yes.
