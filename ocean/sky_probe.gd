class_name OceanSky
extends RefCounted
## SKY - what the water mirrors: a panorama of the sky from the active environment (any sky material), without the disc of the sun, with mipmaps for rough water.
## Also the light of the sky from six sides. Bake it at load time and after a change of the sky: it reads back from the graphics card (some ms).
const W := 1024
var tex: ImageTexture
var amb := PackedVector3Array([Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE, Vector3.ONE])
var info := Vector4(W, 0.0, 1.0, 0.0)
var ready := false

func bake(env: Environment) -> bool:
	var img: Image = RenderingServer.environment_bake_panorama(env.get_rid(), false, Vector2i(W, W / 2)) if env else null
	if img == null or img.is_empty(): return false
	img.convert(Image.FORMAT_RGBAF); info.y = _yaw(img); _hide_sun(img)
	var low := img.get_region(Rect2i(0, 0, W, W / 4)); low.flip_y(); img.blit_rect(low, Rect2i(0, 0, W, W / 4), Vector2i(0, W / 4))     # the lower half is the mirrored sky, so mipmaps stay clean at the horizon
	_ambient(img); img.convert(Image.FORMAT_RGBAH); img.generate_mipmaps()
	if tex == null: tex = ImageTexture.create_from_image(img)
	else: tex.set_image(img)
	ready = true; return true

## Where is direction -z in the picture? Compare the sun with both ways in which Godot can lay it out.
func _yaw(img: Image) -> float:
	var best := 0.0; var most := -1.0; var s := Sim.SUN_DIR; var v := acos(s.y) / PI
	for y: float in [0.0, 0.25, 0.5, 0.75]:
		var u := fposmod(atan2(s.x, -s.z) / TAU + y, 1.0); var e := 0.0
		for j in range(-3, 4):
			for i in range(-3, 4): e += img.get_pixel(posmod(int(u * W) + i, W), clampi(int(v * W * 0.5) + j, 0, W / 2 - 1)).get_luminance()
		if e > most: most = e; best = y
	return best

func _hide_sun(img: Image) -> void:
	var s := Sim.SUN_DIR; var u := fposmod(atan2(s.x, -s.z) / TAU + info.y, 1.0) * W; var v := acos(s.y) / PI * W * 0.5; var r := int(W * 6.0 / 360.0); var ring := Color(0, 0, 0); var n := 0
	for i in 32: var a := TAU * i / 32.0; var c := img.get_pixel(posmod(int(u + cos(a) * r * 1.1), W), clampi(int(v + sin(a) * r), 0, W / 2 - 1)); ring += c; n += 1
	ring /= n; var top := ring.get_luminance() * 1.6 + 1e-4
	for j in range(-r, r + 1):
		for i in range(-r - 2, r + 3): var x := posmod(int(u) + i, W); var y := clampi(int(v) + j, 0, W / 2 - 1); var c := img.get_pixel(x, y); var l := c.get_luminance(); if l > top: img.set_pixel(x, y, c * (top / l))

func _ambient(img: Image) -> void:
	var s: Image = img.duplicate(); s.resize(64, 32, Image.INTERPOLATE_BILINEAR); var d := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]; var a: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]; var up := Vector3.ZERO
	for j in 16:
		var th := (j + 0.5) / 32.0 * PI; var w := sin(th) * (PI / 32.0) * (TAU / 64.0) / PI
		for i in 64:
			var ph := ((i + 0.5) / 64.0 - info.y) * TAU; var dir := Vector3(sin(th) * sin(ph), cos(th), -sin(th) * cos(ph)); var c := img_color(s, i, j)
			for k in 6: var e := dir.dot(d[k]); if e > 0.0: a[k] += c * e * w
	up = a[2]
	for k in 6: if k != 2: a[k] += up * Vector3(0.05, 0.12, 0.15) * (1.0 if k == 3 else 0.5)       # light that comes back from the water
	amb = PackedVector3Array(a)

func img_color(s: Image, i: int, j: int) -> Vector3: var c := s.get_pixel(i, j); return Vector3(c.r, c.g, c.b)
