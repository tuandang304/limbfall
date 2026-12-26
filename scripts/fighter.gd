# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## One fighter's rules: movement, moves, block, wounds, lifting. No drawing, no engine input.

const Army := preload("res://scripts/army.gd")
const LIMBS := ["head", "torso", "arm_l", "arm_r", "leg_l", "leg_r"]
## Where a blow that strays may land instead.
const NEAR := {"head": ["torso", "arm"], "torso": ["arm", "head", "leg"], "arm": ["torso", "head"], "leg": ["torso", "arm"]}
const HALF_W := 15.0
const TALL := 72.0
const LIFT_GRAB := 5        ## frames into a lift: the hands close, then it comes up
const LIFT_DONE := 24       ## a body: under it, then up with the legs
const LIFT_LIGHT := 12      ## a limb
const HURL_AT := 14
const HANG := 62.0         ## how far the feet hang below a ledge

var id := 0
var who := ""              ## the person: a key of tuning "fighters"
var me: Dictionary         ## that person's row: main, sub, run, jump, weight...
var cls := ""              ## the main class: it decides the block
var cfg: Dictionary        ## its own copy of that class's row, with some moves of the second class
var t: Dictionary          ## the whole tuning file
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var face := 1
var grounded := true
var plat: Array = []       ## the platform underfoot: [x, y, half width]
var state := "free"        ## free squat attack block hitstun stumble daze roll dash ledge climb lift hurl held mend burst dead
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
var holds := -1            ## the fighter carried over the shoulder
var held_by := -1
var slung := 0.0           ## carried: 1 lies over the shoulder, 0 hangs from the hands
var revel := 0             ## frames left of enjoying the limbs that just came back
var fresh := []            ## those limbs
var hug := {}              ## the beast that has its arms round this fighter
var item := {}             ## a severed limb in the hand
var struggle := 0
var told := false          ## said once per press that the shield arm is gone
var aim := Vector2.ZERO    ## where a hurl goes
var lift_at := Vector2.ZERO ## what the hands reach for
var cool := {}             ## frames until a move can be used again
var mend_cd := 0
var mender: Dictionary     ## how it heals at this power level
var might := 0             ## power lights taken: 0 bare hands, 1 armed, 2 peak
var armor := 0             ## armour lights taken: 1 tougher, 2 a shell that eats one hit
var shell_cd := 0
var rooted := 0            ## frames pinned to the spot
var shove := Vector2.ZERO  ## being drawn in or pushed by an orb, on top of its own movement
var clash := 1.0           ## what is left of a blow after it beat another one
var aura := 0              ## frames a great healing still shines; looks only
var brewing := false       ## K itself is still cooling: this windup only leads to what a held K becomes
var stolen := {}           ## a super taken from someone else, ready for a held K
var stolen_left := 0       ## frames until it fades
var leash := {}            ## a chain round someone, pulling its owner there: {foe, left, move}
var charges := 0           ## marks from specials: each turns one J into the passive's move
var haste := 0             ## frames the J moves stay quicker
var cast := Vector2.ZERO   ## which way a chain is thrown; zero = straight ahead
var wheel := {}            ## a fallen Maho's wheel, worn: {adapt, seen, turn, wheel}
var again := 0             ## frames in which the same keys do the second half of a move
var slowed := 0
var slow_share := 1.0
var taking := 0            ## frames an arm still reaches for a light; looks only
var light_at := Vector2.ZERO
var flip_t := 0            ## frames left of the somersault of a second jump; looks only
var umbra := 0.0           ## Shadow Energy, 0..100: won by fighting, spent on soldiers, swaps and limbs
var recruit := {}          ## the soldier S+K raises next: {kind, price, echo}
var drum := 0              ## frames until another of its soldiers may start a blow
var veil := 0              ## frames left half unseen after a dash
var edge := 1.0            ## what the blow out of that gains
var reign := 0             ## frames left of the strength a great night gives
var boon := {}             ## what that strength is
var flurry := {}           ## a chain of cuts on someone it caught: {foe, row, t, dir}
var tug := {}              ## someone, or a limb, drawn to the open hand: {foe or item, left}
var tripped := false       ## cut from under: goes down once the hit wears off
var hold_t := 0            ## frames a charged move has been held past ready
var ledge_cd := 0
var shield := 0.0
var meter := 0.0
var damage := 0.0
var lives := 3
var wounds := {}
var lost := {}
var crouch := false
var drop := 0
var buf := {"j": 0, "k": 0, "jump": 0, "dash": 0, "grab": 0}
var prev_x := 0
var slammed := false
var cut_now := false       ## the last hit took a limb off
var broke_now := false     ## the last hit broke one
var stats := {"cut": 0, "broken": 0, "dealt": 0.0}


func _init(p_id: int, p_who: String, tuning: Dictionary) -> void:
	id = p_id
	who = p_who
	use_tuning(tuning)
	lives = int(t.global.lives)
	plat = [0.0, 0.0, t.stage.half_width]
	heal()


## Point at a freshly loaded tuning file without resetting the fight.
func use_tuning(tuning: Dictionary) -> void:
	t = tuning
	me = t.fighters[who]
	cls = me.main
	_build()


## The move set at this power level.
func _build() -> void:
	cfg = t.classes[cls].duplicate(true)
	for m in cfg.moves:
		if m in me.sub_moves:
			cfg.moves[m] = t.classes[me.sub].moves[m].duplicate(true)
		cfg.moves[m].cls = me.sub if m in me.sub_moves else cls
	for m in me.get("own", {}):
		cfg.moves[m] = me.own[m].duplicate(true)
		cfg.moves[m].cls = cls
	if bare():
		for m in t.bare.moves:
			if might > 0 and (m == "ku" or me.get("own", {}).has(m)):
				continue
			cfg.moves[m] = t.bare.moves[m].duplicate(true)
			cfg.moves[m].cls = "warrior"
			if might > 0:
				cfg.moves[m].dmg *= me.fist_power
	if might == 0:
		for g in t.bare:
			if g != "moves":
				cfg[g] = t.bare[g]
	else:
		cfg.merge(me.get("guard", {}), true)
	for m in ["k", "kf", "kd", "super", "kp"]:
		if cfg.moves.has(m):
			cfg.moves[m].level = cfg.moves[m].get("level", 2 if m == "kp" else 1)
	mender = me.mend.duplicate(true)
	if might == 2:
		var peak: Dictionary = me.peak
		for m in peak:
			_patch(mender if m == "mend" else cfg.moves[m], peak[m])
	for m in t.shared:
		cfg.moves[m] = t.shared[m].duplicate(true)
		cfg.moves[m].cls = cls
	if cfg.moves.has(move_id) and not move.has("from"):  # a copied move is not in the set
		move = cfg.moves[move_id]


func _patch(row: Dictionary, with: Dictionary) -> void:
	for k in with:
		if with[k] is Dictionary and row.has(k):
			_patch(row[k], with[k])
		else:
			row[k] = with[k]


## Fighting without a weapon: nothing picked up yet, or by choice.
func bare() -> bool:
	return might == 0 or me.get("fists", false)


func wants(kind: String) -> bool:
	return (might if kind == "might" else armor) < 2


## A light taken.
func gain(kind: String) -> void:
	if kind == "might":
		might = mini(2, might + 1)
	else:
		armor = mini(2, armor + 1)
		shell_cd = 0
	_build()
	shield = cfg.guard_max


## A lost life takes one level of each.
func demote() -> void:
	might = maxi(0, might - 1)
	armor = maxi(0, armor - 1)
	_build()


func heal() -> void:
	revel = 0
	damage = 0.0
	shield = cfg.guard_max
	cool.clear()
	shell_cd = 0
	rooted = 0
	leash = {}
	wheel = {}
	stolen = {}
	charges = 0
	haste = 0
	veil = 0
	edge = 1.0
	reign = 0
	flurry = {}
	tug = {}
	tripped = false
	again = 0
	slowed = 0
	shove = Vector2.ZERO
	mend_cd = 0
	for l in LIMBS:
		wounds[l] = 0.0
		lost[l] = false


func set_state(s: String) -> void:
	if state == "mend":
		mend_cd = int(mender.cooldown) if st > mender.start else 45
	state = s
	st = 0
	lag = 0.0
	if s != "held":
		hug = {}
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
	var copy: float = move.echo if state == "attack" and move.has("from") else 1.0
	return maxf(t.wounds.min_power, 1.0 - _loss("arm", t.wounds.arm_power_loss)) * copy * (boon.power if reign > 0 else 1.0)


func attack_speed() -> float:
	return maxf(t.wounds.min_attack_speed, 1.0 - _loss("arm", t.wounds.arm_slow_loss) - t.wounds.head_slow_loss[level("head")])


func speed_mult() -> float:
	var held_back: float = (slow_share if slowed > 0 else 1.0) * (boon.speed if reign > 0 else 1.0)
	if downed():
		return t.wounds.downed_speed * held_back
	return maxf(t.wounds.min_speed, 1.0 - _loss("leg", t.wounds.leg_speed_loss) - t.wounds.torso_speed_loss[level("torso")]) * held_back


func jump_mult() -> float:
	return 1.0 - _loss("leg", t.wounds.leg_jump_loss)


func bad_leg() -> bool:
	return maxi(level("leg_l"), level("leg_r")) >= 2


## No leg to stand on: both broken, or one gone and the other hurt. Only crawls, and can be picked up.
func downed() -> bool:
	var l := level("leg_l")
	var r := level("leg_r")
	return mini(l, r) >= 2 or (maxi(l, r) == 3 and mini(l, r) >= 1)


func can_be_lifted() -> bool:
	if invuln > 0 or state in ["dead", "burst", "held", "ledge", "climb", "roll", "attack"]:
		return false
	return downed() or (bad_leg() and (state in ["stumble", "daze"] or (state == "hitstun" and grounded)))


func loaded() -> bool:
	return holds >= 0 or not item.is_empty()


## Is the body part a move is done with still there? Left arm = shield, right arm = weapon.
func able(need: String) -> bool:
	match need:
		"weapon": return not lost.arm_r
		"off": return not lost.arm_l
		"both": return not (lost.arm_l or lost.arm_r)
		"arm": return not (lost.arm_l and lost.arm_r)
		"legs": return not (lost.leg_l or lost.leg_r)
	return true


func can_use(m: String) -> bool:
	if cfg.moves[m].has("echo") and stolen.is_empty():
		return false
	return might >= cfg.moves[m].get("level", 0) and able(cfg.moves[m].needs)


## Take a copy of someone's super, or of their strongest special if that is itself a theft.
func steal(d, keep: int, world) -> void:
	var own: Dictionary = d.cfg.moves
	var best := "super"
	if own.super.has("steal"):
		best = "k"
		for m in ["kf", "ku", "kd"]:
			if _worth(own[m]) > _worth(own[best]):
				best = m
	stolen = own[best].duplicate(true)
	for k in ["fuse", "level", "cooldown", "again"]:
		stolen.erase(k)
	stolen.from = best
	stolen.needs = "arm"  # the chains do it, whatever its owner needed
	stolen_left = keep
	d.cool[best] = maxi(d.cool.get(best, 0), int(t.global.robbed))
	world.event("steal", {"pos": pos, "id": id, "to": d.pos, "name": stolen.name})


func _worth(m: Dictionary) -> float:
	return m.dmg + m.get("boom", {}).get("dmg", 0.0)


## Off the stage for now, or for good.
func gone() -> bool:
	return state in ["dead", "burst"]


## Has the body for it, and it is not cooling down.
func ready(m: String) -> bool:
	return can_use(m) and cool.get(m, 0) == 0 and price(m) <= umbra


## Shadow Energy a move takes. More than there can ever be = nobody left to raise.
func price(m: String) -> float:
	if cfg.moves[m].has("muster"):
		return recruit.get("price", 999.0)
	return cfg.moves[m].get("cost", 0.0)


func shady() -> bool:
	return me.has("shade") and might > 0


## Shadow Energy won. from = where it drifts over from.
func absorb(what: String, from: Vector2, world) -> void:
	if shady():
		umbra = minf(100.0, umbra + me.shade[what])
		world.event("absorb", {"pos": from, "id": id, "much": me.shade[what]})


## Can a lost limb come back now?
func regrows() -> bool:
	return mender.regrow > 0 and umbra >= mender.get("cost", 0.0)


## Frames until whoever is held comes loose by themselves.
func grip() -> float:
	return t.carry.hold_frames if hug.is_empty() else hug.row.hug.hold


func can_mend() -> bool:
	return grounded and mend_cd == 0 and able(mender.needs) and _hurt()


func _hurt() -> bool:
	return LIMBS.any(func(l): return regrows() if lost[l] else wounds[l] > 0.0 and _mends(l))


## Whoever grows limbs back at once pays with a head that never heals.
func _mends(l: String) -> bool:
	return l != "head" or not mender.has("whole")


const REVEL := 90


func _start_mend(world) -> void:
	set_state("mend")
	if not mender.has("whole"):
		return
	fresh = []
	for l in LIMBS:
		if lost[l] and wounds.head + mender.whole.head < 100.0:
			lost[l] = false
			wounds[l] = float(mender.whole.wound)
			wounds.head += mender.whole.head
			fresh.append(l)
			revel = REVEL
			world.event("regrow", {"pos": pos, "id": id, "limb": l})


func can_guard() -> bool:
	return able(cfg.guard_needs)


## Too broken to keep their footing: light hits send them stumbling, stops become skids.
func wobbly() -> bool:
	return bad_leg() or frail() >= t.wounds.wobbly_frail


func can_throw() -> bool:
	return can_use("throw")


func can_dash() -> bool:
	return able("legs") and not downed() and rooted == 0


func ledge_time() -> int:
	if lost.arm_l and lost.arm_r:
		return 0
	return int(t.wounds.ledge_hold[clampi(maxi(level("arm_l"), level("arm_r")), 0, 2)])


func hurtbox() -> Rect2:
	var h := TALL * (0.62 if crouch or state == "roll" or (downed() and grounded) else 1.0)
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
## inp: x, up, down, block, jump_held, and the presses j, k, jump, dash, grab.
func step(inp: Dictionary, world) -> void:
	if state == "burst":
		st += 1
		if st >= t.global.burst_frames:
			world.respawn(self)
	if gone():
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
	ledge_cd = maxi(0, ledge_cd - 1)
	drop = maxi(0, drop - 1)
	mend_cd = maxi(0, mend_cd - 1)
	shell_cd = maxi(0, shell_cd - 1)
	rooted = maxi(0, rooted - 1)
	slowed = maxi(0, slowed - 1)
	haste = maxi(0, haste - 1)
	revel = maxi(0, revel - 1)
	veil = maxi(0, veil - 1)
	reign = maxi(0, reign - 1)
	again = maxi(0, again - 1)
	stolen_left = maxi(0, stolen_left - 1)
	if stolen_left == 0 and not stolen.is_empty():
		stolen = {}
		world.event("faded", {"pos": pos, "id": id})
	aura = maxi(0, aura - 1)
	flip_t = maxi(0, flip_t - 1)
	taking = maxi(0, taking - 1)
	for m in cool:
		cool[m] = maxi(0, cool[m] - 1)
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
		"mend": _mend(inp, world)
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
		"lift":
			# kneel, step in until the hands get there, take hold, stand up with it
			vel.x = clampf((lift_at.x - face * 24.0 - pos.x) * 0.3, -5.0, 5.0) if st < LIFT_GRAB else 0.0
			if st == LIFT_GRAB:
				world.pick_up(self)
			if st >= (LIFT_DONE if holds >= 0 else LIFT_LIGHT):
				set_state("free")
		"hurl":
			vel.x *= g.ground_friction
			if st == HURL_AT:
				world.hurl(self)
			if st >= HURL_AT + 16:
				set_state("free")
		"held":  # every press loosens the grip
			for b in buf:
				struggle += int(inp.get(b, false))
			if st + struggle * t.carry.struggle >= grip():
				world.let_go(self, true)
			prev_x = inp.x
			return
		"hitstun", "daze":
			if state == "daze" and buf.j > 0 and buf.k > 0 and meter >= 100.0 and world.may_answer(self) and start("super", inp, world):
				vel = Vector2.ZERO
				prev_x = inp.x
				return
			if grounded:
				vel.x *= 0.80 if state == "daze" else 0.93
			if st >= stun:
				if state == "hitstun" and grounded and (wobbly() or tripped):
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
			if veil > 0:
				ease_out *= me.stealth.speed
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


func _free(inp: Dictionary, world) -> void:
	var g: Dictionary = t.global
	if loaded():
		_carry(inp, world)
		return
	if (buf.grab > 0 or _wants_light(inp, world)) and able("arm") and not downed():
		var light: Dictionary = world.light_near(self)
		if not light.is_empty():  # on the run or in the air: nothing stops for it
			buf["grab" if buf.grab > 0 else "j"] = 0
			world.take_light(self, light)
		elif buf.grab > 0 and grounded:
			var got: Dictionary = world.in_reach(self)
			lift_at = world.fighters[got.foe].pos if got.has("foe") else got.item.pos if got.has("item") else pos + Vector2(face * 24.0, 0)
			if absf(lift_at.x - pos.x) > 2.0:
				face = 1 if lift_at.x > pos.x else -1
			buf.grab = 0
			set_state("lift")
			return
	if inp.block and inp.down and can_mend():
		_start_mend(world)
		return
	if inp.block and grounded and not can_guard():
		if not told:
			world.event("locked", {"pos": pos, "id": id})
		told = true
	else:
		told = told and inp.block
	if inp.block and grounded and can_guard() and _guard_left() > 0.0:
		vel.x *= 0.6
		set_state("block")
		return
	if _try_attack(inp, world):
		return
	if buf.jump > 0 and rooted == 0:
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
		if me.has("stealth") and might > 0:
			veil = int(g.dash_frames + me.stealth["for"])
			invuln = maxi(invuln, int(me.stealth.safe))
		world.event("dash", {"pos": pos, "face": face, "id": id})
		return
	_walk(inp, 1.0)


## J takes an upgrade light too, as long as no rival is near enough to be hit instead.
func _wants_light(inp: Dictionary, world) -> bool:
	if buf.j == 0 or buf.k > 0 or inp.up or inp.down:
		return false
	return not world.fighters.any(func(d): return d.id != id and not d.gone() and d.pos.distance_to(pos) < t.lights.fight_first)


func _walk(inp: Dictionary, slow: float) -> void:
	var g: Dictionary = t.global
	if rooted > 0:
		vel.x *= 0.5
		return
	if grounded:
		crouch = inp.down and not loaded()
		if inp.x != 0 and not crouch:
			face = inp.x
			vel.x = move_toward(vel.x, inp.x * me.run * speed_mult() * slow, g.ground_accel * (0.45 if bad_leg() else 1.0))
		else:  # a bad leg cannot stop at once: near an edge that is a fall
			vel.x *= t.wounds.wobbly_friction if bad_leg() and absf(vel.x) > 0.3 else g.ground_friction
	elif inp.x != 0:
		vel.x = move_toward(vel.x, inp.x * me.air_speed * lerpf(1.0, speed_mult(), 0.5), g.air_accel)


## Someone, or something, in the hands: walk, hop, throw.
func _carry(inp: Dictionary, world) -> void:
	if buf.grab > 0 or buf.j > 0 or buf.k > 0:
		for b in ["grab", "j", "k"]:
			buf[b] = 0
		if inp.x != 0:
			face = inp.x
		aim = Vector2(0.25 * face, -1.0) if inp.up else Vector2(face, 0.3) if inp.down else Vector2(face, -0.55)
		set_state("hurl")
		return
	if buf.jump > 0 and grounded:
		buf.jump = 0
		set_state("squat")
		return
	_walk(inp, t.carry.speed if holds >= 0 else 1.0)


## A few frames before the jump: an up attack pressed here replaces the jump.
func _squat(inp: Dictionary, world) -> void:
	if not loaded() and inp.up and (buf.j > 0 or buf.k > 0) and _try_attack(inp, world):
		return
	if st < t.global.jump_squat:
		return
	if grounded or air_time <= t.global.coyote_frames + t.global.jump_squat and vel.y >= 0.0:
		vel.y = -me.jump * jump_mult()
		grounded = false
	else:
		air_jumps -= 1
		vel.y = -me.air_jump * jump_mult()
		flip_t = 22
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
		if (m == "ku" or not grounded) and again > 0 and cfg.moves.ku.has("again") and can_use(cfg.moves.ku.again):
			m = cfg.moves.ku.again
		if not grounded and ((m == "ku" and used_up) or (m == "kf" and used_side)):
			buf.k = 0
			return false
		return start(m, inp, world)
	return false


func start(m: String, inp: Dictionary, world) -> bool:
	if charges > 0 and m.begins_with("j") and can_use(me.passive.move):
		m = me.passive.move
	if not can_use(m):
		if m in ["jd", "jad"]:  # what is left when the weapon arm is gone
			m = "kick"
		else:
			buf["k" if m.begins_with("k") else "j"] = 0
			if m == "super":
				buf.k = 0
			world.event("locked", {"pos": pos, "id": id})
			return false
	var left: int = cool.get(m, 0)
	if m == "ku" and not grounded and absf(pos.x) > t.stage.half_width:  # the way back is never closed
		left = 0
	brewing = left > 0 and inp.get("k_held", false) and cfg.moves[m].has("fuse") and ready(cfg.moves[m].fuse)
	if left > 0 and not brewing:  # a press just before it is ready is kept
		if left >= buf.k:
			buf.k = 0
			world.event("cooling", {"pos": pos, "id": id})
		return false
	if not brewing and price(m) > umbra:
		buf.k = 0
		world.event("starved", {"pos": pos, "id": id, "full": cfg.moves[m].has("muster") and recruit.is_empty()})
		return false
	if not brewing:
		cool[m] = int(cfg.moves[m].get("cooldown", 0) * (boon.get("cooldown", {}).get(m, 1.0) if reign > 0 else 1.0))
	if m == "super":
		meter = 0.0
		buf.j = 0
		buf.k = 0
	buf["k" if m.begins_with("k") and m != "kick" else "j"] = 0
	if not grounded:
		used_up = used_up or m == "ku"
		used_side = used_side or m == "kf"
	if inp.x != 0:
		face = inp.x
	set_state("attack")
	move_id = m
	move = cfg.moves[m]
	if haste > 0 and m.begins_with("j"):
		move = move.duplicate()
		for k in ["windup", "recover"]:
			move[k] = maxi(2, roundi(move[k] * me.passive.haste_share))
	if reign > 0 and m.begins_with("j"):
		move = move.duplicate()
		for k in ["windup", "recover"]:
			move[k] = maxi(2, roundi(move[k] / boon.attack_speed))
	edge = me.stealth.edge if veil > 0 else 1.0
	veil = 0
	hold_t = 0
	flurry = {}
	if m == me.get("passive", {}).get("move", ""):
		charges -= 1
		haste = int(me.passive.haste)
	if m == cfg.moves.ku.get("again", ""):
		again = 0
	cast = Vector2.ZERO
	_steer(inp)
	hit_ids = []
	clash = 1.0
	connected = false
	world.event("move", {"id": id, "move": m, "pos": pos})
	return true


## The direction held now is the one an aimed chain takes, until it leaves the hand.
func _steer(inp: Dictionary) -> void:
	if not move.get("shot", {}).has("aimed"):
		return
	var way := Vector2(inp.x, int(inp.down) - int(inp.up))
	if grounded and move_id == cfg.moves.ku.get("again", ""):  # W is part of the keys there, not a direction
		way.y = 0.0
	if way != Vector2.ZERO:
		cast = way


func cast_way() -> Vector2:
	return cast.normalized() if cast != Vector2.ZERO else Vector2(face, 0)


func _attack(inp: Dictionary, world) -> void:
	var g: Dictionary = t.global
	if st <= move.windup:
		_steer(inp)
	var early: bool = st <= g.super_window and move_id != "super"
	if early and meter >= 100.0 and move_id != "throw":
		if (move_id.begins_with("j") and buf.k > 0) or (move_id.begins_with("k") and move_id != "kick" and buf.j > 0):
			var was := move_id
			var was_brewing := brewing
			if start("super", inp, world):
				if not was_brewing:
					cool.erase(was)  # it never went off
			return
	if brewing and (not inp.get("k_held", false) or st >= move.windup and not ready(move.fuse)):
		brewing = false
		set_state("free")
		world.event("cooling", {"pos": pos, "id": id})
		return
	if move.has("lurk") and st == int(move.windup) and inp.get("k_held", false) and hold_t < move.lurk:
		hold_t += 1  # drawn, and waiting for K to come up
		vel.x *= 0.8
		st -= 1
		return
	if st == int(move.windup) and inp.get("k_held", false):
		if move.has("fuse") and ready(move.fuse):  # K still down: blue and red become one
			var into: String = move.fuse
			set_state("attack")
			move_id = into
			move = cfg.moves[into]
			cool[into] = int(move.cooldown)
			if move.has("echo"):  # what the chain took
				if not brewing:
					cool.erase("k")
				var copy: Dictionary = stolen
				stolen = {}
				copy.echo = move.echo
				move = copy
			brewing = false
			hit_ids = []
			hold_t = 0
			world.event("fuse", {"pos": pos, "id": id})
			return
		if move.has("overload"):
			hold_t += 1
			vel.x *= 0.85
			if hold_t >= move.overload:
				world.backfire(self)
			else:
				st -= 1
			return
	if move.has("charge") and st < move.windup:
		vel.x *= 0.8
		if not inp.get("k_held", false):  # let go too soon: nothing comes
			cool[move_id] = 40
			set_state("free")
			return
	if move.has("realm") and st >= move.windup and st < move.windup + move.active and not grounded:
		vel = Vector2(0, -g.gravity)  # hangs in the air while the space is open
	if st == int(move.windup):
		if me.has("passive") and might > 0 and move_id in me.passive.on:
			charges = mini(int(me.passive.max), charges + 1)
			world.event("charge", {"pos": pos, "id": id})
		if move.has("slip"):
			vel.x = face * move.slip.speed * lerpf(1.0, speed_mult(), 0.6)
			if not grounded:
				vel.y = -move.slip.rise
			invuln = maxi(invuln, int(move.slip.safe))
			world.event("dash", {"pos": pos, "face": face, "id": id})
		if move.has("again"):
			again = int(move.again_for)
		if move.has("realm"):
			world.open_realm(self)
		if move.has("beasts"):
			world.call_beasts(self)
		umbra = maxf(0.0, umbra - move.get("cost", 0.0))
		if move.has("muster"):
			Army.call_one(world, self)
		if move.has("swap"):
			world.exchange(self)
		if move.has("rule"):
			world.rule(self)
		if move.has("night"):
			world.open_night(self)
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
	if fast and move.has("seek"):
		_seek(world)
	if fast and move.has("hover"):
		vel.y = minf(vel.y, move.hover)
	if fast and move.has("dive") and not grounded:  # straight down until there is a floor
		vel = Vector2(face * 2.0, move.dive)
		if st == int(done) - 1 and hold_t < 40:
			hold_t += 1
			st -= 1
	if move.has("twice") and st == int(move.windup) + int(move.twice.at) and able("both"):
		move = move.duplicate()
		move.merge(move.twice, true)
		move.erase("twice")
		hit_ids = []
	if move.has("muster") and st == int(done) and inp.get("k_held", false) and inp.down and price("kd") <= umbra:
		st = int(move.windup) - int(move.muster.next)  # keys still down: another one
	if connected and move_id.begins_with("j") and buf.k > 0 and _try_attack(inp, world):
		return
	if st >= done:
		if move.has("next") and buf.j > 0 and not inp.up and not inp.down:
			if start(move.next, inp, world):
				return
		# a hit opens every way out; a miss only near the end of the recovery
		var late: bool = st >= done + move.recover * g.whiff_cancel_at
		if move_id != "super" and (connected or late):
			var wants_jump: bool = buf.jump > 0 and (grounded or air_jumps > 0)
			var wants_dash: bool = buf.dash > 0 and dash_cd == 0 and can_dash()
			if wants_jump or wants_dash or (late and (buf.j > 0 or buf.k > 0 or (inp.block and grounded))):
				set_state("free")
				_free(inp, world)
				return
	if st >= done + move.recover:
		set_state("free")


## A dive: straight at the nearest rival in front, and no further than arm's length.
func _seek(world) -> void:
	var to := Vector2.INF
	for d in world.fighters:
		var gap: Vector2 = d.pos - pos
		if d.id != id and not d.gone() and gap.x * face > -10.0 and absf(gap.x) < move.seek.range and absf(gap.y) < 110.0 and gap.length() < to.length():
			to = gap
	if to == Vector2.INF:
		return
	vel.x = 0.0 if connected else face * clampf(absf(to.x) - 32.0, 0.0, move.seek.speed)
	if not grounded:
		vel.y = clampf(to.y, -9.0, 9.0)


## Life back at once, the worst part first.
func restore(amount: float) -> void:
	for n in LIMBS.size():
		var worst := ""
		for l in LIMBS:
			if not lost[l] and (worst == "" or wounds[l] > wounds[worst]):
				worst = l
		if worst == "":
			return
		var part: float = minf(amount, wounds[worst])
		wounds[worst] -= part
		amount -= part


func _guard_left() -> float:
	return meter + shield if cfg.guard == "meter" else shield


func _block(inp: Dictionary, world) -> void:
	vel.x *= t.global.ground_friction
	if inp.down and can_mend():
		_start_mend(world)
		return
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


## Standing still to heal: the worst part first; a mage also grows limbs back.
func _mend(inp: Dictionary, world) -> void:
	var m: Dictionary = mender
	vel.x *= 0.7
	if not (inp.block and inp.down and grounded and (_hurt() or revel > 0)) or st >= m.max:
		set_state("free")
		return
	if st <= m.start:
		return
	if m.has("surge"):  # all at once
		if st == int(m.start) + 1:
			for l in LIMBS:
				if _mends(l):
					wounds[l] = maxf(0.0, wounds[l] - m.surge)
			aura = 110
			world.event("surge", {"pos": pos, "id": id})
		if revel == 0:  # with a limb just back, he may stand there and enjoy it
			set_state("free")
		return
	var worst := ""
	for l in LIMBS:
		if not lost[l] and _mends(l) and (worst == "" or wounds[l] > wounds[worst]):
			worst = l
	wounds[worst] = maxf(0.0, wounds[worst] - m.rate)
	if regrows() and (st - int(m.start)) % int(m.regrow) == 0:
		for l in LIMBS:
			if lost[l]:
				umbra -= m.get("cost", 0.0)
				lost[l] = false
				wounds[l] = m.get("wound", 50.0)  # back, but still tender
				world.event("regrow", {"pos": pos, "id": id, "limb": l})
				break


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
	if state != "free" or loaded() or ledge_cd > 0 or inp.down or vel.y < 0.0 or ledge_time() == 0:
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
	var fast: bool = inp.down and me.fast_fall
	if state != "dash" or grounded:
		var floaty: bool = state == "attack" and st < move.windup and vel.y > 0.0
		vel.y += g.gravity * (0.5 if floaty else 1.0)
	if state == "free" and not grounded:
		if vel.y < -3.0 and not inp.jump_held:
			vel.y *= 0.82
		if fast and vel.y > -1.0:
			vel.y = maxf(vel.y, g.fast_fall * 0.8)
	if state != "hitstun" and not (state == "attack" and move.has("dive")):
		vel.y = minf(vel.y, g.fast_fall if fast else g.max_fall)
	if not grounded and state in ["hitstun", "free"]:
		vel.x *= g.air_drag if state == "hitstun" else 0.995

	var was := pos
	var by := vel + Vector2(shove.x, 0.0 if grounded else shove.y)
	pos += by
	var shoved: bool = shove.length() > 0.3 and state != "dash"
	shove *= 0.84
	if shove.length() < 0.05:
		shove = Vector2.ZERO
	var braced: bool = state in ["hitstun", "block", "daze", "attack", "mend", "lift"] or (state == "free" and inp.x == 0)
	if grounded and (braced or shoved) and not wobbly():
		pos.x = clampf(pos.x, plat[0] - plat[2], plat[0] + plat[2])  # sound legs hold at the edge
	var under: Array = []
	if by.y >= 0.0:
		for p in [[0.0, 0.0, s.half_width]] + s.platforms:
			var through: bool = p[1] < 0.0 and drop > 0
			if not through and was.y <= p[1] + 0.01 and pos.y >= p[1] and absf(pos.x - p[0]) <= p[2]:
				under = p
				break
	if under.is_empty():
		grounded = false
		_hit_stage_body(was, s)
		if slammed:
			slammed = false
			world.event("slam", {"pos": pos, "id": id})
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
		if state == "attack" and move.has("dive") and st >= move.windup:
			st = int(move.windup + move.active)
			vel = Vector2.ZERO
			world.event("crash", {"pos": Vector2(pos.x, under[1]), "id": id})
			world.blow(self, Rect2(pos.x - move.quake.wide, under[1] - 34.0, move.quake.wide * 2.0, 36.0), move.quake, "quake")
		elif state == "attack" and move_id in ["ja", "jad"]:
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
		if state == "hitstun" and absf(vel.x) > 7.0:  # driven into the wall
			stun += 10
			vel.x *= -0.35
			slammed = true
		else:
			vel.x = 0.0


# ---- being hit ------------------------------------------------------------
## Returns "none", "parry", "block", "break" or "hit". at_y = the height it lands at, if that matters.
func take_hit(m: Dictionary, m_id: String, dir: int, strength: float, world, at_y := INF) -> String:
	if invuln > 0 or gone():
		return "none"
	var g: Dictionary = t.global
	var w: Dictionary = t.wounds
	var dmg: float = m.dmg * strength
	push = dir
	var untouched: bool = me.get("untouched", false)
	if state == "block" and (m_id != "throw" or untouched):
		if st <= g.parry_frames:
			world.event("parry", {"pos": pos, "id": id})
			return "parry"
		_drain(dmg * cfg.guard_drain * (t.lights.guard_drain if armor > 0 else 1.0))
		vel.x = 0.0 if untouched else dir * 2.6
		if _guard_left() <= 0.0:
			shield = cfg.guard_max * 0.5
			stun = int(g.guard_break_daze)
			set_state("daze")
			world.event("break", {"pos": pos, "id": id})
			return "break"
		world.event("block", {"pos": pos, "id": id, "dmg": dmg})
		return "block"

	if armor == 2 and shell_cd == 0:
		shell_cd = int(t.lights.shell_cooldown)
		world.event("shell", {"pos": pos, "id": id})
		return "block"
	if not wheel.is_empty():
		var share: float = world.adapt(wheel, m_id, pos + Vector2(0, -98))
		if share == 0.0:
			world.event("immune", {"pos": pos, "id": id})
			return "block"
		dmg *= share
	dmg *= me.get("tender", 1.0)
	if armor > 0:
		dmg *= t.lights.dmg_taken
	if m.has("root"):
		rooted = int(m.root)
		world.event("pinned", {"pos": pos, "id": id})
	if m.has("slow"):
		slowed = int(m.slow["for"])
		slow_share = m.slow.share
		world.event("slowed", {"pos": pos, "id": id})

	veil = 0
	damage += dmg
	meter = minf(100.0, meter + dmg * g.meter_per_damage_taken)
	var high: bool = pos.y - at_y > hurtbox().size.y * g.head_zone and not m.has("sever") and m_id != "throw"
	var part: String = "head" if high else m.part
	var limb := pick_limb(part)
	var cut: bool = m.has("sever") and _can_cut(limb, m.sever)
	if not cut and world.rng.randf() < g.stray:  # a cut that is ready never strays
		var close: Array = NEAR[part]
		limb = pick_limb(close[world.rng.randi() % close.size()])
		cut = m.has("sever") and _can_cut(limb, m.sever)
	if m.get("sever", "") == "any" and not cut:
		for l in ["arm_l", "arm_r", "leg_l", "leg_r"]:
			if not cut and _can_cut(l, "any"):
				limb = l
				cut = true
	cut_now = cut
	broke_now = false
	tripped = false
	if m.has("keen") and limb.begins_with(m.keen):  # made for this part
		damage += dmg * 0.5
		dmg *= 1.5
		tripped = level(limb) >= 1
	if cut:
		lost[limb] = true
		world.shed(self, limb, dir)
		world.echo(pos)
		world.event("sever", {"pos": pos, "id": id, "limb": limb, "dir": dir})
	else:
		var before := level(limb)
		wounds[limb] = minf(100.0, wounds[limb] + dmg * w.wound_per_damage / w.toughness[limb.get_slice("_", 0)])
		broke_now = before < 2 and level(limb) == 2
		if level(limb) != before:
			world.event("wound", {"pos": pos, "id": id, "limb": limb, "level": level(limb)})

	var speed: float = m.kb / me.weight  # the same however hurt they are: broken legs are the danger
	var angle: float = m.angle
	var light: bool = speed < g.light_speed and angle >= 0.0 and angle < 60.0
	var a := deg_to_rad(angle)
	vel = Vector2(cos(a) * dir, -sin(a)) * speed
	if (light or m.get("skid", false)) and grounded and state != "ledge":
		vel = Vector2(dir * speed, 0.0)
	elif angle < 0 and grounded:
		vel.y = -absf(vel.y) * 0.8
	if vel.y < 0.0:
		grounded = false
	stun = int((g.hitstun_base + speed * g.hitstun_per_speed) * (1.0 + w.head_extra_hitstun * wounds.head / 100.0))
	stun += int(m.get("hold", 0))
	set_state("hitstun")
	used_up = false  # being hit off the stage gives the way back again
	used_side = false
	face = -dir
	world.event("hit", {"pos": pos + Vector2(0, -40), "id": id, "dmg": dmg, "speed": speed, "dir": dir, "limb": limb})
	if limb in ["head", "torso"] and wounds[limb] >= 100.0:  # nothing left of it: that is a life
		world.lose_life(self, "cleave" if m.get("cls", "") == "warrior" and m.needs == "weapon" else "blast", dir)
	return "hit"


## Inside a realm: a wound past any guard. weak = that part gives way at once. Returns true if a limb came off.
func sear(dmg: float, weak: bool, world, limb := "head", may_cut := false) -> bool:
	dmg *= me.get("tender", 1.0) * (t.lights.dmg_taken if armor > 0 else 1.0)
	damage += dmg
	var kind: String = limb.get_slice("_", 0)
	world.event("sear", {"pos": pos + Vector2(0, {"head": -66, "torso": -42, "arm": -44}.get(kind, -16)), "id": id})
	if may_cut and _can_cut(limb, "any"):
		lost[limb] = true
		world.echo(pos)
		world.shed(self, limb, push)
		world.event("sever", {"pos": pos, "id": id, "limb": limb, "dir": push})
		return true
	var before := level(limb)
	wounds[limb] = 100.0 if weak else minf(100.0, wounds[limb] + dmg * t.wounds.wound_per_damage / t.wounds.toughness[kind])
	if level(limb) != before and not weak:
		world.event("wound", {"pos": pos, "id": id, "limb": limb, "level": level(limb)})
	if limb in ["head", "torso"] and wounds[limb] >= 100.0:
		lost.head = limb == "head"
		world.lose_life(self, "head" if limb == "head" else "cleave", push)
	return false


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
		return pick_limb("leg") if part == "arm" else "torso"
	if lost[l] or (not lost[r] and wounds[r] > wounds[l]):
		return r
	return l
