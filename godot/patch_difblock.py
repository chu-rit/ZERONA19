# -*- coding: utf-8 -*-
# 난이도 잠금: 1 이지만 처음부터 해금, 클리어 시 다음 단계 해금
# + 승리 조건(치료제 100%)과 승리 화면 신규 — 기존엔 승리 처리 자체가 없었음
import io

# === game_state.gd ===
p = "godot/scripts/game_state.gd"
src = io.open(p, encoding="utf-8").read()

old = """func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	bgm_volume = cfg.get_value("audio", "bgm", 0.8)
	sfx_volume = cfg.get_value("audio", "sfx", 0.8)
	fullscreen = cfg.get_value("video", "fullscreen", false)
	language = cfg.get_value("game", "language", "ko")"""
new = """func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	bgm_volume = cfg.get_value("audio", "bgm", 0.8)
	sfx_volume = cfg.get_value("audio", "sfx", 0.8)
	fullscreen = cfg.get_value("video", "fullscreen", false)
	language = cfg.get_value("game", "language", "ko")
	max_unlocked = int(cfg.get_value("progress", "max_unlocked", 1))"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

old = """	cfg.set_value("game", "language", language)
	cfg.save(SETTINGS_PATH)"""
new = """	cfg.set_value("game", "language", language)
	cfg.set_value("progress", "max_unlocked", max_unlocked)
	cfg.save(SETTINGS_PATH)"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

old = "var bgm_volume := 0.8"
new = """# 난이도 해금 진행 — 클리어할 때마다 다음 단계 오픈
var max_unlocked := 1

func record_clear() -> int:
	# 새로 해금된 난이도를 반환, 없으면 0
	if difficulty >= max_unlocked and max_unlocked < 5:
		max_unlocked = min(5, difficulty + 1)
		save_settings()
		return max_unlocked
	return 0

var bgm_volume := 0.8"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("game_state ok")

# === game.gd ===
p = "godot/scripts/game.gd"
src = io.open(p, encoding="utf-8").read()

# 승리 체크 — start_next_day에서 치료제가 오르므로 그 직후에 검사
old = """	if day_over:
		GameState.start_next_day()
	else:
		GameState.start_new_visitor()"""
new = """	if day_over:
		GameState.start_next_day()
		if GameState.cure_progress >= 100.0:
			_show_victory()
			return
	else:
		GameState.start_new_visitor()"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 승리 화면 — 게임오버 화면 구조 재사용
old = """var fade_rect: ColorRect = null"""
new = """func _show_victory() -> void:
	GameState.record_clear()
	var overlay := ColorRect.new()
	overlay.color = Color(0.02, 0.04, 0.03, 0.97)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 100
	add_child(overlay)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 30)
	overlay.add_child(vb)
	vb.position = Vector2(400, 300)
	vb.size = Vector2(800, 300)
	var title := Label.new()
	title.text = "치료제 개발 완료"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", font_large)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.55, 0.95, 0.6))
	vb.add_child(title)
	var unlock_text := ""
	if GameState.difficulty < 5:
		unlock_text = "\n난이도 %d. %s 해금 — 타이틀에서 선택할 수 있습니다" % [GameState.difficulty + 1, GameState.DIFFICULTIES[GameState.difficulty + 1].dname]
	var body := Label.new()
	body.text = "%d일 만에 치료제가 완성되었습니다.\\n벙커의 생존자들은 치료제를 들고 바깥 세상으로 나갑니다.\\n\\n난이도: %s   수용자 %d명%s" % [
		GameState.day, GameState.diff().dname, GameState.accepted.size(), unlock_text]
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_override("font", font_regular)
	body.add_theme_font_size_override("font_size", 18)
	body.add_theme_color_override("font_color", Color(0.8, 0.85, 0.78))
	vb.add_child(body)
	var retry := _make_button("타이틀로", font_bold, 17)
	retry.custom_minimum_size = Vector2(220, 52)
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.pressed.connect(func():
		GameState.start_new_game()
		get_tree().change_scene_to_file("res://scenes/title.tscn")
	)
	vb.add_child(retry)

var fade_rect: ColorRect = null"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("game ok")

# === title.gd — 잠금 카드 ===
p = "godot/scripts/title.gd"
src = io.open(p, encoding="utf-8").read()

old = """	b.pressed.connect(_on_difficulty_picked.bind(lv))"""
new = """	var locked: bool = lv > GameState.max_unlocked
	if locked:
		b.disabled = true
	else:
		b.pressed.connect(_on_difficulty_picked.bind(lv))"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 카드 내용 어둡게 + 잠금 표시 — desc 라벨 추가 뒤에 삽입
old = """	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(desc)
	return b"""
new = """	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(desc)
	if locked:
		# 잠금: 카드 전체를 어둡게 눌러 비주얼로 닫힌 느낌
		var veil := ColorRect.new()
		veil.color = Color(0.01, 0.015, 0.012, 0.72)
		veil.position = Vector2(4, 4)
		veil.size = Vector2(272, 660)
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(veil)
		var lock_label := Label.new()
		lock_label.text = "잠금"
		lock_label.position = Vector2(0, 180)
		lock_label.size = Vector2(280, 40)
		lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_label.add_theme_font_override("font", menu_font)
		lock_label.add_theme_font_size_override("font_size", 30)
		lock_label.add_theme_color_override("font_color", Color(0.6, 0.65, 0.6))
		lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(lock_label)
		var hint := Label.new()
		hint.text = "%d단계 클리어 시 해금" % (lv - 1)
		hint.position = Vector2(0, 224)
		hint.size = Vector2(280, 24)
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.add_theme_font_override("font", settings_small_font)
		hint.add_theme_font_size_override("font_size", 13)
		hint.add_theme_color_override("font_color", Color(0.5, 0.55, 0.5))
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hint)
	return b"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("title ok")
