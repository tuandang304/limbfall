# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## One fighter's rules: movement, two classes, block, wounds. No drawing, no engine input.

const LIMBS := ["head", "torso", "arm_l", "arm_r", "leg_l", "leg_r"]
const HALF_W := 15.0
const TALL := 72.0
const HANG := 62.0         ## how far the feet hang below a ledge

var id := 0
var who := ""              ## the person: a key of tuning "fighters"
var me: Dictionary         ## that person's row: main, sub, run, jump, weight...
var cls := ""              ## the class in hand now: me.main or me.sub
var cfg: Dictionary        ## that class's row: guard and moves
var t: Dictionary          ## the whole tuning file
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var face := 1
var grounded := true
var plat: Array = []       ## the platform underfoot: [x, y, half width]
var state := "free"        ## free squat attack block hitstun stumble daze roll dash ledge climb dead
var st := 0                ## frames spent in state
var move_id := ""
var move: Dictionary
var lag := 0.0             ## broken arms: attack frames owed
var hit_ids: Array = []
var connected := false
var air_jumps := 1
var air_time := 0
var used_up := false       ## up special, once per airtime
var used_side := false     ## side special, once per airtime
var stun := 0
var push := 1              ## the way the last hit went
var rest := 0              ## frames until the next stumble may happen
var invuln := 0
var freeze := 0
var dash_cd := 0
var swap_cd := 0
var ledge_cd := 0
var shield := 0.0
var meter := 0.0
var damage := 0.0
var lives := 3
var wounds := {}
var lost := {}
var crouch := false
var drop := 0
var buf := {"j": 0, "k": 0, "jump": 0, "dash": 0, "swap": 0}
var prev_x := 0
var cut_now := false       ## the last hit took a limb off
var broke_now := false     ## the last hit broke one
var stats := {"cut": 0, "broken": 0, "dealt": 0.0}


func _init(p_id: int, p_who: String, tuning: Dictionary) -> void:
	id = p_id
	who = p_who
	cls = tuning.fighters[who].main
	use_tuning(tuning)
	lives = int(t.global.lives)
	plat = [0.0, 0.0, t.stage.half_width]
	heal()


## Point at a freshly loaded tuning file without resetting the fight.
func use_tuning(tuning: Dictionary) -> void:
	t = tuning
	me = t.fighters[who]
	if not cls in [me.main, me.sub]:
		cls = me.main
	cfg = t.classes[cls]
	if move_id != "":
		move = cfg.moves[move_id]


func heal() -> void:
	damage = 0.0
	shield = cfg.guard_max
	for l in LIMBS:
		wounds[l] = 0.0
		lost[l] = false


func set_state(s: String) -> void:
	state = s
	st = 0
	lag = 0.0
	if s != "attack":
		move_id = ""


# ---- what wounds do -------------------------------------------------------
## 0 fine, 1 hurt, 2 broken, 3 lost.
func level(l: String) -> int:
	if lost[l]:
		return 3
	return 2 if wounds[l] >= t.wounds.broken_at else 1 if wounds[l] >= t.wounds.hurt_at else 0


func _loss(part: String, table: Array) -> float:
	return table[level(part + "_l")] + table[level(part + "_r")]


## 0 whole, 1 a wreck.
func frail() -> float:
	var sum := 0.0
	for l in LIMBS:
		sum += t.wounds.frail_share[l.get_slice("_", 0)] * (1.0 if lost[l] else wounds[l] / 100.0)
	return minf(sum, 1.0)


func power() -> float:
	var p: float = maxf(t.wounds.min_power, 1.0 - _loss("arm", t.wounds.arm_power_loss))
	return p * (1.0 if cls == me.main else t.global.sub_power)


func attack_speed() -> float:
	return maxf(t.wounds.min_attack_speed, 1.0 - _loss("arm", t.wounds.arm_slow_loss))


func speed_mult() -> float:
	return maxf(t.wounds.min_speed, 1.0 - _loss("leg", t.wounds.leg_speed_loss) - t.wounds.torso_speed_loss[level("torso")])


func jump_mult() -> float:
	return 1.0 - _loss("leg", t.wounds.leg_jump_loss)


func bad_leg() -> bool:
	return maxi(level("leg_l"), level("leg_r")) >= 2


## Too broken to keep their footing: light hits send them stumbling, stops become skids.
func wobbly() -> bool:
	return bad_leg() or frail() >= t.wounds.wobbly_frail


func can_throw() -> bool:
	return not (lost.arm_l or lost.arm_r)


func can_dash() -> bool:
	return not (lost.leg_l or lost.leg_r)


func ledge_time() -> int:
	if lost.arm_l and lost.arm_r:
		return 0
	return int(t.wounds.ledge_hold[clampi(maxi(level("arm_l"), level("arm_r")), 0, 2)])


func hurtbox() -> Rect2:
	var h := TALL * (0.62 if crouch or state == "roll" else 1.0)
	return Rect2(pos.x - HALF_W, pos.y - h, HALF_W * 2.0, h)


func melee_boxes() -> Array:
	if state != "attack" or not move.has("box"):
		return []
	if st < move.windup or st >= move.windup + move.active:
		return []
	var b: Array = move.box
	var out := [_box(b, face)]
	if move.get("both", false):
		out.append(_box(b, -face))
	return out


func _box(b: Array, dir: int) -> Rect2:
	var x: float = pos.x + b[0] if dir > 0 else pos.x - b[0] - b[2]
	return Rect2(x, pos.y + b[1], b[2], b[3])


# ---- one frame ------------------------------------------------------------
## inp: x, up, down, block, jump_held, and the presses j, k, jump, dash, swap.
func step(inp: Dictionary, world) -> void:
	if state == "dead":
		return
	var g: Dictionary = t.global
	for b in buf:
		buf[b] = int(g.input_buffer) if inp.get(b, false) else maxi(0, buf[b] - 1)
	if freeze > 0:
		freeze -= 1
		prev_x = inp.x
		return
	invuln = maxi(0, invuln - 1)
	dash_cd = maxi(0, dash_cd - 1)
	swap_cd = maxi(0, swap_cd - 1)
	ledge_cd = maxi(0, ledge_cd - 1)
	drop = maxi(0, drop - 1)
	rest = maxi(0, rest - 1)
	air_time = 0 if grounded else air_time + 1
	crouch = false
	if state != "block":
		shield = minf(cfg.guard_max, shield + cfg.guard_regen)
	if state == "attack":
		lag += 1.0 - attack_speed()
		if lag >= 1.0:  # hurt arms: the swing itself runs slower
			lag -= 1.0
			prev_x = inp.x
			_physics(inp, world)
			return
	st += 1

	match state:
		"free": _free(inp, world)
		"squat": _squat(inp, world)
		"attack": _attack(inp, world)
		"block": _block(inp, world)
		"ledge": _ledge(inp, world)
		"climb":
			var u := st / 14.0
			var side := signf(pos.x)
			pos = Vector2(side * (t.stage.half_width + HALF_W - 34.0 * maxf(0.0, u * 2.0 - 1.0)), HANG * (1.0 - minf(1.0, u * 1.6)))
			if st >= 14:
				pos.y = 0.0
				_stand([0.0, 0.0, t.stage.half_width])
				set_state("free")
			prev_x = inp.x
			return
		"hitstun", "daze":
			if grounded:
				vel.x *= 0.80 if state == "daze" else 0.93
			if st >= stun:
				if state == "hitstun" and grounded and wobbly():
					_stumble(push, world)
				else:
					set_state("free")
		"stumble":
			vel.x = push * t.wounds.stumble_speed * (1.0 - 0.6 * st / float(stun))
			if st >= stun or not grounded:
				if not grounded:
					world.event("topple", {"pos": pos, "id": id})
				set_state("free")
		"roll":
			vel.x = face * g.roll_speed * speed_mult() * (1.0 if st < g.roll_frames - 6 else 0.4)
			if st >= g.roll_frames:
				face = -face
				set_state("free")
		"dash":
			var ease_out: float = 1.0 - 0.45 * st / g.dash_frames
			vel = Vector2(face * g.dash_speed * speed_mult() * ease_out, 0.0 if not grounded else vel.y)
			if buf.j > 0 or buf.k > 0 or buf.jump > 0 or st >= g.dash_frames:
				if st >= g.dash_frames and grounded and bad_leg():
					push = face
					_stumble(face, world)
				else:
					set_state("free")
	prev_x = inp.x
	if state != "ledge":
		_physics(inp, world)


func _stumble(dir: int, world) -> void:
	if rest > 0 or state == "dead":
		set_state("free")
		return
	push = dir
	stun = int(t.wounds.stumble_frames)
	rest = stun + int(t.wounds.stumble_rest)
	set_state("stumble")
	world.event("stumble", {"pos": pos, "id": id})


func _swap(world) -> bool:
	if buf.swap == 0 or swap_cd > 0 or me.sub == "":
		return false
	buf.swap = 0
	swap_cd = int(t.global.swap_cooldown)
	var left: float = shield / cfg.guard_max
	cls = me.sub if cls == me.main else me.main
	cfg = t.classes[cls]
	shield = left * cfg.guard_max
	world.event("swap", {"pos": pos, "id": id})
	return true


func _free(inp: Dictionary, world) -> void:
	var g: Dictionary = t.global
	_swap(world)
	if inp.block and grounded and _guard_left() > 0.0:
		vel.x *= 0.6
		set_state("block")
		return
	if _try_attack(inp, world):
		return
	if buf.jump > 0:
		if grounded and inp.down and plat[1] < 0.0:
			buf.jump = 0
			drop = 8
			grounded = false
			vel.y = 1.5
			return
		if grounded or air_jumps > 0 or air_time <= g.coyote_frames:
			buf.jump = 0
			set_state("squat")
			return
	if buf.dash > 0 and dash_cd == 0 and can_dash():
		buf.dash = 0
		if inp.x != 0:
			face = inp.x
		dash_cd = int(g.dash_cooldown + g.dash_frames)
		set_state("dash")
		world.event("dash", {"pos": pos, "face": face, "id": id})
		return
	if grounded:
		crouch = inp.down
		if inp.x != 0 and not crouch:
			face = inp.x
			vel.x = move_toward(vel.x, inp.x * me.run * speed_mult(), g.ground_accel * (0.45 if bad_leg() else 1.0))
		else:  # a bad leg cannot stop at once: near an edge that is a fall
			vel.x *= t.wounds.wobbly_friction if bad_leg() and absf(vel.x) > 0.3 else g.ground_friction
	elif inp.x != 0:
		vel.x = move_toward(vel.x, inp.x * me.air_speed * lerpf(1.0, speed_mult(), 0.5), g.air_accel)


## A few frames before the jump: an up attack pressed here replaces the jump.
func _squat(inp: Dictionary, world) -> void:
	if inp.up and (buf.j > 0 or buf.k > 0) and _try_attack(inp, world):
		return
	if st < t.global.jump_squat:
		return
	if grounded or air_time <= t.global.coyote_frames + t.global.jump_squat and vel.y >= 0.0:
		vel.y = -me.jump * jump_mult()
		grounded = false
	else:
		air_jumps -= 1
		vel.y = -me.air_jump * jump_mult()
		if inp.x != 0:
			vel.x = inp.x * me.air_speed * lerpf(1.0, speed_mult(), 0.5)
	air_time = 99
	world.event("jump", {"pos": pos, "id": id})
	set_state("free")


func _try_attack(inp: Dictionary, world) -> bool:
	if buf.j > 0 and buf.k > 0 and meter >= 100.0:
		return start("super", inp, world)
	if buf.j > 0:
		if grounded:
			return start("ju" if inp.up else "jd" if inp.down else "jf" if inp.x != 0 else "j1", inp, world)
		return start("ju" if inp.up else "jad" if inp.down else "ja", inp, world)
	if buf.k > 0:
		var m := "ku" if inp.up else "kd" if inp.down else "kf" if inp.x != 0 else "k"
		if not grounded and ((m == "ku" and used_up) or (m == "kf" and used_side)):
			buf.k = 0
			return false
		return start(m, inp, world)
	return false


func start(m: String, inp: Dictionary, world) -> bool:
	if m == "super":
		meter = 0.0
		buf.j = 0
		buf.k = 0
	buf["k" if m.begins_with("k") else "j"] = 0
	if not grounded:
		used_up = used_up or m == "ku"
		used_side = used_side or m == "kf"
	if inp.x != 0:
		face = inp.x
	set_state("attack")
	move_id = m
	move = cfg.moves[m]
	hit_ids = []
	connected = false
	world.event("move", {"id": id, "move": m, "pos": pos})
	return true


func _attack(inp: Dictionary, world) -> void:
	var g: Dictionary = t.global
	var early: bool = st <= g.super_window and move_id != "super"
	if early and meter >= 100.0 and move_id != "throw":
		if (move_id.begins_with("j") and buf.k > 0) or (move_id.begins_with("k") and buf.j > 0):
			start("super", inp, world)
			return
	if st == int(move.windup):
		if move.has("blink"):
			world.event("blink", {"pos": pos, "id": id})
			pos += Vector2(inp.x * 70.0, -move.blink)
			grounded = false
			world.event("blink", {"pos": pos, "id": id})
		if move.has("rise"):
			vel.y = -move.rise
			if move.rise > 0:
				grounded = false
		if move.has("dash"):
			vel.x = face * move.dash * lerpf(1.0, speed_mult(), 0.6)
		if move.has("shot"):
			world.spawn_shot(self)
	var done: float = move.windup + move.active
	var fast: bool = st >= move.windup and st < done
	if grounded:
		vel.x *= 0.95 if fast else 0.87
	elif not fast and inp.x != 0:
		vel.x = move_toward(vel.x, inp.x * me.air_speed * speed_mult(), g.air_accel * 0.7)
	if connected and move_id.begins_with("j") and buf.k > 0 and _try_attack(inp, world):
		return
	if st >= done:
		if move.has("next") and buf.j > 0 and not inp.up and not inp.down:
			start(move.next, inp, world)
			return
		# a hit opens every way out; a miss only near the end of the recovery
		var late: bool = st >= done + move.recover * g.whiff_cancel_at
		if move_id != "super" and (connected or late):
			var wants_jump: bool = buf.jump > 0 and (grounded or air_jumps > 0)
			var wants_dash: bool = buf.dash > 0 and dash_cd == 0 and can_dash()
			var wants_swap: bool = buf.swap > 0 and swap_cd == 0 and me.sub != ""
			if wants_jump or wants_dash or wants_swap or (late and (buf.j > 0 or buf.k > 0 or (inp.block and grounded))):
				set_state("free")
				_free(inp, world)
				return
	if st >= done + move.recover:
		set_state("free")


func _guard_left() -> float:
	return meter + shield if cfg.guard == "meter" else shield


func _block(inp: Dictionary, world) -> void:
	vel.x *= t.global.ground_friction
	if buf.j > 0 and can_throw():
		start("throw", inp, world)
		return
	if inp.x != 0 and prev_x == 0 and can_dash():
		face = inp.x
		set_state("roll")
		invuln = int(t.global.roll_frames) - 7
		return
	_drain(cfg.guard_hold)
	if buf.jump > 0 or not inp.block or not grounded or _guard_left() <= 0.0:
		set_state("free")


func _drain(v: float) -> void:
	if cfg.guard == "meter":  # the mage's ward burns super meter first
		var m := minf(meter, v)
		meter -= m
		v -= m
	shield = maxf(0.0, shield - v)


# ---- ledge ----------------------------------------------------------------
func _ledge(inp: Dictionary, world) -> void:
	vel = Vector2.ZERO
	var in_x := -signi(int(pos.x))
	if buf.jump > 0:
		buf.jump = 0
		vel = Vector2(in_x * 3.4, -me.jump * maxf(0.9, jump_mult()))
		_let_go(world, 20)
	elif st > 6 and inp.x == in_x:
		invuln = maxi(invuln, 16)
		set_state("climb")
	elif inp.down or (inp.x == -in_x and st > 6):
		_let_go(world, 30)
	elif st >= ledge_time():
		world.event("slip", {"pos": pos, "id": id})
		_let_go(world, 50)


func _let_go(world, wait: int) -> void:
	ledge_cd = wait
	air_time = 99
	set_state("free")
	world.event("jump", {"pos": pos, "id": id})


func _try_ledge(inp: Dictionary, world) -> void:
	var x: float = t.stage.half_width + HALF_W
	if state != "free" or ledge_cd > 0 or inp.down or vel.y < 0.0 or ledge_time() == 0:
		return
	if absf(absf(pos.x) - x) > 24.0 or pos.y < HANG - 26.0 or pos.y > HANG + 26.0:
		return
	pos = Vector2(signf(pos.x) * x, HANG)
	vel = Vector2.ZERO
	face = -signi(int(pos.x))
	air_jumps = 1
	used_up = false
	used_side = false
	invuln = maxi(invuln, 18)
	set_state("ledge")
	world.event("ledge", {"pos": pos, "id": id})


# ---- moving ---------------------------------------------------------------
func _physics(inp: Dictionary, world) -> void:
	var g: Dictionary = t.global
	var s: Dictionary = t.stage
	if state != "dash" or grounded:
		var floaty: bool = state == "attack" and st < move.windup and vel.y > 0.0
		vel.y += g.gravity * (0.5 if floaty else 1.0)
	if state == "free" and not grounded:
		if vel.y < -3.0 and not inp.jump_held:
			vel.y *= 0.82
		if inp.down and vel.y > -1.0:
			vel.y = maxf(vel.y, g.fast_fall * 0.8)
	if state != "hitstun":
		vel.y = minf(vel.y, g.fast_fall if inp.down else g.max_fall)
	if not grounded and state in ["hitstun", "free"]:
		vel.x *= g.air_drag if state == "hitstun" else 0.995

	var was := pos
	pos += vel
	var braced: bool = state in ["hitstun", "block", "daze", "attack"] or (state == "free" and inp.x == 0)
	if grounded and braced and not wobbly():
		pos.x = clampf(pos.x, plat[0] - plat[2], plat[0] + plat[2])  # sound legs hold at the edge
	var under: Array = []
	if vel.y >= 0.0:
		for p in [[0.0, 0.0, s.half_width]] + s.platforms:
			var through: bool = p[1] < 0.0 and drop > 0
			if not through and was.y <= p[1] + 0.01 and pos.y >= p[1] and absf(pos.x - p[0]) <= p[2]:
				under = p
				break
	if under.is_empty():
		grounded = false
		_hit_stage_body(was, s)
		_try_ledge(inp, world)
		return
	pos.y = under[1]
	if state == "hitstun" and vel.y > 5.0:
		vel.y *= -g.bounce
		world.event("land", {"pos": pos, "id": id})
		grounded = false
		return
	if not grounded:
		world.event("land", {"pos": pos, "id": id})
		if state == "attack" and move_id in ["ja", "jad"]:
			st = maxi(st, int(move.windup + move.active + move.recover) - 6)
		elif state == "free" and vel.y >= g.max_fall - 0.5 and bad_leg():  # a hard landing on a broken leg
			_stumble(signi(int(vel.x * 10.0)) if absf(vel.x) > 0.3 else face, world)
	_stand(under)


func _stand(p: Array) -> void:
	plat = p
	vel.y = 0.0
	grounded = true
	air_jumps = 1
	used_up = false
	used_side = false


## The stage is solid from the sides and from below.
func _hit_stage_body(was: Vector2, s: Dictionary) -> void:
	if pos.y <= 0.0 or pos.y - TALL >= s.thickness or absf(pos.x) >= s.half_width + HALF_W:
		return
	if was.y - TALL >= s.thickness - 0.01:
		pos.y = s.thickness + TALL
		vel.y = maxf(vel.y, 0.0)
	else:
		pos.x = signf(pos.x) * (s.half_width + HALF_W)
		vel.x = 0.0


# ---- being hit ------------------------------------------------------------
## Returns "none", "parry", "block", "break" or "hit".
func take_hit(m: Dictionary, m_id: String, dir: int, strength: float, world) -> String:
	if invuln > 0 or state == "dead":
		return "none"
	var g: Dictionary = t.global
	var w: Dictionary = t.wounds
	var dmg: float = m.dmg * strength
	push = dir
	if state == "block" and m_id != "throw":
		if st <= g.parry_frames:
			world.event("parry", {"pos": pos, "id": id})
			return "parry"
		_drain(dmg * cfg.guard_drain)
		vel.x = dir * 2.6
		if _guard_left() <= 0.0:
			shield = cfg.guard_max * 0.5
			stun = int(g.guard_break_daze)
			set_state("daze")
			world.event("break", {"pos": pos, "id": id})
			return "break"
		world.event("block", {"pos": pos, "id": id, "dmg": dmg})
		return "block"

	var unsteady := wobbly()  # judged before this hit's own wound
	damage += dmg
	meter = minf(100.0, meter + dmg * g.meter_per_damage_taken)
	var limb := pick_limb(m.part)
	var cut: bool = m.has("sever") and _can_cut(limb, m.sever)
	if m.get("sever", "") == "any" and not cut:
		for l in ["arm_l", "arm_r", "leg_l", "leg_r"]:
			if not cut and _can_cut(l, "any"):
				limb = l
				cut = true
	cut_now = cut
	broke_now = false
	if cut:
		lost[limb] = true
		world.event("sever", {"pos": pos, "id": id, "limb": limb, "dir": dir})
	else:
		var before := level(limb)
		wounds[limb] = minf(100.0, wounds[limb] + dmg * w.wound_per_damage)
		broke_now = before < 2 and level(limb) == 2
		if level(limb) != before:
			world.event("wound", {"pos": pos, "id": id, "limb": limb, "level": level(limb)})

	var speed: float = (m.kb + m.grow * (frail() * w.frail_launch + damage * w.damage_launch)) / me.weight
	speed *= 1.0 + w.torso_extra_launch * wounds.torso / 100.0
	var angle: float = m.angle
	var light: bool = speed < g.light_speed and angle >= 0.0 and angle < 60.0
	if light and unsteady:
		speed *= w.wobbly_light_boost
	var a := deg_to_rad(angle)
	vel = Vector2(cos(a) * dir, -sin(a)) * speed
	if light and grounded and state != "ledge":
		vel = Vector2(dir * speed, 0.0)
	elif angle < 0 and grounded:
		vel.y = -absf(vel.y) * 0.8
	if vel.y < 0.0:
		grounded = false
	stun = int((g.hitstun_base + speed * g.hitstun_per_speed) * (1.0 + w.head_extra_hitstun * wounds.head / 100.0))
	set_state("hitstun")
	used_up = false  # being hit off the stage gives the way back again
	used_side = false
	face = -dir
	if limb == "head" and wounds.head >= 100.0:
		wounds.head = w.broken_at - 10.0
		stun += int(w.head_daze_frames)
		world.event("daze", {"pos": pos, "id": id})
	world.event("hit", {"pos": pos + Vector2(0, -40), "id": id, "dmg": dmg, "speed": speed, "dir": dir, "limb": limb})
	return "hit"


func _can_cut(limb: String, sever: String) -> bool:
	if limb in ["head", "torso"] or level(limb) != 2:
		return false
	return sever == "any" or limb.begins_with(sever)


## "arm" and "leg" land on the worse of the two that is still attached.
func pick_limb(part: String) -> String:
	if part in ["head", "torso"]:
		return part
	var l: String = part + "_l"
	var r: String = part + "_r"
	if lost[l] and lost[r]:
		return "torso"
	if lost[l] or (not lost[r] and wounds[r] > wounds[l]):
		return r
	return l
