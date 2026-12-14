# -*- coding: utf-8 -*-
# 기지 뷰: 게임 시작 시 검문소 대신 기지 전경 — 건물 클릭으로 벙커/격리 팝업, 게이트 클릭으로 검문소 진입
import io

p = "godot/scripts/game.gd"
src = io.open(p, encoding="utf-8").read()

# 1) 상단 공용 크롬(util_row, status)을 기지 뷰 위로 — z_index 부여
old = """	add_child(util_row)
	bunker_button = _make_button("벙커 정보", font_bold, 13)"""
new = """	add_child(util_row)
	util_row.z_index = 15
	var base_button := _make_button("기지", font_bold, 13)
	base_button.custom_minimum_size = Vector2(80, 36)
	base_button.pressed.connect(func(): _set_base_view(true))
	util_row.add_child(base_button)
	bunker_button = _make_button("벙커 정보", font_bold, 13)"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

old = """	var status := _make_panel(0.92)
	status.position = Vector2(14, 60)
	status.custom_minimum_size = Vector2(452, 0)
	add_child(status)"""
new = """	var status := _make_panel(0.92)
	status.position = Vector2(14, 60)
	status.custom_minimum_size = Vector2(452, 0)
	status.z_index = 15
	add_child(status)"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 2) 기지 뷰 변수 선언
old = "var llm_running := false"
new = """var llm_running := false
var base_view: Control
var base_dorm: TextureRect
var base_quar: TextureRect"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 3) _ready 끝부분에서 기지 뷰 구성 — save popup 이후 초기화 지점을 찾아 삽입
# util_row 생성 이후 어느 지점이든 되지만, 팝업들보다 아래 z라서 마지막에 추가해도 안전
old = """func _on_bunker_info() -> void:"""
new = """func _set_base_view(on: bool) -> void:
	if base_view == null:
		_build_base_view()
	if on:
		_refresh_base_view()
	base_view.visible = on

func _build_base_view() -> void:
	base_view = Control.new()
	base_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_view.z_index = 10
	base_view.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(base_view)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/base/base-bg-empty.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(bg)
	# 어둡게 — 검문소와 같은 톤
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.12)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(dim)
	# 건물 스프라이트
	base_dorm = TextureRect.new()
	base_dorm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_dorm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_dorm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_dorm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_dorm)
	base_quar = TextureRect.new()
	base_quar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_quar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	base_quar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base_quar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_view.add_child(base_quar)
	# 클릭 영역: 숙소 → 수용자 탭, 격리실 → 격리 탭
	var dorm_hit := Button.new()
	dorm_hit.flat = true
	dorm_hit.position = Vector2(120, 90)
	dorm_hit.size = Vector2(360, 300)
	dorm_hit.modulate.a = 0.0
	dorm_hit.pressed.connect(func():
		bunker_tab = "residents"
		_on_bunker_info()
	)
	base_view.add_child(dorm_hit)
	var quar_hit := Button.new()
	quar_hit.flat = true
	quar_hit.position = Vector2(560, 90)
	quar_hit.size = Vector2(480, 300)
	quar_hit.modulate.a = 0.0
	quar_hit.pressed.connect(func():
		bunker_tab = "quarantine"
		_on_bunker_info()
	)
	base_view.add_child(quar_hit)
	# 게이트 클릭 영역 → 검문소로
	var gate_hit := Button.new()
	gate_hit.flat = true
	gate_hit.position = Vector2(150, 590)
	gate_hit.size = Vector2(320, 230)
	gate_hit.modulate.a = 0.0
	gate_hit.pressed.connect(func(): _set_base_view(false))
	base_view.add_child(gate_hit)
	# 게이트 안내 라벨 — 맥박
	var hint := Label.new()
	hint.text = "▶ 검문소로"
	hint.position = Vector2(210, 560)
	hint.size = Vector2(220, 30)
	hint.add_theme_font_override("font", font_bold)
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color(0.85, 0.95, 0.85))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.name = "gate_hint"
	base_view.add_child(hint)

func _refresh_base_view() -> void:
	var dorm_path := "res://assets/base/keyed/dormitory-lv%d.png" % GameState.bunker_level
	var quar_path := "res://assets/base/keyed/quarantine-lv%d.png" % GameState.quarantine_level
	base_dorm.texture = load(dorm_path)
	base_quar.texture = load(quar_path)
	# 레벨별 크기가 제각각이라 표시 크기 정규화 — 밑변을 부지 기준선에 맞춤
	var dorm_w := 300.0 + GameState.bunker_level * 20.0
	var ratio_d: float = dorm_w / base_dorm.texture.get_width()
	var dh: float = base_dorm.texture.get_height() * ratio_d
	base_dorm.size = Vector2(dorm_w, dh)
	base_dorm.position = Vector2(280 - dorm_w / 2.0, 345 - dh)
	var quar_w := 340.0 + GameState.quarantine_level * 20.0
	var ratio_q: float = quar_w / base_quar.texture.get_width()
	var qh: float = base_quar.texture.get_height() * ratio_q
	base_quar.size = Vector2(quar_w, qh)
	base_quar.position = Vector2(810 - quar_w / 2.0, 345 - qh)

func _on_bunker_info() -> void:"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 4) 게임 시작 시 기지 뷰 표시 + 게이트 힌트 맥박 — _ready 끝 찾기: _load_visitor 호출부 근처
# _ready 마지막에 가까운 초기화 호출 패턴을 이용
old = """	_check_llm_status()"""
new = """	_check_llm_status()
	# 게임 시작은 기지 뷰에서 — 테스트 훅 사용 시에는 검문소 직행
	var skip_base := false
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--test") or arg == "--autochat":
			if arg != "--testbase":
				skip_base = true
	if skip_base:
		_build_base_view()
		_refresh_base_view()
		base_view.visible = false
	else:
		_set_base_view(true)"""
assert src.count(old) >= 1
src = src.replace(old, new, 1)

# 5) 업그레이드 후 건물 텍스처 갱신 — cons 버튼 핸들러에서 호출되는지 확인 필요: 일단 _refresh_bunker_popup 외에
# upgrade 완료 시점은 construction 진행 — 가장 확실한 곳: _process에서 레벨 감지 대신, 기지 뷰 열 때마다 _refresh하므로 최소 보장됨
# shortcut: 레벨업 직후 기지 뷰가 이미 열려있으면 다음 토글 시 반영 — 즉시 반영하려면 건설 완료 핸들러에 _refresh_base_view() 추가
io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("patched")
