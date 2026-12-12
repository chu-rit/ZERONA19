# -*- coding: utf-8 -*-
import io
p = r"C:\Work\ZERONA19\godot\scripts\game.gd"
s = io.open(p, encoding="utf-8").read()

# 1) 상세 설명을 길게 (game_state.gd ITEM_INFO) - 별도 처리. 여기선 팝업 UI 추가.
# 팝업 변수 선언
s = s.replace(
	"var item_detail: Label\nvar selected_item := -1",
	"var item_detail: Label\nvar selected_item := -1\nvar item_popup: PanelContainer\nvar item_popup_icon: TextureRect\nvar item_popup_title: Label\nvar item_popup_desc: Label")

# 2) 팝업 생성 함수 추가 - _pixel_button 앞에 삽입
popup_fn = '''func _build_item_popup() -> void:
	item_popup = PanelContainer.new()
	item_popup.position = Vector2(480, 180)
	item_popup.size = Vector2(640, 480)
	item_popup.visible = false
	item_popup.z_index = 50
	item_popup.add_theme_stylebox_override("panel", _pixel_style(Color(0.08, 0.1, 0.1, 0.97), Color(0.5, 0.7, 0.55)))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	item_popup.add_child(vb)
	var top := HBoxContainer.new()
	vb.add_child(top)
	item_popup_title = Label.new()
	item_popup_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_popup_title.add_theme_font_override("font", font_bold)
	item_popup_title.add_theme_font_size_override("font_size", 22)
	item_popup_title.add_theme_color_override("font_color", Color(0.7, 1.0, 0.75))
	top.add_child(item_popup_title)
	var close_btn := Button.new()
	close_btn.text = "X 닫기"
	close_btn.custom_minimum_size = Vector2(90, 34)
	_style_pixel_button(close_btn, 14)
	close_btn.pressed.connect(func(): item_popup.visible = false)
	top.add_child(close_btn)
	item_popup_icon = TextureRect.new()
	item_popup_icon.custom_minimum_size = Vector2(256, 256)
	item_popup_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_popup_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_popup_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item_popup_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(item_popup_icon)
	item_popup_desc = Label.new()
	item_popup_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_popup_desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	item_popup_desc.add_theme_font_override("font", font_regular)
	item_popup_desc.add_theme_font_size_override("font_size", 16)
	item_popup_desc.add_theme_color_override("font_color", Color(0.75, 0.95, 0.7))
	vb.add_child(item_popup_desc)
	add_child(item_popup)

func _show_item_popup(iname: String, info: Dictionary) -> void:
	if item_popup == null:
		_build_item_popup()
	item_popup_title.text = iname
	if info.has("icon") and ResourceLoader.exists(info.icon):
		item_popup_icon.texture = load(info.icon)
	item_popup_desc.text = info.get("desc", "")
	item_popup.visible = true

'''
anchor = "func _refresh_items(items: Array) -> void:"
assert anchor in s
s = s.replace(anchor, popup_fn + anchor, 1)

# 3) 선택 시 팝업 호출
s = s.replace(
	'\titem_detail.text = "[" + iname + "] " + info.get("desc", "")',
	'\titem_detail.text = "[" + iname + "] " + info.get("desc", "").split(".")[0] + "."\n\t_show_item_popup(iname, info)')

io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("popup added")

# 4) game_state.gd 설명 상세화
q = r"C:\Work\ZERONA19\godot\scripts\game_state.gd"
g = io.open(q, encoding="utf-8").read()
old_block_start = g.index("const ITEM_INFO := {")
old_block_end = g.index("}", g.index('"빵 조각"')) + 1
new_block = '''const ITEM_INFO := {
	"낡은 배낭": {"icon": "res://assets/items/item-backpack.png", "desc": "여기저기 기워낸 낡은 배낭. 어깨끈이 닳아 있고, 겉포켓 지퍼는 고장 나 열려 있다.\n\n안쪽에서 하얀 가루가 묻어 있다. 밀가루인지 약품인지 알 수 없다. 주인은 급하게 챙겨 온 듯하다."},
	"손전등": {"icon": "res://assets/items/item-flashlight.png", "desc": "작은 금속 손전등. 배럴에 흠집이 많다.\n\n스위치를 눌러보면 희미하게 불이 들어온다. 배터리가 얼마 남지 않은 모양이다. 대피소까지 밤길을 걸어온 흔적이다."},
	"통조림": {"icon": "res://assets/items/item-can.png", "desc": "찌그러진 통조림. 라벨이 반쯤 벗겨져 내용물을 알 수 없고 유통기한 표시는 지워져 있다.\n\n흔들어보면 묵직한 소리가 난다. 요즘같이 먹을 게 귀한 때에 이런 걸 가진 사람은 죽어도 안 놓는다."},
	"가족 사진": {"icon": "res://assets/items/item-photo.png", "desc": "여러 번 접힌 가족 사진. 모서리가 닳을 대로 닳아 있다.\n\n사진 속 가족은 환하게 웃고 있다. 촬영 시기는 사태 이전으로 보인다. 주인이 이걸 버리지 않고 지니고 다닌 이유는 묻지 않아도 안다."},
	"빈 물통": {"icon": "res://assets/items/item-bottle.png", "desc": "비어있는 플라스틱 물통. 바닥에 물기만 조금 남아 있다.\n\n안쪽 벽에 옅은 탁한 얼룩이 있다. 어디서 물을 떠 마셨는지 물어볼 필요가 있다. 오염된 수원은 감염 경로가 될 수 있다."},
	"약품 상자": {"icon": "res://assets/items/item-medkit.png", "desc": "간단한 응급약품이 든 플라스틱 상자. 붕대와 소독약, 그리고 몇 알의 알약.\n\n알약 중에 해열제가 있다. 해열제를 상비하고 다닌다는 건... 열이 난 적이 있다는 뜻일 수도, 그냥 대비일 수도 있다."},
	"낡은 담요": {"icon": "res://assets/items/item-blanket.png", "desc": "여러 번 빨아 해진 담요. 한 귀퉁이가 찢어져 있다.\n\n젖었다 마른 흔적이 있다. 밖에서 밤을 지새운 사람의 물건이다. 추위에 떨었다면 단순히 날씨 때문이었을까."},
	"손목시계": {"icon": "res://assets/items/item-watch.png", "desc": "가죽줄의 낡은 손목시계. 아직 정확하게 작동한다.\n\n유리에 금이 가 있지만 소중히 관리된 흔적이 보인다. 누군가에게 물려받은 것일지도 모른다."},
	"지도 조각": {"icon": "res://assets/items/item-map.png", "desc": "찢어진 지도 조각. 어느 지역인지 알아보기 어렵다.\n\n볼펜으로 X 표시가 여러 개 그어져 있다. 봉쇄 구역을 피해 이동한 흔적으로 보인다. 이 사람이 어디를 거쳐 왔는지 물어볼 가치가 있다."},
	"라이터": {"icon": "res://assets/items/item-lighter.png", "desc": "금속 라이터. 기름은 반쯤 남은 듯하다.\n\n손때가 묻어 오래 쓴 물건이다. 흡연자의 것이거나, 불이 필요한 생활을 해온 사람의 것이다."},
	"소형 라디오": {"icon": "res://assets/items/item-radio.png", "desc": "안테나 달린 소형 라디오. 전원은 켜지지 않는다.\n\n배터리 덮개가 없다. 방송이 끊긴 지 오래라 쓸모가 없어졌지만, 주인은 아직 버리지 못한 모양이다."},
	"빵 조각": {"icon": "res://assets/items/item-bread.png", "desc": "딱딱하게 굳은 빵 조각. 절반 정도 남아 있다.\n\n아껴 먹은 흔적이 있다. 식량 사정이 좋지 않다는 건 이 사람뿐 아니라 바깥 모두의 이야기다."},
}'''
g = g[:old_block_start] + new_block + g[old_block_end:]
io.open(q, "w", encoding="utf-8", newline="\n").write(g)
print("item info detailed")
