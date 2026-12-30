# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## One fighter's rules: movement, moves, block, wounds, lifting. No drawing, no engine input.

const Army := preload("res://scripts/army.gd")
const Street := preload("res://scripts/street.gd")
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
var role_links := {}
var combo := {}           ## the main role's pursuit, damage scaling and hit limit
var flow_hit := false
var flow_input := {}
var flow_foe := -1          ## whoever the last linked blow landed on
var strung := 0            ## blows of one string taken without a moment of freedom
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
var mender: Dictionary     ## how it heals now
var might := 0             ## 1 = the power light is taken: every move; 0 = bare hands
var armor := 0             ## 1 = the armour light is taken: tougher, and a shell that eats one hit
var shell_cd := 0
var rooted := 0            ## frames pinned to the spot
var shove := Vector2.ZERO  ## being drawn in or pushed by an orb, on top of its own movement
var clash := 1.0           ## what is left of a blow after it beat another one
var aura := 0              ## frames a great healing still shines; looks only
var pair_called := false   ## spent on successful cast, survives respawn and practice refill
var l_choice := ""
var l_face := 0
var l_way := Vector2.ZERO   ## the direction held with it
var l_t := 0               ## frames L has been down; 0 = up, or already answered
var stolen := {}           ## a super taken from someone else, ready for the next L
var loot: Array = []       ## the rest of their L moves, taken with it; each comes up as the one before is spent
var stolen_left := 0       ## frames until it fades
var leash := {}            ## a chain round someone, pulling its owner there: {foe, left, move}
var brands := 0            ## bit 1 for a split, bit 2 for a rend
var heat_left := 0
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
var focus := 100.0         ## reserve for automatic interception
var focus_delay := 0
var umbra := 0.0           ## Shadow Energy, 0..100: won by fighting, spent on soldiers, swaps and limbs
var recruit := {}          ## the soldier S+L raises next: {kind, price, echo}
var drum := 0              ## frames until another of its soldiers may start a blow
var veil := 0              ## frames left half unseen after a dash
var edge := 1.0            ## what the blow out of that gains
var reign := 0             ## frames left of the strength a great night gives
var boon := {}             ## what that strength is
var quarry := -1           ## whoever a rush is about to go past; -1 = nobody
var phantom := {}          ## his helper, one of world.beasts, while it lives
var phantom_called := false  ## once per life
var frames := 0            ## how long this body has been fighting
var loan := {}             ## a rival's K moves, bitten off by the Phantom: {name, cls, moves, left, chain, own}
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
var buf := {"j": 0, "k": 0, "l": 0, "jump": 0, "dash": 0, "grab": 0}
var prev_x := 0
var slammed := false
var spiked := false        ## driven down by an air S+K: cracks the floor and bounces up for more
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
	cls = me.get("kit", me.main)
	_build()


func combo_routes() -> Array:
	return me.get("routes", t.classes[me.main].get("routes", []))


## The move set, with or without the power light.
func _build() -> void:
	cfg = t.classes[cls].duplicate(true)
	role_links = t.classes[me.main].links.duplicate(true) if might > 0 and me.get("role_combo", false) else {}
	combo = t.classes[me.main].get("string", {}) if not role_links.is_empty() else {}
	if not role_links.is_empty():  # the role's routes stay; a fighter may add their own
		for m in me.get("links", {}):
			role_links[m] = role_links.get(m, {}).merged(me.links[m], true)
	for m in cfg.moves:
		if m in me.sub_moves:
			cfg.moves[m] = t.classes[me.sub].moves[m].duplicate(true)
		cfg.moves[m].cls = me.sub if m in me.sub_moves else cls
	for m in me.get("own", {}):
		cfg.moves[m] = true_move(m)
		cfg.moves[m].cls = cls
	if might > 0 and me.get("air_combo", false):
		var air: Dictionary = t.classes[me.main].air_combo
		for m in air.links:
			role_links[m] = role_links.get(m, {}).merged(air.links[m])
		# Keep the fighter's own limb, pose, damage and on-hit effects.
		cfg.moves.jaf = me.own.ja.merged(air.jaf, true)
		cfg.moves.jaf.cls = cls
		cfg.moves.jaf.erase("next")
		cfg.moves.jaf.erase("both")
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
	if might > 0:
		if not loan.is_empty() and role_links.has("k"):
			# Copied attacks keep their original K to down-K cancel.
			role_links.k = {"kd": "kd"}
		for m in loan.get("moves", {}):
			cfg.moves[m] = loan.moves[m].duplicate(true)
			cfg.moves[m].cls = loan.cls
	for m in ["k", "kf", "kd", "super", "kp", "lf", "ld"]:
		if cfg.moves.has(m):
			cfg.moves[m].level = 1
	if me.has("kiln"):
		cfg.cross = me.kiln.cross.merged({"cls": cls, "level": cfg.moves.lf.level})
	if me.has("instinct"):
		for m in cfg.moves:
			cfg.moves[m].prey = me.instinct.prey
	mender = me.mend.duplicate(true)
	if might > 0:
		mender.merge(me.get("mend_up", {}), true)
	for m in t.shared:
		cfg.moves[m] = t.shared[m].duplicate(true)
		cfg.moves[m].cls = cls
	cfg.moves.js1 = t.scrap.swing.duplicate(true)
	cfg.moves.js2 = t.scrap.swing.merged(t.scrap.arts.get(who, t.scrap.arts.anyone), true)
	cfg.moves.js2.erase("next")
	for m in ["js1", "js2"]:
		cfg.moves[m].cls = cls
	if cfg.moves.has(move_id) and not move.has("from") and not move.has("variant") and not move.has("primed"):  # preserve copies and active melee variants
		move = cfg.cross if move_id == "lf" and me.has("kiln") and move.has("shot") else cfg.moves[move_id]


## Fighting without a weapon: nothing picked up yet, or by choice.
func bare() -> bool:
	return might == 0 or me.get("fists", false)


func wants(kind: String) -> bool:
	return (might if kind == "might" else armor) == 0


## A light taken. Each kind only once.
func gain(kind: String) -> void:
	if kind == "might":
		might = 1
		if me.has("energy"):
			umbra = float(me.energy.max)
	else:
		armor = 1
		shell_cd = 0
	_build()
	shield = cfg.guard_max


## A lost life takes both.
func demote() -> void:
	might = 0
	armor = 0
	loan = {}
	_build()


func focused() -> bool:
	return might > 0 and me.has("focus")


func barrier() -> bool:
	return focused() and state == "free" and focus >= me.focus.stop and not downed()


func can_pin(world) -> bool:
	if not (focused() or not loan.is_empty()) or not (state == "free" or state == "attack" and move_id == "k"):
		return false
	var orb: Dictionary = world.anchor(id)
	return not orb.is_empty() and orb.vel != Vector2.ZERO


func exhaust() -> void:
	if not focused():
		return
	focus = 0.0
	focus_delay = int(me.focus.burn)
	for key in ["k", "kf", "kd"]:  # nothing on L ever cools down
		cool[key] = maxi(cool.get(key, 0), focus_delay)


func kindle(brand: int, world) -> void:
	if might == 0 or not me.has("kiln") or gone() or (brands & brand) == brand:
		return
	brands |= brand
	heat_left = int(me.kiln.window)
	world.event("kindle", {"pos": pos, "id": id, "full": brands == 3})


func heal() -> void:
	l_choice = ""
	l_t = 0
	buf.l = 0
	brands = 0
	heat_left = 0
	focus = 100.0
	focus_delay = 0
	revel = 0
	damage = 0.0
	shield = cfg.guard_max
	cool.clear()
	shell_cd = 0
	rooted = 0
	leash = {}
	wheel = {}
	stolen = {}
	loot = []
	charges = 0
	haste = 0
	veil = 0
	edge = 1.0
	reign = 0
	phantom_called = not phantom.is_empty()
	if not loan.is_empty():
		loan = {}
		_rebuild()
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
	return holds >= 0 or not item.is_empty() and not wielding()


## Wreckage in the hand is a weapon for whoever has none: bare fists, or no power light yet. Others only throw it.
func wielding() -> bool:
	return item.has("scrap") and bare() and able("weapon")


## Is the body part a move is done with still there? Left arm = shield, right arm = weapon.
func able(need: String) -> bool:
	match need:
		"weapon": return not lost.arm_r
		"off": return not lost.arm_l
		"both": return not (lost.arm_l or lost.arm_r)
		"arm": return not (lost.arm_l and lost.arm_r)
		"legs": return not (lost.leg_l or lost.leg_r)
	return true


## Resolve the side cast before paying, so World Split stays selected during its windup.
func move_for(m: String) -> Dictionary:
	if m == "lf" and me.has("kiln") and meter < 100.0:
		return cfg.cross
	return cfg.moves[m]


func can_use(m: String) -> bool:
	if m.begins_with("js") and not wielding():
		return false
	if cfg.moves[m].has("beasts") and pair_called:
		return false
	if cfg.moves[m].has("phantom") and phantom_called:  # only one, ever
		return false
	if (cfg.moves[m].has("sic") or cfg.moves[m].has("order")) and not phantom.get("act", "") in ["run", "claw", "strike"]:  # it is not there, or busy
		return false
	if m == "kp" and (stolen.has("order") or stolen.has("sic")) and not phantom.get("act", "") in ["run", "claw", "strike"]:
		return false
	var row := move_for(m)
	return might >= row.get("level", 0) and able(row.needs)


## Take a copy of everything someone does with L, their super first, or of their strongest special if that is itself a theft.
func steal(d, keep: int, world) -> void:
	var own: Dictionary = d.cfg.moves
	var best := "super"
	if own.super.has("steal"):
		best = "k"
		for m in ["kf", "ku", "kd"]:
			if _worth(own[m]) > _worth(own[best]):
				best = m
	var taken := [best]
	if best == "super":
		taken += ["ld", "kp", "lf"].filter(func(m): return own.has(m) and not own[m].has("muster"))  # soldiers follow only their master
	loot = []
	for m in taken:
		var row: Dictionary = own[m].duplicate(true)
		if row.has("beasts") and pair_called or row.has("phantom") and phantom_called or (row.has("order") or row.has("sic")) and phantom_called and phantom.is_empty():  # one pact is all anyone gets
			continue
		for k in ["level", "cooldown", "again", "prey", "cost"]:
			row.erase(k)
		row.from = m
		row.needs = "arm"  # the chains do it, whatever its owner needed
		loot.append(row)
	stolen = loot.pop_front()
	stolen_left = keep
	d.cool[best] = maxi(d.cool.get(best, 0), int(t.global.robbed))
	world.event("steal", {"pos": pos, "id": id, "to": d.pos, "name": stolen.name})


## A copy of a move as it was born with them, whatever they hold now.
func true_move(m: String) -> Dictionary:
	var row: Dictionary = (me.own if me.has("own") else cfg.moves)[m]
	# A ranged or travelling special with a separate melee variant keeps its own physics.
	if me.get("role_combo", false) and not me.get("melee", {}).has(m):
		var strikes: Dictionary = t.classes[me.main].get("strikes", {})
		if strikes.has(m):
			return strikes[m].merged(row, true).duplicate(true)
	return row.duplicate(true)


## What a sword of a space may hold: their K moves, but none that only dodge, swap places or raise soldiers.
func sword_moves() -> Array:
	var out := []
	for m in ["k", "kf", "ku", "kd"]:
		var row := true_move(m)
		if ["slip", "swap", "muster"].any(func(k): return row.has(k)):
			continue
		for k in ["cost", "cooldown", "level", "bar"]:
			row.erase(k)
		row.merge({"born": true, "cls": cls}, true)
		out.append(row)
	return out


## All of someone's K moves, for a while. Their own stay with them.
func borrow(d, keep: int, world) -> void:
	var theirs := {}
	for m in ["k", "kf", "ku", "kd"]:
		theirs[m] = d.true_move(m)
	if d.who == who:  # another one like him: nothing there to take
		return
	if theirs.ku.has("again"):
		theirs[theirs.ku.again] = d.true_move(theirs.ku.again)
	give_back()
	loan = {"name": d.me.name, "cls": d.cls, "moves": theirs, "left": keep, "chain": d.me.has("arsenal"), "own": {}}
	for m in theirs:
		loan.own[m] = cool.get(m, 0) + frames
		cool[m] = 0
	_rebuild()
	world.event("borrow", {"pos": pos, "id": id, "to": d.pos, "name": d.me.name})


## His own K moves again, with whatever was left of their rest.
func give_back() -> void:
	if loan.is_empty():
		return
	var own: Dictionary = loan.own
	loan = {}
	again = 0
	_rebuild()
	for m in own:
		cool[m] = maxi(0, own[m] - frames)


## New moves, but the one under way goes on as it began.
func _rebuild() -> void:
	var now := move
	_build()
	move = now


func _worth(m: Dictionary) -> float:
	return m.dmg + m.get("boom", {}).get("dmg", 0.0)


## Off the stage for now, or for good.
func gone() -> bool:
	return state in ["dead", "burst"]


## Has the body for it, and it is not cooling down.
func ready(m: String) -> bool:
	return can_use(m) and cool.get(m, 0) == 0 and price(m) <= umbra and toll(m) <= meter


## What a move on L takes out of the one super bar, in percent.
func toll(m: String) -> float:
	if m == "kp" and not stolen.is_empty():
		return 0.0
	if cfg.moves[m].has("muster"):  # less out of an echo
		return recruit.get("price", 0.0)
	return move_for(m).get("bar", 100.0 if m == "super" else 0.0)


## Shadow Energy, or energy, a move takes. More than there can ever be = nobody left to raise.
func price(m: String) -> float:
	if cfg.moves[m].has("muster"):
		return 999.0 if recruit.is_empty() else 0.0
	return cfg.moves[m].get("cost", 0.0)


## How long a dash runs, and so how far.
func dash_time() -> int:
	return int(t.global.dash_frames * me.get("instinct", {}).get("dash", 1.0) * (boon.get("dash", 1.0) if reign > 0 else 1.0))


## A pool of energy that fills by itself, and faster with every blow that lands.
func vigorous() -> bool:
	return me.has("energy") and might > 0


func charge_up(amount: float) -> void:
	if vigorous():
		umbra = minf(me.energy.max, umbra + amount)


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
## inp: x, up, down, block, jump_held, k_held, l_held, and the presses j, k, l, jump, dash, grab.
func step(inp: Dictionary, world) -> void:
	if state == "burst":
		st += 1
		if st >= t.global.burst_frames:
			world.respawn(self)
	if gone():
		return
	var g: Dictionary = t.global
	if not state in ["hitstun", "daze", "stumble"]:
		strung = 0
	for b in buf:
		buf[b] = int(g.input_buffer) if inp.get(b, false) and b != "l" else maxi(0, buf[b] - 1)
	if not role_links.is_empty() and state == "attack" and (inp.j or inp.k):
		# Keep the direction pressed during hit pause, even after the player lets go.
		flow_input = {"x": inp.x, "up": inp.up, "down": inp.down}
		buf["k" if inp.j else "j"] = 0
	_read_l(inp)
	if inp.k and inp.x == 0 and not inp.up and not inp.down and can_pin(world):
		var orb: Dictionary = world.anchor(id)
		orb.vel = Vector2.ZERO
		buf.k = 0
		world.event("anchor", {"pos": orb.pos, "id": id})
	if inp.k and inp.x != 0 and not inp.up and not inp.down and focused():
		var red: Dictionary = world.red_carry(self)
		if not red.is_empty() and not red.has("loop"):
			world.recall_red(self, red)
			buf.k = 0
	if freeze > 0:
		freeze -= 1
		prev_x = inp.x
		return
	if focused():
		focus_delay = maxi(0, focus_delay - 1)
		if focus_delay == 0 and state == "free":
			focus = minf(100.0, focus + me.focus.regen)
	invuln = maxi(0, invuln - 1)
	dash_cd = maxi(0, dash_cd - 1)
	ledge_cd = maxi(0, ledge_cd - 1)
	drop = maxi(0, drop - 1)
	mend_cd = maxi(0, mend_cd - 1)
	shell_cd = maxi(0, shell_cd - 1)
	rooted = maxi(0, rooted - 1)
	slowed = maxi(0, slowed - 1)
	if heat_left > 0 and not (state == "attack" and move.has("kindled")):
		heat_left -= 1
		if heat_left == 0:
			brands = 0
	haste = maxi(0, haste - 1)
	revel = maxi(0, revel - 1)
	veil = maxi(0, veil - 1)
	reign = maxi(0, reign - 1)
	charge_up(me.get("energy", {}).get("regen", 0.0))
	again = maxi(0, again - 1)
	if stolen_left > 0:
		stolen_left -= 1
		if stolen_left == 0:
			if not stolen.is_empty():
				world.event("faded", {"pos": pos, "id": id})
			stolen = {}
			loot = []
			if not phantom.is_empty() and not vigorous():  # a borrowed one goes home
				world._end_beast(phantom)
				phantom_called = false
	frames += 1
	if not loan.is_empty():
		loan.left = maxi(0, loan.left - 1)
		if loan.left == 0 and state != "attack":
			give_back()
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
			if state == "daze" and buf.l > 0 and meter >= toll("super") and world.may_answer(self) and start("super", inp, world):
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
			var ease_out: float = 1.0 - 0.45 * st / dash_time()
			if veil > 0:
				ease_out *= me.stealth.speed
			vel = Vector2(face * g.dash_speed * speed_mult() * ease_out, 0.0 if not grounded else vel.y)
			if buf.j > 0 or buf.k > 0 or _wants_l() or buf.jump > 0 or st >= dash_time():
				if st >= dash_time() and grounded and bad_leg():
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
	if wielding() and buf.grab > 0 and world.light_near(self).is_empty():
		_wind_up(inp)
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
		dash_cd = int(g.dash_cooldown) + dash_time()
		set_state("dash")
		if me.has("stealth") and might > 0:
			veil = int(dash_time() + me.stealth["for"])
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
		_wind_up(inp)
		return
	if buf.jump > 0 and grounded:
		buf.jump = 0
		set_state("squat")
		return
	_walk(inp, t.carry.speed if holds >= 0 else 1.0)


func _wind_up(inp: Dictionary) -> void:
	for b in ["grab", "j", "k"]:
		buf[b] = 0
	if inp.x != 0:
		face = inp.x
	aim = Vector2(0.25 * face, -1.0) if inp.up else Vector2(face, 0.3) if inp.down else Vector2(face, -0.55)
	set_state("hurl")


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


## L let go quickly is the super, L kept down the held move. Only where there is
## a choice does it wait to see which; a stolen super goes off at the press.
func _read_l(inp: Dictionary) -> void:
	var tap := int(t.global.tap_frames)
	if inp.get("l", false):
		l_choice = ""
		l_way = Vector2(inp.x, int(inp.down) - int(inp.up))
		if cfg.moves.has("lf") and cfg.moves.lf.has("sic"):
			if state != "daze" and ((inp.up or inp.down or inp.x != 0) and not phantom.is_empty() or inp.x != 0 and not inp.down):
				l_choice = "lf"
			elif state != "daze" and inp.down:
				l_choice = "ld"
			if not l_choice.is_empty():
				l_face = inp.x
				l_t = 0
				buf.l = int(t.global.input_buffer)
				return
		elif cfg.moves.has("ld") and state != "daze" and (inp.down or inp.x != 0) and (stolen.is_empty() or not inp.up and copy_for("ld" if inp.down else "lf").is_empty()):
			l_choice = "ld" if inp.down else "lf"
			l_face = inp.x
			l_t = 0
			buf.l = int(t.global.input_buffer)
			return
		l_t = 1
		if state == "daze" or not cfg.moves.has("kp") or not can_use("kp") or not stolen.is_empty():
			buf.l = int(t.global.input_buffer)
			l_t = 0
	elif l_t > 0 and inp.get("l_held", false):
		l_t += 1
	elif l_t > 0:
		if l_t <= tap:
			buf.l = int(t.global.input_buffer)
		l_t = 0


func _wants_l() -> bool:
	return buf.l > 0 or l_t > t.global.tap_frames


func _try_l(inp: Dictionary, world) -> bool:
	if not l_choice.is_empty():
		if not start(l_choice, inp.merged({"x": l_face}, true), world):
			return false
		if move.has("sic"):
			cast = l_way
		return true
	if world.draw_blade(self, false):  # a sword of his own space stands near: that one, at once
		buf.l = 0
		l_t = 0
		return true
	if not stolen.is_empty():
		_choose({"x": l_way.x, "up": l_way.y < 0, "down": l_way.y > 0})
		if l_way.x != 0:
			inp = inp.merged({"x": int(l_way.x)}, true)
	var m := "kp" if l_t > t.global.tap_frames or not stolen.is_empty() else "super"
	return start(m, inp, world)


func copy_for(slot: String) -> Dictionary:
	if not stolen.is_empty():
		for row in [stolen] + loot:
			if row.from == slot:
				return row
	return {}


## Which of the taken moves comes next: W their held one, S or a side the one its owner has there, else in turn.
func _choose(inp: Dictionary) -> void:
	var want := "kp" if inp.up else "ld" if inp.down else "lf" if inp.x != 0 else ""
	var ready := func(row: Dictionary) -> bool: return not (row.has("order") or row.has("sic")) or phantom.get("act", "") in ["run", "claw", "strike"]
	var all := [stolen] + loot
	for row in all:
		if row.from == want and ready.call(row) or want == "" and ready.call(row):
			all.erase(row)
			all.push_front(row)
			break
	stolen = all.pop_front()
	loot = all


## Which key a move answers to.
func _key(m: String) -> String:
	return "l" if m in ["super", "kp", "ld", "lf"] else "k" if m.begins_with("k") and m != "kick" else "j"


func _try_attack(inp: Dictionary, world) -> bool:
	if _wants_l():
		return _try_l(inp, world)
	if buf.j > 0:
		if wielding() and not inp.up and not inp.down:
			return start("js1", inp, world)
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


func melee_link(world) -> bool:
	return not combo.is_empty() and state == "attack" and flow_hit and flow_foe >= 0 and world.fighters[flow_foe].strung > 0


## Choose the close version before replacing the previous attack. Keep costs and
## cooldowns on the original button. A borrowed K always stays with its donor's kit.
func _melee_strike(m: String, base: Dictionary, inp: Dictionary, world) -> Dictionary:
	var row: Dictionary = me.melee
	var linked := melee_link(world)
	var primed: bool = linked and move.get("primed", false)
	var dropped: bool = linked and m == "kad" and move.get("force_color") == "blue"  # blue into red, in the air
	if primed and m in ["j1", "j2", "k2", "kan", "kad"] or dropped:
		return base.merged({"primed": true})
	var variant := "purple" if primed and m in ["kf", "j3"] else m
	if not row.has(variant):
		return base
	if not linked:
		if not row.has("range") or m not in ["k", "kf"] or not world.anchor(id).is_empty():
			return base
		var dir: int = inp.x if inp.x != 0 else face
		var close := false
		for foe in world.fighters:
			var gap: Vector2 = foe.pos - pos
			if foe.id != id and not foe.gone() and gap.x * dir >= 0 and absf(gap.x) <= row.range and absf(gap.y) < 52 and not world.apart(self, foe):
				close = true
				break
		if not close:
			return base
	var strike: Dictionary = t.classes[me.main].strikes.get(variant, {}).merged(row[variant], true)
	strike.merge({"needs": base.needs, "cls": cls, "cost": base.get("cost", 0), "variant": true})
	if linked and m == "kd" and move.get("force_color") == "blue":
		strike.primed = true
	return strike


func start(m: String, inp: Dictionary, world) -> bool:
	var key := _key(m)
	if charges > 0 and might > 0 and can_use(me.passive.move):
		if m == "jd" and charges == me.passive.max:
			m = me.passive.finisher
		elif m in ["j1", "ja"] and inp.x == 0:
			m = me.passive.move
	if not can_use(m):
		if m in ["jd", "jad"]:  # what is left when the weapon arm is gone
			m = "kick"
		else:
			buf[key] = 0
			l_t = 0
			world.event("locked", {"pos": pos, "id": id})
			return false
	var left: int = cool.get(m, 0)
	if (stolen if m == "kp" and not stolen.is_empty() else cfg.moves[m]).has("realm") and world.realms.any(func(r): return r.owner == id):
		left = 99  # one space at a time
	if m == "ku" and not grounded and absf(pos.x) > t.stage.half_width:  # the way back is never closed
		left = 0
	if left > 0:  # a press just before it is ready is kept
		l_t = 0
		if left >= buf[key]:
			buf[key] = 0
			world.event("cooling", {"pos": pos, "id": id})
		return false
	if toll(m) > meter:
		buf[key] = 0
		l_t = 0
		world.event("unpaid", {"pos": pos, "id": id, "much": toll(m)})
		return false
	if price(m) > umbra:
		buf[key] = 0
		l_t = 0
		world.event("starved", {"pos": pos, "id": id, "full": cfg.moves[m].has("muster") and recruit.is_empty()})
		return false
	var selected := move_for(m)
	cool[m] = int(selected.get("cooldown", 0) * (boon.get("cooldown", {}).get(m, 1.0) if reign > 0 else 1.0))
	if not combo.is_empty() and loan.is_empty() and me.has("melee") and key in ["j", "k"]:
		selected = _melee_strike(m, selected, inp, world)
	meter -= toll(m)
	buf[_key(m)] = 0
	if key == "l":
		l_t = 0
	if not grounded:
		used_up = used_up or m == "ku"
		used_side = used_side or m == "kf"
	if inp.x != 0:
		face = inp.x
	set_state("attack")
	move_id = m
	move = selected
	if m.begins_with("js"):
		move = Street.fit(world, move, item)
	if m == "kp":
		if not stolen.is_empty():  # what the chain took
			stolen.echo = move.echo
			move = stolen
			stolen = loot.pop_front() if not loot.is_empty() else {}
		if not move.has("frenzy") and not move.has("order"):
			world.event("fuse", {"pos": pos, "id": id})
	if move.has("kindled") and brands == 3:
		move = move.merged(move.kindled, true)
		move.white_fire = true
	if (haste > 0 or charges > 0) and might > 0 and m.begins_with("j"):
		move = move.duplicate()
		for k in ["windup", "recover"]:
			move[k] = maxi(2, roundi(move[k] * me.passive.haste_share))
	if reign > 0 and m.begins_with("j"):
		move = move.duplicate()
		for k in ["windup", "recover"]:
			move[k] = maxi(2, roundi(move[k] / boon.attack_speed))
	if reign > 0 and boon.has("prey"):
		move = move.merged({"prey": boon.prey}, true)
	edge = me.stealth.edge if veil > 0 else 1.0
	veil = 0
	hold_t = 0
	flurry = {}
	if m == me.get("passive", {}).get("finisher", ""):
		charges = 0
		haste = int(me.passive.haste)
	if m == me.get("passive", {}).get("move", ""):
		charges -= 1
		haste = int(me.passive.haste)
	if m == cfg.moves.ku.get("again", ""):
		again = 0
	cast = Vector2.ZERO
	_steer(inp)
	hit_ids = []
	clash = 1.0
	flow_hit = false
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


## A heavy blow inside a string: K lifts or holds them up, S+K in the air drives them into the floor,
## A/D+K in the air ends it either way. Returns the move, or "" when the button does what it always does.
func string_heavy(button: String, links: Dictionary, world) -> String:
	if not me.get("air_combo", false) or not loan.is_empty() or not melee_link(world):
		return ""
	var follow: String = links.get(button, "")
	if button == "k" and grounded and cool.get("k", 0) > 0:
		return "k2"  # the elbow is spent, but the string goes on
	if follow == "k2" and not grounded and off_stage():
		return "kan"
	if follow == "k2" or follow == "kf" and not grounded:
		return follow
	return follow if follow in ["kan", "kad"] and not grounded else ""


func off_stage() -> bool:
	return absf(pos.x) > t.stage.half_width


func _start_heavy(follow: String, aim: Dictionary, world) -> bool:
	var foe = world.fighters[flow_foe]
	if follow == "kf":
		if used_side or not start("kf", aim, world):
			return false
		move = move.merged(t.classes[me.main].air_combo.kaf, true).merged({"variant": true, "crossing": (foe.pos.x - pos.x) * face < 0})
		return true
	if follow == "k2" and not grounded:  # pressed on the way down: kept until the feet touch
		buf.k = maxi(buf.k, 2)
		return false
	if absf(foe.pos.x - pos.x) > 4.0:
		face = 1 if foe.pos.x > pos.x else -1
	if not start(follow, aim.merged({"x": 0}, true), world):
		return false
	vel.x = 0.0
	move = move.merged({"seek": combo.chase, "chasing": true}, true)
	return true


## Main role controls the links. Each fighter supplies the actual attacks.
func _role_followup(inp: Dictionary, world) -> bool:
	var aim := inp.merged(flow_input, true)
	var links: Dictionary = role_links.get(move_id, {})
	if buf.k > 0:
		# Use the normal K path so air limits, cooldowns and costs still apply.
		var button := "ku" if aim.up else "kd" if aim.down else "kf" if aim.x != 0 else "k"
		var heavy := string_heavy(button, links, world)
		if heavy != "":
			return _start_heavy(heavy, aim, world)
		var sweep: bool = move_id == "jd" and button == "ku" and me.get("air_combo", false)
		if move_id.begins_with("j") and not sweep:
			return _try_attack(aim, world)
		if not links.has(button):
			return false
		# Close the gap even when only the tip of the opening strike connected.
		var chase := (move_id == "k" or sweep) and combo.has("chase") and loan.is_empty() and melee_link(world)
		if not _try_attack(aim, world):
			return false
		if sweep and chase:
			move = move.merged(t.classes[me.main].air_combo.lift, true)
		if chase:
			move = move.merged({"seek": combo.chase, "chasing": true}, true)
		return true
	var key := "up" if aim.up else "down" if aim.down else "side" if aim.x != 0 and links.has("side") else "j"
	if not links.has(key):
		return false
	var follow: String = links[key]
	if follow == "jaf":
		# Side J chooses the exit direction, even when it means crossing the target.
		if grounded or not melee_link(world) or not start(follow, aim, world):
			return false
		if (world.fighters[flow_foe].pos.x - pos.x) * face < 0:
			move = move.merged({"crossing": true})
		return true
	var string := combo
	var bounced: bool = move_id == "kad" and follow in ["j1", "jf", "jd"]
	if follow in ["ja", "jad"] and grounded:
		if string.is_empty():
			return false
		# He is on his feet already: the string goes on from there, upward if they are still in the air.
		var up = world.fighters[flow_foe]
		follow = "ju" if up.pos.y + up.vel.y * 6.0 < pos.y - 20.0 else "j1" if follow == "ja" else "jd"
	if move_id == "kad" and not grounded and off_stage():  # no floor to come back up from
		follow = {"j1": "ja", "jf": "ja", "jd": "jad"}.get(follow, follow)
	if not string.is_empty():
		if not grounded and follow in ["j1", "j2", "j3", "jf", "jd"]:  # pressed on the way down: kept until the feet touch
			buf.j = maxi(buf.j, 2)
			return false
		var foe = world.fighters[flow_foe]
		if absf(foe.pos.x - pos.x) > 4.0:  # whichever side they ended up on
			face = 1 if foe.pos.x > pos.x else -1
			aim.x = face if aim.x != 0 else 0
	if not start(follow, aim, world):
		return false
	# End the opening lunge before the follow-up and carry a launcher into the air.
	vel.x = 0.0
	if string.has("chase") and follow != "jad" and not (follow == "ju" and grounded):
		move = move.merged({"seek": string.chase, "chasing": true}, true)
	if bounced:  # catches them on the way up from the floor
		move = move.merged({"box": t.classes[me.main].air_combo.scoop}, true)
	if follow == "ju":
		move = move.merged({"rise": 6.0})
	elif follow == "jad":
		# The dive begins above the opponent, so cover the gap to the front foot.
		var box: Array = move.box.duplicate()
		box[2] = maxf(box[2], 84.0)
		move = move.merged({"box": box}, true)
	return true


func _attack(inp: Dictionary, world) -> void:
	var g: Dictionary = t.global
	if st <= move.windup:
		_steer(inp)
	if move.has("gather") and st == 3:
		Street.gather(world, self)
	if move.has("lurk") and st == int(move.windup) and inp.get("l_held", false) and hold_t < move.lurk:
		hold_t += 1  # drawn, and waiting for L to come up
		vel.x *= 0.8
		st -= 1
		return
	if move.has("overload") and st == int(move.windup) and inp.get("l_held", false):
		hold_t += 1
		vel.x *= 0.85
		if hold_t >= move.overload:
			world.backfire(self)
		else:
			st -= 1
		return
	if move.has("charge") and st < move.windup:
		vel.x *= 0.8
		if not inp.get("l_held", false):  # let go too soon: nothing comes
			meter = minf(100.0, meter + toll(move_id))  # and nothing is paid
			set_state("free")
			return
	if move.has("realm") and st >= move.windup and st < move.windup + move.active and not grounded:
		vel = Vector2(0, -g.gravity)  # hangs in the air while the space is open
	if st == int(move.windup):
		if me.has("passive") and might > 0 and move_id in me.passive.on:
			charges = mini(int(me.passive.max), charges + 1)
			world.event("charge", {"pos": pos, "id": id})
		if move.has("white_fire"):
			brands = 0
			heat_left = 0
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
			pair_called = true
			world.call_beasts(self)
		if move.has("split"):
			world.split_line(self)
		if move.has("web"):
			world.event("web", {"pos": pos, "id": id, "wide": move.box[2]})
		umbra = maxf(0.0, umbra - move.get("cost", 0.0))
		if move.has("muster"):
			Army.call_one(world, self)
		if move.has("fold"):
			world.fold(self)
		if move.has("swap"):
			world.exchange(self)
		if move.has("rule"):
			world.rule(self)
		if move.has("night"):
			world.open_night(self)
		if move.has("phantom"):
			world.call_phantom(self)
		if move.has("sic"):
			world.sic(self)
		if move.has("order"):
			world.order_beam(self)
		if move.has("frenzy"):
			boon = move.frenzy
			reign = int(boon["for"])
			world.event("frenzy", {"pos": pos, "id": id, "name": move.name})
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
	if move.has("arc") and st <= move.windup:
		var target = world.fighters[flow_foe]
		if not target.gone() and not world.apart(self, target):
			var gap: Vector2 = target.pos - pos
			var left: float = move.windup - st + 1
			var offset := Vector2(face * move.offset, 0)
			if move.get("crossing", false):
				# Arc above the rival and come level again on the strike frame.
				offset.y = minf(left, 2.0) * move.arc * sin(PI * st / move.windup)
			vel = ((gap - offset) / left + target.vel).limit_length(move.speed)
	elif move.has("arc") and fast:
		vel *= 0.6
	if move.has("seek") and _key(move_id) == "l" and st == done:
		vel.x *= 0.15
	if move.has("seek") and (fast and not (move.has("chasing") and move.has("rise")) or move.has("chasing") and st < move.windup):
		_seek(world)
	if fast and move.has("pass"):
		_pass(world)
	if fast and move.has("hover"):
		vel.y = minf(vel.y, move.hover)
	if fast and move.has("dive") and not grounded:  # straight down until there is a floor
		vel = Vector2(face * 2.0, move.dive)
		if st == int(done) - 1 and hold_t < 40:
			hold_t += 1
			st -= 1
	if move.has("spike") and connected and st == int(done) - 1 and not grounded and not off_stage() and hold_t < 40:
		hold_t += 1  # rides them all the way down
		st -= 1
	if move.has("twice") and st == int(move.windup) + int(move.twice.at):
		var two: Dictionary = move.twice
		if two.has("caught") and not (connected and able(two.needs)):  # nobody on the hook
			st = int(done)
		elif able(two.get("needs", "both")):
			move = move.duplicate()
			move.merge(two, true)
			for k in ["twice"] + two.get("drop", []):
				move.erase(k)
			hit_ids = []
			vel.x = face * two.lunge if two.has("lunge") else vel.x
	if move.has("muster") and st == int(done) and inp.get(_key(move_id) + "_held", false) and inp.down and ready(move_id):
		meter -= toll(move_id)
		st = int(move.windup) - int(move.muster.next)  # keys still down: another one
	if reign > 0 and boon.has("cancel") and move_id != "super" and st >= move.windup and buf.dash > 0 and dash_cd == 0 and can_dash():
		set_state("free")
		_free(inp, world)
		return
	if flow_hit and not _wants_l() and (buf.j > 0 or buf.k > 0) and _role_followup(inp, world):
		return
	if connected and move_id.begins_with("j") and (buf.k > 0 or _wants_l()) and _try_attack(inp, world):
		return
	if st >= done:
		if connected and might > 0 and (me.has("arsenal") or loan.get("chain", false)) and _key(move_id) == "k" and buf.k > 0 and _try_attack(inp, world):
			return  # one weapon away, the next one out
		if move.has("next") and buf.j > 0 and not inp.up and not inp.down and (move.next != "js2" or wielding()):
			if start(move.next, inp, world):
				return
		# a hit opens every way out; a miss only near the end of the recovery
		var late: bool = st >= done + move.recover * g.whiff_cancel_at
		if move_id != "super" and (connected or late):
			var wants_jump: bool = buf.jump > 0 and (grounded or air_jumps > 0)
			var wants_dash: bool = buf.dash > 0 and dash_cd == 0 and can_dash()
			if wants_jump or wants_dash or (late and (buf.j > 0 or buf.k > 0 or _wants_l() or (inp.block and grounded))):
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


## A run past the rival on foot, then round to face their back. The blow itself waits until he is there.
func _pass(world) -> void:
	const THERE := 99
	var r: Dictionary = move["pass"]
	if hold_t == THERE:
		return
	hold_t += 1
	st -= 1
	if hold_t == 1:
		var foe = world.rival(id, pos)
		var gap: Vector2 = foe.pos - pos if foe != null else Vector2.INF
		quarry = foe.id if gap.x * face > -10.0 and absf(gap.x) < r.range and absf(gap.y) < 70.0 else -1
	vel.y = 0.0
	if quarry < 0:  # nobody there: he runs on, wide open
		vel.x = face * r.speed * 0.6
		if hold_t >= r.frames * 0.6:
			hold_t = THERE
			st = int(move.windup + move.active)
		return
	var d = world.fighters[quarry]
	var edge: float = t.stage.half_width - 10.0
	var left: float = (clampf(d.pos.x + face * r.past, -edge, edge) - pos.x) * face
	if left <= 1.0 or hold_t >= r.frames:
		hold_t = THERE
		vel.x = 0.0
		face = 1 if d.pos.x >= pos.x else -1
	else:
		vel.x = face * minf(r.speed, left)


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
			if m.has("restore"):
				focus = minf(100.0, focus + m.restore)
				focus_delay = 0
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
	if state != "hitstun" and not (state == "attack" and (move.has("dive") or move.has("spike"))):
		vel.y = minf(vel.y, g.fast_fall if fast else g.max_fall)
	if not grounded and state in ["hitstun", "free"]:
		vel.x *= g.air_drag if state == "hitstun" else 0.995

	var was := pos
	var by := vel + Vector2(shove.x, 0.0 if grounded else shove.y)
	pos += by
	if s.get("walled", false) and absf(pos.x) > s.half_width - HALF_W:  # the houses on either side
		pos.x = signf(pos.x) * (s.half_width - HALF_W)
		if state == "hitstun" and absf(vel.x) > 7.0:
			stun += 10
			world.event("slam", {"pos": pos, "id": id})
		vel.x *= -0.35 if state == "hitstun" else 0.0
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
		if spiked:
			spiked = false
			world.event("crash", {"pos": pos, "id": id, "plain": true})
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
	if invuln > 0 or gone() or m.has("born") and me.has("unbound"):  # nothing out of a space touches him
		return "none"
	var g: Dictionary = t.global
	var w: Dictionary = t.wounds
	var dmg: float = m.dmg * strength
	push = dir
	var untouched: bool = me.get("untouched", false)
	# Active techniques, throws and area blasts leave an opening. Manual guard covers throws.
	if barrier() and not m.has("dispel") and m_id != "throw" and not m.has("radius") and not m.has("cone"):
		focus -= me.focus.stop
		focus_delay = int(me.focus.delay)
		world.event("intercept", {"pos": pos, "id": id})
		return "block"
	var pierced: bool = m.has("dispel") and (untouched or cfg.guard == "meter") and st > g.parry_frames  # magic is no wall to it
	if state == "block" and (m_id != "throw" or untouched) and not pierced:
		if st <= g.parry_frames:
			if focused():
				focus = minf(100.0, focus + me.focus.parry)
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

	if armor > 0 and shell_cd == 0:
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
	if not cut and not m.has("sure") and world.rng.randf() < g.stray:  # a cut that is ready never strays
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
	spiked = m.has("spike")
	if m.has("keen") and limb.begins_with(m.keen):  # made for this part
		damage += dmg * 0.5
		dmg *= 1.5
		tripped = level(limb) >= 1
	if level(limb) >= 1:  # some hunt what is already hurt
		damage += dmg * (m.get("prey", 1.0) - 1.0)
		dmg *= m.get("prey", 1.0)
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
	elif spiked and grounded and plat[1] >= 0.0:  # already on the floor: straight into the bounce
		vel.y = -absf(vel.y) * g.bounce
		spiked = false
		world.event("crash", {"pos": pos, "id": id, "plain": true})
	elif spiked:
		grounded = false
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
	world.event("hit", {"pos": pos + Vector2(0, -40), "id": id, "dmg": dmg, "speed": speed, "dir": dir, "limb": limb, "force_color": m.get("force_color", "")})
	if limb in ["head", "torso"] and wounds[limb] >= 100.0:  # nothing left of it: that is a life
		lost.head = limb == "head"
		world.lose_life(self, "head" if limb == "head" else "cleave" if m.get("cls", "") == "warrior" and m.needs == "weapon" else "blast", dir)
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
