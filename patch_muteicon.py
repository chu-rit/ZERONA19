import io
p = r"godot\scripts\title.gd"
src = io.open(p, encoding="utf-8").read()

# 버튼 크기 줄이고 아이콘 방식으로
old = """	var mute := Button.new()
	mute.position = Vector2(600, y - 1.0)
	mute.size = Vector2(88, 32)"""
new = """	var mute := Button.new()
	mute.position = Vector2(606, y - 1.0)
	mute.size = Vector2(46, 32)
	mute.expand_icon = false"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

old = """func _refresh_mute_buttons() -> void:
	if bgm_mute_btn != null:
		bgm_mute_btn.text = "음소거" if GameState.bgm_volume > 0.0 else "소리 켜기"
	if sfx_mute_btn != null:
		sfx_mute_btn.text = "음소거" if GameState.sfx_volume > 0.0 else "소리 켜기\""""
new = """var _tex_sound_on: Texture2D = null
var _tex_sound_off: Texture2D = null

func _refresh_mute_buttons() -> void:
	if _tex_sound_on == null:
		_tex_sound_on = load("res://assets/ui/sound-on.png")
		_tex_sound_off = load("res://assets/ui/sound-off.png")
	for pair in [[bgm_mute_btn, GameState.bgm_volume], [sfx_mute_btn, GameState.sfx_volume]]:
		var btn: Button = pair[0]
		if btn != null:
			btn.icon = _tex_sound_on if pair[1] > 0.0 else _tex_sound_off
			btn.tooltip_text = "음소거" if pair[1] > 0.0 else "소리 켜기\""""
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("ok")
