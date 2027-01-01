# Development checklist (v0.1)

## Done and tested automatically (`tests/accept.tscn`)
- 60-frames-a-second fight rules; same inputs always give the same fight
- Every strike of all four fighters lands on its start-up frame; every command reaches its move
- Every combo challenge really combos; every throw holds together, does damage and lets go
- High, mid, low, duck, guard, sidestep, counter hit and reversal rules
- New BVH and GLB motions: import, assign, save, survive a restart, appear in training
- Keyboard input. Web build started and tapped through at phone size
- Stage 1 played from start to results by a test player with all four fighters

## Done, checked by eye
- Four fighters (41, 39, 36 and 26 moves), five enemy types, boss with two phases
- Camera, HUD, pickups, crates, gates, results, pause move list, options, key and pad changes, save
- Training: moves, demonstrations (slow and frame by frame), lessons with hints, combos, throws, opponent settings, frame data, hit boxes
- Move Editor: timing, hit, command, follow-ups, sound, spark, paired throws

## Not done yet
- Music: folder and cross-fades are ready (`assets/music/stage*.mp3`, `combat`, `boss`, `menu`, `training`, `victory`), no tracks yet
- Voices and shouts; footsteps; more hit sounds
- Aurora as guide
- Stages 2 and up, stage editor, unlocks, slopes and stairs (stages are flat)
- Wall-carry combos, ground grapples, throw escapes by direction
- Camera tracks inside imported animations (throws use a simple camera path in the data)
- A real gamepad and a real phone have not been tried
- FBX import is written but untested; BVH and GLB are tested

## Known limits
- Open hands: the models have no finger bones, so fists stay open
- Stage 1 takes a test player 5 to 6 minutes, shorter than the 10 to 15 minute target
- A crowd can briefly stand between the camera and the player

## v0.1.1 (2026-12-28)
- Fixed: the camera could jam into the fighter's back when a prop stood behind him. Props that block the view are now hidden, and the camera keeps its distance.
- Fixed: the throw camera cut through the fighters. It now swings around them.
- Fixed: lamps washed out skin.
- Tested: 8 full bot runs (4 fighters x 2 seeds), closest camera distance 2.18 m. Acceptance tests 306 passed, 0 failed.

## v0.2 (2026-12-28)
- Renamed to Rage Impact. Now has its own repo and a page on Hova Matrix (`tools/web/site.sh`).
- Aurora is in the web version (`systems/aurora_link.gd`, `tools/web/guide.js`). For launch, set `TEST` to false in guide.js.
- Fixed: a late loading update could throw an error after the game started.
- Hosted on GameTapGo (`games/rage-impact`), because Hova Matrix is at GitHub's 1 GB site limit. Hova Matrix links to it.

## v1.2 (2027-01-01)
- [x] Nine more fighters, fifteen in all: The Doorman, Kite Meridian, Cinder Vale, Copperline, Halo Drive, Mercuria, Nettle, Vesper Cole and Princess Anvil. Models come from Cross Collision. Each has an own style, 33 to 36 moves, throws, a reversal, combos and easy strings.
- [x] They are written in `tools/make_fighters.py`, one line per move. Run it after a change, then `tests/accept.tscn`.
- [x] Seven new models went through `tools/rig/rerig.py` (arms, fists, holes).
- [x] Roster screen: five across, three down, no scrolling.
- [ ] Music in the game

## v1.4 (2027-01-01)
- [x] 68 spoken lines with the cloned voices of My Echo Vision, free: an entrance, two wins and a big move for all fifteen fighters, and a threat for all eight bosses. Text and voice choice in `tools/voice/lines.json`, made by `tools/voice/make.py`.

## v1.3 (2027-01-01)
- [x] New sounds (ElevenLabs, 57 files `fight_*`, plus 5 from Cross Collision): kicks, punches, swings, grabs, falls, slams, steel walls, crates, windows, parries, finishing blow, bell, footsteps. List in `data/sounds.json`.
- [x] Shouts and grunts, man or woman, pitched by the height of the fighter. Machines stay silent.

## v1.1 (2027-01-01)
- [x] Aurora: tap her and the icon turns red and listens while the fight goes on, answers come as voice and a small caption. Tap again to stop. Hold her, or say "open the big chat", for the full screen. Shared file `aurora.js` v2.0, switched on by `live` in `guide.js`.
- [x] After a won stage the next one starts by itself after 7 seconds (`tests/next.tscn`).

## v1.0 (2027-01-01)
- [x] Eight stages. New: Storm Harbor (6) and Frost Ridge (7), each with its own rooms, enemies and boss (Captain Riptide, Whiteout), made from models already in the game. Jade Palace is now the last stage (8); its id is unchanged, so saves keep working.
- [x] Scenery in `systems/stage/storms.gd`, plans in `tools/make_stages.py`, surfaces (snow, ice, ship steel, deck) painted by `tools/make_surfaces.py`. Snowfall, sea, snowy peaks and northern lights. New breakables: fish basket, ice crystal, lab tube, snowman.
- Test player on Normal: both new stages cleared by all 6 fighters, camera never outside the walls. Not tried on a real phone yet.

## v0.9 (2026-12-31)
- [x] Granite and Brick brought to human proportions (`tools/rig/proportion.py`, run once right after rerig.py). Granite: arm .58 to .45 of his height, hand .20 to .13, foot .27 to .22. Brick: arm .53 to .46, hand .17 to .13. The other fighters were already in the normal range.

## v0.8 (2026-12-30)
- [x] Arms re-rigged on all 17 bodies (`tools/rig/rerig.py`). The auto rig had the wrist on the knuckles, so the palm bent with the forearm. Elbow and wrist now sit where they are on the body; twist bones let the upper arm and forearm roll without wringing; every finger and the thumb can bend.
- [x] Hands: fists on punches and guard, half open for grabs, relaxed when walking. Palms face the right way (`RigMap`, `FighterRig._arm`, `grip`).
- [x] Arm motion cleaned (`ArmFix`): the elbow is a hinge, the palm turns only as far as a wrist can. New motion files get this on import. Hit times and reach did not change.
- [x] Holes in the skin closed; skin is drawn from both sides.
- New fighter: add his wrist place to `WRIST` in rerig.py (see the plots of `tools/rig/arms.py`), run it on the original model once, never on a model that is already re-rigged. Look at him with `tests/zoom.tscn` and `tests/fist.tscn`. Badger has claws, so no fist.
- Tests: accept 598 of 598, smash passed.

## v0.7 (2026-12-28)
- [x] Three new stages: Neon Heights (4), Iron Depths (5), Jade Palace (6), each with its own enemies and boss, made from models already in the game. Test player on Normal: Neon Heights 6 of 6 fighters, Iron Depths 5 of 6, Jade Palace 5 of 6.
- [x] Ramps and real stairs. Fights are still worked out on a flat plan; `StageBuilder.ground` lifts what is drawn (`MeshKit.up`, `Fighter.floor_y`, the camera).
- [x] Things that break when somebody is knocked, thrown or pushed into them, or hit: crate, barrel, drum, vase, table, glass case, glass panel, sign, statue (`breakable.gd`).
- [x] Windows into the next room, some with a drop (`StageBuilder.Pane`). Enemies find their way through doorways to the player.
- [x] Nobody can be thrown outside the walls (`StageBuilder.hold`).
- Tests: `tests/smash.tscn` (window and drop), `tests/tour.tscn` (pictures of any stage).

## v0.6 (2026-12-28)
- [x] The game opens on the roster: pick a character, press the big green START. Force Mode, Versus and Training are tabs. START goes to the first stage not beaten yet. Portraits: `tests/portraits.tscn`.
- [x] Phone controls: stick on the left, eight buttons in two straight rows. Light blue, Medium yellow, Hard red, plus Grab and Guard. Guard + attack = ducking version. Hard strings are `h2` and `h4` under `easy`.
- [x] Fixed: the camera went through walls. It now turns to where there is room, and stops at walls and shut gates (`_open`, `_solid` in force_camera.gd). The stage and versus runs count any frame outside the walls.
- [x] Fixed: blocking failed against a second enemy, low hits, and during dashes and sidesteps.

## v0.5 (2026-12-28)
- [x] Versus: one on one, best of three, side camera, three full 3D arenas (Neon Roof, Crimson Court, Iron Foundry), Easy, Normal and Hard computer opponent.
- [x] Two grapplers: Granite (seven throws) and Tether (six throws). Four new throws: Suplex, Cyclone Driver, Rock Slam, Whirl Toss. Chain throws.
- [x] Stage 3, Crimson Peak: trail, court, cloister, bell hall, gorge bridge, garden, library, summit. New enemies and boss, Abbot Inkwell.
- [ ] Versus against another person.

## v0.4 (2026-12-28)
- [x] Stage 2, Blackline Terminal: street, concourse, passage, platform, two cars of a moving train, depot, signal room, roundhouse. Bot clears it with all four fighters on Normal.
- [x] New enemies: Line Raider, Line Enforcer, Night Duelist, Iron Railbreaker. New boss: The Conductor, two phases.
- [x] Stage themes in data: wall style, floor, ceiling height, sky, rain, moving train, one-way gates.

## v0.3 (2026-12-28)
- [x] Easy combos: keep tapping one button for a 3, 5 or 10-hit string; the direction held at the start picks a different string (neutral, towards, away, duck, duck + towards). 74 strings in `data/characters/*.json` under `easy`; every one is tested to land in full. Can be switched off in Options; Training stays exact.
- [x] "Tap to start" fills the screen before the game begins.

## v0.2.1 (2026-12-28)
- Full-screen button stays until the game fills the screen (beside pause in a fight). It used to vanish after 9 seconds.
