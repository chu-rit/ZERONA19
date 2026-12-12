# -*- coding: utf-8 -*-
import io

# 1) GameState: 설정 저장/로드
q = r"C:\Work\ZERONA19\godot\scripts\game_state.gd"
g = io.open(q, encoding="utf-8").read()
anchor = "var rng := RandomNumberGenerator.new()"
assert anchor in g
g = g.replace(anchor, anchor + '''

var bgm_volume := 0.8
var sfx_volume := 0.8
var fullscreen := false

const SETTINGS_PATH := "user://settings.cfg"

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "bgm", bgm_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	bgm_volume = cfg.get_value("audio", "bgm", 0.8)
	sfx_volume = cfg.get_value("audio", "sfx", 0.8)
	fullscreen = cfg.get_value("video", "fullscreen", false)''', 1)
# _ready에서 로드
old_ready = "\trng.randomize()\n\tvar file := FileAccess.open"
assert old_ready in g
g = g.replace(old_ready, "\trng.randomize()\n\tload_settings()\n\tvar file := FileAccess.open", 1)
io.open(q, "w", encoding="utf-8", newline="\n").write(g)
print("game_state settings added")

# 2) title.gd: 설정 패널 + 음량 적용
p = r"C:\Work\ZERONA19\godot\scripts\title.gd"
s = io.open(p, encoding="utf-8").read()

# 변수 선언
s = s.replace("var glitch_rect: ColorRect",
	"var glitch_rect: ColorRect\nvar settings_panel: PanelContainer", 1)

# 빗소리 초기 볼륨 적용
s = s.replace("\train_player.volume_db = -9.0",
	"\train_player.volume_db = _bgm_db()", 1)

# 천둥 볼륨에 sfx 적용
s = s.replace("player.volume_db = linear_to_db(rng.randf_range(0.3, 0.5))",
	"player.volume_db = linear_to_db(rng.randf_range(0.3, 0.5) * GameState.sfx_volume) if GameState.sfx_volume > 0.0 else -80.0")
s = s.replace("player.volume_db = linear_to_db(rng.randf_range(0.8, 1.0))",
	"player.volume_db = linear_to_db(rng.randf_range(0.8, 1.0) * GameState.sfx_volume) if GameState.sfx_volume > 0.0 else -80.0")

# 설정 패널 함수들 - _row_y 앞에 삽입
panel_code = '''func _bgm_db() -> float:
	return linear_to_db(GameState.bgm_volume * 0.35) if GameState.bgm_volume > 0.0 else -80.0

func _open_settings() -> void:
	if settings_panel != null:
		settings_panel.visible = true
		return
	settings_panel = PanelContainer.new()
	settings_panel.position = Vector2(550, 250)
	settings_panel.size = Vector2(500, 400)
	settings_panel.z_index = 40
	settings_panel.add_theme_stylebox_override("panel", _panel_style())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 22)
	settings_panel.add_child(vb)
	var title_lbl := Label.new()
	title_lbl.text = "설정"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", menu_font)
	title_lbl.add_theme_font_size_override("font_size", 28)
	title_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.8))
	vb.add_child(title_lbl)
	vb.add_child(_make_volume_row("빗소리", GameState.bgm_volume, func(v): GameState.bgm_volume = v; rain_player.volume_db = _bgm_db()))
	vb.add_child(_make_volume_row("효과음", GameState.sfx_volume, func(v): GameState.sfx_volume = v))
	var fs_row := HBoxContainer.new()
	fs_row.add_theme_constant_override("separation", 14)
	var fs_lbl := Label.new()
	fs_lbl.text = "전체화면"
	fs_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fs_lbl.add_theme_font_override("font", menu_font)
	fs_lbl.add_theme_font_size_override("font_size", 20)
	fs_lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.82))
	fs_row.add_child(fs_lbl)
	var fs_btn := CheckButton.new()
	fs_btn.button_pressed = GameState.fullscreen
	fs_btn.toggled.connect(func(on):
		GameState.fullscreen = on
		_apply_fullscreen())
	fs_row.add_child(fs_btn)
	vb.add_child(fs_row)
	var close_btn := Button.new()
	close_btn.text = "닫기"
	close_btn.custom_minimum_size = Vector2(0, 44)
	close_btn.add_theme_font_override("font", menu_font)
	close_btn.add_theme_font_size_override("font_size", 20)
	close_btn.pressed.connect(func():
		GameState.save_settings()
		settings_panel.visible = false)
	vb.add_child(close_btn)
	add_child(settings_panel)

func _apply_fullscreen() -> void:
	if GameState.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

func _panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.07, 0.09, 0.09, 0.97)
	st.border_color = Color(0.5, 0.55, 0.5)
	st.set_border_width_all(3)
	st.set_corner_radius_all(2)
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 22
	st.content_margin_bottom = 22
	return st

func _make_volume_row(label_text: String, initial: float, on_change: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(90, 0)
	lbl.add_theme_font_override("font", menu_font)
	lbl.add_theme_font_size_override("font_size", 20)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.88, 0.82))
	row.add_child(lbl)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 28)
	slider.value_changed.connect(on_change)
	row.add_child(slider)
	return row

'''
anchor2 = "func _row_y(index: int) -> float:"
assert anchor2 in s
s = s.replace(anchor2, panel_code + anchor2, 1)

# _activate 설정 항목 연결 + 전체화면 초기 적용
s = s.replace('\t\t2:\n\t\t\t_show_status("설정 기능 준비 중")',
	'\t\t2:\n\t\t\t_open_settings()')
io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("title settings added")
