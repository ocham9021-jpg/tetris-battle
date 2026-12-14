extends Control
# 테트리스 블록 전투 - 간단 시험판

const COL := {
	"red": ["빨강", Color("e53935"), ["불", "폭발"]],
	"green": ["초록", Color("3fa34d"), ["풀", "벌레"]],
	"blue": ["파랑", Color("1e63d6"), ["물", "어둠"]],
	"purple": ["보라", Color("8e3fc4"), ["독", "저주"]],
	"sky": ["하늘", Color("22a9dc"), ["바람", "얼음"]],
	"orange": ["주황", Color("f07c00"), ["땅", "금속"]],
	"yellow": ["노랑", Color("d9ad00"), ["빛", "번개"]],
}
# Vector2i(행, 열). 3x3 판이라 I 블록은 빠짐
const SH := {
	"O": [Vector2i(0,0), Vector2i(0,1), Vector2i(1,0), Vector2i(1,1)],
	"T": [Vector2i(0,0), Vector2i(0,1), Vector2i(0,2), Vector2i(1,1)],
	"L": [Vector2i(0,0), Vector2i(1,0), Vector2i(2,0), Vector2i(2,1)],
	"J": [Vector2i(0,1), Vector2i(1,1), Vector2i(2,1), Vector2i(2,0)],
	"S": [Vector2i(0,1), Vector2i(0,2), Vector2i(1,0), Vector2i(1,1)],
	"Z": [Vector2i(0,0), Vector2i(0,1), Vector2i(1,1), Vector2i(1,2)],
}
const WP := ["검", "활", "지팡이", "창", "도끼", "망치", "단검", "방패", "갑옷"]
# 이름, 색, 체력, 공격력, 최소 속도, 최대 속도
const EN := [
	["불도깨비","red",30,5,1,2], ["폭탄 쥐","red",20,3,2,3], ["화염 도마뱀","red",35,6,1,2],
	["덩굴 벌집","green",35,4,1,2], ["꽃 사마귀","green",25,6,2,3], ["씨앗 나무","green",45,3,1,1],
	["늪 그림자","blue",30,4,1,3], ["물개구리","blue",25,4,2,3], ["어둠 박쥐","blue",20,4,3,4],
	["독거미","purple",25,3,2,3], ["저주 인형","purple",30,4,1,2], ["독버섯","purple",40,2,1,1],
	["눈보라 새","sky",25,5,2,4], ["얼음 늑대","sky",30,5,2,3], ["바람 요정","sky",20,4,1,4],
	["강철 골렘","orange",50,9,1,1], ["바위 거북","orange",55,4,1,1], ["녹슨 기사","orange",40,5,1,2],
	["번개 정령","yellow",25,5,3,4], ["빛의 수호자","yellow",35,4,2,3], ["천둥 매","yellow",25,4,3,4],
]

# 무기가 닿는 적 자리 (빈 배열: 지팡이=전체, 방패·갑옷=나)
const REACH := {"검": [1, 2], "단검": [1, 2], "망치": [1, 2], "도끼": [1], "창": [1, 2, 3], "활": [2, 3, 4], "지팡이": [], "방패": [], "갑옷": []}
# 이 순서에 쓰면 보너스
const BONUS := {"검": 2, "활": 3, "지팡이": 3, "창": 2, "도끼": 3, "망치": 1, "단검": 1, "방패": 1, "갑옷": 2}
const BONUS_TXT := {"검": "이번 턴 이미 맞은 적이면 피해 2배", "활": "4번 자리 적에게 피해 +3", "지팡이": "고른 색 효과가 적 전체에",
	"창": "맞은 적을 뒤로 한 칸 밀기", "도끼": "피해 +5", "망치": "기절 확정 + 앞으로 당기기", "단검": "두 번 공격",
	"방패": "막기 +4", "갑옷": "체력 3 회복"}
const BG := Color("1b1640")
const PANEL := Color("2a2360")
const ACC := Color("ffd23f")
const MUTE := Color("b7aee6")

var P := {}
var blocks := []
var place := {}
var ens := []
var tgt := {}
var aim := -1
var uid_n := 0
var hit_turn := {}
var ord := {}
var ord_shape := ""
var busy := false
var turn := 0
var sel := -1
var logs := []
var phase := "prep"
var use := {}
var order := []
const BLK := [Color("ffffff"), Color("ff7ad9"), Color("9dff5c")]
var tie := {}
var hint_l: Label
var order_p: PanelContainer
var phase_l: Label
var shape_box: HBoxContainer
var shape_l: Label
var first_battle := true
var on_col := {}
var col_p: PanelContainer
var col_l: Label

var info_l: Label
var hp_bar: ProgressBar
var pst_l: Label
var en_box: HBoxContainer
var stage: HBoxContainer
var pl_box: VBoxContainer
var order_l: Label
var board: GridContainer
var cells := []
var hand_box: HFlowContainer
var rot_b: Button
var clr_b: Button
var go_b: Button
var log_l: Label
var ov: PanelContainer
var ov_t: Label
var ov_p: Label
var ov_b: Button
var ov_fn: Callable


func _ready() -> void:
	randomize()
	_build_ui()
	new_game()


# ---------- 화면 만들기 ----------
func sb(c: Color, r := 12, bc := Color(0,0,0,0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.border_color = bc
	s.set_border_width_all(bw)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func style_btn(b: Button, c: Color, bc := Color(0,0,0,0), bw := 0, fc := Color.WHITE) -> void:
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, sb(c, 12, bc, bw))
	for fs in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(fs, fc)

func lbl(t := "", size := 16, c := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 14)
	sc.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)

	var head := HBoxContainer.new()
	var title := lbl("테트리스 블록 전투", 28, Color.WHITE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	info_l = lbl("", 14, MUTE)
	info_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info_l.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(info_l)
	v.add_child(head)

	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(0, 14)
	hp_bar.add_theme_stylebox_override("background", sb(Color(0,0,0,0.4), 7))
	hp_bar.add_theme_stylebox_override("fill", sb(Color("4ee07a"), 7))
	v.add_child(hp_bar)
	pst_l = lbl("", 13, MUTE)
	v.add_child(pst_l)

	phase_l = lbl("", 22, ACC)
	phase_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(phase_l)

	shape_l = lbl("", 14, MUTE)
	shape_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(shape_l)
	shape_box = HBoxContainer.new()
	shape_box.alignment = BoxContainer.ALIGNMENT_CENTER
	shape_box.add_theme_constant_override("separation", 6)
	for k in SH.keys():
		var sbn := Button.new()
		sbn.text = k
		sbn.custom_minimum_size = Vector2(64, 48)
		sbn.add_theme_font_size_override("font_size", 20)
		sbn.pressed.connect(_on_shape.bind(k))
		shape_box.add_child(sbn)
	v.add_child(shape_box)

	# 전투 무대: 왼쪽 나, 오른쪽 적
	stage = HBoxContainer.new()
	stage.add_theme_constant_override("separation", 10)
	pl_box = VBoxContainer.new()
	pl_box.custom_minimum_size = Vector2(96, 0)
	pl_box.add_theme_constant_override("separation", 4)
	stage.add_child(pl_box)
	var vs := lbl("VS", 16, MUTE)
	vs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stage.add_child(vs)
	en_box = HBoxContainer.new()
	en_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	en_box.add_theme_constant_override("separation", 6)
	stage.add_child(en_box)
	v.add_child(stage)

	order_p = PanelContainer.new()
	order_p.add_theme_stylebox_override("panel", sb(PANEL))
	order_l = lbl("", 14)
	order_p.add_child(order_l)
	v.add_child(order_p)

	col_p = PanelContainer.new()
	col_l = lbl("", 18)
	col_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col_p.add_child(col_l)
	v.add_child(col_p)

	var bc := CenterContainer.new()
	board = GridContainer.new()
	board.columns = 3
	board.add_theme_constant_override("h_separation", 6)
	board.add_theme_constant_override("v_separation", 6)
	for i in 9:
		var b := Button.new()
		b.custom_minimum_size = Vector2(96, 96)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(_on_cell.bind(i / 3, i % 3))
		board.add_child(b)
		cells.append(b)
	bc.add_child(board)
	v.add_child(bc)

	hint_l = lbl("", 13, MUTE)
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint_l)

	hand_box = HFlowContainer.new()
	hand_box.alignment = FlowContainer.ALIGNMENT_CENTER
	hand_box.add_theme_constant_override("h_separation", 8)
	hand_box.add_theme_constant_override("v_separation", 8)
	v.add_child(hand_box)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	rot_b = _mk_btn("돌리기", Color("3c3480"), Color.WHITE)
	rot_b.pressed.connect(_on_rot)
	clr_b = _mk_btn("다 빼기", Color("3c3480"), Color.WHITE)
	clr_b.pressed.connect(_on_clear)
	go_b = _mk_btn("전투!", ACC, Color("221a00"))
	go_b.pressed.connect(_on_go)
	for b in [rot_b, clr_b, go_b]:
		row.add_child(b)
	v.add_child(row)

	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", sb(Color(0,0,0,0.3)))
	lp.custom_minimum_size = Vector2(0, 160)
	log_l = lbl("", 14)
	log_l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lp.add_child(log_l)
	v.add_child(lp)

	var rules := lbl("무기: 검 6 / 활 5(맨 뒤 적) / 지팡이 3(전체) / 창 5+옆 3 / 도끼 10(느림) / 망치 4+기절 / 단검 3(빠름) / 방패 막기 6 / 갑옷 계속 막기 1\n\n속성(공순블 안에서 켠 색의 칸마다): 불 화상 · 폭발 옆 적 2 · 풀 씨앗(2턴 뒤 4씩) · 벌레 치명타 30% · 물 적 공격 -2 · 어둠 다음 공격 빗나감 50% · 독 2 쌓기 · 저주 받는 피해 +30% · 바람 속도+1 · 얼음 적 속도-1 · 땅 막기 3 · 금속 속도-1 피해+50% · 빛 내 나쁜 상태 지우기 · 번개 무조건 먼저\n\n준비: 블록을 누르고 판의 빈칸을 누르면 그 칸을 덮도록 놓여요. 놓인 블록을 누르면 빠져요.\n전투: 매 턴 공격순서 블록이 랜덤으로 놓여요. 걸린 칸의 속성은 처음엔 꺼져 있고, 칸을 누르면 그 색이 전부 켜져요(한 턴에 한 색만). 블록 카드로 쓸 블록을 고르고 공격! 같은 속도면 순서는 랜덤. 적을 누르면 공격 대상이 바뀌어요.", 13, MUTE)
	v.add_child(rules)

	# 결과 창
	ov = PanelContainer.new()
	ov.add_theme_stylebox_override("panel", sb(PANEL, 18, ACC, 3))
	ov.set_anchors_preset(Control.PRESET_CENTER)
	ov.custom_minimum_size = Vector2(320, 200)
	ov.position = Vector2(-160, -100)
	var ovv := VBoxContainer.new()
	ovv.alignment = BoxContainer.ALIGNMENT_CENTER
	ovv.add_theme_constant_override("separation", 12)
	ov_t = lbl("", 28, ACC)
	ov_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_p = lbl("", 16)
	ov_p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov_b = _mk_btn("", ACC, Color("221a00"))
	ov_b.pressed.connect(func(): ov.visible = false; ov_fn.call())
	ovv.add_child(ov_t)
	ovv.add_child(ov_p)
	ovv.add_child(ov_b)
	ov.add_child(ovv)
	ov.visible = false
	add_child(ov)

func _mk_btn(t: String, c: Color, fc: Color) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(110, 48)
	b.add_theme_font_size_override("font_size", 18)
	style_btn(b, c, Color(0,0,0,0), 0, fc)
	return b


# ---------- 도우미 ----------
func pick(a: Array):
	return a[randi() % a.size()]

func norm(cs: Array) -> Array:
	var mr := 99
	var mc := 99
	for c in cs:
		mr = min(mr, c.x)
		mc = min(mc, c.y)
	var out := []
	for c in cs:
		out.append(Vector2i(c.x - mr, c.y - mc))
	return out

func rot(cs: Array) -> Array:
	var out := []
	for c in cs:
		out.append(Vector2i(c.y, -c.x))
	return norm(out)

func lg(t: String) -> void:
	logs.push_front(t)
	if logs.size() > 40:
		logs.pop_back()
	log_l.text = "\n".join(logs.slice(0, 9))

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


# ---------- 게임 진행 ----------
func new_block(i: int) -> Dictionary:
	var s: String = pick(SH.keys())
	var cl := []
	for _n in 4:
		var k: String = pick(COL.keys())
		cl.append({"k": k, "a": pick(COL[k][2])})
	return {"id": i, "s": s, "cs": SH[s].duplicate(), "w": pick(WP), "cl": cl}

func new_game() -> void:
	P = {"hp": 50, "max": 50, "gold": 0, "armor": 0, "burn": 0, "poison": 0, "weak": 0, "block": 0}
	blocks = [new_block(0), new_block(1), new_block(2)]
	place = {}
	ord_shape = ""
	first_battle = true
	logs.clear()
	new_battle()

func new_battle() -> void:
	ens = []
	phase = "prep"
	ord = {}
	use = {}
	sel = -1
	turn = 0
	lg("전투 전 준비: 블록을 배치하세요")
	render()

func start_battle() -> void:
	first_battle = false
	lg("공격순서 블록 모양: " + ord_shape)
	ens = []
	for _n in randi_range(2, 4):
		var e: Array = pick(EN)
		uid_n += 1
		ens.append({"uid": uid_n, "n": e[0], "k": e[1], "hp": e[2], "max": e[2], "atk": e[3], "s0": e[4], "s1": e[5],
			"spd": 0, "tie": 0.0, "burn": 0, "poison": 0, "seed": 0, "seedT": 0, "curse": 0, "weak": 0,
			"blind": false, "stun": false, "bonus": 0})
	P.armor = 0
	turn = 0
	var names := []
	for e in ens:
		names.append(e.n)
	phase = "battle"
	sel = -1
	lg("── 전투 시작: " + ", ".join(names) + " ──")
	new_turn()

func new_turn() -> void:
	turn += 1
	P.block = 0
	var cs: Array = SH[ord_shape].duplicate()
	for _n in randi() % 4:
		cs = rot(cs)
	var h := 0
	var w := 0
	for c in cs:
		h = max(h, c.x + 1)
		w = max(w, c.y + 1)
	var orr := randi() % (4 - h)
	var occ_c := randi() % (4 - w)
	ord = {}
	for c in cs:
		ord[Vector2i(c.x + orr, c.y + occ_c)] = true
	for e in ens:
		if e.hp > 0:
			e.spd = randi_range(e.s0, e.s1)
			if e.n == "바람 요정":
				e.spd = min(4, e.spd + turn - 1)
	tie = {}
	use = {}
	order = []
	tgt = {}
	aim = -1
	hit_turn = {}
	on_col = {}
	tie["p"] = randf() * 0.5
	for e in ens:
		e.tie = randf() * 0.5
	sel = -1
	render()

func occ() -> Dictionary:
	var m := {}
	for id in place:
		var ps: Array = place[id]
		for i in ps.size():
			m[ps[i]] = {"id": id, "i": i}
	return m

func block_info(b: Dictionary):
	if not place.has(b.id):
		return null
	if phase != "battle":
		return {"n": -1}
	var ps: Array = place[b.id]
	var at := []
	var n := 0
	for i in ps.size():
		if ord.has(ps[i]):
			n += 1
			if on_col.has(b.cl[i].k):
				at.append(b.cl[i].a)
	if n == 0:
		return {"n": 0}
	var s := n
	for a in at:
		if a == "바람": s += 1
		if a == "금속": s -= 1
	if b.w == "단검": s += 1
	if b.w == "도끼": s -= 1
	if "번개" in at: s = 99
	return {"n": n, "at": at, "spd": max(0, s)}

func pos_of(e: Dictionary) -> int:
	return alive().find(e) + 1

func reachable(w: String) -> Array:
	var al := alive()
	if w == "방패" or w == "갑옷": return []
	if w == "지팡이": return al
	var out := []
	for e in al:
		if pos_of(e) in REACH[w]: out.append(e)
	return out

func enemy_by_uid(u: int):
	for e in ens:
		if e.uid == u: return e
	return null

func cur_target(b: Dictionary):
	var r := reachable(b.w)
	if r.is_empty(): return null
	var e = enemy_by_uid(tgt.get(b.id, -1))
	if e != null and e in r: return e
	return r[0]

func my_hits(e: Dictionary) -> String:
	var out := []
	for k in order.size():
		var b: Dictionary = blocks[order[k]]
		if b.w == "방패" or b.w == "갑옷": continue
		var hit := false
		if b.w == "지팡이":
			hit = e.hp > 0
		else:
			var t = cur_target(b)
			hit = t == e
			if b.w == "창" and not hit and t != null:
				hit = pos_of(e) == pos_of(t) + 1
		if hit: out.append("%d번 %s(%s)" % [k + 1, b.w, b.s])
	return ", ".join(out)

func intent(e: Dictionary) -> String:
	if e.hp <= 0: return "쓰러짐"
	if e.stun: return "기절해서 쉼"
	var d: int = max(0, e.atk + e.bonus - (2 if e.weak else 0))
	var t := "공격 %d" % d
	match e.k:
		"red": t += " + 화상"
		"purple": t += " + 독"
		"blue": t += " + 약화"
	if e.blind: t += " (빗나갈 수 있음)"
	return t

func st_txt(o: Dictionary) -> String:
	var s := []
	if o.get("burn", 0): s.append("화상%d" % o.burn)
	if o.get("poison", 0): s.append("독%d" % o.poison)
	if o.get("seed", 0): s.append("씨앗%d" % o.seed)
	if o.get("curse", 0): s.append("저주")
	if o.get("weak", 0): s.append("약화")
	if o.get("blind", false): s.append("어둠")
	if o.get("stun", false): s.append("기절")
	return " · ".join(s)

func queue() -> Array:
	var q := []
	if phase == "battle":
		var picked := []
		var slots := []
		for id in order:
			var f = block_info(blocks[id])
			if f != null and f.n > 0:
				picked.append(blocks[id])
				slots.append(f.spd)
		slots.sort()
		slots.reverse()
		for k in picked.size():
			q.append({"t": "p", "b": picked[k], "slot": order.find(picked[k].id) + 1, "spd": slots[k] + tie.get("p", 0.25) - k * 0.001, "key": "p%d" % picked[k].id})
	for e in alive():
		q.append({"t": "e", "e": e, "spd": e.spd + e.tie, "key": "e%d" % e.uid})
	q.sort_custom(func(a, b): return a.spd > b.spd)
	return q

func alive() -> Array:
	return ens.filter(func(e): return e.hp > 0)


# ---------- 그리기 ----------
func render() -> void:
	info_l.text = "체력 %d/%d\n골드 %d · %d턴" % [P.hp, P.max, P.gold, turn]
	hp_bar.max_value = P.max
	hp_bar.value = max(0, P.hp)
	var ps := st_txt(P)
	if P.armor: ps += (" · " if ps != "" else "") + "갑옷%d" % P.armor
	pst_l.text = ps

	for c in pl_box.get_children():
		c.queue_free()
	pl_box.add_child(_bubble("방패 %d" % P.block if P.block > 0 else " ", Color("3c3480")))
	var pb := PanelContainer.new()
	pb.custom_minimum_size = Vector2(96, 96)
	pb.add_theme_stylebox_override("panel", sb(Color("2f6fd6"), 14, Color.WHITE, 3))
	var pn := lbl("나\n(플레이어)", 15)
	pn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pb.add_child(pn)
	pl_box.add_child(pb)
	pl_box.add_child(_mini_hp(P.hp, P.max, Color("4ee07a")))
	pl_box.add_child(lbl("%d/%d" % [max(0, P.hp), P.max], 12))
	var pstx := st_txt(P)
	if P.armor: pstx += (" · " if pstx != "" else "") + "갑옷%d" % P.armor
	pl_box.add_child(lbl(pstx, 11, Color("ffb3b3")))

	for c in en_box.get_children():
		c.queue_free()
	var reach_now := reachable(blocks[aim].w) if aim >= 0 else []
	for e in alive():
		var col_v := VBoxContainer.new()
		col_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_v.add_theme_constant_override("separation", 4)
		# 위: 이번 턴 행동
		col_v.add_child(_bubble(intent(e), Color("7a1f2b")))
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 96)
		b.add_theme_font_size_override("font_size", 12)
		b.text = "%d번\n%s\n속도 %d" % [pos_of(e), e.n, e.spd]
		var col: Color = COL[e.k][1]
		var can: bool = aim >= 0 and e in reach_now
		style_btn(b, Color(col, 0.55) if (aim < 0 or can) else Color(col, 0.2), ACC if can else Color.WHITE, 5 if can else 1)
		b.pressed.connect(_on_enemy.bind(e.uid))
		col_v.add_child(b)
		col_v.add_child(_mini_hp(e.hp, e.max, Color("ff5c6c")))
		var hl := lbl("%d/%d" % [max(0, e.hp), e.max], 11)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col_v.add_child(hl)
		# 아래: 상태 이상
		var stl := lbl(st_txt(e), 11, Color("ffb3b3"))
		stl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col_v.add_child(stl)
		var mh := my_hits(e)
		if mh != "":
			var ml := lbl("◀ " + mh, 11, ACC)
			ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col_v.add_child(ml)
		en_box.add_child(col_v)

	var m := occ()
	for r in 3:
		for c in 3:
			var cb: Button = cells[r * 3 + c]
			var key := Vector2i(r, c)
			var o = m.get(key)
			var inord := ord.has(key)
			var fill := Color(0, 0, 0, 0.35)
			cb.text = ""
			if o != null:
				var bk: Dictionary = blocks[o.id]
				fill = COL[bk.cl[o.i].k][1]
				cb.text = "%d %s\n%s" % [o.id + 1, bk.w, bk.cl[o.i].a]
			if o != null and phase == "battle":
				var ck: String = blocks[o.id].cl[o.i].k
				if not inord or not on_col.has(ck):
					fill = Color(fill, 0.35)
			var st := sb(fill, 10, BLK[o.id] if o != null else Color(0,0,0,0), 4 if o != null else 0)
			if inord:
				st.shadow_color = ACC
				st.shadow_size = 6
			for nm in ["normal", "hover", "pressed", "focus", "disabled"]:
				cb.add_theme_stylebox_override(nm, st)
			cb.add_theme_color_override("font_color", Color.WHITE)

	var parts := []
	for x in queue():
		if x.t == "p":
			parts.append("[내 %s %s]" % [x.b.w, "번개" if x.spd > 50 else str(int(x.spd))])
		else:
			parts.append("%s %d" % [x.e.n, int(x.spd)])
	stage.visible = phase == "battle"
	col_p.visible = phase == "battle"
	if on_col.is_empty():
		col_p.add_theme_stylebox_override("panel", sb(Color(0,0,0,0.3), 12, MUTE, 2))
		col_l.text = "고른 색: 없음 — 빛나는 칸을 눌러 색을 골라요"
	else:
		var ck: String = on_col.keys()[0]
		col_p.add_theme_stylebox_override("panel", sb(COL[ck][1], 12, Color.WHITE, 3))
		col_l.text = "고른 색: %s (%s / %s)" % [COL[ck][0], COL[ck][2][0], COL[ck][2][1]]
	shape_box.visible = phase == "prep" and first_battle
	shape_l.visible = shape_box.visible
	shape_l.text = "공격순서 블록 모양을 골라요 (처음 한 번만)" + ((" — 지금: " + ord_shape) if ord_shape != "" else "")
	for sbn in shape_box.get_children():
		style_btn(sbn, ACC if sbn.text == ord_shape else Color("3c3480"), Color(0,0,0,0), 0, Color("221a00") if sbn.text == ord_shape else Color.WHITE)
	order_p.visible = phase == "battle"
	phase_l.text = "전투 전 준비" if phase == "prep" else "전투 중"
	if phase == "prep":
		order_l.text = "준비 중: 블록을 판에 배치하세요. 전투에 들어가면 공격순서 블록이 랜덤으로 놓여요."
		hint_l.text = "블록을 누르고 판의 빈칸을 누르면 그 칸을 덮도록 놓여요. 놓인 블록을 누르면 빠져요."
	else:
		var cols := []
		for k in on_col: cols.append(COL[k][0])
		order_l.text = "행동 순서: " + (" → ".join(parts) if parts.size() else "고른 블록이 없어요") + "\n쓸 색: " + (", ".join(cols) if cols.size() else "없음 (공순블 안 칸을 눌러 한 색을 골라요)")
		hint_l.text = "노랗게 빛나는 칸 = 공격순서 블록. 그 안 칸을 누르면 그 색이 켜져요(한 턴에 한 색). 블록 카드를 누르면 순서에 들어가고, 노랗게 빛나는 적(닿는 적)을 눌러 대상을 정해요. 카드를 한 번 더 누르면 대상 다시 고르기, 또 누르면 빠져요."
		if aim >= 0:
			hint_l.text = "%d번 블록(%s)이 때릴 적을 골라요 — 노랗게 빛나는 적이 닿는 적이에요." % [aim + 1, blocks[aim].w]

	for c in hand_box.get_children():
		c.queue_free()
	for b in blocks:
		hand_box.add_child(_hand_card(b))

	go_b.text = "전투하러 가기" if phase == "prep" else "공격!"
	go_b.disabled = busy or (phase == "prep" and (place.is_empty() or ord_shape == ""))
	rot_b.disabled = busy or sel < 0 or phase != "prep"
	clr_b.disabled = busy or phase != "prep"

func _bubble(t: String, c: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(c, 8))
	var l := lbl(t, 11)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p

func _mini_hp(v: int, mx: int, c: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 10)
	pb.max_value = mx
	pb.value = max(0, v)
	pb.add_theme_stylebox_override("background", sb(Color(0,0,0,0.4), 5))
	pb.add_theme_stylebox_override("fill", sb(c, 5))
	return pb

func _hand_card(b: Dictionary) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(160, 200)
	var used := place.has(b.id)
	var hl: bool = sel == b.id or (phase == "battle" and use.has(b.id))
	style_btn(btn, Color(PANEL, 0.5) if used and phase == "prep" else PANEL, ACC if hl else BLK[b.id], 5 if hl else 2)
	btn.pressed.connect(_on_hand.bind(b.id))
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := lbl("%d  %s (%s)" % [b.id + 1, b.w, b.s], 16)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	var h := 0
	var w := 0
	for c in b.cs:
		h = max(h, c.x + 1)
		w = max(w, c.y + 1)
	var g := GridContainer.new()
	g.columns = w
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var idx := {}
	for i in b.cs.size():
		idx[b.cs[i]] = i
	for r in h:
		for c in w:
			var cell := PanelContainer.new()
			cell.custom_minimum_size = Vector2(28, 28)
			cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var k := Vector2i(r, c)
			if idx.has(k):
				var cl: Dictionary = b.cl[idx[k]]
				cell.add_theme_stylebox_override("panel", sb(COL[cl.k][1], 5))
				var cl_l := lbl(cl.a, 10)
				cl_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				cl_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
				cell.add_child(cl_l)
			else:
				cell.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			g.add_child(cell)
	vb.add_child(g)
	var f = block_info(b)
	var st := "손에 있음"
	if f != null:
		if f.n < 0: st = "판에 놓임"
		elif f.n == 0: st = "공순블에 안 걸림"
		else:
			if use.has(b.id):
				var tt0 = cur_target(b)
				st = "순서 %d번 → %s" % [order.find(b.id) + 1, "나" if b.w in ["방패", "갑옷"] else ("전체" if b.w == "지팡이" else (tt0.n if tt0 != null else "닿는 적 없음"))]
				if order.find(b.id) + 1 == BONUS[b.w]: st += "\n★ 보너스!"
			else:
				st = "눌러서 순서 넣기"
	st += "\n%d번에 쓰면: %s" % [BONUS[b.w], BONUS_TXT[b.w]]
	var s_l := lbl(st, 12, MUTE)
	s_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(s_l)
	btn.add_child(vb)
	return btn


# ---------- 입력 ----------
func _on_shape(k: String) -> void:
	if phase != "prep" or not first_battle: return
	ord_shape = k
	render()

func _on_hand(id: int) -> void:
	if busy: return
	if phase == "battle":
		_toggle_use(id)
		return
	place.erase(id)
	sel = -1 if sel == id else id
	render()

func _on_rot() -> void:
	if sel < 0 or busy: return
	blocks[sel].cs = rot(blocks[sel].cs)
	render()

func _on_clear() -> void:
	if busy: return
	place = {}
	render()

func _on_enemy(u: int) -> void:
	if busy or aim < 0: return
	var e = enemy_by_uid(u)
	if e == null or not (e in reachable(blocks[aim].w)): return
	tgt[aim] = u
	aim = -1
	render()

func _toggle_use(id: int) -> void:
	var f = block_info(blocks[id])
	if f == null or f.n <= 0: return
	var self_or_all: bool = blocks[id].w in ["방패", "갑옷", "지팡이"]
	if use.has(id):
		if aim != id and not self_or_all:
			aim = id
		else:
			use.erase(id)
			order.erase(id)
			tgt.erase(id)
			aim = -1
	else:
		use[id] = true
		order.append(id)
		aim = -1 if self_or_all else id
	render()

func _on_cell(r: int, c: int) -> void:
	if busy: return
	var m := occ()
	var key := Vector2i(r, c)
	if phase == "battle":
		if m.has(key) and ord.has(key):
			var ck: String = blocks[m[key].id].cl[m[key].i].k
			if on_col.has(ck): on_col = {}
			else: on_col = {ck: true}
			render()
		return
	if m.has(key):
		place.erase(m[key].id)
		render()
		return
	if sel < 0: return
	var b: Dictionary = blocks[sel]
	place.erase(sel)
	var m2 := occ()
	# 누른 칸을 덮는 위치 중 들어가는 곳을 찾음
	var ps := []
	for anchor in b.cs:
		var cand := []
		var ok := true
		for cc in b.cs:
			var p := Vector2i(cc.x - anchor.x + r, cc.y - anchor.y + c)
			if p.x < 0 or p.y < 0 or p.x > 2 or p.y > 2 or m2.has(p):
				ok = false
				break
			cand.append(p)
		if ok:
			ps = cand
			break
	if ps.is_empty():
		lg("거기엔 안 들어가요")
		hint_l.text = "거기엔 안 들어가요! 다른 칸을 누르거나 돌려 보세요."
		return
	place[sel] = ps
	sel = -1
	render()


# ---------- 전투 ----------
func hit_e(e: Dictionary, d: int, why := "") -> void:
	if e.hp <= 0: return
	if e.curse: d = roundi(d * 1.3)
	e.hp -= d
	lg("%s에게 %d 피해%s" % [e.n, d, (" (" + why + ")") if why != "" else ""])
	if e.hp <= 0:
		lg(e.n + " 쓰러짐!")
		if e.n == "폭탄 쥐":
			hit_p(8, "폭탄 쥐 폭발")

func hit_p(d: int, why := "") -> void:
	d = max(0, d - P.armor)
	var bl: int = min(P.block, d)
	P.block -= bl
	d -= bl
	P.hp -= d
	lg("내가 %d 피해%s%s" % [d, (" (%d 막음)" % bl) if bl else "", (" - " + why) if why != "" else ""])

func swap_pos(e: Dictionary, step: int) -> void:
	var al := alive()
	var i := al.find(e)
	var j := i + step
	if i < 0 or j < 0 or j >= al.size(): return
	var other: Dictionary = al[j]
	var a := ens.find(e)
	var c := ens.find(other)
	ens[a] = other
	ens[c] = e

func p_act(b: Dictionary, slot: int) -> void:
	var f = block_info(b)
	if f == null or f.n == 0: return
	var at: Array = f.at
	var bonus: bool = slot == BONUS[b.w]
	var mul := 1.0
	for a in at:
		if a == "금속": mul *= 1.5
	for a in at:
		if a == "벌레" and randf() < 0.3:
			mul *= 2.0
			lg("벌침 치명타!")
			break
	var dm := func(n: int) -> int: return max(0, roundi(n * mul) - (2 if P.weak else 0))
	lg("▶ %d번 %s 발동%s (%s)" % [slot, b.w, " ★" if bonus else "", ",".join(at)])
	var t = cur_target(b)
	if t == null and not (b.w in ["방패", "갑옷"]):
		lg("닿는 적이 없어요")
		return
	match b.w:
		"검":
			var d: int = dm.call(6)
			if bonus and hit_turn.has(t.uid): d *= 2
			hit_e(t, d)
		"활":
			hit_e(t, dm.call(5) + (3 if bonus and pos_of(t) == 4 else 0))
		"지팡이":
			for e in alive(): hit_e(e, dm.call(3))
		"창":
			var p0 := pos_of(t)
			hit_e(t, dm.call(5))
			var al := alive()
			var nxt = null
			for e in al:
				if pos_of(e) == p0 + 1 and e != t: nxt = e
			if nxt != null: hit_e(nxt, dm.call(3), "관통")
			if bonus and t.hp > 0:
				swap_pos(t, 1)
				lg(t.n + " 뒤로 밀림")
		"도끼":
			hit_e(t, dm.call(10) + (5 if bonus else 0))
		"망치":
			hit_e(t, dm.call(4))
			if t.hp > 0 and (bonus or randf() < 0.5):
				t.stun = true
				lg(t.n + " 기절")
			if bonus and t.hp > 0:
				swap_pos(t, -1)
				lg(t.n + " 앞으로 당겨짐")
		"단검":
			hit_e(t, dm.call(3))
			if bonus: hit_e(t, dm.call(3), "두 번째")
		"방패":
			var bl := 10 if bonus else 6
			P.block += bl
			lg("방패로 %d 막기 준비" % bl)
		"갑옷":
			if P.armor < 3: P.armor += 1
			lg("갑옷 %d" % P.armor)
			if bonus:
				P.hp = min(P.max, P.hp + 3)
				lg("체력 3 회복")
	if t != null: hit_turn[t.uid] = true
	var targets := []
	if b.w == "지팡이":
		if bonus: targets = alive()
		elif alive().size() > 0: targets = [alive()[0]]
	elif t != null and t.hp > 0:
		targets = [t]
	for a in at:
		match a:
			"땅": P.block += 3
			"빛":
				P.burn = 0
				P.poison = 0
				P.weak = 0
				lg("빛: 나쁜 상태 지움")
			"폭발":
				if t != null:
					for e in alive():
						if e != t: hit_e(e, 2, "폭발")
		for tt in targets:
			match a:
				"불": tt.burn += 2
				"풀":
					tt.seed += 1
					if tt.seedT == 0: tt.seedT = 2
				"물": tt.weak = 2
				"어둠": tt.blind = true
				"독": tt.poison += 2
				"저주": tt.curse = 2
				"얼음": tt.spd = max(0, tt.spd - 1)

func e_act(e: Dictionary) -> void:
	if e.hp <= 0: return
	if e.stun:
		e.stun = false
		lg(e.n + "은 기절해서 못 움직임")
		return
	if e.blind:
		e.blind = false
		if randf() < 0.5:
			lg(e.n + "의 공격이 빗나감")
			return
	hit_p(max(0, e.atk + e.bonus - (2 if e.weak else 0)), e.n)
	match e.k:
		"red": P.burn += 2
		"purple": P.poison += 1
		"blue": P.weak = 2
	if e.n == "녹슨 기사": e.bonus += 1

func tick() -> void:
	for e in ens:
		if e.hp <= 0: continue
		if e.burn:
			hit_e(e, 2, "화상")
			e.burn -= 1
		if e.poison: hit_e(e, e.poison, "독")
		if e.seed:
			e.seedT -= 1
			if e.seedT <= 0:
				hit_e(e, 4 * e.seed, "씨앗 터짐")
				e.seed = 0
				e.seedT = 0
		if e.curse: e.curse -= 1
		if e.weak: e.weak -= 1
	if P.burn:
		hit_p(2 + P.armor, "화상")
		P.burn -= 1
	if P.poison: hit_p(P.poison + P.armor, "독")
	if P.weak: P.weak -= 1

func is_over() -> bool:
	if P.hp <= 0:
		show_ov("패배", "체력이 0이 됐어요.", "다시 시작", new_game)
		return true
	if alive().is_empty():
		var g := 50 * ens.size()
		P.gold += g
		show_ov("승리!", "%d골드를 얻었어요. (%d턴)" % [g, turn], "다음 전투", new_battle)
		return true
	return false

func show_ov(t: String, p: String, b: String, fn: Callable) -> void:
	ov_t.text = t
	ov_p.text = p
	ov_b.text = b
	ov_fn = fn
	ov.visible = true

func _on_go() -> void:
	if busy: return
	if phase == "prep":
		start_battle()
		return
	busy = true
	sel = -1
	aim = -1
	render()
	lg("── %d턴 ──" % turn)
	var done := {}
	while true:
		var q := queue().filter(func(x): return not done.has(x.key))
		if q.is_empty(): break
		var x: Dictionary = q[0]
		done[x.key] = true
		if x.t == "p":
			p_act(x.b, x.slot)
		else:
			e_act(x.e)
		render()
		await wait(0.5)
		if is_over():
			busy = false
			render()
			return
	tick()
	render()
	await wait(0.3)
	busy = false
	if not is_over():
		new_turn()
