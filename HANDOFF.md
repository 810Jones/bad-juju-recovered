# Bad Juju — handoff (Nov 29, 2026)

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

The custom round-5 forest dressing is gone. Trees are the old pine grid again (`EnvNature.build_forest`). The playable forest is about 250 by 185 m (`Rect2(-370, -145, 250, 185)`), sealed, with camp `(-250, -70)`, the woods spawn, and the ruined school inside. The workbench and the generator are not spawned. The spawn is a fire pit campsite (`stone_fire_pit`, `nature/log`, `folding_wooden_stool`). There is no tent or lantern model in the repo. Overgrown ground uses `assets/env/3td/field_grass.glb` with `field_grass.png`. Barren ground uses stood-up `assets/env/pbr/dead_tree_trunk_02/model.glb`. Loading tips, the intro card, story lines, and mission text use word wrap and a font clamped to about 28–34 px on a phone, with no device-pixel multiplier. The eyes-open wake (`WakeIntro`) and the original Old Man Jones Q&A (`OmjIntro`) run first again. The radiation line is gone. Forest story v1 (`scripts/story/forest_story.gd`, lines in `data/forest_story.json`) starts after that Q&A: Agent Jones (the existing survivor) offers a pistol or fists, then a generator repair on `factory/machine.glb`, five `furniture/radio.glb` parts, and a hold-to-repair at the existing tower (`-378, -24`) dressed with fences and crates. Solo repair is about 18 seconds and nearby co-op players speed it up. Damage resets the bar. A short tower cutscene ends on the placeholder objective "Follow the signal". Progress is saved on `run.forest_story`. Old saves skip it. The kick crack is the `aa4b4ca` version again (`scripts/menu_backdrop.gd` and `shaders/menu_glass_crack.gdshader`). The photographed overlay and its credit are removed. The watch-receive shot uses `survivor_m` with the watch on `RightHand`. The main-menu Leaderboard is a local table (`user://leaderboard.json` via `NightBoard`): rank, name, nights survived, date, best run per player, one tab each for Normal, Hard, and Nightmare. A score is saved when a run ends by death or quit-to-menu. Google Play leaderboard ids in `Services` are blank, so nothing is sent online. The Story QA button is the debug jump menu and stays hidden unless `--story-qa` is passed. Human characters are Brandon's Mixamo set. Ch01 is `assets/chars/survivor/survivor_m.glb` (male player default and Agent Jones). Ch02 is `survivor_f.glb` (female player default). The body select still switches those two. Textures are 512. Both share the male Mixamo skeleton. `assets/anim/player.res` holds 132 retargeted clips: the roles the game plays, plus every clip from Action Adventure, Basic Locomotion, Male Locomotion, Female Locomotion, Gestures Basic, Lite Sword and Shield, and Pistol. Rifle was not included. Raw FBX stay in `_mixamo-src/` (gitignored, excluded from the web pack). The web pack does not contain the raw FBX or a second copy of the character meshes. Mixamo license: these characters and clips are embedded in the game only. Do not use them to train AI models.

Wired on the shared skeleton: male idle from Basic Locomotion, female idle from Female Locomotion, walk, run, sprint (the male run clip), jump, falling idle, hard landing, left and right strafe, and the 90-degree turns stored as `turn_l` / `turn_r`. While the pistol is held: pistol idle, walk, run, strafe, and walk backward. Bat and melee swings use the sword-and-shield attack clips. During the original Q&A the speaking Old Man Jones holds a random gesture (head nod yes, acknowledging, thoughtful head shake, shaking head no), and the player does the same when a choice is pressed. Agent Jones does the same on his lines. His shirt is tinted blue so he is not the white-shirt player. Zombies are unchanged. The phone wake subtitle sits higher so the line is not clipped on 412x915. The bright patch under the menu zombie was the forest path: the dirt material is missing in this project, so the ribbon was an untextured white. It now uses the forest-ground texture.

Not wired: the packs have no injured or low-health clip, so that gait is skipped. There is no unarmed walk-backward clip, so walking backward stays the placeholder unless the pistol is out. Turn clips are in the library, but the player snaps facing to the move direction, so they are not played. Crouch, the old-man gait, rifle aim, and pickup were not in this set. The old modular hair and shirt pieces no longer swap on these meshes.

This export's `index.pck` is 105901932 bytes, sha256 `c1c626677d888ef1f30729a3d8bf9dee599c9dd0de57f1d7de862b5d31371985`.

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

## Poly Haven forest (Nov 28, 2026, `forge/load-time`)
Rollback: `git checkout pre-polyhaven-world` (tag on 47880bc, the commit before this pass). There is no world `.tscn` (the world is built in code), so the old builder stays in `EnvNature.build_forest` as the fallback path: it runs when `assets/env/polyhaven/` is missing.

- Assets: `assets/env/polyhaven/` (glb LODs, 1K textures, `sky/sky_1024x512.exr`, `manifest.json`). Near-constant rough maps and `ruin_02` were left out. The pack's own `moss_*` textures are plant sprites, not ground, so the moss layer is Poly Haven `mossy_rock` (1K).
- `scripts/env/env_polyhaven.gd` (new): materials by glTF name (twig cards and fern/grass are alpha scissor 0.4, double-sided), chunked MultiMesh cells with visibility ranges. Trees: LOD0 to 26 m, LOD1 to 46 m, LOD2 to 125 m (plus cell padding). A dense ring of trees 1.5–28 m outside the seal, clear of the tower, the school gate and the swamp. Ferns, grass, mossy rocks (with colliders), roots and fallen dead trees replace the bushes. Trunk colliders still come from `EnvNature._trees`.
- Ground: `map_ground_v1.gdshader` gets a Poly Haven splat when `ph_layers` is 1 (forest_ground_04 base, forest_leaves_04 drifts, moss patches, rocky_trail on slopes/worn spots, base and trail normals). The forest patch outside the zone planes uses the same shader (`EnvNature._ph_floor`). The visible forest path ribbon is not drawn (`forest_path.gd` still runs camp dressing and leaves an empty ForestPath / ForestPathMenu node so callers stay valid).
- Sky: `EnvFx` uses a `PanoramaSkyMaterial` on the EXR. Brightness follows the weather sky colour and drops at night; fog sky affect 0.5.
- Agent Jones now stands beside the fire pit at `CAMP + (4.6, 0, 0.2)`, facing it.
- Play-camera forest pipelines (tree LODs, splat, foliage cards) are warmed behind the loading screen (`Main._warm_play_forest`), not on the first pull-back after the Agent Jones talk. That talk still fades to black, snaps the play camera, and fades up. The placeholder green moss-trunk cylinders (`MossTrunks` in `zones_v1_node.gd`) are not placed while the Poly Haven trees are present.
- Shots: `tools/forest_shots.gd` (BJ_SHOT=<prefix>, BJ_STORY=1). The software-GL render shows play prims about 1.1M vs 0.42M before (fps numbers there are meaningless). Check fps on a phone.


## Forest-only HUD and forest pass (Nov 29, 2026)
- Objectives: hospital/factory key hunts (`HudLive.objectives`) stay off the panel, and village day-unlocks are deferred (`EnvWorld._due_regions`), while `forest_only` is on. They were appearing on day 2 inside the sealed forest.
- Running: Mixamo walk/run/sprint clips still carried hip travel (~1.67 m walk, ~3.14 m run per loop) while the body also moved in world space, so the mesh ran ahead and snapped back each cycle. `AnimLibrary._in_place` now strips that XZ travel on looped clips and sets `authored_speed` from the stripped distance.
- Trees: playable forest grid tightened (`EnvNature.FOREST_STEP` 6.0 → 4.5, `FOREST_FILL` 0.85 → 0.92) so there are more Poly Haven pine_a / pine_b / fir_a in the sealed forest.
- Tree scale: Poly Haven pines/firs grow with distance from the fire-pit camp (`EnvPolyhaven.scale_from_camp`, ~0.92x near to ~1.55x at 110 m+). Trunk colliders use the same factor.
- Menu zombies: background walkers now use the play models (`zombie_walker_gaunt` and `zombie_runner_lean`) instead of the old `zombie_romero` / `zombie_girl` pair. Menu mz_* clips are copied on if the built library doesn't have them. The two stay out of phase.
- Title slot (`goal_detail` / watch `FIND YOUR FOOTING`): `Progression.headline` keeps the stage name until a mission is accepted, then shows `Missions.title` for that given job. Ungiven board jobs and village key hunts stay out of the slot.
- Player opacity: the male Mixamo survivor had albedo alpha 0.8 and `TRANSPARENCY_ALPHA_DEPTH_PRE_PASS` on body/clothes/shoes. `MixamoCharacter._solidify_mesh` now forces those parts opaque (hair/lashes keep scissor).
- Agent Jones: uses the Mixamo Ch18 character from `character.fbx` (skinned mesh, 65-bone Mixamo rig, four 2048 PNGs embedded — diffuse, specular, gloss, normal). Baked to `assets/chars/jones/agent_jones.scn` with 512 maps, bones renamed to the existing `mixamorig12_*` set so `assets/anim/player.res` still drives idle and talk. Player stays on Ch01 / Ch02. Raw FBX stays in `_mixamo-src/` (gitignored, excluded from the web pack). Mixamo license: embed in the game only, not for AI training.
- Minimap: time of day (`WatchHud._clock`) sits beside the map instead of over the disc (portrait: left of the map/gear so the title stays clear). The round watch map is heading-up with N/E/S/W on the rim; the desktop map gets a heading needle beside a north-up rose.
- Whole-forest look: with the Poly Haven pack present, the 3TD conifer/birch/flower/grass mix (`td3_dressing.gd`) and the extra CC0 firs/saplings (`ScoutDressing._forest` / `_bound_forest`) stay hidden so the 250×185 stand is one pine/fir forest. Camp fence, rocks, loot, and story stay. The ruined school, crypt, and roadside wreckage are no longer instantiated (assets stay on disk). Wagon/windmill stay out.
- Agent Jones talk: the pistol vs fists choice is gone (`data/forest_story.json` choices are empty; `_open_talk` no longer presents them). After the intro line the existing fade / play-camera / fade-up handoff still runs. The pistol is not given. Wake and the OMJ Q&A are unchanged. No character customization hook.
## Forest-only, no multiplayer, one loading screen (Nov 29, 2026, t160u)
- Strictly forest: shop, warehouse, hospital, factory, village, town, swamp, interiors, the ruined school, the school gate, the crypt, and roadside wreckage are not instantiated. Assets stay in the repo. `forest_only` stays on; `open_beyond_forest` is a no-op; a saved `school_passed` no longer opens the swamp. Boot no longer preloads `assets/cc0` or the whole `assets/env` building packs — only Poly Haven, characters, anim libs, audio, and the splash. Menu camera still looks at the forest camp, no buildings in the background.
- What still loads at boot: ground and nav, Poly Haven pines, forest bound fence, forest pickups, the stone fire pit / logs / stools, the forest-edge radiation seal, 3TD camp fence and rocks, the camp notice board, cover pads at camp, player, menu zombies, a 40 m menu shader warm, and the play-camera forest warm (`_warm_play_forest`) so the hitch after Jones does not come back.
- Multiplayer: Quick Join, Host, Join, Private, and the Multiplayer menu button are out of the menu and out of the boot path. `CoopSession` is not started. Local leaderboard stays. No external posts.
- Coming soon: an in-world camp notice board (`ComingSoonBoard`) by the fire pit (spawn + (7, 0, -10)), wooden posts and a panel with the existing radio on it, watch-green `Label3D` reading "THE WATCH IS QUIET / No other survivors on this frequency. / Co-op — coming soon." The menu camera looks at the camp, so it is in view on phone and desktop. Interact is still "Read the notice board."
- Boot order is locked: (1) Bad Juju title held 5s while the real load runs underneath, (2) the walker + tips loading screen with a shorter bar, (3) the main menu. Nothing else in between. `web/bad_juju_shell.html` `#bj-title` / `#bj-load` and `bjSetProgress` / `bjGameReady()` coordinate with `main.gd`. Native uses the same order (splash.png, then the in-game walker + tips + bar). No extra typographic splash after that, and Campaign / start does not put up a second loading screen if the forest is already up. Fake waits are cut (`_fake_load`, `MENU_LOAD_SECONDS` loop, `SITE_LOADING_MIN_MS`).
- Menu layout: Campaign, Resume (if a save exists), and Leaderboard remain on both portrait and desktop; the Multiplayer button is not in the stack.

## Follow camera trunk bump (Nov 29, 2026, t165u)
- The third-person follow arm was collapsing to ~0 when the hull was pressed into a tree. `_camera_clear` returned the hit point (or a point 0.4 m back toward the pivot), and `EnvCamClamp.apply` then wrote `camera.global_position` after the lerp, so the eye teleported into the mesh and snapped back to full length on step-off. Walk and run, worst sideways and diagonal-back.
- Fix in `scripts/env/env_cam_clamp.gd` and `scripts/main.gd`: the ray still shortens for layer-1 solids (trunks, rocks) with a 0.35 m margin, but the arm never goes below 2 m from the head pivot, so it cannot enter the body. `apply()` no longer teleports the live camera; the existing follow lerp eases in and out. The player's collision (and child bodies) is excluded. Poly Haven ferns and grass have no colliders, so they were filling the frame after a trunk collapse, not eating the ray themselves.
- Headless proof: `godot --headless --path . --script tools/cam_arm_test.gd`. Pressed against a trunk in the clip directions, the old arm was ~0.01–0.07 m and the new arm stays at 2.0 m. Open path unchanged.

## Playthrough fixes (Nov 29, 2026, t172u)
From the $1000 DebugBot run (`/workspace/bj-play1k/bot.log` on the box):
- **Radiation deaths / stale targets.** All 16 deaths were the zones_v1 night gas (`scripts/map/night_gas.gd`: at night the safe circle shrinks to 40 m around (-340,-70), plus camp (-250,-70) r26 and `map_safe_ground` spots). The bot died there because it kept walking to the old FM radio spot (-246,-186, outside the north seal, `Radio.SPOTS`), the shop fallback point (-210,-70, no shop in forest), and its death bag at night. Forest-only now: no old mission radio is placed and no town jobs are generated (`main._place_radio`, `_mission_dawn`), the radio button / J key stay off, the HUD hint no longer says "find the radio" (`SurvivalGuide.hint(..., radio_live)`), and the night hint says to stay at camp or the spawn grove. `World.has_shop()` is false without a ShopMarker, so "Enter store" (solo and co-op) and the bot's shop logic are off; "Enter warehouse" is off in forest-only. The bot skips its death bag while the night gas covers it. Night gas itself is unchanged.
- **HUD.** `hud_live.gd` `sync()` failed to compile (`var village: =` from a Variant), which broke `main.gd` and made every `HudLive.sync` call error. Typed as `Node`.
- **Arm IK.** `Bones.find` only knew humanoid-profile names; Ch01 (`mixamorig12_*`), Ch02 (`mixamorig_*`) and Agent Jones (`character.fbx`, `mixamorig12_*`) keep Mixamo names. It now falls back to the Mixamo name with any `mixamorig*` prefix. `CombatPose.setup` turns IK/grip off cleanly if a bone is still missing.
- **Elite zombie tint** used `modulate` on a Node3D; now `body.set_tint`.
- **rusty_metal_02** only ships in `assets/cc0/web_1k`; `ThemePBR` falls back to web_1k on native too when the full material is missing (web already did). No new textures.
- **Follow camera, live eye.** The target arm never went under 2 m, but the lerped live eye did (down to 1.59 m) when the target swung around a trunk, and a long frame could jump it in one step. `main.gd` now caps the lerp step at 0.5 and pushes the live eye radially back out to `EnvCamClamp.MIN_DIST` in play (no jump to the target). `tools/cam_arm_test.gd` still passes.
- **Loading tip.** Replaced the day-3 radio jobs tip in `scripts/ui.gd` `LOADING_TIPS` with the night-gas camp/grove tip. Forest-only has no radio.
- **Bot stalls.** Pine trunks (`DeepForest/Trunks_pine`) and `PH_Rocks` are not cut into the navmesh, so bot paths go straight through them; the bot now sidesteps perpendicular when stuck, logs what blocked it, and also unsticks on the way to camp.
- Proof runs (seed 1337, speed 8, fresh save): $500 reached on day 2, 0 deaths, 3 stalls (trunks), no script errors; a $1000 run (seed 7) reached day 4 night with 0 deaths and the live arm never under 3.0 m over 513 trunk-hit frames.
- **DebugBot** accepts a fresh new game at `Profile.START_COINS` (40) and still refuses any other start cash and `--god/--cash/--give/--day/--teleport/--fight`. It also logs `CAM` lines (live arm, target arm, desired arm, ray hit distance, `UNDER_MIN` / `SNAP` flags) and a final `CAMSTATS`.

## East trees and walk lane (Nov 29, 2026, t176u)
The playable forest still uses the existing Poly Haven pines/firs and the same HDRI sky. The dirt trail ribbon is still not drawn (`forest_path.gd` stays an empty ForestPath node). Night gas and the 2 m camera floor are unchanged.

`EnvNature._forest_ok` used to treat `MapLayout.SAFE_RECT` as a keep-out, so inside the forest (`Rect2(-370,-145,250,185)`) trees only grew on a ~24 m west strip (`x < -236`). That left roughly `x -236` to `-120` blank. Town-only keep-outs in the same function (old base at (-200,0) r42, warehouse, road mouth, `Radio.SPOTS`, mission hold radii, `clear_of_buildings`, `_near_road`, the old cot at (-210,6)) are dropped inside the forest, because those sites are not loaded. Forest-real clearings stay: camp `MENU_CLEAR` 30 m around (-250,-70), spawn grove 22 m (the night-gas safe radius), loot/wreck/fire/tower slots via `near_slot`, and a 12 m school clearing at (-322,22). Barren woods still go through `reshape_forest` / `dead_tree_points` (165 dead trunks, unchanged).

A tree-free walk lane (forest floor, no dirt mesh) runs from the spawn grove (-340,-70) to the fire pit, then on to the school opening at (-322,40) on the south seal. Width is about 5.5 m walkable (`LANE_HALF` 3.1 m to trunk centres, `TRUNK_R` 0.32). A 2 m sine wobble on each leg, faded at the ends, keeps the edges from reading as a ruler. The same keep-out is used by the grid, `reshape_forest` densify, Poly Haven cover rocks, and forest loot. `reshape_forest` densify now fills the whole forest rect (it used to stop at `LANE.end.x` = -238). `influence()` itself is unchanged, so night gas is unchanged.

Headless check: `godot --headless --path . --script tools/forest_lane_check.gd`. Tree count 992 → 2017 (west 881, east 1136). Lane min trunk distance 3.46 m, 0 hits under 3.1 m. Camp/grove/school have 0 trunks inside their clears. East samples inside plantable ground: 0 empty at 12 m. `--quit` has no new script errors. A placement overhead is at `/workspace/bj-shots/forest-lane/overhead.png` on the box (not in git). Not on the demo, not live.

## Open items
- **Swamp still needs a forest pass.** Brandon: "placement is bad it needs to appear like a forest not just leaves". There should be visible trunks at the near, mid and far bands, nothing dark in the lens mid-pan, and no bright grass band.
- **Mixamo leftovers:** crouch, the old-man walk, rifle aim, and pickup are not in this character set, so those clips are still placeholders. Turn-in-place clips are packed but not driven, because facing snaps to the move direction. Low health has no clip.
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

## Camp consequences (`feat/camp-consequences-micro`, Jan 1, 2027)
Branched off `origin/forge/load-time` (`2b6b727`; `atlas/rebuild-1` is not on origin).

- **Data & runtime:** `data/forest_story.json` (`camp_consequences`) and `scripts/story/forest_story.gd` (`ForestStory.camp_profile`, `_apply_camp_consequence`) now read saved `StoryState` flags `omj_first_ask` (`who` / `where` / `silent`) and `omj_trust` (`thanked` / `doubted`) and visibly diverge across **3 forest story beats**:
  1. **Beat 1 (Agent Jones camp talk):** 6 unique dialogue lines, `+25` camp stash coins (credited to `profile.coins` and `run.coins`, idempotent) + visible `CampSupplyCrate` (`survival/box-large`) on `thanked`, guarded stance (+1.4 m back) and no stash on `doubted`, and distinct camp lamp tint/energy per combo.
  2. **Beat 2 (Generator start):** 6 unique Agent Jones generator reactions and boosted combo-tinted camp lamp; `thanked` combos also apply `1.25x` tower repair speed.
  3. **Beat 3 (Radio tower cutscene & signal objective):** 6 unique Pilot Jones Radio broadcasts, combo-tinted tower beacon lights, and 6 unique `signal` objectives.
- **Missing-key safety:** Saves missing `story`, `flags`, `omj_first_ask`, or `omj_trust` resolve safely to `default` with zero errors.
- **Automated headless playthrough test:**
  ```
  /workspace/bj-tools/Godot_v4.7.2-stable_linux.x86_64 --headless --path . -s res://tests/camp_consequences_playthrough.gd
  ```
  Drives all 6 choice combinations through `StoryDialogue` (`camp_arrival`) + `ForestStory` start-to-finish plus 3 missing-key save cases, with a 10 s soft-lock watchdog. Latest run: **9/9 PASS** (`tests/logs/camp_consequences_playthrough.log`).
- **Multi-angle proof screenshots:** `tests/proof/` (12 PNGs across Beats 1, 2, and 3, captured via `tools/camp_consequences_shots.gd` and `tools/camp_consequences_beat3_shots.gd`).
- **Staged web export (not deployed):** `/workspace/bj-deploy/demo-nsg-bad-juju-20270101/` (built with `web_lite_textures.py apply --all`, then restored). `index.pck` is **117.69 MB** (`123408252` bytes, sha256 `ecbd088d295f3cd0609f8ee96ca45da6551b5a4d42217eeb21e72b3743840733`).
