# Machines: how to use them
Metres. The front of every model is **+Z**, its left side is **+X**, up is Y. Place, heading and bank come from the node transform. All models change between a near and a far body by themselves (`detail`: 0 automatic, 1 far, 2 near).

## Giant (`machines/giant.tscn`, class `Giant`, group "giant")
| Property | Meaning |
|---|---|
| `beat` 0..1, `beat_rate` | place in the wing beat (0.05 = wings low, 0.55 = wings high), beats per second (calm 0.10 to 0.16). `beat_rate = 0`: drive `beat` yourself |
| `power` 0..1 | size of the beat, 0 = gliding |
| `turn`, `dive` -1..1 | body bends: 1 = to its left, 1 = nose down. `bank_in_turn` = own roll in radians (0 if you bank the node) |
| `fins_open` 0..1 | head fins: rolled in like horns .. wide open |
| `glow` 0..1, `call_light(strength)` | lines of light; one wave of light from the heart to the wing tips |
| `eye_open` 0..1, `look_at_player`, `look_target`, `pupil`, `blink` | the eyes. Calm look: `eye_open` 0.92 |
| `in_water` 0..1, `water_color`, `water_view` | own haze and moving light, only if the water shader does not do it. 0 when it is behind the ocean surface that already colours it |
| `wet` | shine of the skin in the air |
Read: `eye_l`, `eye_r`, `tip_l`, `tip_r`, `brow`, `mouth`, `tail_tip` (world), `bend(p)` = world place of any point of the resting body. `snap()` = jump to the wanted state (after a cut). All other changes are soft.
Resting body: 60 m wide, nose at z = 11, head fins to z = 16.5, tail to z = -38, back at y = 3.4, belly at y = -2.7. Eye 1 m wide at (+-5.0, 0.5, 7.75).

## Gull (`machines/gull.tscn`, class `Gull`, group "gull")
`bank` -1..1, `pitch` -1..1 (1 = flies forward), `warning` 0..1 (eye, muzzle and wing lights), `broken` 0..1 (up to 0.3 soot and shaking, then the parts fly away, at 1 nothing is left), `impulse` (way of the parts), `fan_speed`, `hover`, `wet`. Read: `muzzle`, `eye`.

## Rider (`machines/rider.tscn`, class `RiderSki`, group "rider_ski")
`steer` -1..1, `throttle`, `light`, `warning` (lights flash before it rams), `broken`, `wet`, `beams` (two real light cones). y = 0 is the water line. `mark` is a dictionary of Marker3D: hand_l, hand_r (turn with the bar), foot_l, foot_r, seat, look, spray_bow_l/r, spray_side_l/r, jet.

## Hound (`machines/hound.tscn`, class `Hound`, group "hound")
All angles in radians, in the space of the boat. `turret_yaw` (-2.6..2.6, > 0 = to its left), `turret_pitch` (-0.16..0.7), or `aim_at(world_point)`. `warning` 0..1 (ring under the turret, gun sight), `recoil` 0..1 (barrel back), `engine_open` 0..1 (doors open, the heart glows: Marker3D `core` = place to hit, about 1.1 m), `searchlight` 0..1 with `search_yaw`, `search_pitch` or `search_at(world_point)`, `search_shadow` (real shadows, costs more), `light`, `steer`, `throttle`, `broken` 0..1, `wet`. y = 0 is the water line.
`mark`: muzzle (its +Z = way of the shot), core, lamp, smoke_1..4, spray_bow_l/r, spray_side_l/r, jet_l/r.

## Harvester (`machines/harvester.tscn`, class `Harvester`, group "harvester")
Mouth at +Z (z = 88), stern z = -88, y = 0 = water line. `lights` 0..1, `mouth_open` 0..1 (jaw and side jaws), `suck` 0..1 (rings turn, light runs, throat burns brighter), `broken` 0..1 (lights go out in sections, it leans and sinks, cranes fall), `real_lights` (four real lamps, only nearer than 250 m).
The way through, all in world space, d = metres from the mouth: `tunnel_length` (176), `tunnel_point(d)` (on the calm water line), `tunnel_dir(d)`, `tunnel_half_width(d)`, `tunnel_height(d)` (free space: ribs and ring blades are taken off).
`falls`: Marker3D where water falls (meta "width" in metres along the ship; -1 = end of a drinking pipe in the water). `smoke`: tops of the organ pipes. The far body is used beyond `far_distance`; its lamps keep a smallest size, so they stay calm on the horizon.

## Tide glove (`machines/glove.tscn`, class `TideGlove`, group "tide_glove")
For the right forearm: put it under a BoneAttachment3D of bone "foreR" with `transform = TideGlove.ON_ARM`; `follow(skeleton)` each frame turns the hand plate with the wrist. `lights` 0..5, `tide` 0..1, `awake` 0..1, `shot` (set 1 at a shot, it dies by itself). `mark`: muzzle (its +Z = way of the shot), lamp_0..4, core.

## Test and rebuild
`python tools/run.py --timeout=50 godot res://machines/test_machines.tscn --resolution 1280x720 --fixed-fps 60 -- --what=giant|gull|rider|hound|harvester|glove --tag=name --views=shape,near,...` writes `shots/machines/<tag>_<view>.png`.
Rebuild: see `docs/gauntlet/progress_machines.md`. Numbers: `python machines/src/machine_numbers.py`.
