# Rage Impact
A 3D martial arts Force-mode game in Godot 4.3. Part of Hova Matrix.

- Open this folder in Godot 4.3 and press Play.
- **New fighter:** put a rigged GLB in `assets/characters`, add `data/characters/<id>.json` and `data/moves/<id>.json`, then run `tests/portraits.tscn` for the roster picture. No code.
- **New move:** use the Move Editor in the game. Built-in moves live in `data/moves`; yours are saved in the player folder (`user://moves`, `user://clips`).
- **New throw:** Move Editor, New throw. Built-in throws live in `data/grapples/throws.json`.
- **New stage:** copy `data/stages/blackgate.json`. Rooms and doors are rectangles; walls are built from the outline. Stages 4 to 6 come from `tools/make_stages.py`: give a room a list of [place, height] points for ramps, add "s" for stairs, list things to break under `breaks`, and make a door a window with `window=True`.
- **Tests:** `godot --headless --fixed-fps 60 res://tests/accept.tscn -- motion=<file.bvh>`
- **Web page:** `tools/web/pack.sh`

Controls: on a phone, a stick on the left and two rows of four on the right (Light, Medium, Hard punch, Grab / Light, Medium, Hard kick, Guard). On a keyboard, stick or WASD to move. U I P = light, medium, hard punch. J K ; = light, medium, hard kick. Space duck, F jump, L guard, O grab, Tab switch target, Shift run. Gamepad: X Y A B, LB duck, RB jump, LT guard, RT run, L3 grab, R3 switch.

## Credits
Motion: CMU Graphics Lab Motion Capture Database (free to use, also commercially); Mesh2Motion and Quaternius (CC0); clips from the owner's shared motion library. Characters: the owner's own models. Font: Saira (Open Font License).

Code, story and characters are all rights reserved (see LICENSE). The credited third-party motion, fonts and tools keep their own licenses.
