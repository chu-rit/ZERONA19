import io
p = r"godot\scripts\title.gd"
src = io.open(p, encoding="utf-8").read()

old = """	var mute := Button.new()
	mute.position = Vector2(606, y - 1.0)
	mute.size = Vector2(46, 32)
	mute.expand_icon = false
	mute.focus_mode = Control.FOCUS_NONE
	mute.add_theme_font_override("font", settings_small_font)
	mute.add_theme_font_size_override("font_size", 14)
	mute.add_theme_color_override("font_color", COL_SET_TEXT)
	mute.add_theme_stylebox_override("normal", _settings_button_style(COL_SET_BTN_FILL, COL_SET_BTN_EDGE))
	mute.add_theme_stylebox_override("hover", _settings_button_style(Color(0.20, 0.29, 0.23), Color(0.56, 0.80, 0.59)))
	mute.add_theme_stylebox_override("pressed", _settings_button_style(Color(0.11, 0.17, 0.13), Color(0.56, 0.80, 0.59)))
	mute.pressed.connect(func() -> void: _on_mute_pressed(is_bgm))
	parent.add_child(mute)"""
new = """	var mute := TextureButton.new()
	mute.position = Vector2(613, y - 1.0)
	mute.size = Vector2(32, 32)
	mute.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	mute.focus_mode = Control.FOCUS_NONE
	mute.mouse_entered.connect(func() -> void: mute.modulate = Color(1.25, 1.25, 1.25))
	mute.mouse_exited.connect(func() -> void: mute.modulate = Color.WHITE)
	mute.pressed.connect(func() -> void: _on_mute_pressed(is_bgm))
	parent.add_child(mute)"""
assert src.count(old) == 1, "mute button build"
src = src.replace(old, new, 1)

old = """	for pair in [[bgm_mute_btn, GameState.bgm_volume], [sfx_mute_btn, GameState.sfx_volume]]:
		var btn: Button = pair[0]
		if btn != null:
			btn.icon = _tex_sound_on if pair[1] > 0.0 else _tex_sound_off
			btn.tooltip_text = "음소거" if pair[1] > 0.0 else "소리 켜기\""""
new = """	for pair in [[bgm_mute_btn, GameState.bgm_volume], [sfx_mute_btn, GameState.sfx_volume]]:
		var btn: TextureButton = pair[0]
		if btn != null:
			btn.texture_normal = _tex_sound_on if pair[1] > 0.0 else _tex_sound_off
			btn.tooltip_text = "음소거" if pair[1] > 0.0 else "소리 켜기\""""
assert src.count(old) == 1, "refresh"
src = src.replace(old, new, 1)

old = "var bgm_mute_btn: Button\nvar sfx_mute_btn: Button"
new = "var bgm_mute_btn: TextureButton\nvar sfx_mute_btn: TextureButton"
assert src.count(old) == 1, "vars"
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("ok")
