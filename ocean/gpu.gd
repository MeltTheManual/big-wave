class_name OceanGpu
## GPU - small helpers for compute shaders on the main RenderingDevice. All functions run on the render thread.

static func rd() -> RenderingDevice: return RenderingServer.get_rendering_device()

## Compiles compute code from a text file. wave = true puts the shared wave model of core/ in front of it (translated from the Godot shader language).
static func shader(path: String, wave := false, defines := "") -> RID:
	if not _spirv.has(path): compile(path, wave, defines)
	var spv: RDShaderSPIRV = _spirv[path]
	if spv.compile_error_compute != "":
		push_error("OCEAN %s: %s" % [path, spv.compile_error_compute]); return RID()
	return rd().shader_create_from_spirv(spv, path.get_file())

static var _spirv := {}
## The slow half of shader(): text to machine-neutral code. May run in a worker thread.
static func compile(path: String, wave := false, defines := "") -> void:
	var src := "#version 450\n" + defines
	if wave: src += _wave_glsl()
	src += (load(path) as ShaderInclude).code
	var s := RDShaderSource.new(); s.language = RenderingDevice.SHADER_LANGUAGE_GLSL; s.source_compute = src; _spirv[path] = rd().shader_compile_spirv_from_source(s)

## Global parameters become one uniform buffer and one texture at set 1, so that the CPU and the GPU parts use one source.
static func _wave_glsl() -> String:
	var t := (load("res://core/waves.gdshaderinc") as ShaderInclude).code; var out := PackedStringArray()
	for l in t.split("\n"):
		if not l.begins_with("global uniform"): out.append(l)
	return "layout(set=1,binding=0,std140) uniform GW{ vec4 g_quiet,g_time,g_rider,g_hull,g_hull2; };\nlayout(set=1,binding=1) uniform sampler2D g_waves;\nlayout(set=1,binding=2) uniform sampler2D g_table0;\nlayout(set=1,binding=3) uniform sampler2D g_table1;\n" + "\n".join(out) + "\n"

static func tex(w: int, h: int, fmt: int, layers := 1, mips := 1, data: Array[PackedByteArray] = [], depth := 0) -> RID:
	var f := RDTextureFormat.new(); f.width = w; f.height = h; f.format = fmt; f.mipmaps = mips; f.array_layers = layers
	f.texture_type = RenderingDevice.TEXTURE_TYPE_3D if depth else (RenderingDevice.TEXTURE_TYPE_2D_ARRAY if layers > 1 else RenderingDevice.TEXTURE_TYPE_2D)
	if depth: f.depth = depth
	f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_UPDATE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_TO_BIT
	var t := rd().texture_create(f, RDTextureView.new(), data)
	if data.is_empty(): rd().texture_clear(t, Color(0, 0, 0, 0), 0, mips, 0, layers)
	return t

static func image(b: int, t: RID) -> RDUniform:
	var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE; u.binding = b; u.add_id(t); return u

static func buffer(b: int, t: RID, kind := RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER) -> RDUniform:
	var u := RDUniform.new(); u.uniform_type = kind; u.binding = b; u.add_id(t); return u

static func sampled(b: int, s: RID, t: RID) -> RDUniform:
	var u := RDUniform.new(); u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE; u.binding = b; u.add_id(s); u.add_id(t); return u

static func sampler(repeat: bool, nearest := false) -> RID:
	var s := RDSamplerState.new(); var m := RenderingDevice.SAMPLER_REPEAT_MODE_REPEAT if repeat else RenderingDevice.SAMPLER_REPEAT_MODE_CLAMP_TO_EDGE; s.repeat_u = m; s.repeat_v = m; s.repeat_w = m
	var f := RenderingDevice.SAMPLER_FILTER_NEAREST if nearest else RenderingDevice.SAMPLER_FILTER_LINEAR; s.min_filter = f; s.mag_filter = f; s.mip_filter = f; return rd().sampler_create(s)

static func floats(a: Array) -> PackedByteArray: return PackedFloat32Array(a).to_byte_array()
