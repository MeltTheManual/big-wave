extends Node3D
## BREACH - the sea opens for something as long as a ship: a wall of water, highest in the middle, with a ragged top and fine mist, lit from behind by the sun. It falls back and leaves a white ring.
## The splashes of fx/ are made for machines near the surfer (up to 14 m); this one is for the horizon. All flight is worked out on the graphics card from one number, the time.
const COUNT := 3800
const FLY := """shader_type spatial; render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float t = -1.0; uniform vec3 way = vec3(1.0,0.0,0.0); uniform float len = 24.0; uniform float high = 24.0; uniform float sun = 1.0; uniform vec3 lit : source_color = vec3(1.0,0.90,0.74); uniform vec3 shade : source_color = vec3(0.50,0.46,0.55); uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
varying vec4 v; varying float up; varying float seed; varying float to_sun; varying float foot; varying float column;
void vertex(){
	vec4 r=INSTANCE_CUSTOM; float fine=step(0.42,r.w), a=(r.x*2.0-1.0); a=sign(a)*pow(abs(a),1.25);                    // more water in the middle
	float ragged=0.72+0.28*sin(a*9.0+way.x*3.0)*sin(a*23.0+1.7), h=high*pow(max(1.0-a*a,0.0),0.75)*ragged*(0.18+0.82*pow(r.y,1.0+0.9*fine)); h*=mix(0.78,1.18,fine);
	float late=0.55*abs(a)+0.30*r.z, s=max(t-late,0.0), g=9.0, vy=sqrt(2.0*g*max(h,0.05)), y=vy*s-0.5*g*s*s;            // the middle opens first
	float drift=(r.z-0.5)*2.0; vec3 p=way*(a*len*mix(1.0,1.08,fine)+a*mix(3.2,6.5*r.w,fine)*s)+vec3(-way.z,0.0,way.x)*drift*(3.0+2.6*s)+vec3(0.0,y,0.0);
	float life=2.0*vy/g, k=clamp(s/max(life,0.2),0.0,1.0); float size=mix(mix(1.9,5.0,k)*(0.7+0.7*r.z), 0.22+0.42*r.z*r.z, fine);
	float on=step(0.0001,s)*step(k,0.999); vec3 c=(MODEL_MATRIX*vec4(p,1.0)).xyz; up=c.y; seed=r.z*7.0+r.x*3.0; float ang=r.x*6.28+s*0.25*(r.y-0.5);
	mat2 rot=mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang))); vec2 q=rot*VERTEX.xy*size; q.y*=mix(1.15,1.0+0.12*abs(vy-g*s)*0.35,fine);
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(c,1.0)+vec4(q,0.0,0.0)); if(on<0.5) POSITION=vec4(0.0,0.0,-9.0,1.0);
	v=vec4(fine,k,clamp(y/max(high,1.0),0.0,1.0),r.y); to_sun=clamp(0.5+0.5*a*sun+0.25*(r.y-0.5),0.0,1.0); foot=c.y+q.y; float w=a+0.05*drift; column=0.5+0.5*sin(w*13.0+0.9)*sin(w*31.0+2.0)+0.30*drift; }
void fragment(){ vec2 u=UV*2.0-1.0; float r2=dot(u,u), n=texture(noise_tex,UV*0.45+seed).r, fine=v.x, k=v.y;
	float soft=clamp(1.0-r2,0.0,1.0); float mist=soft*soft*smoothstep(0.25,0.75,n+0.28*soft)*0.66*(1.0-k*k), drop=smoothstep(1.0,0.35,r2)*0.85*(1.0-k*0.6);
	float ragged=texture(noise_tex,vec2(seed*0.07+UV.x*0.2,seed*0.13)).r;                                                          // it grows out of the sea: no straight lower edge
	ALPHA=mix(mist,drop,fine)*smoothstep(0.0,1.4,up)*smoothstep(-0.8,0.5+3.2*ragged,foot)*smoothstep(0.0,0.05,k);
	float light=clamp(-0.12+0.50*to_sun+0.42*v.z+0.52*column+0.35*(n-0.5)+0.25*fine*v.w,0.0,1.0);                                    // the sun stands behind it: warm and bright on its side, on the edges and on every second column, cool grey between them
	ALBEDO=mix(shade*1.25,lit*1.9,light*light*(3.0-2.0*light)); }"""
const RING := """shader_type spatial; render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float t = -1.0; uniform float len = 24.0; uniform vec3 lit : source_color = vec3(1.0,0.90,0.78); uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment(){ vec2 p=(UV-0.5)*vec2(150.0,110.0); float grow=6.0*pow(max(t-0.8,0.0),0.72), d=length(vec2(max(abs(p.x)-len*0.75,0.0),p.y)); float n=texture(noise_tex,p*0.035).r*0.65+texture(noise_tex,p*0.11+0.3).r*0.35;
	float ring=smoothstep(3.6,0.0,abs(d-grow-3.0+3.5*(n-0.5))), inside=smoothstep(grow+3.0,grow-4.0,d)*0.55*smoothstep(0.42,0.62,n); ALBEDO=lit; ALPHA=clamp(ring*smoothstep(0.25,0.55,n)+inside,0.0,1.0)*smoothstep(0.7,1.3,t)*(1.0-smoothstep(5.0,11.0,t))*0.9; }"""
var _t := -1.0
var _fly := ShaderMaterial.new()
var _ring := ShaderMaterial.new()
func _ready() -> void:
	var noise: Texture2D = load("res://world/tex/noise.png"); var q := QuadMesh.new(); q.size = Vector2.ONE; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = COUNT; var g := RandomNumberGenerator.new(); g.seed = 11
	for i in COUNT: mm.set_instance_transform(i, Transform3D.IDENTITY); mm.set_instance_custom_data(i, Color(g.randf(), g.randf(), g.randf(), g.randf()))
	var m := MultiMeshInstance3D.new(); m.multimesh = mm; m.custom_aabb = AABB(Vector3(-90, -5, -90), Vector3(180, 70, 180)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); _shader(_fly, FLY, noise, 6); m.material_override = _fly
	var p := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(150, 110); p.mesh = pm; p.position.y = 0.5; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); _shader(_ring, RING, noise, 4); p.material_override = _ring; visible = false
func _shader(m: ShaderMaterial, code: String, noise: Texture2D, order: int) -> void: var s := Shader.new(); s.code = code; m.shader = s; m.render_priority = order; m.set_shader_parameter(&"noise_tex", noise)
func warm() -> void:
	visible = true; global_position = Sim.cam_transform * Vector3(0, -12, -90); _clock(1.5); for i in 4: await get_tree().process_frame
	visible = false; _t = -1.0
func _clock(t: float) -> void: _fly.set_shader_parameter(&"t", t); _ring.set_shader_parameter(&"t", t)
## at = place on the sea, way = direction of the body, length and height of the wall of water in metres
## sun = +1 / -1: the sun stands in front of the body / behind it
func open(at: Vector3, way: Vector3, length: float, height: float, sun := 1.0) -> void:
	var w := Vector3(way.x, 0, way.z).normalized(); global_transform = Transform3D(Basis(w, Vector3.UP, w.cross(Vector3.UP)), Vector3(at.x, 0.0, at.z)); _t = 0.0; visible = true
	_fly.set_shader_parameter(&"way", Vector3.RIGHT); _fly.set_shader_parameter(&"len", length * 0.5); _fly.set_shader_parameter(&"high", height); _fly.set_shader_parameter(&"sun", sun); _ring.set_shader_parameter(&"len", length * 0.5); _clock(0.0)
func away() -> void: _t = -1.0; visible = false
func update(dt: float) -> void:
	if _t < 0.0: return
	_t += dt; _clock(_t); if _t > 11.5: away()
