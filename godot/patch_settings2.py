# -*- coding: utf-8 -*-
import io
p = r"C:\Work\ZERONA19\godot\scripts\title.gd"
s = io.open(p, encoding="utf-8").read()

# 기존 설정 관련 코드 전체 교체: _bgm_db 부터 _make_volume_row 끝까지
start = s.index("func _bgm_db() -> float:")
end = s.index("func _row_y(index: int) -> float:")
new_code = '''func _bgm_db() -> float:
	return linear_to_db(GameState.bgm_volume * 0.35) if GameState.bgm_volume > 0.0 else -80.0

func _px_style(bg: Color, border: Color) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.set_border_width_all(2)
	st.set_corner_radius_all(0)
	return st

func _open_settings() -> void:
	if settings_panel != null:
		settings_panel.visible = true
		return
	settings_panel = PanelContainer.new()
	settings_panel.position = Vector2(490, 230)
	settings_panel.size = Vector2(620, 440)
	settings_panel.z_index = 40
	var pst := StyleBoxFlat.new()
	pst.bg_color = Color(0.05, 0.08, 0.07, 0.97)
	pst.border_color = Color(0.35, 0.6, 0.4)
	pst.set_border_width_all(3)
	pst.set_corner_radius_all(0)
	pst.content_margin_left = 36
	pst.content_margin_right = 36
	pst.content_margin_top = 24
	pst.content_margin_bottom = 24
	settings_panel.add_theme_stylebox_override("panel", pst)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 30)
	settings_panel.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.text = "- 설 정 -"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", menu_font)
	title_lbl.add_theme_font_size_override("font_size", 26)
	title_lbl.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	vb.add_child(title_lbl)

	vb.add_child(_make_level_row("빗소리", GameState.bgm_volume, _on_bgm_changed))
	vb.add_child(_make_level_row("효과음", GameState.sfx_volume, _on_sfx_changed))

	var fs_row := HBoxContainer.new()
	fs_row.add_theme_constant_override("separation", 16)
	var fs_lbl := Label.new()
	fs_lbl.text = "전체화면"
	fs_lbl.custom_minimum_size = Vector2(130, 0)
	fs_lbl.add_theme_font_override("font", menu_font)
	fs_lbl.add_theme_font_size_override("font_size", 20)
	fs_lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 0.72))
	fs_row.add_child(fs_lbl)
	fs_btn = Button.new()
	fs_btn.custom_minimum_size = Vector2(140, 40)
	fs_btn.add_theme_font_override("font", menu_font)
	fs_btn.add_theme_font_size_override("font_size", 18)
	fs_btn.pressed.connect(_on_fs_pressed)
	_style_osd_button(fs_btn)
	fs_row.add_child(fs_btn)
	vb.add_child(fs_row)
	_refresh_fs_btn()

	var close_btn := Button.new()
	close_btn.text = "닫 기"
	close_btn.custom_minimum_size = Vector2(0, 46)
	close_btn.add_theme_font_override("font", menu_font)
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.pressed.connect(_on_settings_closed)
	_style_osd_button(close_btn)
	vb.add_child(close_btn)

	var hint := Label.new()
	hint.text = "ESC 또는 닫기로 종료 / 단계 클릭으로 조절"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", menu_font)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.45, 0.6, 0.48))
	vb.add_child(hint)
	add_child(settings_panel)

var fs_btn: Button

func _style_osd_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _px_style(Color(0.08, 0.14, 0.1), Color(0.35, 0.6, 0.4)))
	b.add_theme_stylebox_override("hover", _px_style(Color(0.12, 0.2, 0.14), Color(0.5, 0.85, 0.55)))
	b.add_theme_stylebox_override("pressed", _px_style(Color(0.05, 0.09, 0.07), Color(0.5, 0.85, 0.55)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color(0.6, 0.95, 0.65))
	b.add_theme_color_override("font_hover_color", Color(0.75, 1.0, 0.78))

func _refresh_fs_btn() -> void:
	fs_btn.text = "[ 켜짐 ]" if GameState.fullscreen else "[ 꺼짐 ]"

func _on_fs_pressed() -> void:
	GameState.fullscreen = not GameState.fullscreen
	_apply_fullscreen()
	_refresh_fs_btn()

const LEVEL_STEPS := 10

func _make_level_row(label_text: String, initial: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(130, 0)
	lbl.add_theme_font_override("font", menu_font)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.7, 0.9, 0.72))
	row.add_child(lbl)
	var segs: Array[Button] = []
	for i in range(LEVEL_STEPS):
		var seg := Button.new()
		seg.custom_minimum_size = Vector2(34, 34)
		seg.focus_mode = Control.FOCUS_NONE
		var step := i + 1
		seg.pressed.connect(func(): on_change.call(float(step) / float(LEVEL_STEPS)); _refresh_level_row(segs, float(step) / float(LEVEL_STEPS)))
		row.add_child(seg)
		segs.append(seg)
	_refresh_level_row(segs, initial)
	row.set_meta("segs", segs)
	return row

func _refresh_level_row(segs: Array, value: float) -> void:
	var lit := int(round(value * LEVEL_STEPS))
	for i in range(segs.size()):
		var seg: Button = segs[i]
		var on: bool = i < lit
		seg.add_theme_stylebox_override("normal", _px_style(
			Color(0.35, 0.9, 0.45) if on else Color(0.06, 0.1, 0.08),
			Color(0.4, 0.65, 0.45) if on else Color(0.2, 0.32, 0.25)))
		seg.add_theme_stylebox_override("hover", seg.get_theme_stylebox("normal"))
		seg.add_theme_stylebox_override("pressed", seg.get_theme_stylebox("normal"))
		seg.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _on_bgm_changed(v: float) -> void:
	GameState.bgm_volume = v
	rain_player.volume_db = _bgm_db()

func _on_sfx_changed(v: float) -> void:
	GameState.sfx_volume = v

func _on_settings_closed() -> void:
	GameState.save_settings()
	settings_panel.visible = false

func _apply_fullscreen() -> void:
	if GameState.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

'''
s = s[:start] + new_code + s[end:]

# ESC로 닫기: _unhandled_input 또는 기존 입력 처리에 추가 - _input 함수 확인 필요
io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("settings v2 applied")
