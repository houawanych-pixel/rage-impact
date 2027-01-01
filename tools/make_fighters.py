"""Writes data/characters and data/moves of the fighters added in v1.2:  python3 tools/make_fighters.py
   One line per move:  id | name | command | motion clip | start-up damage height [result] | extras
   Every motion is a real clip from the library. Easy strings are built from each fighter's own moves (see EASY)."""
import json, random, re
COMMON = {
 'stomp': "stomp | {stomp} | ground+4 | tm_axe | 20 15 low | ground=1 clip_hit=.75",
 'd1': "d1 | {d1} | d+1 | empi_low | 11 7 mid | crouching=1 ends=crouch evade=high,4,18",
}
F = {}
F['doorman'] = dict(name='The Doorman', model='doorman', style='Iron karate', about='One clean hit decides it. Crouch dash into the Steel Uppercut, or sweep the legs.', height=1.86, hp=134, walk=2.0, run=5.6, power=1.04, color='#d2453a', stance='kata_stance', win='idle_foldarms', stomp='Mind the Step', d1='Low Knock', moves="""
jab | Knock Once | 1 | punch_jab | 10 7 high
jab2 | Knock Twice | 1,2 | punch_cross | 10 11 high | from=jab
jab3 | Knock, Knock, Enter | 1,2,2 | box19 | 15 18 mid launch | from=jab2 launch=5.8,.4
jab11 | Double Knock | 1,1 | box07 | 11 8 high | from=jab
flash | Lightning Knock | 1,1,2 | heian_l | 13 22 mid knock | from=jab11 shake=.05
p2 | Straight Fist | 2 | kata_cross | 12 12 high
p21 | Straight Fist, Elbow | 2,1 | empi_l | 13 15 mid | from=p2
k3 | Lead Snap Kick | 3 | mae_geri_l | 15 16 mid
k4 | Lintel Kick | 4 | mawashi_r | 15 20 high | counter=spin
f2 | Hinge Breaker | f+2 | fighting_right_jab | 15 19 mid | lunge=.8 counter=crumple
f4 | Falling Beam | f+4 | tm_axe | 19 23 overhead slam | clip_hit=.55
df1 | Gate Elbow | df+1 | empi_r | 13 13 mid
df2 | Heart Knock | df+2 | box13 | 14 18 mid | counter=crumple
d3 | Shin Bolt | d+3 | f_kick_l_low | 16 10 low
d4 | Doormat Sweep | d+4 | kata_low | 18 14 low sweep
b1 | Turning Backfist | b+1 | tm_cape | 17 19 high | width=.6 counter=spin
b4 | Deadbolt Kick | b+4 | yoko_r | 17 23 mid knock
cd2 | Steel Uppercut | cd+2 | box27 | 11 25 mid launch | launch=7.2,.4 evade=high,1,14 big=1 shake=.07
cd1 | Falling Lintel | cd+1 | box22 | 16 25 overhead slam | shake=.06
cd4 | Whirling Low Gate | cd+4 | kata_sweep | 17 17 low sweep
ff3 | Kick It In | ff+3 | mae_geri_r | 16 27 mid knock | lunge=1.2 shake=.06
ws1 | Rising Elbow | ws+1 | box17 | 12 13 mid
ws2 | Twin Rams | ws+2 | box19 | 13 18 mid launch | launch=6.5,.4
ws4 | Rising Kick | ws+4 | f_kick_high | 12 15 mid
ss2 | Side Door | ss+2 | box03 | 14 18 mid | counter=crumple
u4 | Over the Rope | u+4 | spin_jump | 20 24 mid knock | hop=.4 travel=.15
p12 | Last Call | 1+2 | heian_r | 17 28 mid knock | big=1 shake=.08 sfx=heavy armor=5,17
""", throws='shoulder_throw Shown the Door;rock_slam Hard Floor;f+1+3 overturn Revolving Door', parry='Private Party|rev_throw')
F['kite'] = dict(name='Kite Meridian', model='kite', style='Wheel kung fu', about='Small, quick and hard to pin down. Spins, slips low and floats over attacks.', height=1.66, hp=116, walk=2.5, run=6.5, power=.93, color='#9fd0ff', stance='box_stance', win='victory', runclip='run_anime', stomp='Kite Landing', d1='Breeze Palm', moves="""
jab | Feather Palm | 1 | kata_jab | 10 6 high
jab2 | Two Feathers | 1,2 | kata_cross | 10 9 high | from=jab
jab3 | Two Feathers, Gale | 1,2,4 | tm_spinkick | 16 20 high knock | from=jab2 width=.6
p2 | Cloud Hand | 2 | empi_r | 12 10 mid
p21 | Cloud Hands | 2,1 | tm_cape | 15 14 high | from=p2 width=.6
p214 | Cloud Hands, Sweep | 2,1,4 | kata_low | 17 15 low sweep | from=p21
k3 | String Kick | 3 | tm_frontkick | 14 14 mid
k33 | String Kick, Crescent | 3,3 | mawashi_l | 14 15 high | from=k3
k4 | Tail Wind | 4 | tm_roundhouse | 14 17 high | counter=spin
k43 | Tail Wind, Whirl | 4,3 | kick_spin | 17 20 mid knock | from=k4 width=.6
f1 | Parting Clouds | f+1 | gedan | 12 12 mid | lunge=.7
f2 | Long Palm | f+2 | tm_palms | 15 18 mid knock | lunge=.8
f3 | Skipping Kick | f+3 | tm_sidekick | 14 16 mid
df1 | Under the Wind | df+1 | box13 | 12 11 mid | evade=high,3,16
df4 | Updraft | df+4 | kick_front | 15 16 mid launch | launch=6.3,.4
d3 | Low String | d+3 | f_kick_l_low | 14 9 low
d4 | Ground Wheel | d+4 | kata_sweep | 17 14 low sweep | evade=high,3,24
b1 | Turning Fan | b+1 | tm_cape | 16 17 high | width=.7 counter=spin
b3 | Backspin | b+3 | air_spin | 21 23 mid knock | width=.7 travel=.2
b4 | Loose String | b+4 | kick_side | 17 22 mid | counter=crumple
cd1 | Phoenix Rise | cd+1 | box19 | 13 18 mid launch | launch=6.6,.4 evade=high,1,16
cd4 | Long Ground Wheel | cd+4 | kata_low | 17 17 low sweep | evade=high,1,22
ff3 | Running Gale | ff+3 | tm_fly | 18 23 mid knock | hop=.5 lunge=1.1
ff4 | Typhoon Step | ff+4 | jump_spin | 20 23 high knock | hop=.25 lunge=.8 width=.7
ws4 | Lifting Breeze | ws+4 | f_kick_high | 12 15 mid launch | launch=6.1,.4
ss4 | Crosswind | ss+4 | kick_spin | 17 19 high knock | width=.65
u3 | Kite Hop | u+3 | f_kick_l | 15 15 mid launch | hop=.45 launch=6.1,.4
u4 | Tornado | u+4 | tm_tornado | 21 23 mid knock | hop=.6 width=.7
p12 | Eye of the Storm | 1+2 | tm_palms | 16 24 mid knock | width=.6 big=1 shake=.06 sfx=heavy
""", throws='whirl_toss Pinwheel;leg_reap Cut String;f+1+3 overturn Cartwheel Drop', parry='Calm Air|leg_reap')
F['cinder'] = dict(name='Cinder Vale', model='cinder', style='Capoeira', about='Never stands still. Low wheels, spinning heels and kicks from every side.', height=1.74, hp=122, walk=2.3, run=6.2, power=.97, color='#ff7a33', stance='box_stance2', win='victory', stomp='Ember Drop', d1='Floor Touch', moves="""
jab | Spark | 1 | box05 | 10 6 high
jab2 | Spark, Flare | 1,2 | tm_cape | 15 14 high | from=jab width=.55
p2 | Back of the Hand | 2 | heian_r | 13 12 mid
p24 | Hand, Wheel | 2,4 | kick_spin | 17 20 high knock | from=p2 width=.6
k3 | Blessing Kick | 3 | tm_frontkick | 14 15 mid
k34 | Blessing, Crescent | 3,4 | mawashi_r | 15 16 high | from=k3
k344 | Blessing, Crescent, Wheel | 3,4,4 | air_spin | 20 22 mid knock | from=k34 width=.7 travel=.2
k4 | Half Moon | 4 | mawashi_r2 | 14 17 high | width=.5 counter=spin
k43 | Half Moon, Low Tail | 4,3 | kata_low | 16 14 low | from=k4
k434 | Half Moon, Tail, Rise | 4,3,4 | f_kick_high | 14 18 mid launch | from=k43 launch=6,.4
f3 | Hammer Heel | f+3 | tm_axe | 18 21 overhead | clip_hit=.55
f4 | Burning Wheel | f+4 | tm_spinkick | 17 20 high knock | width=.65 lunge=.7
f2 | Coal Punch | f+2 | box14 | 14 16 mid | lunge=.7
df3 | Kindling Kick | df+3 | kick_front | 15 16 mid launch | launch=6.3,.4
df4 | Side Ember | df+4 | kick_side | 14 16 mid
d3 | Ash Trail | d+3 | f_kick_l_low | 15 10 low
d34 | Ash Trail, Wheel | d+3,4 | kata_sweep | 16 15 low sweep | from=d3
d4 | Ring of Fire | d+4 | kata_sweep | 17 15 low sweep | evade=high,2,26 width=.6
b3 | Turning Heel | b+3 | kick_spin | 18 24 high knock | width=.7
b4 | Scorpion Tail | b+4 | tm_highkick | 16 20 high | counter=crumple
cd3 | Rising Flame | cd+3 | air_spin | 20 23 mid launch | launch=7.2,.3 width=.6 travel=.2
cd4 | Sliding Ash | cd+4 | kata_low | 17 17 low sweep | evade=high,1,20
ff4 | Comet Wheel | ff+4 | jump_spin | 20 25 high knock | hop=.25 lunge=.8 width=.7
ws4 | Flare Up | ws+4 | f_kick_high | 13 17 mid launch | launch=6.4,.4
ss3 | Smoke Ring | ss+3 | mawashi_l | 15 19 high | width=.6 counter=spin
u4 | Wildfire | u+4 | tm_tornado | 21 24 mid knock | hop=.6 width=.7
k34p | Firestorm | 3+4 | spin_jump | 21 29 mid knock | width=.8 hop=.2 shake=.06 big=1 travel=.15
""", throws='leg_reap Burned Out;whirl_toss Spinning Coal;f+1+3 knee_clinch Hot Knees', parry='Slip the Heat|leg_reap')
F['copper'] = dict(name='Copperline', model='copper', style='Power kickboxing', about='Armoured and heavy handed. Walks through a hit to land one that ends it.', height=1.82, hp=146, walk=1.9, run=5.2, power=1.09, radius=.42, color='#f08a30', stance='box_stance2', win='victory_fist_pump', stomp='Pressure Test', d1='Low Rivet', moves="""
jab | Rivet | 1 | box05 | 10 8 high
jab2 | Two Rivets | 1,2 | box09 | 11 12 high | from=jab
jab23 | Rivets, Body | 1,2,1 | box13 | 13 14 mid | from=jab2
jab234 | Assembly Line | 1,2,1,4 | mma_kick3 | 17 22 high knock | from=jab23
p2 | Press Punch | 2 | box20 | 12 14 high
p21 | Press, Backfist | 2,1 | tm_cape | 16 17 high | from=p2 width=.55
k3 | Piston Knee | 3 | tm_knee | 14 16 mid | travel=.3
k4 | Girder Kick | 4 | mma_kick3 | 16 20 high | counter=spin
f1 | Rolling Hook | f+1 | box17 | 13 15 mid | lunge=.65
f12 | Rolling Hooks | f+1,2 | box16 | 13 16 high | from=f1
f2 | Wrecking Ball | f+2 | box22 | 17 26 high knock | lunge=.7 shake=.06 counter=crumple
f3 | Boiler Kick | f+3 | mma_mid | 15 17 mid
f4 | Ram Kick | f+4 | kick_front | 17 22 mid knock
df1 | Gut Weld | df+1 | box13 | 13 13 mid | counter=crumple
df2 | Crane Lift | df+2 | box27 | 15 20 mid launch | launch=6.9,.4
d3 | Pipe Cutter | d+3 | mma_low | 16 12 low
d4 | Floor Saw | d+4 | kata_low | 19 15 low sweep
b2 | Spinning Spanner | b+2 | tm_cape | 17 22 high | width=.65 counter=spin
b4 | Blowout Kick | b+4 | yoko_l | 17 24 mid knock
ff2 | Full Steam Punch | ff+2 | mma_punch | 16 29 mid knock | lunge=1.1 shake=.08 big=1 armor=5,16
ff4 | Freight Kick | ff+4 | kick_front | 17 26 mid knock | lunge=1.2
cd2 | Overload | cd+2 | box19 | 13 24 mid launch | launch=7,.4 evade=high,1,12 big=1
ws2 | Steam Uppercut | ws+2 | box27 | 14 19 mid launch | launch=6.7,.4
ws1 | Short Hook | ws+1 | box10 | 12 14 mid
ss2 | Side Hammer | ss+2 | box18 | 14 20 high | counter=crumple
u4 | Falling Girder | u+4 | tm_axe | 20 23 overhead slam | hop=.3 clip_hit=.55
p12 | Burst Valve | 1+2 | mma_punch | 24 36 mid knock | armor=6,24 shake=.12 big=1 sfx=heavy lunge=.8
""", throws='clinch_pound Hammer and Anvil;powerbomb Scrap Press;f+1+3 suplex Crane Drop', parry='Armour Plate|clinch_pound')
F['halo'] = dict(name='Halo Drive', model='halo', style='Speed taekwondo', about='Kick after kick after kick. Changes feet and never lets them breathe.', height=1.72, hp=118, walk=2.4, run=6.8, power=.95, color='#b06cff', stance='box_stance', win='cheer_two_arms', runclip='run_anime', stomp='Hard Brake', d1='Low Gear', moves="""
jab | First Gear | 1 | fighting_left_jab | 10 6 high
jab2 | Second Gear | 1,2 | fighting_right_jab | 10 9 high | from=jab
jab23 | Third Gear | 1,2,3 | tm_highkick | 14 17 high | from=jab2
jab234 | Top Gear | 1,2,3,4 | tm_spinkick | 16 21 high knock | from=jab23 width=.6
p2 | Straight Line | 2 | kata_cross | 12 11 high
k3 | Ignition Kick | 3 | kick_roundhouse | 13 14 high
k33 | Double Ignition | 3,3 | tm_sidekick | 13 14 mid | from=k3
k333 | Triple Ignition | 3,3,3 | mawashi_l | 14 16 high | from=k33
k3334 | Overdrive | 3,3,3,4 | kick_spin | 17 23 high knock | from=k333 width=.65
k4 | Exhaust Kick | 4 | tm_roundhouse | 14 18 high | counter=spin
k43 | Exhaust, Hook | 4,3 | tm_spinkick | 16 19 high knock | from=k4 width=.6
f3 | Bumper | f+3 | tm_frontkick | 14 15 mid
f2 | Headlight | f+2 | heian_r | 14 17 mid | lunge=.8
f34 | Bumper, Axe | f+3,4 | tm_axe | 18 20 overhead slam | from=f3 clip_hit=.55
f4 | Long Haul | f+4 | yoko_l2 | 16 20 mid knock
df3 | Ramp Kick | df+3 | kick_front | 15 16 mid launch | launch=6.4,.4
df4 | Turn Signal | df+4 | yoko_l | 13 14 mid
d3 | Flat Tyre | d+3 | f_kick_l_low | 14 9 low
d34 | Flat Tyre, High Beam | d+3,4 | mawashi_r | 16 19 high spin | from=d3
d4 | Skid | d+4 | kata_low | 18 14 low sweep
b3 | Reverse Heel | b+3 | kick_side | 16 21 mid | counter=crumple
b4 | Full Turn | b+4 | kick_spin | 19 25 high knock | width=.7
ff3 | Flying Start | ff+3 | tm_fly | 17 26 mid knock | hop=.5 lunge=1.2 shake=.05
ff4 | Slingshot | ff+4 | jump_spin | 19 24 high knock | hop=.25 lunge=.9 width=.7
cd4 | Undercarriage | cd+4 | kata_sweep | 17 17 low sweep
cd3 | Launch Control | cd+3 | f_kick_high | 14 19 mid launch | launch=6.9,.4
ws4 | Hill Climb | ws+4 | f_kick_high | 12 16 mid launch | launch=6.2,.4
ss4 | Lane Change | ss+4 | yoko_r | 15 20 mid knock
u4 | Barrel Roll | u+4 | tm_tornado | 20 24 mid knock | hop=.6 width=.7
k34p | Redline | 3+4 | air_spin | 22 30 mid knock | width=.8 hop=.2 shake=.06 big=1 travel=.2
""", throws='knee_clinch Pile Up;whirl_toss Spin Out;f+1+3 shoulder_throw Overtake', parry='Blind Spot|leg_reap')
F['mercuria'] = dict(name='Mercuria', model='mercuria', style='Silent arts', about='Quiet, precise and mean up close. Chain throws, low cuts and fast palms.', height=1.74, hp=120, walk=2.3, run=6.1, power=.98, color='#ef3340', stance='fighting_idle', win='insult', stomp='Quiet Heel', d1='Hidden Hand', moves="""
jab | Needle | 1 | punch_jab | 10 7 high
jab2 | Needle, Thread | 1,2 | punch_cross | 10 10 high | from=jab
jab23 | Needle, Thread, Cut | 1,2,3 | f_kick_l_low | 15 12 low | from=jab2
jab24 | Needle, Thread, Knot | 1,2,4 | tm_highkick | 15 19 high knock | from=jab2
p2 | Silver Palm | 2 | empi_r | 12 11 mid
p21 | Two Silver Palms | 2,1 | empi_l | 12 13 mid | from=p2
p211 | Silver Burst | 2,1,2 | tm_palms | 16 20 mid knock | from=p21
k3 | Stiletto | 3 | tm_sidekick | 14 16 mid
k4 | Scissor Kick | 4 | kick_roundhouse | 14 17 high | counter=spin
k43 | Scissors, Spike | 4,3 | tm_axe | 18 20 overhead slam | from=k4 clip_hit=.55
f1 | Collar Strike | f+1 | gedan | 12 12 mid | lunge=.7
f2 | Ivory Cutter | f+2 | heian_r | 14 18 mid knock | lunge=.8
f4 | Silent Heel | f+4 | yoko_r | 16 20 mid knock
df2 | Chin Check | df+2 | box19 | 14 16 mid launch | launch=6.4,.4
df3 | Ribbon Kick | df+3 | f_kick_l | 13 14 mid
d3 | Ankle Cut | d+3 | f_kick_l_low | 14 10 low
d4 | Creeping Sweep | d+4 | kata_low | 17 15 low sweep | evade=high,3,22
b1 | Turned Back | b+1 | tm_cape | 16 18 high | width=.6 counter=spin
b4 | Black Widow Heel | b+4 | kick_spin | 18 23 high knock | width=.65
cd1 | Divine Point | cd+1 | tm_thrust | 15 23 mid knock | shake=.05 big=1
cd3 | Slicing Leg | cd+3 | f_kick_high | 14 18 mid launch | launch=6.7,.4
cd4 | Creeping Snake | cd+4 | kata_sweep | 16 16 low sweep | evade=high,1,20
ff3 | Spike Combo | ff+3 | tm_fly | 18 23 mid knock | hop=.45 lunge=1.1
ws2 | Rising Point | ws+2 | box27 | 13 16 mid launch | launch=6.3,.4
ss1 | Side Needle | ss+1 | box25 | 12 15 mid | counter=crumple
u4 | Somersault Heel | u+4 | spin_jump | 20 23 mid knock | hop=.4 travel=.15
p12 | Blue Silence | 1+2 | two_hand_blast | 18 27 mid knock | big=1 shake=.08 sfx=heavy clip_hit=.5 limb=RP reach=1.0
""", throws='shoulder_throw Quiet Exit>leg_reap>suplex;suplex Lights Out;f+1+3 takedown Crab Trap;d+1+3 takedown Floor Work;b+1+3 knee_clinch Last Word', parry='Wrist Catch|shoulder_throw')
F['nettle'] = dict(name='Nettle', model='nettle', style='Forest dance', about='Long legs and light feet. Keeps you at the end of her kicks.', height=1.76, hp=120, walk=2.3, run=6.3, power=.96, color='#8fd34a', stance='box_stance', win='victory', stomp='Thorn Step', d1='Root Tap', moves="""
jab | Leaf Hand | 1 | kata_jab | 10 6 high
jab2 | Leaf, Thorn | 1,2 | box03 | 11 10 high | from=jab
jab24 | Leaf, Thorn, Branch | 1,2,4 | yoko_r | 16 19 mid knock | from=jab2
p2 | Thorn Palm | 2 | heian_r | 13 12 mid
p23 | Thorn, Petal | 2,3 | mawashi_l | 14 16 high | from=p2
k3 | Petal Kick | 3 | mae_geri_l | 14 15 mid
k34 | Petal, Bloom | 3,4 | tm_highkick | 15 18 high | from=k3
k343 | Full Bloom | 3,4,3 | jump_spin | 19 22 high knock | from=k34 width=.65
k4 | Willow Kick | 4 | mawashi_r2 | 15 18 high | counter=spin
f3 | Long Branch | f+3 | yoko_l2 | 15 18 mid | push=.6
f4 | Falling Oak | f+4 | tm_axe | 18 22 overhead slam | clip_hit=.55
f2 | Bramble | f+2 | box14 | 14 15 mid | lunge=.7
df3 | Spring Shoot | df+3 | kick_front | 15 16 mid launch | launch=6.5,.4
df4 | Reed Kick | df+4 | tm_sidekick | 13 14 mid
d3 | Creeper | d+3 | f_kick_l_low | 14 9 low
d33 | Creeper, Vine | d+3,3 | kata_low | 15 13 low sweep | from=d3
d4 | Ivy Sweep | d+4 | kata_sweep | 17 14 low sweep
b1 | Wreath | b+1 | tm_cape | 16 17 high | width=.65 counter=spin
b3 | Autumn Turn | b+3 | kick_spin | 18 23 high knock | width=.7
b4 | Antler Kick | b+4 | kick_side | 15 20 mid | counter=crumple
cd3 | Wild Rose | cd+3 | f_kick_high | 14 19 mid launch | launch=7,.4
cd4 | Undergrowth | cd+4 | kata_low | 17 17 low sweep | evade=high,1,20
ff3 | Leaping Deer | ff+3 | tm_fly | 17 25 mid knock | hop=.55 lunge=1.2
ff4 | Seed Spin | ff+4 | spin_jump | 20 25 mid knock | hop=.35 lunge=1.1 travel=.15
ws3 | Sprout | ws+3 | f_kick_l | 12 14 mid
ws4 | Sapling | ws+4 | f_kick_high | 13 17 mid launch | launch=6.3,.4
ss4 | Side Branch | ss+4 | kick_roundhouse | 15 19 mid knock | width=.6
u4 | Maple Seed | u+4 | tm_tornado | 21 24 mid knock | hop=.6 width=.7
k34p | Forest Crown | 3+4 | air_spin | 22 29 mid knock | width=.8 hop=.2 shake=.06 big=1 travel=.2
""", throws='leg_reap Tangled Roots;whirl_toss Windfall;f+1+3 shoulder_throw Uproot', parry='Bend, Not Break|leg_reap')
F['vesper'] = dict(name='Vesper Cole', model='vesper', style='Savate', about='A gentleman with very fast feet. Long strings and a sharp heel.', height=1.82, hp=126, walk=2.2, run=6.0, power=1.0, color='#8d63d8', stance='box_stance2', win='idle_foldarms', stomp='Polished Shoe', d1='Low Bow', moves="""
jab | Calling Card | 1 | box05 | 10 7 high
jab2 | Card, Cane | 1,2 | box09 | 11 11 high | from=jab
jab24 | Card, Cane, Coat Tail | 1,2,4 | tm_spinkick | 16 20 high knock | from=jab2 width=.6
p2 | Velvet Glove | 2 | box03 | 12 12 high
p22 | Velvet Backhand | 2,2 | tm_cape | 15 16 high | from=p2 width=.6
k3 | Quick Whip | 3 | kick_roundhouse | 13 13 high
k33 | Quick Whips | 3,3 | tm_highkick | 13 13 high | from=k3
k333 | Three Whips | 3,3,3 | mawashi_l | 13 14 high | from=k33
k3334 | Curtain Call | 3,3,3,4 | tm_spinkick | 16 22 high knock | from=k333 width=.6
k4 | Silver Heel | 4 | mawashi_r | 15 19 high | counter=spin
f2 | Firm Handshake | f+2 | fighting_right_jab | 14 18 mid | lunge=.8 counter=crumple
f3 | Front Step | f+3 | tm_frontkick | 14 15 mid
f4 | Top Hat | f+4 | tm_axe | 18 22 overhead slam | clip_hit=.55
df1 | Short Elbow | df+1 | empi_l | 13 12 mid
df2 | Chin Up | df+2 | box19 | 15 16 mid launch | launch=6.4,.4
df4 | Stage Kick | df+4 | tm_sidekick | 13 14 mid
d3 | Shoe Shine | d+3 | f_kick_l_low | 14 10 low
d34 | Shoe Shine, Encore | d+3,4 | f_kick_high | 15 17 mid launch | from=d3 launch=6,.4
d4 | Trapdoor | d+4 | kata_low | 18 14 low sweep
b3 | Turning Point | b+3 | kick_side | 16 21 mid | counter=crumple
b4 | Coat Tail Spin | b+4 | kick_spin | 18 24 high knock | width=.7
ff3 | Grand Entrance | ff+3 | tm_fly | 18 25 mid knock | hop=.5 lunge=1.1
ff2 | Sharp Word | ff+2 | mma_punch | 14 22 mid knock | lunge=.95
cd3 | Rising Star | cd+3 | f_kick_high | 14 19 mid launch | launch=6.9,.4
cd4 | Slide Exit | cd+4 | kata_low | 17 17 low sweep
ws4 | Standing Ovation | ws+4 | f_kick_l | 12 15 mid
ss4 | Side Stage | ss+4 | yoko_r | 15 19 mid knock
u4 | Final Bow | u+4 | spin_jump | 20 25 mid knock | hop=.4 travel=.15
p12 | Showstopper | 1+2 | tm_palms | 17 26 mid knock | big=1 shake=.07 sfx=heavy
""", throws='shoulder_throw After You;knee_clinch Waltz;f+1+3 overturn Ballroom Drop', parry='Pardon Me|slip_counter')
F['anvil'] = dict(name='Princess Anvil', model='anvil', style='Muay Thai', about='Knees, elbows and no mercy in the clinch.', height=1.78, hp=132, walk=2.1, run=5.8, power=1.03, color='#ff4b4b', stance='box_stance2', win='victory_fist_pump', stomp='Royal Heel', d1='Low Elbow', moves="""
jab | Royal Jab | 1 | box05 | 10 7 high
jab2 | Jab, Cross | 1,2 | box09 | 10 11 high | from=jab
jab21 | Jab, Cross, Elbow | 1,2,1 | empi_l | 13 15 mid | from=jab2
jab213 | Crown Breaker | 1,2,1,3 | tm_knee | 15 20 mid launch | from=jab21 launch=5.8,.4 travel=.3
p2 | Elbow Chop | 2 | empi_r | 12 13 mid
p21 | Double Elbow | 2,1 | empi_l | 12 15 mid | from=p2
p212 | Turning Elbow | 2,1,2 | tm_cape | 16 20 high spin | from=p21 width=.6
k3 | Spear Knee | 3 | tm_knee | 14 17 mid | travel=.3
k4 | Iron Shin | 4 | mma_kick3 | 15 20 high | counter=spin
k44 | Iron Shins | 4,4 | mawashi_r2 | 16 20 high knock | from=k4
f2 | Court Hook | f+2 | box17 | 14 17 mid | lunge=.7
f3 | Gate Push | f+3 | mae_geri_l | 14 15 mid | push=.6
f4 | Anvil Kick | f+4 | mma_kick2 | 17 22 mid knock
df1 | Body Elbow | df+1 | box13 | 13 13 mid | counter=crumple
df2 | Rising Elbow | df+2 | box19 | 15 17 mid launch | launch=6.5,.4
d3 | Leg Chop | d+3 | mma_low | 15 12 low
d34 | Leg Chop, Iron Shin | d+3,4 | mma_kick3 | 16 19 high spin | from=d3
d4 | Skirt Sweep | d+4 | kata_low | 18 14 low sweep
b1 | Spinning Elbow | b+1 | tm_cape | 15 20 high | width=.55 counter=spin
b4 | Turning Shin | b+4 | kick_spin | 18 24 high knock | width=.65
cd3 | Tiger Knee | cd+3 | tm_knee | 14 23 mid launch | launch=6.9,.4 big=1 travel=.4 evade=high,1,12
cd4 | Low Crown | cd+4 | kata_sweep | 17 16 low sweep
ff3 | Flying Knee | ff+3 | tm_knee | 16 26 mid knock | hop=.4 lunge=1.3 travel=.5 shake=.05
ff4 | Charging Shin | ff+4 | tm_fly | 18 25 mid knock | hop=.4 lunge=1.1
ws2 | Rising Hook | ws+2 | box27 | 13 17 mid launch | launch=6.4,.4
ss2 | Side Elbow | ss+2 | box18 | 13 18 high | counter=crumple
u4 | Falling Shin | u+4 | tm_axe | 20 22 overhead slam | hop=.3 clip_hit=.55
p12 | Hammer of the House | 1+2 | tm_palms | 17 27 mid knock | big=1 shake=.08 sfx=heavy armor=5,17
""", throws='knee_clinch Royal Clinch;clinch_pound House Rules;f+1+3 shoulder_throw Thrown Out of Court', parry='Shin Check|knee_clinch')

num = lambda v: int(v) if re.fullmatch(r'-?\d+', v) else float(v) if re.fullmatch(r'-?\d*\.\d+', v) else v
def row(t):
    p = [x.strip() for x in t.split('|')]; s, d, h, *r = p[4].split(); s, d = int(s), int(d); kick = not re.search(r'box|punch|jab|empi|gedan|heian|kata_(jab|cross)|palms|cape|thrust|blast', p[3]); low = h == 'low'; end = bool(r)
    m = dict(id=p[0], name=p[1], input=p[2], clip=p[3], startup=s, damage=d, height=h, on_hit=0 if end else (1 if low else 6 if d < 18 else 8), on_block=(-15 if r == ['sweep'] else -12) if low else -9 if r in (['launch'], ['slam']) else -8 if kick or d > 18 else -2, recovery=min(34, 13 + d // 2 + (4 if kick else 3) + (3 if low else 0)), speed=1.9 if kick else 1.7)
    if r: m['result'] = r[0]
    for kv in (p[5].split() if len(p) > 5 else []):
        k, v = kv.split('=')
        if k == 'evade': a = v.split(','); m[k] = [a[0], int(a[1]), int(a[2])]
        elif k in ('launch', 'armor'): m[k] = [num(x) for x in v.split(',')]
        elif k in ('ground', 'big', 'crouching'): m[k] = True
        else: m[k] = num(v)
    return m
def easy(c, M):
    """One string per button and direction: 3, 5 or 10 hits, starts with the move that button and direction give, ends with a big one."""
    R = random.Random(c); by = {m['input']: m for m in M}; solo = [m for m in M if 'grapple' not in m and 'parry' not in m and not m.get('ground')]; d_ = lambda m: m['input'].split('+')[0] if '+' in m['input'].split(',')[0] else 'n'
    near = [m['id'] for m in solo if m['damage'] <= 17 and m['startup'] <= 15 and 'hop' not in m and m['height'] in ('mid', 'high') and not m.get('crouching')]; lows = [m['id'] for m in solo if m['id'] in ('d3', 'd1')]
    ends = [m['id'] for m in solo if m.get('result') in ('knock', 'slam') and m['startup'] <= 20 and not m.get('armor')]; btn = lambda m: m['input'].split(',')[-1][-1]; kick = {m['id'] for m in solo if btn(m) in '34'}; out = {}
    first = lambda k: next((by[i]['id'] for i in ({'n': k[1], 'f': 'f+' + k[1], 'b': 'b+' + k[1], 'd': 'd+' + k[1], 'x': 'cd+' + k[1]}[k[0]], 'df+' + k[1], k[1]) if i in by and not (k[0] != 'x' and by[i].get('result') in ('slam',))), None)
    used = []
    for k, n in dict(n1=5, n2=10, n3=3, n4=5, f1=3, f2=5, f3=3, f4=5, b1=3, b2=3, b3=5, b4=3, d1=5, d2=3, d3=3, d4=5, x1=5, x2=3, x3=3, x4=5).items():
        if k[0] == 'x' and 'cd+' + k[1] not in by: continue
        s = [first(k)]; nat = [m for m in solo if m.get('from') == s[0]]      # the fighter's own follow-up first
        if nat and n >= 5 and not nat[0].get('result'): s.append(nat[0]['id'])
        while len(s) < n - 1:
            want = k[1] in '34'; pool = [x for x in near if x not in s[-3:] and by_id[x].get('clip') != by_id[s[-1]].get('clip')]; same = [x for x in pool if (x in kick) == (want if R.random() < .7 else not want)]
            s.append(lows[0] if lows and len(s) in (4, 7) and lows[0] not in s else R.choice(same or pool))
        e = [x for x in ends if x not in used[-4:] and by_id[x]['clip'] != by_id[s[-1]]['clip']]; want = [x for x in e if (x in kick) == (k[1] in '34')]; z = R.choice(want or e); used.append(z); out[k] = s + [z]
    out['h2'] = out['f2']; out['h4'] = out['b4'] if len(out['b4']) == 3 else out['n4']; return out
SWAP = json.load(open('tools/easy_swaps.json')) if __import__('os').path.exists('tools/easy_swaps.json') else {}
for c, f in F.items():
    M = [row(l) for l in f['moves'].strip().split('\n')]; M += [row(COMMON[k].format(**f)) for k in ('d1', 'stomp')]
    for i, t in enumerate(f['throws'].split(';')):
        q = t.split(' ', 1); inp = ['1+3', '2+4'][i] if i < 2 else q[0]; g, n = q if i < 2 else q[1].split(' ', 1); n, *ch = n.split('>')
        m = dict(id=f'throw{i+1}', name=n, input=inp, clip='tm_palms', startup=12, damage=0, height='throw', on_hit=0, on_block=0, recovery=26, category='throw', grapple=g, range=1.45 if i < 2 else 1.65)
        if g == 'takedown' and inp.startswith('d'): m['catch_low'] = True
        if ch: m['chain'] = ch
        M.append(m)
    n, g = f['parry'].split('|'); M.append(dict(id='counter', name=n + ' (reversal)', input='b+1+2', clip='sword_block', startup=4, damage=0, height='mid', on_hit=0, on_block=0, recovery=34, category='parry', parry=[3, 20, g], clip_hit=.4, clip_start=.1, speed=1.0, reach=.01, active=1))
    by_id = {m['id']: m for m in M}; assert len(by_id) == len(M) and len({m['input'] for m in M}) == len(M), c
    for m in M: assert 'from' not in m or m['from'] in by_id, m
    ch3 = [m for m in M if 'from' in m and by_id[m['from']].get('from')]; la = [m for m in M if m.get('result') == 'launch' and 'from' not in m and not m['input'].startswith('u')]
    chain = lambda m: (chain(by_id[m['from']]) if 'from' in m else []) + [m['id']]; cmb = []
    for m in [m for m in M if 'from' in m and not any(x.get('from') == m['id'] for x in M)][:3]: cmb.append(dict(name=m['name'], level=1, steps=chain(m), tip='Press the next button early. It waits for you.' if not cmb else ''))
    for i, m in enumerate(la[:4]): cmb.append(dict(name=m['name'] + ' juggle', level=2 if i < 2 else 3, steps=[m['id']] + chain(by_id[['jab2', 'p21' if 'p21' in by_id else 'jab2'][i % 2]]), tip='It sends them up. Hit them again before they land.' if i == 0 else ''))
    json.dump(dict(character=c, moves=M, combos=cmb), open(f'data/moves/{c}.json', 'w'), indent=1)
    d = {k: f[k] for k in ('name', 'model', 'style', 'about', 'height', 'hp', 'walk', 'run', 'power', 'radius', 'color') if k in f}; an = dict(stance=f['stance'], idle='idle_a', win=f['win']); 
    if 'runclip' in f: an['run'] = f['runclip']
    ez = easy(c, M); ez.update(SWAP.get(c, {})); json.dump(dict(id=c, **d, anims=an, easy=ez), open(f'data/characters/{c}.json', 'w'), indent=1, ensure_ascii=False); print(c, len(M), 'moves', len(ez), 'strings')
