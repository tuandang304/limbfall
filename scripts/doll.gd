# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## The bones of a body, half a body or a limb with no life in it: joints that fall, bend only as far as they
## should, and come to rest. For the eye alone; the rules only know the item it belongs to.
## N neck, H hip, D top of the head, El/Er elbows, Al/Ar hands, Kl/Kr knees, Fl/Fr feet, W tip of the weapon.

const BODY := 23.0
const ARM := 12.0
const THIGH := 14.0
const SHIN := 15.0
const HEAD := 13.0
const THICK := {"N": 6.0, "H": 6.0, "D": 7.0, "W": 1.5}  ## how high a joint lies above the floor; others 3.5

var at := {}            ## joint: where it is, in the world
var old := {}           ## and where it was
var bones := []         ## [joint, joint, length]
var bends := []         ## [joint before, joint, joint after, least, most] in degrees, towards the front
var flip := 1.0
var asleep := false
var quiet := 0
var grip := ""          ## the joint someone holds it by; "H" = slung over a shoulder
var gap := Vector2.ZERO  ## how far it still is from the hand, or from its flight path: closed smoothly, never in a jump
var flying := false
var legs_only := false
var was := Vector2.ZERO ## its middle one frame ago, to draw in between


## pose: angles as Rig has them. gone: limbs it no longer has. hip: where the hip is.
func _init(only: String, pose: Dictionary, p_flip: float, gone: Dictionary, armed: bool, hip: Vector2, v: Vector2, turn: float) -> void:
	legs_only = only == "bottom"
	flip = 1.0 if p_flip >= 0.0 else -1.0
	var whole := only == "body"
	var up := -_way(-pose.lean)
	var neck := hip + up * BODY
	if whole or only == "top":
		at = {"N": neck, "H": hip}
		_bone("H", "N", BODY)
	elif only == "bottom":
		at = {"N": hip + up * BODY * 0.5, "H": hip}
		_bone("H", "N", BODY * 0.5)
	if (whole or only == "top") and not gone.get("head", false) or only == "head":
		at.N = neck
		at.D = neck + up * HEAD
		_bone("N", "D", HEAD)
		bends.append(["H", "N", "D", -60.0, 50.0])
	for s in ["l", "r"]:
		if (whole or only == "top") and not gone.get("arm_" + s, false) or only == "arm_" + s:
			at.N = neck
			at["E" + s] = neck + _way(pose["u" + s]) * ARM
			at["A" + s] = at["E" + s] + _way(pose["f" + s]) * ARM
			_bone("N", "E" + s, ARM)
			_bone("E" + s, "A" + s, ARM)
			bends.append(["N", "E" + s, "A" + s, -5.0, 135.0])
			if s == "r" and armed:
				at.W = at.Ar + _way(pose.fr) * 26.0
				_bone("Ar", "W", 26.0)
				bends.append(["Er", "Ar", "W", -70.0, 70.0])
		if (whole or only == "bottom") and not gone.get("leg_" + s, false) or only == "leg_" + s:
			at.H = hip
			at["K" + s] = hip + _way(pose["t" + s]) * THIGH
			at["F" + s] = at["K" + s] + _way(pose["s" + s]) * SHIN
			_bone("H", "K" + s, THIGH)
			_bone("K" + s, "F" + s, SHIN)
			bends.append(["H", "K" + s, "F" + s, -75.0, 5.0])
			bends.append(["N", "H", "K" + s, -20.0, 55.0])
	bends = bends.filter(func(b): return at.has(b[0]))
	var mid := center()
	for j in at:
		old[j] = at[j] - v - (at[j] - mid).orthogonal() * -turn
	was = mid


func _way(deg: float) -> Vector2:
	return Vector2(sin(deg_to_rad(deg)) * flip, cos(deg_to_rad(deg)))


func _bone(a: String, b: String, long: float) -> void:
	bones.append([a, b, long])


## The angle of a bone as Rig has it: 0 hangs down, 90 points to the front. lie: how far the body is turned over.
func angle(a: String, b: String, lie := 0.0) -> float:
	var d: Vector2 = (at[b] - at[a]).rotated(-lie)
	return rad_to_deg(atan2(d.x * flip, d.y))


func center() -> Vector2:
	if at.has("N") and at.has("H"):
		return (at.N + at.H) / 2.0
	for j in ["El", "Er", "Kl", "Kr", "D"]:
		if at.has(j):
			return at[j]
	return at.values()[0]


## One game frame. goal: where the rules have it; loose = it lies still there. held: hangs from that point instead.
## fly: thrown, it tumbles around the goal with every joint loose. sling: held over a shoulder, not in a hand.
## floors: [middle, height, half its width] each.
func step(goal: Vector2, v: Vector2, loose: bool, held: bool, gravity: float, floors: Array, fly := false, sling := false) -> void:
	was = center()
	if held or not loose:
		asleep = false
		quiet = 0
	if asleep:
		return
	if held and grip == "":
		grip = "H" if sling else _handle(goal)
		gap = at[grip] - goal
		if sling and (at.N.x - at.H.x) * flip < 0.0:  # rolled over first, or its back would have to fold
			flip = -flip
	elif not held:
		grip = ""
	if fly and not flying:  # let go with a swing: heavy things turn slower
		gap = was - goal
		_kick(v, 0.0, signf(v.x) * (0.24 if at.has("N") and at.has("H") else 0.27))
	elif flying and not fly and not held:  # it struck something: thrown back, half its swing left
		_kick(v, 0.5, 0.0)
	flying = fly
	gap *= 0.88 if at.has("N") and at.has("H") else 0.8
	var from := at.duplicate()
	for j in at:
		var move: Vector2 = (at[j] - old[j]) * (0.9 if held else 0.985)
		if not held and not loose and not fly:
			move = move.lerp(v, 0.06)
		at[j] += move.limit_length(22.0) + Vector2(0, gravity * (1.7 if held else 1.0))  # dead weight in the hand
	if grip == "H":  # belly on the shoulder: the head falls down one side, the legs down the other
		for j in ["N", "Kl", "Kr"]:
			if at.has(j):
				at[j] += Vector2(flip * 0.25, 0) if j == "N" else Vector2(flip * -0.25, 0.6)  # the legs weigh as much as the chest
	elif at.has("N") and at.has("H") and not held and not fly and _rests_any(floors):
		var up: Vector2 = at.N - at.H
		if up.y < -5.0:  # nobody dead stays sitting or standing: it goes over, backwards if nothing decides
			var to := signf(up.x) if absf(up.x) > 6.0 else -flip
			at.N += Vector2(to * 0.7, gravity)
			if legs_only:  # and the legs slide out the other way, or they prop it up
				for j in ["Kl", "Kr", "Fl", "Fr"]:
					if at.has(j) and (at[j].x - at.H.x) * to > -10.0:
						at[j].x -= to * 1.6
	var off := goal - center()
	if fly:
		for j in at:
			at[j] += off + gap
	elif not held:
		if off.length() > 90.0:  # it got lost, over an edge or through a platform
			for j in at:
				at[j] += off
				from[j] += off
		else:
			for j in at:
				at[j] += Vector2(off.x * 0.05, 0.0 if loose or goal.y > -12.0 else off.y * 0.05)
	for n in 7:
		if held:
			at[grip] = goal + gap
		for b in bones:
			var d: Vector2 = at[b[1]] - at[b[0]]
			var far := maxf(d.length(), 0.01)
			d *= (far - b[2]) / far * 0.5
			at[b[0]] += d
			at[b[1]] -= d
		for b in bends:
			_bend(b)
		for j in at:
			_land(j, from[j], floors)
	var most := 0.0
	for j in at:
		most = maxf(most, at[j].distance_to(from[j]))
	old = from
	for j in at:
		if at[j].y == from[j].y or at[j].y - from[j].y < 0.4 and _rests(j, floors):  # the floor holds on to it
			old[j].x = lerpf(old[j].x, at[j].x, 0.45)
	quiet = quiet + 1 if loose and most < 0.35 else 0
	asleep = quiet > 12
	if asleep:
		was = center()


## The wrist or ankle someone carries it by, the nearest one; a head by the hair.
func _handle(hand: Vector2) -> String:
	var ends: Array = ["Al", "Ar", "Fl", "Fr"].filter(func(j): return at.has(j))
	if ends.is_empty():
		return "D" if at.has("D") else at.keys()[0]
	ends.sort_custom(func(p, q): return at[p].distance_to(hand) < at[q].distance_to(hand))
	return ends[0]


## A new speed for the whole of it. keep: how much each joint keeps of its own movement. turn: a swing on top.
func _kick(v: Vector2, keep: float, turn: float) -> void:
	var mean := Vector2.ZERO
	for j in at:
		mean += (at[j] - old[j]) / at.size()
	for j in at:
		old[j] = at[j] - v - (at[j] - old[j] - mean) * keep + (at[j] - was).orthogonal() * turn


func _bend(b: Array) -> void:
	var one: Vector2 = at[b[1]] - at[b[0]]
	var two: Vector2 = at[b[2]] - at[b[1]]
	var is_hip: bool = b[1] == "H"
	var deg := rad_to_deg(one.angle_to(two)) * -flip
	var over := deg - clampf(deg, b[3], 140.0 if is_hip and (grip == "H" or flying) else b[4])
	if absf(over) < 0.5:
		return
	# both sides give way, the light one more, and the three together stay where they are: a joint cannot push itself up
	var turn := deg_to_rad(over) * flip * 0.5
	var share := one.length_squared() / (one.length_squared() + two.length_squared())
	var far := two.rotated(turn * share) - two
	var near := one - one.rotated(-turn * (1.0 - share))
	var mean := (far + near) / 3.0
	at[b[2]] += far - mean
	at[b[0]] += near - mean
	at[b[1]] -= mean


func _land(j: String, from: Vector2, floors: Array) -> void:
	var r: float = THICK.get(j, 3.5)
	var mid := center().y
	for p in floors:  # what hangs below while the body is above has been pushed through, not dropped
		if at[j].y > p[1] - r and (from.y <= p[1] + 3.0 or mid < p[1] and at[j].y < p[1] + 20.0) and absf(at[j].x - p[0]) <= p[2]:
			at[j].y = p[1] - r


func _rests_any(floors: Array) -> bool:
	return at.keys().any(func(j): return _rests(j, floors))


func _rests(j: String, floors: Array) -> bool:
	var r: float = THICK.get(j, 3.5)
	return floors.any(func(p): return absf(at[j].y - p[1] + r) < 0.6 and absf(at[j].x - p[0]) <= p[2])
