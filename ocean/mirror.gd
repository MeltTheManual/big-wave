class_name OceanMirror
extends Node
## MIRROR - picture of the surfer (visual layer 2) from under the water plane, half size. The water shader mixes it into its reflection. Works on calm, nearly flat water; it fades on a steep face, in the air and at speed.
var view := SubViewport.new(); var cam := Camera3D.new(); var strength := 0.0; var on := true; var _scale := 0.5; var _env: Environment

func _ready() -> void:
	view.transparent_bg = true; view.use_hdr_2d = true; view.render_target_update_mode = SubViewport.UPDATE_DISABLED; view.msaa_3d = Viewport.MSAA_DISABLED; view.positional_shadow_atlas_size = 0; view.size = Vector2i(960, 540); add_child(view); view.add_child(cam); cam.cull_mask = 2; cam.current = true
func set_quality(level: int) -> void: on = level > 0; _scale = 0.5 if level < 3 else 1.0; view.msaa_3d = Viewport.MSAA_DISABLED if level < 3 else Viewport.MSAA_4X
func use_env(e: Environment) -> void:   # same light as the world, but no picture effects
	if e == null: return
	_env = e.duplicate(); _env.tonemap_mode = Environment.TONE_MAPPER_LINEAR; _env.tonemap_exposure = 1.0; _env.glow_enabled = false; _env.fog_enabled = false; _env.volumetric_fog_enabled = false; _env.ssao_enabled = false; _env.ssil_enabled = false; _env.ssr_enabled = false; _env.sdfgi_enabled = false; _env.adjustment_enabled = false; _env.background_mode = Environment.BG_CLEAR_COLOR; _env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if e.ambient_light_source == Environment.AMBIENT_SOURCE_BG else e.ambient_light_source; _env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; cam.environment = _env

## The light changes with the mood of the day: the mirror camera gets the new values.
func follow(e: Environment) -> void:
	if _env == null or e == null: return
	for k: StringName in [&"ambient_light_color", &"ambient_light_energy", &"ambient_light_sky_contribution", &"background_energy_multiplier", &"background_intensity", &"sky_rotation"]: _env.set(k, e.get(k))
	if _env.sky != e.sky: _env.sky = e.sky

func update(main: Camera3D) -> void:
	var r := Sim.rider; var goal := 0.0
	if on and r.mode != &"wipeout": goal = smoothstep(0.80, 0.96, r.water_normal.y) * (1.0 - smoothstep(6.0, 13.0, r.speed)) * smoothstep(40.0, 22.0, main.global_position.distance_to(r.pos))
	if r.mode == &"air": goal *= clampf(1.0 - (float(r.air.get("height", 0.0)) - 1.0) / 3.0, 0.0, 1.0)
	strength = goal if Sim.cam_cut else move_toward(strength, goal, Sim.dt * 3.0)
	var want := SubViewport.UPDATE_ALWAYS if strength > 0.01 else SubViewport.UPDATE_DISABLED
	if view.render_target_update_mode != want: view.render_target_update_mode = want
	if strength <= 0.01: return
	var s := Vector2i(Vector2(get_viewport().get_visible_rect().size) * _scale); if view.size != s and s.x > 8: view.size = s
	var n := r.water_normal; var p: Vector3 = Sim.hull.water; var c := main.global_transform; var f := (-c.basis.z).bounce(n); var u := c.basis.y.bounce(n); var o := c.origin - n * 2.0 * n.dot(c.origin - p)
	cam.global_transform = Transform3D(Basis(f.cross(u), u, -f), o); cam.fov = main.fov; cam.keep_aspect = main.keep_aspect; cam.near = 0.1; cam.far = 80.0
