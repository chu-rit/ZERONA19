# -*- coding: utf-8 -*-
# 타이틀 선택 표시를 금속 프레임 → 양쪽 꺾쇠 마커로 교체 (심플 + 펄스 연출)
import io

p = "godot/scripts/title.gd"
src = io.open(p, encoding="utf-8").read()

# 1) 변수 선언 교체
old = "var selector_frame: TextureRect"
new = "var selector_markers: Array = []  # [왼쪽, 오른쪽] 꺾쇠"
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 2) 프레임 생성 → 마커 두 개 생성
old = """	selector_frame = TextureRect.new()
	selector_frame.texture = load("res://assets/ui/menu-frame.png")
	selector_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	selector_frame.stretch_mode = TextureRect.STRETCH_SCALE
	selector_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	selector_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selector_frame.size = FRAME_SIZE
	selector_frame.position = Vector2(0.0, _frame_y(selected_index))
	menu_root.add_child(selector_frame)"""
new = """	var chev_tex: Texture2D = load("res://assets/ui/menu-chevron.png")
	for side in range(2):
		var marker := TextureRect.new()
		marker.texture = chev_tex
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.stretch_mode = TextureRect.STRETCH_SCALE
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.flip_h = side == 1
		marker.size = Vector2(CHEV_WIDTH, CHEV_HEIGHT)
		marker.position = Vector2(_marker_x(side), _marker_y(selected_index))
		menu_root.add_child(marker)
		selector_markers.append(marker)"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 3) 맨 앞으로 올리는 코드 — 두 마커 모두
old = "	menu_root.move_child(selector_frame, menu_root.get_child_count() - 1)"
new = """	for marker in selector_markers:
		menu_root.move_child(marker, menu_root.get_child_count() - 1)"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 4) 상수 추가
old = "const MENU_ROW_HEIGHT: float = 62.0"
new = """const MENU_ROW_HEIGHT: float = 62.0
const CHEV_WIDTH: float = 29.0
const CHEV_HEIGHT: float = 24.0
const CHEV_MARGIN: float = 30.0"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 5) _frame_y → _marker_y/_marker_x
old = """func _frame_y(index: int) -> float:
	# shortcut: 프레임 이미지의 텍스트 구멍이 캔버스 중심보다 아래라 2.5px 보정 — 이미지 재생성 시 제거
	# 맨 위(새 게임)는 위에 겹치는 행이 없어 낮아 보이는 착시라 추가 보정
	var extra := 2.5 if index == 0 else 0.0
	return _row_y(index) + (MENU_ROW_HEIGHT - FRAME_SIZE.y) / 2.0 - 2.5 - extra"""
new = """func _marker_y(index: int) -> float:
	return _row_y(index) + (MENU_ROW_HEIGHT - CHEV_HEIGHT) / 2.0

func _marker_x(side: int) -> float:
	if side == 0:
		return CHEV_MARGIN
	return MENU_WIDTH - CHEV_MARGIN - CHEV_WIDTH"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 6) _set_selected 트윈
old = """	selected_index = index
	_refresh_menu()
	if selector_frame == null:
		return
	var target_y: float = _frame_y(index)
	if selector_tween != null and selector_tween.is_valid():
		selector_tween.kill()
	if not animate:
		selector_frame.position.y = target_y
		return
	selector_tween = create_tween()
	selector_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	selector_tween.tween_property(selector_frame, "position:y", target_y, 0.14)"""
new = """	selected_index = index
	_refresh_menu()
	if selector_markers.is_empty():
		return
	var target_y: float = _marker_y(index)
	if selector_tween != null and selector_tween.is_valid():
		selector_tween.kill()
	if not animate:
		for marker in selector_markers:
			marker.position.y = target_y
		return
	selector_tween = create_tween()
	selector_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	selector_tween.set_parallel(true)
	for marker in selector_markers:
		selector_tween.tween_property(marker, "position:y", target_y, 0.14)"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 7) _process에 펄스 추가 — 숨쉬듯 밝기 변화
old = """func _process(delta: float) -> void:
	_shot_elapsed += delta
	_screenshot_check(delta)"""
new = """func _process(delta: float) -> void:
	_shot_elapsed += delta
	_screenshot_check(delta)
	if not selector_markers.is_empty():
		var pulse := 0.72 + 0.28 * sin(Time.get_ticks_msec() / 1000.0 * 3.5)
		for marker in selector_markers:
			marker.modulate.a = pulse"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("patched")
