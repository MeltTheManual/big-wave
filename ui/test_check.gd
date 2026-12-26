extends Node
func _ready() -> void:
	for f in ["style", "link", "settings", "keys", "caps", "ring", "lettering", "words", "act", "fight", "hud", "menus", "ui"]: print(f); load("res://ui/%s.gd" % f)
	get_tree().quit()
