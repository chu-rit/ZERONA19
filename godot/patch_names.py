# -*- coding: utf-8 -*-
# 이름 DB 200명(남 100/여 100) + 중복 방지 뽑기 주머니
import io
import json
import random

# ---- 이름 DB: 흔한 성씨 + 자연스러운 이름 조합 (중복 없음) ----
MALE = [
    "김민준", "이도현", "박지훈", "최성민", "정우진", "강태양", "조현우", "윤재민", "장동혁", "임준혁",
    "한승우", "오진호", "서태웅", "신건우", "권민석", "황시우", "안영수", "송주원", "류상현", "홍기훈",
    "김영호", "이정훈", "박상우", "최동현", "정진우", "강민수", "조성훈", "윤기범", "장재훈", "임태현",
    "한동훈", "오상민", "서준영", "신현수", "권태오", "황민기", "안재민", "송승현", "류진영", "홍성호",
    "김대성", "이병철", "박무열", "최강석", "정만식", "강두식", "조용필", "윤상철", "장복수", "임철민",
    "한규태", "오복남", "서장훈", "신팔복", "권오중", "황덕수", "안길동", "송만복", "류갑수", "홍성태",
    "김서준", "이하준", "박은우", "최이준", "정선우", "강지호", "조유찬", "윤시윤", "장건희", "임도윤",
    "한로운", "오이안", "서민재", "신지안", "권우주", "황연우", "안태오", "송해준", "류시온", "홍준석",
    "김철수", "이영민", "박종수", "최광수", "정인수", "강병수", "조명수", "윤정수", "장필수", "임경수",
    "한승민", "오재혁", "서동준", "신민호", "권성재", "황진성", "안기태", "송형민", "류재상", "홍우석",
]
FEMALE = [
    "김서연", "이지우", "박하늘", "최수아", "정민서", "강채원", "조윤서", "윤지민", "장소연", "임예은",
    "한지효", "오수빈", "서예진", "신유진", "권은서", "황다은", "안소민", "송하윤", "류채린", "홍서윤",
    "김미영", "이정희", "박순자", "최옥희", "정영희", "강말순", "조분이", "윤길순", "장점순", "임화자",
    "한복순", "오갑순", "서정자", "신순희", "권옥자", "황영자", "안춘자", "송기순", "류명숙", "홍인순",
    "김가은", "이나연", "박다현", "최서진", "정윤아", "강지현", "조민지", "윤수연", "장은비", "임세영",
    "한소희", "오유나", "서진아", "신혜원", "권가영", "황보라", "안채영", "송민경", "류예림", "홍지수",
    "김영숙", "이미숙", "박경희", "최현숙", "정은숙", "강미자", "조순옥", "윤복자", "장정순", "임금순",
    "한연희", "오선영", "서미경", "신은경", "권혜진", "황수정", "안정민", "송지영", "류현주", "홍은주",
    "김태희", "이채은", "박소율", "최아라", "정하영", "강예나", "조시은", "윤슬기", "장인영", "임주희",
    "한가람", "오별하", "서봄이", "신하린", "권해린", "황루비", "안단비", "송여름", "류가을", "홍겨울",
]
assert len(MALE) == 100 and len(FEMALE) == 100
assert len(set(MALE)) == 100 and len(set(FEMALE)) == 100
assert not (set(MALE) & set(FEMALE))

# ---- game-config.json 갱신 ----
cfg = json.load(open("game-config.json", encoding="utf-8"))
cfg["visitor"].pop("names", None)
cfg["visitor"]["names_male"] = MALE
cfg["visitor"]["names_female"] = FEMALE
with io.open("game-config.json", "w", encoding="utf-8", newline="\n") as f:
    f.write(json.dumps(cfg, ensure_ascii=False, indent=2))

# ---- game_state.gd 패치 ----
p = "godot/scripts/game_state.gd"
src = io.open(p, encoding="utf-8").read()

# 1) 이름 주머니 상태 추가
old = "var _next_uid := 1"
new = """var _next_uid := 1

# 게임당 이름 주머니 — 비복원 추출이라 같은 게임에서 이름 중복 없음
var name_bag: Array = []

func draw_name() -> String:
	if name_bag.is_empty():
		name_bag = visitor_config.names_male + visitor_config.names_female
		name_bag.shuffle()
	return name_bag.pop_back()"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 2) create_visitor에서 주머니 추출
old = "\tvar vname: String = pick(visitor_config.names)"
new = "\tvar vname: String = draw_name()"
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 3) 성별 판정 — FEMALE_NAMES 상수 제거
old = 'const FEMALE_NAMES := ["이서연", "최지우", "윤채원", "한수진"]\n\n'
assert src.count(old) == 1
src = src.replace(old, "", 1)
old = '\tvar gender := "female" if vname in FEMALE_NAMES else "male"'
new = '\tvar gender := "female" if vname in visitor_config.names_female else "male"'
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 4) start_new_game에서 주머니 초기화 (주민 생성보다 먼저)
old = """	disease = pick(candidates if candidates.size() > 0 else config.disease.variants)
	day = 0
	accepted = []"""
new = """	disease = pick(candidates if candidates.size() > 0 else config.disease.variants)
	day = 0
	name_bag = visitor_config.names_male + visitor_config.names_female
	name_bag.shuffle()
	accepted = []"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

# 5) 세이브/로드에 주머니 포함
old = '"next_uid": _next_uid,'
new = '"next_uid": _next_uid,\n\t\t"name_bag": name_bag,'
assert src.count(old) == 1
src = src.replace(old, new, 1)
old = "\t_next_uid = int(data.get(\"next_uid\", 1000))"
new = """	_next_uid = int(data.get("next_uid", 1000))
	name_bag = []
	for nm in data.get("name_bag", []):
		name_bag.append(nm)"""
assert src.count(old) == 1
src = src.replace(old, new, 1)

io.open(p, "w", encoding="utf-8", newline="\n").write(src)
print("ok")
