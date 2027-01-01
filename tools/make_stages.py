#!/usr/bin/env python3
"""Writes stages 4 to 8 and their enemies. Edit the plans here and run it again.
A room: id, rect [x, z, wide, deep], wall, floor, light, props, ceiling height, then either a floor height or a list of
[place, height] points along the way in; a third value "s" makes that stretch a flight of stairs."""
import json
def room(id, rect, wall, floor, light, props, h, ground, sky=False, ceiling="concrete", axis="z", **k):
    r = dict(id=id, rect=rect, wall=wall, floor=floor, ceiling=ceiling, light=light, props=props, h=h, **k)
    if sky: r["sky"] = True
    if isinstance(ground, list): r["rise"] = ground; r["rise_axis"] = axis
    else: r["y"] = ground
    return r
def door(at, w, gate, h, mats, yaw=0, window=False):
    d = dict(at=at, yaw=yaw, w=w, gate=gate, h=h, mats=mats)
    if window: d["window"] = True
    return d
def fight(room, trigger, *waves, **k): return dict(room=room, trigger=trigger, waves=[list(w) for w in waves], **k)
def stage(**k):
    ids = [r["id"] for r in k["rooms"]]
    k["zones"] = {n: ids[max(0, i - 1):i + 2] for i, n in enumerate(ids)}; k["rain_rooms"] = [r["id"] for r in k["rooms"] if r.get("sky")]
    k["items"] = [dict(item=a, at=[x, z]) for a, x, z in k["items"]]; k.setdefault("crates", [])
    json.dump(k, open(f"data/stages/{k['id']}.json", "w"), indent=1)

N = ["trainmetal", "steel", "brick"]; C = ["steel", "steel", "concrete"]
stage(id="neon", name="Neon Heights", number=4, boss="fang", boss_title="owner of the night", backdrop="city", air="rain",
  intro="Up the hill, through the club, and out onto the roof. Mind the glass.", start=[0, 3.4, 0],
  theme=dict(sky="#070a1c", horizon="#4a2560", ambient="#a8a6cc", ambient_power=.56, fog="#1c1636", fog_density=.006, sun="#b8c4ff", sun_power=.5),
  rooms=[
    room("hill", [-6, 0, 12, 24], "street", "asphalt", "#ffb070", "hillstreet", 7.8, [[0, 0], [8, 0], [16, 2], [24, 2]], sky=True),
    room("lobby", [-8, 25, 16, 14], "station", "terrazzo", "#ffd9b8", "lobby", 5.0, 2),
    room("club", [-9, 40, 18, 20], "depot", "terrazzo", "#c79aff", "club", 6.0, [[40, 2], [46.6, 2], [48.8, 3.2, "s"], [60, 3.2]], ceiling="trainmetal", nose="glow:#ff3f9a"),
    room("kitchen", [-5, 61, 10, 14], "station", "tile", "#e8f4ff", "kitchen", 4.4, 2.2),
    room("ramp", [-4.5, 76, 9, 20], "station", "concrete", "#ffe0a8", "carramp", 4.4, [[76, 2.2], [78.5, 2.2], [93.5, 6.0], [96, 6.0]]),
    room("roof", [-10, 97, 20, 21], "fence", "concrete", "#ffd2a0", "helipad", 7.0, [[97, 6.0], [101.5, 6.0], [103.9, 6.8], [118, 6.8]], sky=True)],
  doors=[door([0, 24.5], 4.6, "hill", 7.8, N, window=True), door([0, 39.5], 3.8, "lobby", 6.0, C), door([0, 60.5], 4.2, "club", 6.0, C, window=True), door([0, 75.5], 3.4, "kitchen", 4.6, C), door([0, 96.5], 3.8, "ramp", 4.6, C)],
  path=[[0, 0], [0, 118]],
  encounters=[
    fight("hill", 5.5, ["punk", "punk"], ["punk", "punk", "punk"]), fight("hill", 14, ["punk", "bouncer"], ["blade", "punk"]),
    fight("lobby", 28, ["bouncer", "punk", "punk"], ["blade", "blade"]),
    fight("club", 43, ["blade", "punk"], ["bouncer", "blade"], ["bruiser", "punk"]),
    fight("kitchen", 63, ["blade", "bouncer"], ["punk", "punk", "blade"]),
    fight("ramp", 80, ["bouncer", "bouncer"], ["blade", "bouncer"]),
    fight("roof", 101, ["fang"], boss=True, seal="ramp")],
  items=[("rice", 4.6, 10), ("noodles", -4.6, 22), ("noodles", 6.6, 36.6), ("medal", -6.6, 26.6), ("feast", 7.6, 57.6), ("drink", -7.4, 47.6), ("noodles", 3.2, 72.8), ("feast", 3.4, 94.4), ("noodles", 8.4, 99), ("feast", -8.4, 116)],
  breaks=[["sign", -3.0, 6.2, 20], ["crate", 4.2, 12.4, 10], ["drum", -4.4, 14.6], ["barrel", 4.3, 15.4], ["sign", 3.0, 21.6, -15],
    ["glass", -3.0, 30.6, 0], ["glass", 3.0, 33.4, 0], ["vase", -6.8, 27.4], ["vase", 5.6, 37.6], ["vase", -5.6, 37.6], ["table", -3.6, 35.6, 12],
    ["table", -5.2, 44.6, 90], ["table", 5.2, 43.4, 90], ["glass", -3.6, 49.4, 0], ["glass", 3.6, 49.4, 0], ["table", -6.4, 55.0, 20], ["table", 6.2, 53.4, -15],
    ["table", -1.7, 65.4, 90], ["table", 1.7, 70.4, 90], ["crate", -3.6, 73.4, 12], ["barrel", 3.8, 63.2],
    ["drum", -3.4, 79.2], ["drum", -3.3, 80.1], ["crate", 3.3, 85.0, 15], ["drum", 3.4, 90.6], ["crate", -3.2, 94.6, 8],
    ["crate", -8.4, 99.0, 20], ["drum", 8.6, 104.6], ["drum", 8.0, 105.4], ["crate", -8.2, 110.4, 10]])

F = ["hazard", "steel", "plate"]; D = ["hazard", "steel", "brick"]
stage(id="depths", name="Iron Depths", number=5, boss="furnace", boss_title="heart of the foundry", air="embers",
  intro="Down the chute, past the furnaces, to the bottom of the works.", start=[0, 3.4, 0],
  theme=dict(sky="#0a0605", horizon="#3a1a10", ambient="#c4a898", ambient_power=.52, fog="#2a130c", fog_density=.012, sun="#ffcfa0", sun_power=.4, sun_angle=[-70, 30]),
  rooms=[
    room("dock", [-8, 0, 16, 18], "depot", "concrete", "#ffdca8", "dock", 6.0, [[0, 0], [9.5, 0], [12.5, -.7], [18, -.7]], ceiling="trainmetal"),
    room("chute", [-4.5, 19, 9, 18], "foundry", "plate", "#ff9a50", "chute", 5.0, [[19, -.7], [21, -.7], [35, -4.4], [37, -4.4]], ceiling="plate"),
    room("smelter", [-10, 38, 20, 18], "foundry", "floor", "#ffb070", "smelter", 7.0, [[38, -4.4], [43.4, -4.4], [45.8, -3.2, "s"], [51.4, -3.2], [53.8, -4.4, "s"], [56, -4.4]], ceiling="plate"),
    room("control", [11, 43.6, 14, 10], "station", "rubber", "#cfe8ff", "control", 4.2, -3.2, ceiling="trainmetal"),
    room("gears", [26, 41, 16, 16], "foundry", "concrete", "#ffc890", "gears", 6.6, [[26, -4.4], [31, -4.4], [33, -3.8], [36, -3.8], [38, -4.4], [42, -4.4]], ceiling="plate", axis="x"),
    room("crucible", [23, 58, 22, 22], "foundry", "floor", "#ffb070", "crucible", 8.0, [[58, -4.4], [61, -4.4], [66, -5.9], [80, -5.9]], ceiling="plate")],
  doors=[door([0, 18.5], 4.0, "dock", 6.4, D), door([0, 37.5], 4.0, "chute", 7.0, F), door([10.5, 48.6], 4.0, "smelter", 7.0, F, yaw=90, window=True), door([25.5, 48.6], 4.2, "control", 6.6, F, yaw=90, window=True), door([34.5, 57.5], 4.2, "gears", 8.0, F)],
  path=[[0, 0], [0, 48.6], [34.5, 48.6], [34.5, 80]],
  encounters=[
    fight("dock", 5.5, ["stoker", "stoker"], ["stoker", "stoker", "stoker"]), fight("dock", 12.5, ["stoker", "welder"]),
    fight("chute", 23, ["welder", "stoker"], ["slagger", "slagger"]),
    fight("smelter", 41, ["welder", "welder"], ["slagger", "stoker", "stoker"], ["crusher"]),
    fight("control", 13, ["slagger", "welder"], ["welder", "stoker", "stoker"], axis="x"),
    fight("gears", 28.5, ["slagger", "slagger"], ["crusher", "stoker"], axis="x"),
    fight("crucible", 62.5, ["furnace"], boss=True, seal="gears")],
  items=[("rice", -6.8, 10.6), ("noodles", 6.8, 16.6), ("noodles", 3.4, 35.6), ("feast", -8.0, 54.6), ("drink", 8.4, 39.4), ("noodles", 12.4, 52), ("medal", 23.6, 45), ("feast", 40.4, 43), ("noodles", 28, 55), ("noodles", 24.6, 59.6), ("feast", 43.4, 59.6)],
  breaks=[["crate", 3.4, 8.2, 15], ["crate", 4.3, 8.6, -8], ["drum", -3.6, 12.0], ["barrel", -6.8, 14.6], ["crate", 1.8, 16.2, 20], ["drum", 6.7, 11.4],
    ["drum", 3.2, 21.0], ["drum", 3.4, 21.9], ["crate", -3.2, 27.4, 12], ["barrel", 3.3, 30.2], ["crate", -3.1, 35.4, 5],
    ["crate", -3.6, 41.0, 15], ["drum", 4.4, 41.6], ["drum", 5.2, 42.0], ["barrel", -7.4, 48.6], ["crate", -6.8, 49.6, 10], ["barrel", 2.6, 50.4],
    ["glass", 15.6, 48.8, 90], ["glass", 20.4, 47.8, 90], ["table", 18.0, 51.0, 0], ["crate", 24.0, 52.4, 20],
    ["drum", 30.0, 43.6], ["crate", 37.6, 46.0, 10], ["barrel", 34.6, 52.6], ["drum", 28.6, 52.8],
    ["crate", 27.4, 60.4, 10], ["drum", 41.2, 60.6], ["barrel", 40.4, 60.0]])

J = ["col:#7a2318", "wood", "wood"]
stage(id="palace", name="Jade Palace", number=8, boss="unbound", boss_title="on the jade throne", backdrop="peaks", air="petals",
  intro="Climb the grand stair. He is waiting on the throne.", start=[0, 4.4, 0],
  theme=dict(sky="#2a3458", horizon="#e8a070", ambient="#b4aab8", ambient_power=.58, fog="#8a6a70", fog_density=.004, sun="#ffdcb8", sun_power=.9, sun_angle=[-38, 150]),
  rooms=[
    room("steps", [-7, 0, 14, 22], "temple", "flagstone", "#ffb870", "palace_steps", 5.0, [[0, 0], [7.4, 0], [12.4, 2.4, "s"], [22, 2.4]], sky=True, ceiling="wood", stairs="concrete", nose="concrete"),
    room("gallery", [-8, 23, 16, 18], "hall", "wood", "#ffc890", "gallery", 5.0, 2.4, ceiling="wood"),
    room("garden", [-10, 42, 20, 18], "temple", "grass", "#ffb870", "garden2", 5.0, [[42, 1.4], [49, 1.4], [55, 2.6], [60, 2.6]], sky=True, ceiling="wood"),
    room("stair", [-4.5, 61, 9, 21], "hall", "wood", "#ffc080", "stairhall", 4.8, [[61, 2.6], [64.2, 2.6], [69.8, 5.0, "s"], [73.2, 5.0], [78.8, 7.4, "s"], [82, 7.4]], ceiling="wood", nose="col:#b8902a"),
    room("treasury", [-9, 83, 18, 14], "hall", "terrazzo", "#ffe0b0", "treasury", 5.0, 7.4, ceiling="wood"),
    room("throne", [-11, 98, 22, 24], "rail", "flagstone", "#ffb060", "throne", 6.0, [[98, 6.2], [104.6, 6.2], [107.2, 7.4, "s"], [122, 7.4]], sky=True, ceiling="wood", stairs="concrete", nose="col:#b8902a")],
  doors=[door([0, 22.5], 4.0, "steps", 5.0, J), door([0, 41.5], 4.4, "gallery", 5.0, J, window=True), door([0, 60.5], 3.8, "garden", 4.8, J), door([0, 82.5], 3.6, "stair", 5.0, J), door([0, 97.5], 4.6, "treasury", 5.0, J, window=True)],
  path=[[0, 0], [0, 122]],
  encounters=[
    fight("steps", 5, ["jadeguard", "jadeguard"], ["jadeguard", "dancer"]), fight("steps", 14.5, ["dancer", "jadeguard"], ["monk", "jadeguard"]),
    fight("gallery", 26, ["dancer", "dancer"], ["monk", "jadeguard", "jadeguard"]),
    fight("garden", 45, ["monk", "dancer"], ["golem", "jadeguard"], ["dancer", "monk"]),
    fight("stair", 66, ["jadeguard", "jadeguard"], ["monk", "dancer"]), fight("stair", 75.5, ["monk", "monk"]),
    fight("treasury", 85.5, ["dancer", "monk"], ["golem", "dancer"]),
    fight("throne", 102, ["unbound"], boss=True)],
  items=[("rice", 5.2, 4), ("noodles", -5.4, 20.4), ("noodles", 6.6, 24.6), ("drink", -6.8, 39.4), ("feast", -8.2, 46), ("medal", 8.6, 58.2), ("noodles", 3.4, 71.6), ("feast", -3.4, 81), ("noodles", 7.4, 86), ("feast", -7.8, 90), ("noodles", 9, 101), ("feast", -9.4, 112)],
  breaks=[["statue", -3.0, 14.6], ["statue", 3.0, 14.6], ["vase", -5.6, 12.9], ["vase", 5.6, 12.9], ["barrel", 5.6, 7.4],
    ["case", -4.6, 28.4, 90], ["case", 4.6, 28.4, 90], ["case", -4.6, 35.0, 90], ["case", 4.6, 35.0, 90], ["vase", -2.6, 31.8], ["vase", 2.6, 31.8], ["vase", -6.9, 24.4], ["statue", 3.4, 39.2], ["statue", -3.4, 39.2],
    ["statue", -4.4, 50.0], ["statue", 4.6, 48.2], ["vase", 7.6, 55.4], ["barrel", -8.0, 56.0], ["barrel", -8.6, 55.2],
    ["vase", -3.6, 63.0], ["vase", 3.6, 63.0], ["statue", -3.5, 72.4], ["vase", 3.6, 74.0],
    ["case", -3.6, 88.6, 0], ["case", 3.6, 88.6, 0], ["case", 0, 92.4, 90], ["vase", -6.8, 91.8], ["vase", 6.8, 91.8], ["glass", -5.8, 85.6, 0],
    ["statue", -4.2, 108.6], ["statue", 4.2, 108.6], ["vase", -8.8, 104.0], ["vase", 8.8, 104.0]])

H = ["steel", "hull", "hull"]; W = ["hazard", "steel", "trainmetal"]
stage(id="harbor", name="Storm Harbor", number=6, boss="riptide", boss_title="terror of the docks", backdrop="sea", air="rain",
  intro="A freighter leaves with the tide. Get aboard before it does.", start=[0, 3.4, 0],
  theme=dict(sky="#0a1420", horizon="#2f4a5c", ambient="#9fb4c8", ambient_power=.58, fog="#1c2c3a", fog_density=.009, sun="#bcd4ff", sun_power=.55, sun_angle=[-54, -40]),
  rooms=[
    room("pier", [-7, 0, 14, 24], "depot", "concrete", "#ffc47a", "pier", 6.4, 0, sky=True, sides={"x+": "quay", "z-": "quay"}, skirt=False),
    room("market", [-8, 25, 16, 16], "depot", "terrazzo", "#ffdca8", "fishhall", 5.6, 0, ceiling="trainmetal"),
    room("gangway", [-4, 42, 8, 20], "gangway", "plate", "#ffb04a", "gangway", 6.0, [[42, 0], [45, 0], [58.5, 3.2], [62, 3.2]], sky=True),
    room("hold", [-10, 63, 20, 21], "bulkhead", "deck", "#ffd8a0", "hold", 6.2, [[63, 3.2], [67, 3.2], [71.4, .8, "s"], [84, .8]], ceiling="hull", stairs="deck", nose="hazard"),
    room("engine", [-8, 85, 16, 16], "bulkhead", "plate", "#ffb060", "engineroom", 5.2, .8, ceiling="hull"),
    room("companion", [-4.5, 102, 9, 19], "bulkhead", "rubber", "#ffd8a0", "companionway", 4.6, [[102, .8], [105, .8], [110, 3.0, "s"], [113, 3.0], [118, 5.2, "s"], [121, 5.2]], ceiling="hull", nose="col:#d8a326"),
    room("deck", [-11, 122, 22, 25], "bulwark", "deck", "#ffd8a0", "shipdeck", 6.0, 5.2, sky=True)],
  doors=[door([0, 24.5], 4.0, "pier", 6.0, W), door([0, 41.5], 4.4, "market", 5.6, W, window=True), door([0, 62.5], 3.6, "gangway", 4.2, H), door([0, 84.5], 4.0, "hold", 6.2, H), door([0, 101.5], 3.6, "engine", 5.2, H), door([0, 121.5], 4.2, "companion", 4.6, H)],
  path=[[0, 0], [0, 147]],
  encounters=[
    fight("pier", 5.5, ["deckhand", "deckhand"], ["deckhand", "smuggler"]), fight("pier", 15, ["smuggler", "deckhand"], ["harpooner", "deckhand"]),
    fight("market", 28, ["harpooner", "deckhand"], ["smuggler", "smuggler", "deckhand"]),
    fight("gangway", 47, ["deckhand", "deckhand"], ["harpooner", "smuggler"]),
    fight("hold", 65, ["smuggler", "deckhand"], ["anchor", "deckhand"], ["harpooner", "harpooner"]),
    fight("engine", 88, ["harpooner", "smuggler"], ["anchor", "smuggler"]),
    fight("companion", 106, ["deckhand", "smuggler"], ["harpooner", "smuggler"]),
    fight("deck", 126, ["riptide"], boss=True, seal="companion")],
  items=[("rice", 4.6, 7), ("noodles", 4.8, 21.6), ("noodles", -2.6, 38.6), ("drink", 3.0, 39), ("noodles", -2.6, 60), ("medal", 8.6, 82.6), ("feast", -6.6, 76.4), ("noodles", 2.6, 99.4), ("noodles", -3.2, 111.6), ("feast", 3.2, 119.8), ("noodles", -8.6, 128), ("feast", 8.8, 136)],
  breaks=[["barrel", 3.4, 6.2], ["barrel", 4.2, 6.6], ["crate", -3.0, 8.9, 12], ["basket", 4.6, 13.4, 20], ["drum", 3.9, 18.2], ["crate", -4.9, 21.6, 30], ["sign", 2.9, 22.6, -15],
    ["basket", -3.6, 30.4, 15], ["basket", 3.6, 33.6, -20], ["barrel", -3.4, 36.8], ["table", 0, 32.6, 90], ["basket", 4.0, 27.2, 40],
    ["crate", -3.0, 44.2, 10], ["barrel", 3.0, 52.4], ["drum", -3.1, 58.8], ["crate", -4.0, 74.0, 15], ["crate", -3.2, 74.5, -10], ["barrel", 4.6, 73.8], ["barrel", 5.3, 74.4], ["drum", 0.4, 82.0], ["crate", 4.2, 65.2, 15],
    ["drum", -2.8, 87.2], ["drum", 2.9, 92.6], ["glass", -2.0, 97.6, 0], ["barrel", -6.4, 99.2], ["crate", 3.3, 103.6, 8], ["drum", 3.3, 111.8], ["barrel", -3.3, 119.6],
    ["crate", -8.6, 131.2, 20], ["crate", -8.0, 132.2, -12], ["barrel", 8.6, 130.6], ["drum", 8.2, 140.0], ["barrel", -4.2, 144.6], ["crate", 4.4, 144.8, 12]])

I = ["steel", "col:#5a6874", "rock"]; A = ["glow:#58d8ff", "col:#5a6874", "col:#74828f"]
stage(id="frost", name="Frost Ridge", number=7, boss="whiteout", boss_title="sleeper under the ice", backdrop="icepeaks", air="snow",
  intro="Something woke up in the ice lab. Climb the ridge and find it.", start=[0, 3.4, 0],
  theme=dict(sky="#070f28", horizon="#35528a", ambient="#9fb4dc", ambient_power=.5, fog="#3a5078", fog_density=.006, sun="#c4d8ff", sun_power=.45, sun_angle=[-42, 140]),
  rooms=[
    room("trail", [-7, 0, 14, 24], "icecliff", "snow", "#ffb060", "snowtrail", 5.0, [[0, 0], [6, 0], [18, 2.4], [24, 2.4]], sky=True, sides={"x+": "snowbank"}),
    room("airlock", [-4.5, 25, 9, 10], "lab", "rubber", "#cfeaff", "airlock", 4.2, 2.4, ceiling="col:#6a7784"),
    room("lab", [-9, 36, 18, 18], "lab", "terrazzo", "#dff2ff", "cryolab", 5.0, 2.4, ceiling="col:#6a7784"),
    room("core", [10, 38, 16, 14], "lab", "plate", "#8fe8ff", "reactor", 5.4, [[10, 2.4], [13, 2.4], [15.6, 1.2, "s"], [26, 1.2]], ceiling="col:#5a6672", axis="x", stairs="plate", nose="glow:#58d8ff"),
    room("cave", [13, 53, 12, 25], "icecave", "snow", "#8fd8ff", "icetunnel", 5.6, [[53, 1.2], [57, 1.2], [71, -2.4], [78, -2.4]], ceiling="ice"),
    room("lake", [7, 79, 24, 25], "snowbank", "ice", "#cfeaff", "frozenlake", 6.0, [[79, -2.4], [82, -2.4], [84.6, -3.1], [104, -3.1]], sky=True)],
  doors=[door([0, 24.5], 3.6, "trail", 5.2, I), door([0, 35.5], 3.6, "airlock", 4.9, A), door([9.5, 45], 4.2, "lab", 5.4, A, yaw=90, window=True), door([19, 52.5], 3.8, "core", 5.6, A), door([19, 78.5], 4.4, "cave", 5.4, ["ice", "ice", "ice"])],
  path=[[0, 0], [0, 45], [19, 45], [19, 104]],
  encounters=[
    fight("trail", 5.5, ["scout", "scout"], ["scout", "scout", "scout"]), fight("trail", 15, ["ranger", "scout"], ["stalker", "scout"]),
    fight("airlock", 27.5, ["ranger", "scout"]),
    fight("lab", 39, ["stalker", "scout"], ["ranger", "ranger"], ["sentinel"]),
    fight("core", 13, ["stalker", "ranger"], ["sentinel", "scout"], axis="x"),
    fight("cave", 58, ["stalker", "scout"], ["ranger", "stalker"]), fight("cave", 70, ["yeti", "scout"]),
    fight("lake", 83.5, ["whiteout"], boss=True, seal="cave")],
  items=[("rice", 4.4, 7.4), ("noodles", -4.6, 22), ("noodles", 3.2, 33.6), ("drink", -6.6, 51), ("feast", 7.2, 51.6), ("noodles", 24, 50), ("medal", 11.4, 39.4), ("noodles", 15.6, 62), ("feast", 22.6, 76), ("noodles", 9.6, 84), ("feast", 28.2, 86)],
  breaks=[["snowman", 3.4, 6.4], ["crate", -3.6, 9.6, 15], ["crate", 3.6, 15.6, -10], ["ice", 4.2, 20.4], ["snowman", -3.0, 21.4, 20], ["barrel", 4.9, 4.0],
    ["crate", -2.8, 33.6, 8], ["tube", -3.4, 38.4], ["tube", 3.4, 38.4], ["table", -2.6, 43.0, 90], ["table", 2.6, 47.6, 90], ["tube", -4.6, 48.4], ["glass", -2.4, 51.6, 0], ["tube", 5.0, 51.6], ["tube", 5.2, 42.0],
    ["tube", 12.0, 50.4], ["crate", 22.6, 50.2, 12], ["drum", 15.2, 39.6], ["tube", 23.4, 46.6], ["drum", 16.6, 50.6],
    ["ice", 21.6, 59.0], ["ice", 16.4, 65.4, 40], ["crate", 22.4, 68.4, 15], ["ice", 21.8, 73.6, 70], ["barrel", 15.4, 74.6],
    ["ice", 12.4, 86.4, 30], ["ice", 25.8, 86.0, 80], ["snowman", 27.6, 82.0], ["ice", 11.6, 93.0, 10], ["ice", 26.6, 93.6, 50]])

base = {e["id"]: e for f in ("blackgate", "blackline", "crimson") for e in json.load(open(f"data/enemies/{f}.json"))["enemies"]}
def foe(like, id, name, model, **k):
    e = json.loads(json.dumps(base[like])); e.setdefault("moves", like); e.pop("tint", None); e.pop("hide", None); e.update(id=id, name=name, model=model, **k); return e
json.dump({"enemies": [
  foe("brawler", "punk", "Neon Punk", "lucky", tint="#9ad8ff", bright=1.1, hp=30), foe("templeguard", "bouncer", "Club Bouncer", "badger", tint="#c9a8ff", height=1.94, hp=48), foe("duelist", "blade", "Neon Blade", "hollow", tint="#ff8ad0", bright=1.7, hp=42),
  foe("warden", "bruiser", "Velvet Rope", "guard", bright=1.8, tint="#d8a8ff", hp=125, moves="heavy"), foe("conductor", "fang", "Neon Fang", "anvil", tint="#8fd0ff", bright=1.15, height=1.88, hp=265)]}, open("data/enemies/neon.json", "w"), indent=1)
json.dump({"enemies": [
  foe("brawler", "stoker", "Stoker", "bore", hide=["Weapon"], tint="#ffb070", bright=2.3, hp=32), foe("templeguard", "slagger", "Slag Runner", "bore", hide=["Weapon"], tint="#ff5a3a", bright=2.6, hp=48), foe("adept", "welder", "Welder", "badger", tint="#ffc48a", bright=.95, hp=44),
  foe("railbreaker", "crusher", "Slag Crusher", "mech", tint="#ffb48a", hp=135), foe("abbot", "furnace", "Furnace King", "mech", tint="#ff8a5a", bright=1.25, height=2.3, radius=.52, hp=300, moves="granite", power=.85)]}, open("data/enemies/depths.json", "w"), indent=1)
json.dump({"enemies": [
  foe("brawler", "jadeguard", "Jade Guard", "dao", tint="#a8f0c8", hp=36, height=1.84), foe("duelist", "dancer", "Jade Dancer", "vesper", tint="#b8ffd8", bright=1.1, height=1.78, hp=40, power=.7), foe("adept", "monk", "Palace Monk", "inkwell", tint="#e8ffe8", bright=.95, height=1.8, hp=44, power=.68),
  foe("warden", "golem", "Jade Golem", "granite", tint="#8fe8b8", height=2.2, hp=130, power=.68), foe("drakus", "unbound", "Drakus Unbound", "drakus", tint="#b8ffcf", bright=2.0, height=2.1, hp=280, power=.85)]}, open("data/enemies/palace.json", "w"), indent=1)
json.dump({"enemies": [
  foe("brawler", "deckhand", "Deckhand", "lucky", tint="#8fb4d8", hp=33, height=1.8), foe("templeguard", "smuggler", "Smuggler", "badger", tint="#8fd8c8", hp=48, height=1.84, power=.74), foe("duelist", "harpooner", "Harpooner", "hollow", tint="#7fb8ff", bright=1.7, hp=44, height=1.84, power=.74),
  foe("warden", "anchor", "Anchor Man", "guard", tint="#8fb0c8", bright=1.8, height=2.18, hp=130, moves="heavy", power=.72), foe("conductor", "riptide", "Captain Riptide", "badger", tint="#6fe0d8", bright=1.15, height=2.12, radius=.46, hp=285, power=.88)]}, open("data/enemies/harbor.json", "w"), indent=1)
json.dump({"enemies": [
  foe("brawler", "scout", "Snow Scout", "bore", hide=["Weapon"], tint="#dff0ff", bright=3.0, hp=33, height=1.8), foe("templeguard", "ranger", "Ice Ranger", "dao", tint="#bfe0ff", bright=1.1, hp=48, height=1.86, power=.74), foe("adept", "stalker", "Frost Stalker", "anvil", tint="#9fd4ff", bright=1.1, hp=44, height=1.78, power=.72),
  foe("railbreaker", "sentinel", "Lab Sentinel", "mech", tint="#cfeaff", bright=1.2, hp=130, power=.85), foe("warden", "yeti", "Ridge Giant", "granite", tint="#dff4ff", bright=1.3, height=2.2, hp=130, power=.7), foe("abbot", "whiteout", "Whiteout", "hollow", tint="#cfeeff", bright=2.6, height=1.98, radius=.42, hp=290, moves="conductor", power=.88)]}, open("data/enemies/frost.json", "w"), indent=1)
