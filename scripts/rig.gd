# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SubViewport
## A jointed fighter: head, body, two arms, two legs, weapon and shield, drawn small
## and shown large as pixel art. It poses from a fighter's state and never changes it.
## Angles are degrees from straight down; positive = the way the fighter faces.
## Right arm = weapon arm, left arm = shield arm, as in fighter.gd.
## Everyone stands three quarters on: chest and face to the viewer, right side near and behind, left side ahead.

const Shape := preload("res://scripts/shape.gd")
const Chains := preload("res://scripts/chains.gd")
const Shade := preload("res://scripts/shade.gd")
const SIZE := Vector2i(260, 230)
const FEET := Vector2(130, 160)
const MID := Vector2(130, 115)  ## the middle of a lifeless piece
const INK := Color("20141c")
const WRAP := Color("fff4e0")
const BLOOD := Color("c8323c")
const THIGH := 14.0
const SHIN := 15.0
const BODY := 23.0
const ARM := 12.0
const ON_SHOULDER := {"ur": -48.0, "fr": 196.0, "wp": 128.0}  ## the sword arm at rest: fist at the shoulder, blade up behind the head
const SHOULDER := 7.0  ## how far each shoulder and hip sits from the spine, seen three quarters on
const HIP := 4.0
const DETAIL := 2      ## picture pixels for each drawn one
const LOOK := 2.6      ## how far the face turns to where the fighter looks

## What each person looks like. The main colour is the fighter's own.
const LOOKS := {
	"stalker": {"head": "shaggy", "skin": "d9a883", "dark": "17171b", "trim": "8f96a0", "weapon": "arsenal", "stalker": true, "wide": 10.0},
	"disciple": {"head": "hunter", "skin": "f0cdb0", "dark": "1b1b23", "trim": "c9b06a", "weapon": "katana", "coat": true, "coat_color": "e9e7ee", "accent": "bdbacb", "trousers": "23222b", "collar": true, "ring": true, "glow": "a9b4ff", "wide": 7.4,
		"ease": {"lean": 9.0, "nod": 5.0, "ur": -16.0, "fr": 6.0, "wp": 24.0, "ul": 14.0, "fl": 26.0}},
	"convict": {"head": "outlaw", "skin": "dcb49a", "dark": "2b2a33", "trim": "c8a050", "weapon": "", "chains": true, "outcast": true, "wide": 9.0},
	"ronin": {"head": "cursed", "skin": "eab38c", "dark": "17141c", "trim": "17141c", "weapon": "", "gi": true, "wide": 8.6},
	"monk": {"head": "blindfold", "skin": "f2cdb0", "dark": "1f1d30", "trim": "65dfff", "weapon": "", "coat": true, "coat_color": "191627", "accent": "635080", "gozo": true, "wide": 8.9},
	"hunter": {"head": "hunter", "skin": "f0c6a4", "dark": "1b1b23", "trim": "c89a48", "weapon": "daggers", "hunter": true, "wide": 7.8},
	"freed": {"head": "blindfold", "skin": "f2cdb0", "dark": "17161d", "trim": "65dfff", "weapon": "", "tee": true, "gozo": true, "wide": 9.6},
}

## Standing at ease. Every other pose changes some of these.
const REST := {"lean": 4.0, "nod": 0.0, "ur": -34.0, "fr": 16.0, "ul": 34.0, "fl": 72.0, "tr": -16.0, "sr": -14.0, "tl": 20.0, "sl": 6.0,
	"wp": 212.0, "ox": 0.0, "oy": 0.0, "roll": 0.0, "pull": 0.0}


## Attack poses: [pulled back, struck out].
const BLOWS := {
	"slash": [{"lean": -10, "ur": 150, "fr": 200, "wp": 225, "ul": 40, "fl": 80}, {"lean": 18, "ur": 70, "fr": 62, "wp": 58, "tr": -38, "sr": -46, "tl": 34, "sl": 4}],
	"back": [{"lean": 12, "ur": -20, "fr": 40, "wp": 20}, {"lean": 8, "ur": 95, "fr": 110, "wp": 118, "tr": -30, "sr": -40, "tl": 30, "sl": 6}],
	"thrust": [{"lean": -8, "ur": -50, "fr": 60, "wp": 90, "tl": 34, "sl": 0}, {"lean": 24, "ur": 84, "fr": 88, "wp": 90, "tr": -48, "sr": -56, "tl": 48, "sl": 8}],
	"up": [{"lean": 14, "ur": -30, "fr": 0, "wp": 20, "tl": 44, "sl": -20, "tr": 10, "sr": -50}, {"lean": -8, "ur": 165, "fr": 175, "wp": 178, "tr": -16, "sr": -20, "tl": 14, "sl": 0}],
	"low": [{"lean": 16, "ur": -40, "fr": -10, "wp": -20, "tl": 62, "sl": -30, "tr": -10, "sr": -70}, {"lean": 34, "ur": 50, "fr": 66, "wp": 74, "tl": 72, "sl": -20, "tr": -30, "sr": -80}],
	"down": [{"lean": -6, "ur": 170, "fr": 200, "wp": 200, "tl": 50, "sl": -30, "tr": 20, "sr": -60}, {"lean": 22, "ur": 30, "fr": 8, "wp": 2, "tl": 30, "sl": -50, "tr": -20, "sr": -70}],
	"headstab": [{"lean": -10, "nod": 14, "ur": 150, "fr": 186, "wp": 34, "ul": 70, "fl": 100, "tl": 46, "sl": -30, "tr": 4, "sr": -62}, {"lean": 24, "nod": 18, "ur": 116, "fr": 88, "wp": 26, "ul": 40, "fl": 80, "tl": 40, "sl": -36, "tr": -30, "sr": -66}],
	"heavy": [{"lean": -22, "ur": 172, "fr": 236, "wp": 262, "ul": 160, "fl": 210, "tl": 40, "sl": 10, "tr": -20, "sr": -40}, {"lean": 32, "ur": 64, "fr": 50, "wp": 44, "ul": 60, "fl": 56, "tr": -56, "sr": -64, "tl": 50, "sl": 4}],
	"bash": [{"lean": -12, "ul": -40, "fl": 40, "ur": -10, "fr": 40}, {"lean": 24, "ul": 84, "fl": 92, "ur": -40, "fr": 10, "tr": -46, "sr": -54, "tl": 44, "sl": 6}],
	"palm": [{"lean": -10, "ul": -30, "fl": 60, "ur": -10, "fr": 40}, {"lean": 16, "ul": 86, "fl": 90, "ur": -30, "fr": 30, "tr": -36, "sr": -44, "tl": 34, "sl": 4}],
	"cast": [{"lean": -14, "ul": 150, "fl": 200, "ur": 20, "fr": 70}, {"lean": 14, "ul": 88, "fl": 92, "ur": -20, "fr": 40, "tr": -34, "sr": -42, "tl": 32, "sl": 4}],
	"call": [{"lean": 6, "ul": 40, "fl": 110, "ur": 40, "fr": 110}, {"lean": -12, "ul": 165, "fl": 172, "ur": 150, "fr": 165, "tr": -24, "sr": -30, "tl": 26, "sl": 4}],
	"shoot": [{"lean": -4, "ur": 88, "fr": 90, "wp": 90, "ul": 60, "fl": -60, "pull": 1.0, "tr": -28, "sr": -34, "tl": 28, "sl": 6}, {"lean": -8, "ur": 90, "fr": 92, "wp": 90, "ul": -50, "fl": -80, "tr": -28, "sr": -34, "tl": 28, "sl": 6}],
	"trap": [{"lean": 30, "ul": 40, "fl": 20, "tl": 66, "sl": -30, "tr": -4, "sr": -76}, {"lean": 40, "ul": 44, "fl": 40, "tl": 70, "sl": -30, "tr": -4, "sr": -80}],
	"kick": [{"lean": -8, "tr": 40, "sr": -50, "tl": 6, "sl": -8, "ur": -20, "fr": 40}, {"lean": -30, "tr": 88, "sr": 92, "tl": -8, "sl": -14, "ur": -40, "fr": 10, "ul": 10, "fl": 60}],
	"slide": [{"lean": -10, "tr": 50, "sr": -30}, {"lean": -50, "tr": 82, "sr": 86, "tl": 40, "sl": -60, "ur": -50, "fr": -20}],
	"flip": [{"lean": 14, "tr": -20, "sr": -60, "tl": 30, "sl": -40}, {"lean": -46, "tr": 150, "sr": 160, "tl": -10, "sl": -20, "ur": -50, "fr": -30}],
	"stomp": [{"lean": 0, "tr": 70, "sr": -40, "tl": 60, "sl": -50}, {"lean": 10, "tr": 8, "sr": 4, "tl": 50, "sl": -60, "ur": -70, "fr": -100, "ul": 80, "fl": 110}],
	"jab": [{"lean": -8, "ur": -40, "fr": 80, "ul": 50, "fl": 120}, {"lean": 20, "ur": 86, "fr": 90, "ul": 20, "fl": 120, "tr": -42, "sr": -50, "tl": 38, "sl": 4}],
	"fuse": [{"lean": -6, "ul": 70, "fl": 104, "ur": 62, "fr": 92, "tr": -30, "sr": -40, "tl": 34, "sl": 6}, {"lean": 26, "ul": 88, "fl": 90, "ur": 84, "fr": 90, "tr": -52, "sr": -60, "tl": 46, "sl": 4}],
	"bow": [{"lean": -9, "nod": -2, "ul": 88, "fl": 90, "ur": -78, "fr": 92, "tr": -40, "sr": -46, "tl": 38, "sl": 6}, {"lean": -4, "nod": -4, "ul": 90, "fl": 92, "ur": -96, "fr": -70, "tr": -44, "sr": -52, "tl": 40, "sl": 6}],
	"whirl": [{"lean": 10, "ur": -70, "fr": -30, "ul": 80, "fl": 130, "tr": -20, "sr": -50, "tl": 40, "sl": -20}, {"lean": 4, "ur": 88, "fr": 94, "ul": -88, "fl": -94, "tr": -40, "sr": -50, "tl": 42, "sl": 0}],
	"cross": [{"lean": -16, "ur": 160, "fr": 205, "ul": 150, "fl": 200, "tr": -26, "sr": -34, "tl": 30, "sl": 8}, {"lean": 30, "ur": 58, "fr": 74, "ul": 72, "fl": 50, "tr": -52, "sr": -60, "tl": 50, "sl": 4}],
	"slip": [{"lean": 20, "tr": -20, "sr": -60, "tl": 50, "sl": -20}, {"lean": 52, "nod": 14, "ur": -70, "fr": -54, "ul": -50, "fl": -30, "tr": -64, "sr": -84, "tl": 64, "sl": -8}],
	"seal": [{"lean": -3, "nod": 6, "tr": -62, "sr": -4, "tl": 62, "sl": 4, "ur": 74, "fr": 172, "ul": -42, "fl": 58}, {"lean": -3, "nod": 6, "tr": -62, "sr": -4, "tl": 62, "sl": 4, "ur": 74, "fr": 172, "ul": -42, "fl": 58}],
	"pray": [{"lean": -2, "nod": 8, "tr": -24, "sr": -10, "tl": 24, "sl": 4, "ur": -40, "fr": 80, "ul": 56, "fl": -40}, {"lean": 0, "nod": 10, "tr": -24, "sr": -10, "tl": 24, "sl": 4, "ur": -46, "fr": 124, "ul": 74, "fl": -80}],
	"offhand": [{"lean": 14, "ul": -30, "fl": -10, "ur": -30, "fr": 20, "wp": 60, "tl": 40, "sl": -14}, {"lean": -2, "ul": 128, "fl": 146, "ur": -56, "fr": -20, "wp": 20, "tr": -36, "sr": -48, "tl": 34, "sl": 2}],
	"scissor": [{"lean": 26, "ur": -60, "fr": -90, "ul": -40, "fl": -70, "wp": -100, "tl": 62, "sl": -30, "tr": -14, "sr": -70}, {"lean": 26, "ur": 76, "fr": 112, "ul": 88, "fl": 56, "wp": 118, "tr": -54, "sr": -62, "tl": 58, "sl": -6}],
	"lance": [{"lean": 30, "ur": -70, "fr": -50, "ul": 30, "fl": 70, "wp": 80, "tl": 66, "sl": -34, "tr": -20, "sr": -80}, {"lean": 46, "nod": -20, "ur": 88, "fr": 90, "wp": 90, "ul": -64, "fl": -74, "tr": -62, "sr": -76, "tl": 60, "sl": -4}],
	"reap": [{"lean": 26, "ur": -20, "fr": 10, "ul": 10, "fl": 30, "wp": 30, "tl": 62, "sl": -40, "tr": -4, "sr": -70}, {"lean": -14, "ur": 168, "fr": 178, "ul": 150, "fl": 162, "wp": 176, "tr": -20, "sr": -30, "tl": 20, "sl": -8}],
	"descent": [{"lean": 4, "ur": 170, "fr": 200, "ul": 160, "fl": 196, "wp": 30, "tl": 70, "sl": -60, "tr": 40, "sr": -70}, {"lean": 30, "ur": 26, "fr": 6, "ul": 34, "fl": 12, "wp": 4, "tl": 40, "sl": -76, "tr": -10, "sr": -84}],
	"sink": [{"lean": 20, "ur": 20, "fr": 60, "ul": 20, "fl": 60, "tl": 70, "sl": -40, "tr": 10, "sr": -76}, {"lean": 8, "ur": -40, "fr": -20, "ul": 60, "fl": 90, "tl": 50, "sl": -30, "tr": -20, "sr": -60}],
	"grasp": [{"lean": -8, "ul": 40, "fl": 130, "ur": -30, "fr": 20}, {"lean": 12, "ul": 92, "fl": 96, "ur": -44, "fr": 0, "tr": -36, "sr": -46, "tl": 36, "sl": 4}],
	"summon": [{"lean": 22, "nod": 8, "ul": 40, "fl": 24, "ur": -30, "fr": 0, "tl": 60, "sl": -30, "tr": -10, "sr": -66}, {"lean": -8, "nod": -10, "ul": 96, "fl": 150, "ur": -40, "fr": 0, "tr": -22, "sr": -26, "tl": 24, "sl": 4}],
	"lurk": [{"lean": 42, "nod": -26, "ur": -76, "fr": -40, "ul": 50, "fl": 20, "wp": 60, "tl": 80, "sl": -20, "tr": -24, "sr": -84}, {"lean": 50, "nod": -20, "ur": 88, "fr": 90, "wp": 90, "ul": 70, "fl": 80, "tr": -66, "sr": -80, "tl": 62, "sl": -4}],
	"raise": [{"lean": -6, "nod": 16, "ur": -26, "fr": -10, "ul": 30, "fl": 14, "tr": -20, "sr": -16, "tl": 22, "sl": 4}, {"lean": -12, "nod": -16, "ur": -100, "fr": -130, "ul": 110, "fl": 140, "tr": -28, "sr": -24, "tl": 30, "sl": 6}],
	"elbow": [{"lean": -12, "ul": -50, "fl": 40, "ur": -20, "fr": 60}, {"lean": 28, "ul": 84, "fl": 214, "ur": -50, "fr": 10, "tr": -46, "sr": -56, "tl": 46, "sl": 4}],
	"spinkick": [{"lean": 16, "tr": -30, "sr": -80, "tl": 26, "sl": -20, "ur": 60, "fr": 110, "ul": -40, "fl": -10}, {"lean": -34, "tr": 96, "sr": 98, "tl": -10, "sl": -16, "ur": -70, "fr": -40, "ul": 40, "fl": 100}],
	"knee": [{"lean": 18, "tr": -34, "sr": -84, "tl": 40, "sl": -20, "ur": -30, "fr": 40, "ul": 40, "fl": 90}, {"lean": -16, "tr": 106, "sr": 26, "tl": -14, "sl": -22, "ur": -46, "fr": 20, "ul": 30, "fl": 110}],
	"butt": [{"lean": -20}, {"lean": 50, "nod": 20}],
}
const ANIM := {
	"warrior": {"j1": "slash", "j2": "back", "j3": "bash", "jf": "thrust", "ju": "up", "jd": "low", "ja": "slash", "jad": "down", "k": "slash", "kf": "heavy", "ku": "up", "kd": "low", "throw": "palm", "super": "heavy"},
	"archer": {"j1": "thrust", "j2": "palm", "j3": "kick", "jf": "slide", "ju": "flip", "jd": "low_kick", "ja": "kick", "jad": "stomp", "k": "shoot", "kf": "shoot", "ku": "shoot", "kd": "trap", "throw": "palm", "super": "shoot"},
	"mage": {"j1": "thrust", "j2": "slash", "j3": "palm", "jf": "thrust", "ju": "call", "jd": "low", "ja": "palm", "jad": "stomp", "k": "cast", "kf": "cast", "ku": "call", "kd": "call", "throw": "palm", "super": "call"},
}

var look: Dictionary
var tint := Color.WHITE
var now := REST.duplicate()     ## the pose on screen, always easing towards the wanted one
var flip := 1.0                 ## 1 faces right, -1 left; in between the body really turns
var level := {"head": 0, "torso": 0, "arm_l": 0, "arm_r": 0, "leg_l": 0, "leg_r": 0}
var doll                        ## the bones it hangs on, once there is no life in it
var only := ""                  ## draw just this severed limb, or "top" / "bottom" of a body
var hold_at := Vector2(6, -40)  ## the carrying hand, seen from the feet
var slung_by := -1.0        ## a body on the shoulder; 0 = it lies there, 1 = swung up into the hands
var hands := {"l": Vector2(6, -40), "r": Vector2(-6, -40)}  ## both hands, seen from the feet
var chain_out := false          ## the chains are busy: the view draws them
var tick_at := 0.0
var fingers := false            ## two fingers of the right hand held up together
var mood := ""                  ## "thrill" or "scorn", while limbs have just grown back
var sprout := {}                ## how long each of them is by now, 0..1
var praying := false            ## palms together before the chest
var joined := Vector2.ZERO      ## the left hand, waiting for the right one
var hide_shield := false
var bare := false               ## no weapon, no shield
var casting := false
var rekindling := false
var shine := 0.0                ## the weapon or fists glow at full power
var edge := -1.0               ## which way his sword's edge faces: -1 down when held forward, 1 leads a rising cut
var shouldered := false        ## the sword rests on his shoulder, behind the head
var wield := "cleaver"           ## which of his weapons is out, for whoever carries several
var hands_full := false         ## busy with a bandage: the weapon is put away
var glow := Color.TRANSPARENT   ## magic in the off hand
var stage_y := false            ## feet stay on the floor
var step_phase := 0.0
var sway := 0.0                 ## cape and loose limbs lag behind the movement
var _c := Node2D.new()


func _init(p_look: String, p_tint: Color, p_only := "", gone := {}, p_bare := false) -> void:
	look = LOOKS[p_look]
	tint = p_tint
	only = p_only
	bare = p_bare
	for l in gone:
		level[l] = 3 if gone[l] and l != only else 0
	size = SIZE * DETAIL
	size_2d_override = SIZE
	size_2d_override_stretch = true
	transparent_bg = true
	disable_3d = true
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_ONCE  # asked for again by whoever moves it, so a hidden body costs nothing
	add_child(_c)
	_c.draw.connect(_paint)


## The bones have moved: draw it again.
func fall() -> void:
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_c.queue_redraw()


## For menus: breathing on the spot.
func stand(clock: float, p_flip: float) -> void:
	flip = p_flip
	now = _rest()
	match look.head:
		"blindfold" when look.has("tee"):  # one arm held out, the other a fist at his side
			now.merge({"ul": 66.0, "fl": 84.0, "ur": -20.0, "fr": 6.0, "lean": -3.0}, true)
		"blindfold":  # one arm at his side, two fingers up
			now.merge({"ul": 52.0, "fl": 158.0, "lean": -3.0}, true)
		"cursed": now.merge({"ur": -28.0, "fr": 2.0, "ul": 84.0, "fl": 172.0, "lean": 0.0}, true)
		"hunter": now.merge({"ur": -44.0, "fr": -30.0, "wp": 8.0, "ul": 16.0, "fl": 24.0, "lean": 0.0, "nod": 3.0}, true)
		"shaggy":
			now.merge({"ul": 18.0, "fl": 26.0, "lean": -2.0, "nod": 6.0}, true)
			now.merge(ON_SHOULDER, true)
			shouldered = true
		"outlaw": now.merge({"ur": -30.0, "fr": 0.0, "ul": 30.0, "fl": 6.0, "nod": 6.0}, true)
	now.merge(look.get("ease", {}), true)
	stage_y = true
	_breathe(now, clock, 0.0)
	_c.queue_redraw()


func _rest() -> Dictionary:
	return REST.duplicate()


func _breathe(p: Dictionary, clock: float, weak: float) -> void:
	var b := sin(clock * (0.06 + weak * 0.09))
	p.ul += b * 3.0
	p.ur += b * 2.0
	p.tr -= weak * 14.0 + b * 1.5
	p.sr -= weak * 10.0
	p.tl += weak * 16.0 + b * 1.5
	p.sl -= weak * 16.0
	p.lean += weak * 16.0 + b * (1.0 + weak * 3.0)
	p.nod += weak * 18.0


## Take the pose for this fighter's state. delta 0 = jump straight to it.
func follow(f, clock: float, delta: float, spin: float, kick: float) -> void:
	for l in level:
		level[l] = f.level(l)
	var p := _rest()
	var quick := 18.0
	var weak: float = f.frail()
	var going: float = f.vel.x * f.face
	var walking: bool = f.grounded and absf(f.vel.x) > 0.6
	var turn_speed := 11.0
	var loose := 1.0            ## how far a broken limb just hangs, 1 = fully
	hide_shield = (f.state == "block" and f.cfg.guard == "shield") or not f.item.is_empty()
	slung_by = -1.0 if f.item.get("limb", "") != "body" else smoothstep(2.0, 10.0, f.st) if f.state == "hurl" else 0.0
	bare = f.bare()
	wield = f.move.get("wield", "dagger") if f.state == "attack" else "cleaver"
	shouldered = false
	if f.move.has("chain") and f.state == "attack" and f.st >= f.move.windup:  # thrown
		wield = "none"
	casting = f.state == "attack" and (f.move_id.begins_with("k") or f.move_id == "super")
	shine = 0.35 + 0.15 * sin(clock * 0.12) if f.might > 0 else 0.0
	hands_full = f.state == "mend" and f.mender.kind == "bandage"
	glow = Color.TRANSPARENT
	fingers = f.state == "attack" and f.move.get("anim", "") == "seal" and f.st > 4 and f.st < f.move.windup + f.move.active
	praying = f.state == "attack" and f.move.get("anim", "") == "pray" and f.st > 4 and f.st < f.move.windup + f.move.active
	mood = "" if f.revel == 0 or not f.state in ["free", "mend"] else "thrill" if look.has("gozo") else "scorn"
	rekindling = false
	sprout = {}
	for l in f.fresh if f.revel > 0 else []:
		sprout[l] = 0.3 + 0.7 * ease(clampf((f.REVEL - f.revel) / 16.0, 0.0, 1.0), 0.4)
	stage_y = f.grounded
	tick_at = clock
	chain_out = not f.leash.is_empty() or f.state == "attack" and (f.move.has("chain") or f.move.has("steal"))
	step_phase += going * delta * 3.6
	sway = lerpf(sway, clampf(going * 7.0, -60, 60) + (clampf(-f.vel.y * 4.0, -30, 50) if not f.grounded else 0.0), 1.0 if delta == 0.0 else 1.0 - exp(-delta * 9.0))
	match f.state:
		"free", "squat":
			if f.downed() and f.grounded:
				_crawl(p, going)
			elif f.state == "squat":
				_bend(p, 1.0)
				quick = 34.0
			elif f.crouch:
				_bend(p, 1.25)
			elif walking and going < -0.5 and f.item.is_empty() and f.holds < 0:  # turning back: feet brace, hips lead
				p.merge({"lean": 24.0, "tr": -46.0, "sr": -58.0, "tl": 34.0, "sl": -8.0, "ur": -30.0, "fr": 30.0, "ul": 50.0, "fl": 100.0, "wp": 110.0}, true)
				quick = 30.0
			elif walking:
				_run(p, f)
				quick = 30.0
			elif not f.grounded:
				_air(p, f, clock)
				quick = 16.0
			elif mood != "":
				_revel(p, clock)
				loose = 0.0
			elif f.aura > 0:
				_aura(p, clock)
			else:
				p.merge(look.get("ease", {}), true)
				if look.has("stalker"):  # at ease, hands low: he sees no need for a guard
					p.merge({"ur": -20.0, "fr": -4.0, "wp": 14.0, "ul": 16.0, "fl": 30.0, "lean": 5.0, "nod": 4.0}, true)
					if not bare and level.arm_r < 2:
						p.merge(ON_SHOULDER, true)
						shouldered = true
				_breathe(p, clock, weak)
				if f.barrier() and not f.loaded():
					var side := "r" if level.arm_l == 3 else "l"
					p["u" + side] = 30.0 + sin(clock * 0.06) * 4.0
					p["f" + side] = 121.0 + sin(clock * 0.08) * 6.0
					p.lean -= 4.0
			if f.shove.length() > 1.0:
				_tugged(p, f, clock)
				quick = 22.0
			if f.loaded():
				_lift_arms(p, f)
			elif f.wielding():  # over the shoulder, ready to come down
				p.merge({"ur": 24.0, "fr": 118.0, "wp": 214.0}, true)
		"lift":
			loose = 0.0
			quick = _lift(p, f)
		"hurl":
			loose = 0.0
			_hurl(p, f)
			quick = 24.0 if f.st < f.HURL_AT else 38.0
		"mend":
			loose = 0.3
			quick = 11.0
			_mend(p, f, clock)
			if look.has("gozo") and look.has("tee"):
				_raise_hand(p, clock)
			if mood != "" and f.grounded:
				_revel(p, clock)
				loose = 0.0
				glow = Color.TRANSPARENT
		"held" when not f.hug.is_empty():  # arms pinned, feet off the floor
			p.merge({"lean": -8.0 + sin(clock * 0.5) * 5.0, "nod": -16.0 + sin(clock * 0.7) * 8.0, "roll": 0.0, "ur": 6.0, "fr": 34.0 + sin(clock * 0.6) * 14.0, "ul": 4.0, "fl": 26.0 + cos(clock * 0.6) * 14.0, "tr": -18.0 + sin(clock * 0.45) * 20.0, "sr": -46.0, "tl": 14.0 - sin(clock * 0.45) * 20.0, "sl": -30.0}, true)
			quick = 24.0
		"held":
			_slung(p, f, clock)
			loose = 0.0
			quick = 20.0
		"dash":
			p.merge({"lean": 44.0, "tr": -58.0, "sr": -80.0, "tl": 58.0, "sl": 0.0, "ur": -60.0, "fr": -40.0, "ul": 30.0, "fl": 90.0, "wp": -70.0}, true)
			quick = 34.0
		"roll":
			p.merge({"lean": 50.0, "nod": 40.0, "tr": 95.0, "sr": -50.0, "tl": 105.0, "sl": -40.0, "ur": 60.0, "fr": 120.0, "ul": 60.0, "fl": 120.0, "roll": f.st / float(f.t.global.roll_frames) * 360.0}, true)
			quick = 60.0
		"attack":
			loose = 0.0
			quick = 40.0
			turn_speed = 30.0
			_strike(p, f)
		"block":
			p.merge({"lean": -4.0 - kick * 14.0, "ul": 70.0, "fl": 92.0, "ur": -24.0, "fr": 30.0, "tr": -34.0, "sr": -44.0, "tl": 34.0, "sl": 0.0, "ox": -kick * 7.0}, true)
			if f.me.get("untouched", false):  # does not even brace: one open hand
				p.merge({"lean": -5.0, "nod": -5.0, "ul": 8.0, "fl": 14.0, "ur": 78.0, "fr": 98.0, "tr": -12.0, "sr": -16.0, "tl": 14.0, "sl": 4.0, "ox": 0.0}, true)
			if f.cfg.guard_needs == "weapon":
				p.merge({"ur": 74.0, "fr": 90.0}, true)
		"hitstun" when not f.grounded and f.vel.length() > 4.0:
			_flung(p, f, clock)
			quick = 26.0
		"hitstun":
			var far: float = clampf(f.vel.length() / 9.0, 0.3, 1.0)
			p.merge({"lean": -34.0 * far, "nod": -26.0 * far, "ur": 60.0 * far, "fr": 100.0 * far, "ul": 80.0 * far, "fl": 110.0 * far, "tr": 30.0 * far, "sr": 10.0, "tl": 50.0 * far, "sl": 14.0, "wp": 60.0}, true)
			if f.grounded and absf(f.vel.x) > 2.5:  # driven back along the floor, heels dug in
				p.merge({"lean": 30.0, "nod": 14.0, "tl": 58.0, "sl": 30.0, "tr": 34.0, "sr": 4.0, "ul": 96.0, "fl": 128.0, "ur": 84.0, "fr": 118.0}, true)
			p.ox = sin(clock * 2.0) * 2.5 if f.freeze > 0 else 0.0
			quick = 45.0
		"stumble":
			var w: float = sin(f.st * 0.55)
			p.merge({"lean": f.push * f.face * (24.0 + w * 16.0), "ur": 100.0 + w * 50.0, "fr": 130.0 + w * 40.0, "ul": -90.0 + w * 50.0, "fl": -120.0 + w * 40.0, "tr": -40.0 * w, "sr": -40.0 * w - 20.0, "tl": 40.0 * w, "sl": 40.0 * w - 20.0}, true)
			quick = 30.0
		"daze":
			var w: float = sin(clock * 0.14)
			p.merge({"lean": w * 14.0, "nod": 20.0 + w * 16.0, "ur": 4.0, "fr": 14.0, "ul": 4.0, "fl": 10.0, "wp": 20.0, "tr": -18.0, "sr": -34.0, "tl": 24.0, "sl": -10.0}, true)
		"ledge":
			var w: float = sin(clock * 0.07) * 5.0
			p.merge({"lean": 0.0, "ur": 168.0, "fr": 176.0, "ul": 164.0, "fl": 172.0, "tr": -8.0 + w, "sr": -22.0 + w, "tl": 10.0 + w, "sl": -10.0 + w, "wp": 10.0}, true)
		"climb":
			p.merge({"lean": 40.0, "ur": 60.0, "fr": 20.0, "ul": 60.0, "fl": 20.0, "tr": 80.0, "sr": -20.0, "tl": -20.0, "sl": -50.0}, true)
			quick = 34.0
	if f.taking > 0 and f.state in ["free", "squat"]:
		_take(p, f)
		quick = maxf(quick, 30.0)
	_hurt(p, clock, loose, f)
	if look.has("stalker"):
		_grip(p, f)
	p.roll += rad_to_deg(spin) * f.face
	var k := 1.0 if delta == 0.0 else 1.0 - exp(-delta * quick)
	for a in now:
		now[a] = p[a] if a == "roll" else lerpf(now[a], p[a], k)
	flip = float(f.face) if delta == 0.0 else move_toward(flip, f.face, delta * turn_speed)
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_c.queue_redraw()


## A wrist only bends so far, and the edge goes first. Turning the sword round is for the last stab alone.
func _grip(p: Dictionary, f) -> void:
	if f.state in ["ledge", "climb"]:  # both hands on the stone, the sword on his back
		wield = "none"
	var turned: bool = f.flurry.get("fin", false) or f.state == "attack" and f.move.get("anim", "") == "headstab"
	if not turned and not shouldered:
		if p.wp == REST.wp:  # no pose of its own: point first
			p.wp = 105.0 if f.state == "block" else 60.0
		p.wp = p.fr + clampf(wrapf(p.wp - p.fr, -180.0, 180.0), -75.0, 75.0)
	var rising: bool = f.state == "attack" and f.flurry.is_empty() and f.move.get("anim", "") in ["up", "back", "reap"]
	edge = 1.0 if shouldered or rising or p.wp < -15.0 else -1.0


# ---- poses ----------------------------------------------------------------
func _bend(p: Dictionary, k: float) -> void:
	p.merge({"lean": 18.0 * k, "tr": 20.0 * k, "sr": -58.0 * k, "tl": 62.0 * k, "sl": -20.0 * k, "ur": -20.0, "fr": 40.0}, true)


func _run(p: Dictionary, f) -> void:
	var s := sin(step_phase)
	var c := cos(step_phase)
	p.merge({"lean": 14.0, "tr": s * 44.0, "sr": s * 44.0 - 12.0 - maxf(0.0, c) * 58.0, "tl": -s * 44.0, "sl": -s * 44.0 - 12.0 - maxf(0.0, -c) * 58.0,
		"ur": -s * 32.0, "fr": -s * 26.0 + 56.0, "ul": s * 28.0 + 10.0, "fl": s * 24.0 + 70.0, "wp": 128.0 - s * 10.0, "oy": -absf(c) * 3.0}, true)
	if look.has("stalker"):  # low and long, the arms left behind
		p.merge({"lean": 42.0, "nod": -22.0, "ur": -62.0 - s * 10.0, "fr": -48.0 - s * 8.0, "ul": -40.0 + s * 12.0, "fl": -22.0 + s * 10.0, "wp": -70.0, "tr": s * 58.0 + 8.0, "tl": -s * 58.0 + 8.0}, true)
	for side in ["l", "r"]:
		match f.level("leg_" + side):
			2:  # the bad leg drags stiff behind, the body dips onto it
				p["t" + side] = -20.0 + p["t" + side] * 0.25
				p["s" + side] = p["t" + side] - 8.0
				p.lean = 20.0 + s * 12.0
			3:  # hops on the other one
				p.oy = -absf(sin(step_phase * 0.8)) * 11.0
				p.lean = 14.0 + s * 9.0


## Drawn or pushed by an orb: the body goes with it, the feet slide after, the arms claw the other way.
func _tugged(p: Dictionary, f, clock: float) -> void:
	var way: float = signf(f.shove.x) * f.face
	var k: float = clampf(f.shove.length() / 5.0, 0.3, 1.0)
	var w := sin(clock * 0.8) * 14.0
	var goal := {"lean": 36.0 * way, "nod": -14.0 * way, "ur": -78.0 * way + w, "fr": -104.0 * way - w, "ul": -60.0 * way - w, "fl": -92.0 * way + w,
		"tr": -44.0 * way, "sr": -52.0 * way, "tl": -14.0 * way, "sl": -30.0 * way}
	if not f.grounded:
		goal.merge({"roll": 0.0, "tr": -60.0 * way + w, "sr": -74.0 * way - w}, true)
	_mix(p, goal, k)


## In the air one pose flows into the next with the speed: stretched on the way up, gathered at the top,
## spread out like wings on the way down. The body leans into the flight; a second jump turns a somersault.
func _air(p: Dictionary, f, clock: float) -> void:
	const RISE := {"lean": 9.0, "nod": -12.0, "tr": -30.0, "sr": -48.0, "tl": 16.0, "sl": -34.0, "ur": -32.0, "fr": -18.0, "ul": -46.0, "fl": -34.0, "wp": 150.0}
	const TOP := {"lean": 13.0, "nod": 4.0, "tr": 18.0, "sr": -62.0, "tl": 60.0, "sl": -28.0, "ur": 48.0, "fr": 92.0, "ul": -52.0, "fl": -20.0, "wp": 156.0}
	const DROP := {"lean": 5.0, "nod": 14.0, "tr": -26.0, "sr": -44.0, "tl": 34.0, "sl": 2.0, "ur": 104.0, "fr": 128.0, "ul": -100.0, "fl": -122.0, "wp": 164.0}
	var u: float = f.vel.y / 8.0
	p.merge(TOP, true)
	_mix(p, RISE if u < 0.0 else DROP, smoothstep(0.0, 1.0, absf(u)))
	var along: float = clampf(f.vel.x * f.face / 5.0, -1.0, 1.0)
	var beat := sin(clock * 0.16)
	p.lean += along * 17.0
	p.tr -= along * 13.0 - beat * 6.0
	p.sr -= along * 17.0 - beat * 8.0
	p.tl -= along * 8.0 + beat * 6.0
	p.sl -= along * 14.0 + beat * 8.0
	p.ur += beat * 6.0
	p.ul -= beat * 6.0
	if f.flip_t > 0:
		var turn: float = 1.0 - f.flip_t / 22.0
		_mix(p, {"lean": 30.0, "nod": 34.0, "tr": 96.0, "sr": -48.0, "tl": 106.0, "sl": -38.0, "ur": 62.0, "fr": 118.0, "ul": 58.0, "fl": 112.0}, sin(turn * PI))
		p.roll = 360.0 * smoothstep(0.0, 1.0, turn)


## Knocked through the air: chest first, arms and legs dragged along behind and flapping.
func _flung(p: Dictionary, f, clock: float) -> void:
	var k: float = clampf(f.vel.length() / 10.0, 0.4, 1.0)
	var way: float = signf(f.vel.x) * f.face if absf(f.vel.x) > 0.5 else -1.0
	var w := sin(clock * 0.5) * 16.0
	var v := cos(clock * 0.43) * 16.0
	_mix(p, {"lean": 38.0 * way, "nod": 20.0 * way, "ur": -96.0 * way + w, "fr": -112.0 * way + v, "ul": -70.0 * way - v, "fl": -92.0 * way - w,
		"tr": -46.0 * way + v, "sr": -66.0 * way + w, "tl": -14.0 * way - w, "sl": -40.0 * way - v, "wp": -90.0 * way}, k)


## Both legs useless: flat on the belly, pulled along by the arms.
func _crawl(p: Dictionary, going: float) -> void:
	var s := sin(step_phase * 2.4) if absf(going) > 0.2 else 0.0
	p.merge({"lean": 74.0, "nod": -52.0, "tr": -84.0, "sr": -88.0, "tl": -76.0, "sl": -84.0, "ur": 50.0 + s * 40.0, "fr": 80.0 + s * 20.0, "ul": 50.0 - s * 40.0, "fl": 80.0 - s * 20.0, "wp": 92.0}, true)


## A whole body in the hands, alive or not, goes over the shoulder.
func _heavy(f) -> bool:
	return f.holds >= 0 or f.item.get("limb", "") == "body"


func _lift_arms(p: Dictionary, f) -> void:
	if _heavy(f):
		# one arm over the legs, the other hand behind on the back; bent a little under the weight
		p.merge({"lean": p.lean + 9.0, "nod": 5.0, "ur": 40.0, "fr": 104.0, "ul": 62.0, "fl": 118.0, "wp": 250.0}, true)
		if f.grounded and f.state == "free" and absf(f.vel.x) < 0.6:
			p.merge({"tl": 30.0, "sl": -6.0, "tr": -14.0, "sr": -28.0}, true)
	else:
		p.merge({"ul": 16.0, "fl": 104.0} if f.able("off") else {"ur": 16.0, "fr": 104.0}, true)


## Folded over someone's shoulder: belly on it, head and arms down their back, legs down their front. Everything
## that hangs lags behind the walk. The more they struggle, the harder they kick.
func _slung(p: Dictionary, f, clock: float) -> void:
	var s: float = f.slung
	var kicks: float = 0.12 + minf(1.0, f.struggle * 0.14)
	var w := sin(clock * 0.42) * kicks
	var v := cos(clock * 0.42) * kicks
	var lag := clampf(sway, -40.0, 40.0) * 0.45
	p.merge({"lean": lerpf(108.0, 128.0, s) - w * 9.0 - lag * 0.3, "nod": lerpf(10.0, 48.0, s) - absf(w) * 34.0, "roll": 0.0,
		"ur": 14.0 + w * 50.0 - lag, "fr": 6.0 + v * 50.0 - lag * 1.3, "ul": -10.0 - w * 50.0 - lag, "fl": 2.0 - v * 50.0 - lag * 1.3,
		"tr": lerpf(-66.0, -84.0, s) + w * 30.0 - lag * 0.4, "sr": lerpf(-34.0, -10.0, s) + w * 46.0 - lag, "tl": lerpf(-58.0, -72.0, s) - w * 30.0 - lag * 0.4, "sl": lerpf(-24.0, 4.0, s) - w * 46.0 - lag,
		"wp": 74.0, "ox": 0.0, "oy": 20.0 * (1.0 - smoothstep(0.0, 12.0, f.st)) - absf(cos(step_phase)) * 2.5}, true)


## Kneel and reach for the thing itself, take hold, then drive up with the legs. Returns how fast to move.
func _lift(p: Dictionary, f) -> float:
	const KNEEL := {"lean": 58.0, "nod": -18.0, "tl": 84.0, "sl": 2.0, "tr": -12.0, "sr": -84.0, "ur": 34.0, "fr": 62.0, "wp": 100.0}
	if f.st <= f.LIFT_GRAB + 3 or not f.loaded():
		p.merge(KNEEL, true)
		var far: float = (f.lift_at.x - f.pos.x) * f.face - 20.0
		var reach := rad_to_deg(atan2(far, maxf(6.0, f.lift_at.y - f.pos.y + 24.0)))
		var side := "l" if f.able("off") else "r"
		p["u" + side] = reach + 10.0
		p["f" + side] = reach - 4.0
		if _heavy(f) or f.item.is_empty() and f.able("both"):
			p.merge({"ur": reach + 2.0, "fr": reach - 12.0}, true)
		if f.st > f.LIFT_GRAB + 3:  # nothing there: get up again
			_mix(p, REST, smoothstep(f.LIFT_GRAB + 3, f.LIFT_LIGHT, f.st))
		return 36.0
	if _heavy(f) and f.st < f.LIFT_DONE - 7:  # a shoulder under it, the weight on the thighs
		p.merge({"lean": 34.0, "nod": -10.0, "tl": 80.0, "sl": -16.0, "tr": 18.0, "sr": -72.0, "ur": 44.0, "fr": 96.0, "ul": 56.0, "fl": 112.0, "wp": 200.0}, true)
		return 24.0
	_lift_arms(p, f)
	return 28.0


## One hand goes out to a light, whatever the legs are doing, and brings it to the chest.
func _take(p: Dictionary, f) -> void:
	var side := "r" if bare and f.able("weapon") or not f.able("off") else "l"  # the near one, unless it holds a weapon
	var to: Vector2 = f.light_at - f.pos - Vector2(0, -50)
	var home: float = clampf(1.0 - (f.taking - 9) / float(f.t.lights.fly), 0.0, 1.0)  # 1 = it has arrived
	var on := rad_to_deg(atan2(to.x * f.face, to.y))
	var k := smoothstep(0.0, 9.0, f.taking)
	_mix(p, {"u" + side: lerpf(on, 30.0, home * home), "f" + side: lerpf(on, 128.0, home * home), "nod": clampf((90.0 - on) * 0.2, -16.0, 16.0), "lean": p.lean + 8.0 * (1.0 - home)}, k)


## Wind up with the whole body, step in, follow through.
func _hurl(p: Dictionary, f) -> void:
	var side := "l" if f.able("off") else "r"
	if f.st < f.HURL_AT:
		var u := smoothstep(0.0, 1.0, f.st / float(f.HURL_AT))
		_lift_arms(p, f)
		if _heavy(f):
			_mix(p, {"lean": -22.0, "nod": -8.0, "ur": 178.0, "fr": 196.0, "ul": 184.0, "fl": 202.0, "tr": -34.0, "sr": -62.0, "tl": 44.0, "sl": 14.0}, u)
		else:
			_mix(p, {"lean": -24.0, "u" + side: -70.0, "f" + side: -130.0, "tr": -26.0, "sr": -58.0, "tl": 46.0, "sl": 20.0}, u)
		return
	var hit := {"lean": 42.0, "tr": -50.0, "sr": -66.0, "tl": 54.0, "sl": 2.0, "u" + side: 78.0, "f" + side: 66.0}
	if f.able("both") and f.item.is_empty() and f.aim.y > -0.9:
		hit.merge({"ur": 84.0, "fr": 70.0, "ul": 80.0, "fl": 68.0}, true)
	_mix(p, hit, 1.0 - smoothstep(0.45, 1.0, (f.st - f.HURL_AT) / 16.0))


## Hanging a hand above the floor, chin up, arms loose and open, cape on the wind of it.
func _aura(p: Dictionary, clock: float) -> void:
	var b := sin(clock * 0.07)
	p.merge({"lean": -9.0, "nod": -20.0 + b * 3.0, "ur": 42.0 + b * 5.0, "fr": 74.0 + b * 6.0, "ul": -40.0 - b * 5.0, "fl": -58.0 - b * 6.0,
		"tr": -10.0, "sr": -34.0, "tl": 16.0, "sl": -4.0, "oy": -13.0 - b * 4.0}, true)
	sway = 62.0 + sin(clock * 0.4) * 16.0


func _raise_hand(p: Dictionary, clock: float) -> void:
	rekindling = true
	var side := "r" if level.arm_l == 3 else "l"
	p["u" + side] = 76.0 + sin(clock * 0.15) * 5.0
	p["f" + side] = 164.0 + sin(clock * 0.19) * 6.0


## Gozo throws his chest out and his arms wide and shakes with laughter. Sukana stands at ease, tries the
## new hand in front of him, and looks down his nose.
func _revel(p: Dictionary, clock: float) -> void:
	if mood == "thrill":
		var laugh := sin(clock * 0.75) * 2.2
		p.merge({"lean": -12.0 + laugh * 0.6, "nod": -13.0 + laugh, "ur": -58.0 - laugh, "fr": -22.0 + laugh * 2.0, "ul": 60.0 + laugh, "fl": 104.0 - laugh * 2.0, "tr": -24.0, "sr": -14.0, "tl": 26.0, "sl": 6.0, "ox": 0.0, "oy": 0.0}, true)
		if look.has("tee"):
			_raise_hand(p, clock)
	else:
		var flex := sin(clock * 0.16) * 7.0
		p.merge({"lean": -7.0, "nod": -11.0, "ur": -50.0, "fr": 48.0, "ul": 38.0, "fl": 142.0 + flex, "tr": -12.0, "sr": -8.0, "tl": 16.0, "sl": 2.0, "ox": 0.0, "oy": 0.0}, true)


## Healing: a mage gathers light, an archer winds a bandage, a knight rests on one knee.
func _mend(p: Dictionary, f, clock: float) -> void:
	var b := sin(clock * 0.09)
	match f.mender.kind:
		"aura": _aura(p, clock)
		"focus":
			p.merge({"lean": -2.0, "nod": -10.0 + b * 4.0, "ul": 58.0 + b * 8.0, "fl": 138.0 + b * 10.0, "ur": 46.0 + b * 8.0, "fr": 120.0 + b * 10.0, "wp": 178.0, "tr": -14.0, "sr": -24.0, "tl": 18.0, "sl": 4.0, "oy": -5.0 - b * 3.0}, true)
			glow = Color(Color("7af0a0"), 0.75 + b * 0.25)
		"bandage":  # one hand holds, the other goes round and round
			var w := sin(clock * 0.3)
			var v := cos(clock * 0.3)
			p.merge({"lean": 26.0, "nod": 24.0, "tl": 84.0, "sl": 2.0, "tr": -12.0, "sr": -84.0, "ul": 40.0, "fl": 96.0, "ur": 34.0 + w * 16.0, "fr": 92.0 + v * 30.0}, true)
		"brace":
			p.merge({"lean": 22.0 + b * 5.0, "nod": 26.0 + b * 6.0, "tl": 84.0, "sl": 2.0, "tr": -12.0, "sr": -84.0, "ul": 44.0, "fl": 62.0, "ur": 82.0 + b * 3.0, "fr": 162.0 + b * 3.0, "wp": 4.0}, true)


func _strike(p: Dictionary, f) -> void:
	var m: Dictionary = f.move
	var kind: String = "kick" if f.move_id == "kick" else m.get("anim", ANIM[m.cls].get(m.get("from", f.move_id), "slash"))
	if kind == "low_kick":
		kind = "slide"
	if f.move_id == "kick" and not f.able("legs"):
		kind = "butt"
	if kind == "cast" and f.lost.arm_l:  # the other hand does it
		kind = "slash"
	if m.has("from"):
		glow = Color(Chains.SOUL[1], 0.9)
	elif m.cls == "mage" and f.able("off") and not f.me.has("own"):
		var pal := Color("ffc83c")
		glow = Color(pal, clampf(f.st / float(m.windup), 0.2, 1.0)) if f.st < m.windup + m.active else Color.TRANSPARENT
	if not f.flurry.is_empty():  # another cut each time, from a new side
		var cut := int(f.flurry.t / f.flurry.row.flurry.every)
		kind = ["slash", "offhand", "scissor", "reap"][cut % 4]
		if look.has("stalker"):  # another weapon each time, the heavy one last
			var row: Dictionary = f.flurry.row.flurry
			var cuts: int = row.spots.size() if f.able("both") else ceili(row.spots.size() / 2.0)
			if cut >= cuts:  # the sword turned round in the fist, high, then down through the head
				wield = row.end.wield
				_mix(p, BLOWS.headstab[int(f.flurry.t >= cuts * int(row.every) + int(row.sink) - 2)], 1.0)
				return
			var last: bool = cut == cuts - 1
			kind = "heavy" if last else ["slash", "low", "thrust", "reap", "back"][cut % 5]
			wield = "cleaver" if last else ["dagger", "cleaver", "fang", "hook"][cut % 4]
		_mix(p, BLOWS[kind][int(f.flurry.t % int(f.flurry.row.flurry.every) > 1)], 1.0)
		return
	var pair: Array = BLOWS[kind]
	if f.who == "saku" and m.has("split") and f.st < m.windup:
		var u: float = f.st / float(m.windup)
		_mix(p, BLOWS.pray[0], smoothstep(0.0, 0.28, u))
		_mix(p, pair[0], smoothstep(0.58, 0.86, u))
		_mix(p, pair[1], smoothstep(0.88, 1.0, u))
	elif kind == "bow" and f.st < m.windup:  # both hands out to the bow, then one draws the string
		var u: float = f.st / float(m.windup)
		_mix(p, pair[0].merged({"ur": 78.0, "fr": 88.0, "lean": 8.0}, true), smoothstep(0.0, 0.2, u))
		_mix(p, pair[0], smoothstep(0.2, 0.8, u))
		p.fr += sin(tick_at * 1.7) * 2.0 * smoothstep(0.75, 1.0, u)  # the strain of it
	elif f.st < m.windup:
		_mix(p, pair[0], ease(f.st / float(m.windup), 0.45))
	elif f.st < m.windup + m.active:
		_mix(p, pair[1], 1.0)
	else:
		_mix(p, pair[1], 1.0 - smoothstep(0.35, 1.0, (f.st - m.windup - m.active) / float(m.recover)))
	if m.get("shot", {}).has("aimed"):  # the throwing arm points the way the chain goes
		var way: Vector2 = f.cast_way()
		var turn := rad_to_deg(atan2(way.x * f.face, way.y))
		var side := "l" if m.has("steal") and not f.lost.arm_l else "r"
		var k := smoothstep(m.windup * 0.4, float(m.windup), f.st) * (1.0 - smoothstep(m.windup + m.active + m.recover * 0.5, float(m.windup + m.active + m.recover), f.st))
		_mix(p, {"u" + side: turn, "f" + side: turn, "lean": (90.0 - absf(turn - 90.0)) * 0.16, "nod": (90.0 - turn) * 0.25}, k)
	if f.move_id.begins_with("js") and kind == "whirl":  # what he holds goes round with the arm
		p.wp = p.fr
	if m.get("both", false) and not m.has("whirl") and f.st >= m.windup:
		p.roll = 0.0
		p.lean = -10.0 + 40.0 * (f.st % 6) / 6.0
	if kind == "spinkick" and f.st > m.windup * 0.4 and f.st < m.windup + m.active:
		p.lean += 24.0 * sin(f.st * 0.8)
	if not f.grounded and not kind in ["spinkick", "knee", "kick", "slide", "flip", "stomp", "seal", "pray", "slip"]:
		p.merge({"tr": -30.0, "sr": -62.0, "tl": 46.0, "sl": -26.0}, true)


func _mix(p: Dictionary, to: Dictionary, k: float) -> void:
	for a in to:
		p[a] = lerpf(p[a], float(to[a]), k)


## Broken limbs hang and swing; the bone is no longer straight.
func _hurt(p: Dictionary, clock: float, loose: float, f) -> void:
	var swing: float = sin(clock * 0.13) * 7.0 - clampf(f.vel.x * f.face * 5.0, -34, 34)
	for side in ["l", "r"]:
		if level["arm_" + side] == 2:
			var k := loose if f.state != "held" else 0.0
			p["u" + side] = lerpf(p["u" + side], swing - 4.0, k)
			p["f" + side] = lerpf(p["f" + side] - 26.0, swing - 34.0, k)
			if side == "r":
				p.wp = lerpf(p.wp, swing + 6.0, k)
		if level["leg_" + side] == 2 and not f.state in ["roll", "held", "lift", "mend"]:
			p["s" + side] += 52.0  # bent the wrong way at the knee
	if level.leg_l == 3 and level.leg_r < 2 and f.grounded:
		p.merge({"tr": minf(p.tr, 6.0) if f.state != "attack" else p.tr}, true)


# ---- drawing ----------------------------------------------------------------
## A bone's direction. The turn shortens it sideways, so the body really rotates.
func _dir(deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(sin(a) * flip, cos(a))


func _bone(a: Vector2, b: Vector2, w: float, c: Color) -> void:
	_c.draw_line(a, b, INK, w + 4.0)
	Shape.circle(_c, a, w / 2.0 + 2.0, INK)
	Shape.circle(_c, b, w / 2.0 + 2.0, INK)
	_c.draw_line(a, b, c, w)
	Shape.circle(_c, a, w / 2.0, c)
	Shape.circle(_c, b, w / 2.0, c)


func _fill(pts: Array, c: Color, line := 2.0) -> void:
	var v := PackedVector2Array(pts)
	Shape.fill(_c, v, c, line * 2.0)


## Where a shoulder sits: apart at rest, and swung forward or back with the arm that strikes.
func _shoulder(side: String) -> Vector2:
	var twist := lerpf(-SHOULDER, 2.0, smoothstep(40.0, 90.0, now.ur)) if side == "r" else lerpf(SHOULDER, -2.0, smoothstep(10.0, 90.0, -now.ul))
	return Vector2(twist * flip, 3)


func _paint() -> void:
	if only != "":
		_severed()
		return
	var hip_at := _hip_height()
	var root := FEET + Vector2(now.ox * flip, now.oy - hip_at)
	_c.draw_set_transform_matrix(_spun())
	var up := Vector2(sin(deg_to_rad(now.lean)) * flip, -cos(deg_to_rad(now.lean)))
	var neck: Vector2 = root + up * BODY
	if look.get("cape", false):
		_cape(neck, root)
	if look.has("stalker") and not bare and wield != "cleaver":
		_stowed(neck, root)
	if shouldered and not hands_full and not bare and level.arm_r < 3:
		_weapon(neck + _shoulder("r") + (_dir(now.ur) + _dir(now.fr)) * ARM, now.wp)
	if look.has("outcast"):
		_tails(neck, root)
	if look.has("hunter"):
		_long_tails(neck, root)
	var in_front: bool = (look.has("gozo") or look.has("hunter")) and now.ul > -12.0  # his chest faces us, so both arms hang before it
	_leg("l", root + Vector2(HIP * flip, 0), true)
	if not look.get("shield", false) and not praying and not in_front:
		_arm("l", neck + _shoulder("l"), true)
	_leg("r", root + Vector2(-HIP * flip, 0), false)
	if look.has("stalker"):
		_worm(neck, up, true)
	_torso(root, neck, up)
	if look.has("stalker"):
		_worm(neck, up, false)
	if in_front:
		_arm("l", neck + _shoulder("l"), true)
	_head(neck, up)
	if look.get("shield", false) or praying:
		_arm("l", neck + _shoulder("l"), true)
	_arm("r", neck + _shoulder("r"), false)
	if slung_by >= 0.0:
		hold_at = (neck + Vector2(0, -6) - FEET).lerp((hands.l + hands.r) / 2.0, slung_by)
	_c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Feet on the floor: the hips sit as high as the lower foot (or a lying body) allows.
func _hip_height() -> float:
	if not stage_y:
		return THIGH + SHIN
	var best := 7.0
	for s in ["l", "r"]:
		var lv: int = level["leg_" + s]
		if lv < 3:
			best = maxf(best, cos(deg_to_rad(now["t" + s])) * THIGH + cos(deg_to_rad(now["s" + s])) * SHIN)
		else:
			best = maxf(best, cos(deg_to_rad(now["t" + s])) * THIGH * 0.6)
	return best + 2.0


func _leg(s: String, hip: Vector2, far: bool) -> void:
	var lv: int = level["leg_" + s]
	var cloth := _cloth(false).darkened(0.25 if far else 0.0)
	var shin := _cloth(true).darkened(0.25 if far else 0.0)
	var long: float = sprout.get("leg_" + s, 1.0)
	var knee: Vector2 = hip + _dir(now["t" + s]) * THIGH * long
	if lv == 3:
		var cut: Vector2 = hip + _dir(now["t" + s]) * THIGH * 0.55
		_bone(hip, cut, 7.0, cloth)
		_stump(cut)
		return
	var foot: Vector2 = knee + _dir(now["s" + s]) * SHIN * long
	if not look.has("gozo"):
		_bone(hip, knee, 7.0, cloth)
		_bone(knee, foot, 6.0, shin)
	var toe := flip * (0.45 if s == "r" else 1.0)  # the near foot is turned to the viewer
	if not look.has("coat") and not look.has("gi") and not look.has("tee") and not look.has("stalker"):
		var way := 1.0 if flip >= 0 else -1.0
		var boot := Color(look.dark).darkened(0.35)
		if look.has("hunter"):
			boot = Color("2f3a5c").darkened(0.2 if far else 0.0)
		_fill([foot + Vector2(-4 * way, -4), foot + Vector2(3.4 * way, -4), foot + Vector2(3.6 * way + 3 * toe, -1.4), foot + Vector2(3.4 * way + 6 * toe, 0.6), foot + Vector2(3.4 * way + 6 * toe, 3), foot + Vector2(-4 * way, 3)], boot, 1.4)
		if look.has("hunter"):  # canvas shoes: grey toe, pale laces, white sole
			_fill([foot + Vector2(3.2 * way + 2.4 * toe, -1.6), foot + Vector2(3.4 * way + 6 * toe, 0.6), foot + Vector2(3.4 * way + 6 * toe, 2), foot + Vector2(3 * way + 2 * toe, 2)], Color("8a90a0"), 0.0)
			_c.draw_line(foot + Vector2(1.4 * way, -2.6), foot + Vector2(3.2 * way + 2 * toe, -0.8), Color("d4d8e2"), 1.4)
			_c.draw_line(foot + Vector2(-4 * way, 2.6), foot + Vector2(3.4 * way + 6 * toe, 2.6), Color("f0f0ec"), 1.7)
		else:
			_c.draw_line(foot + Vector2(-3.4 * way, -3), foot + Vector2(3 * way, -3), boot.lightened(0.3), 1.2)
	if look.has("gi") or look.has("tee"):
		_wide_trousers(hip, knee, foot, toe, far)
	if look.has("stalker"):
		_loose_trousers(hip, knee, foot, toe, far)
	if look.has("outcast"):  # fur round the top of the boot
		_c.draw_line(knee.lerp(foot, 0.45), foot, INK, 9.0)
		_c.draw_line(knee.lerp(foot, 0.45), foot, Color("24232b"), 6.6)
		_c.draw_line(knee.lerp(foot, 0.7) - Vector2(3, 0.6), knee.lerp(foot, 0.7) + Vector2(3, 0.6), Color("4c4a58"), 1.0)
		_fur(knee.lerp(foot, 0.36), 5.2, Color("8d8a92").darkened(0.25 if far else 0.0))
	if look.has("coat"):  # a crease down the trousers, a polished ankle boot
		var out := 1.0 if flip >= 0 else -1.0
		var violet := Color(look.get("accent", "8066ad")).darkened(0.32 if far else 0.0)
		var u := (knee - hip).normalized().orthogonal() * out
		var v := (foot - knee).normalized().orthogonal() * out
		_bone(hip, knee, 7.4, cloth)
		_bone(knee, foot, 6.2, shin)
		Shape.circle(_c, knee, 3.6, cloth)
		_fill([hip.lerp(knee, 0.22) - u * 3.5, knee - u * 1.2, knee + u * 2, knee - u * 3.5], violet, 0.0)
		_fill([knee + v * 3, knee.lerp(foot, 0.45) + v * 2.8, knee.lerp(foot, 0.28) - v], violet, 0.0)
		var top: Vector2 = knee.lerp(foot, 0.62)
		_c.draw_line(top, foot, INK, 7.6)
		_c.draw_line(top, foot, Color("111119"), 5.4)
		_fill([foot + Vector2(-3.4 * out, -3), foot + Vector2(3 * out, -3), foot + Vector2(3 * out + 5.5 * toe, 0), foot + Vector2(3 * out + 6 * toe, 3), foot + Vector2(-3.8 * out, 3)], Color("111119"), 1.0)
		_c.draw_line(top + Vector2(out * 1.3, 0), foot + Vector2(out * 1.6, -1), Color("5a5a74"), 1.1)
		_c.draw_line(foot + Vector2(2 * out, -0.6), foot + Vector2(2 * out + 4.5 * toe, 0.8), Color("9294ae"), 1.4)
	_wound(knee, foot, lv)


## The long coat's colour: the fighter's own, taken down almost to night.
func _navy() -> Color:
	if look.has("coat_color"):  # another cloth; a mirror match still tints it
		return Color(look.coat_color).lerp(tint, 0.05 if tint.b > tint.r else 0.35)
	return Color("25212e").lerp(tint, 0.06 if tint.b > tint.r else 0.28)


## Trousers that swell to the shin and are gathered there; white socks in straw sandals.
func _wide_trousers(hip: Vector2, knee: Vector2, foot: Vector2, toe: float, far: bool) -> void:
	var c := _linen().darkened(0.16 if far else 0.0)
	var way := 1.0 if flip >= 0 else -1.0
	var tie: Vector2 = knee.lerp(foot, 0.79 if look.has("gozo") else 0.62)
	var sock := (Color(look.skin) if look.has("tee") else Color("fbf8f4")).darkened(0.12 if far else 0.0)
	_c.draw_line(tie, foot, INK, 7.0)
	_c.draw_line(tie, foot, sock, 4.6)
	_fill([foot + Vector2(-3.2 * way, -2.4), foot + Vector2(3 * way, -2.6), foot + Vector2(3 * way + 5 * toe, 0.2), foot + Vector2(3 * way + 5.4 * toe, 1.8), foot + Vector2(-3.4 * way, 1.8)], sock, 1.0)
	if look.has("tee"):  # barefoot
		for i in 2:
			_c.draw_line(foot + Vector2(3 * way + (2.4 + i * 1.6) * toe, 0.4), foot + Vector2(3 * way + (2.8 + i * 1.6) * toe, 1.6), sock.darkened(0.35), 0.8)
	else:
		_c.draw_line(foot + Vector2(-4.2 * way, 2.6), foot + Vector2(3.6 * way + 5.4 * toe, 2.6), INK, 3.4)
		_c.draw_line(foot + Vector2(-3.8 * way, 2.4), foot + Vector2(3.2 * way + 5.4 * toe, 2.4), Color("c89c5c"), 1.6)
		_c.draw_line(foot + Vector2(0.4 * way, -2), foot + Vector2(3 * way + 2.6 * toe, 1), Color("4a3c30"), 1.2)
	var u := (knee - hip).normalized().orthogonal()
	var v := (foot - knee).normalized().orthogonal()
	if look.has("gozo"):
		# Outline both panels first, then cover the seam even in a deep crouch.
		var low := knee.lerp(foot, 0.48)
		var shade := c.lerp(Color("64637e"), 0.46)
		var top := hip - (knee - hip) * 0.08
		var thigh := [top - u * 4.7, knee - u * 6.4, knee + u * 6.4, top + u * 4.7]
		var shin := [knee - v * 6.4, low - v * 7.8, tie - v * 3.4, tie + v * 3.4, low + v * 7.8, knee + v * 6.4]
		var outside := signf(u.cross(v))
		var bend := [knee, knee + u * outside * 6.4, knee + v * outside * 6.4]
		for line in [1.2, 0.0]:
			_fill(thigh, c, line)
			_fill(shin, c, line)
			if absf(u.cross(v)) > 0.01:
				_fill(bend, c, line)
		_fill([top - u * 4.6, knee - u * 6.3, knee - u * 4.1], shade, 0.0)
		_fill([knee - v * 6.3, low - v * 7.7, tie - v * 3.4, tie + v * 3.4, low + v * 6, low - v * 4], shade, 0.0)
		_fill([hip + u * 3, knee - u * 2, knee - u * 0.7], shade, 0.0)
		_fill([low - v * 5, knee + v * 5, low - v * 2], shade, 0.0)
		return
	var low: Vector2 = knee.lerp(foot, 0.4)
	_fill([hip - u * 4.6, hip.lerp(knee, 0.6) - u * 6.2, knee - (u + v) * 3.6, low - v * 7.4, tie - v * 3.4, tie + v * 3.4, low + v * 7.4, knee + (u + v) * 3.6, hip.lerp(knee, 0.6) + u * 6.2, hip + u * 4.6], c, 1.8)
	for k in [-0.5, 0.05, 0.55]:
		_c.draw_line(hip + u * 5.0 * k, knee + (u + v) * 3.4 * k, c.darkened(0.2), 1.0)
		_c.draw_line(knee + (u + v) * 3.4 * k, tie + v * 4.2 * k, c.darkened(0.2), 1.0)


## A ragged ring of fur.
func _fur(at: Vector2, size: float, c: Color) -> void:
	var pts := []
	for i in 18:
		pts.append(at + Vector2.from_angle(i * TAU / 18.0) * Vector2(size, size * 0.72) * (1.1 if i % 2 == 0 else 0.88))
	_fill(pts, c, 1.2)
	for i in 4:
		_c.draw_line(at + Vector2(-size * 0.6 + i * size * 0.4, -size * 0.35), at + Vector2(-size * 0.75 + i * size * 0.45, size * 0.4), c.lightened(0.22) if i % 2 else c.darkened(0.3), 0.9)


## Pale trousers, blown wide below the knee and gathered at a bare ankle, over flat black slippers.
func _loose_trousers(hip: Vector2, knee: Vector2, foot: Vector2, toe: float, far: bool) -> void:
	var c := _linen().darkened(0.24 if far else 0.0)
	var way := 1.0 if flip >= 0 else -1.0
	var skin := Color(look.skin).darkened(0.24 if far else 0.06)
	var shoe := Color("1c1b20")
	var hem := knee.lerp(foot, 0.74)
	_c.draw_line(hem, foot, INK, 6.6)
	_c.draw_line(hem, foot, skin, 4.2)
	_fill([foot + Vector2(-4 * way, -1.6), foot + Vector2(-0.6 * way, 0.2), foot + Vector2(2.6 * way + 2.4 * toe, -1.0), foot + Vector2(3.4 * way + 6 * toe, 0.8), foot + Vector2(3.4 * way + 6.2 * toe, 3), foot + Vector2(-4.2 * way, 3)], shoe, 1.2)
	var u := (knee - hip).normalized().orthogonal()
	var v := (foot - knee).normalized().orthogonal()
	var low := knee.lerp(foot, 0.42)
	var drag := Vector2(-clampf(sway, -30.0, 60.0) * 0.05 * flip, 0)  # the cloth lags behind
	_fill([hip - u * 5.0, hip.lerp(knee, 0.6) - u * 6.6, knee - (u + v) * 3.7 + drag, low - v * 8.0 + drag, hem - v * 5.0, hem - v * 3.2, hem + v * 3.2, hem + v * 5.0, low + v * 8.0 + drag, knee + (u + v) * 3.7 + drag, hip.lerp(knee, 0.6) + u * 6.6, hip + u * 5.0], c, 1.6)
	_fill([hip + u * 1.6, knee + (u + v) * 1.5 + drag, low + v * 3.6 + drag, hem + v * 4.4, low + v * 7.2 + drag, knee + (u + v) * 3.1 + drag, hip.lerp(knee, 0.6) + u * 5.8], c.darkened(0.16), 0.0)
	_c.draw_line(hip.lerp(knee, 0.3) - u * 2.6, knee - (u + v) * 1.4 + drag, c.darkened(0.26), 1.1)
	_c.draw_line(low - v * 4.6 + drag, hem - v * 1.8, c.darkened(0.3), 1.1)
	_c.draw_line(low + v * 0.6 + drag, hem + v * 0.6, c.darkened(0.3), 1.1)
	_c.draw_line(knee - (u + v) * 2.6 + drag, low - v * 6.4 + drag, c.lightened(0.2), 1.3)
	_c.draw_line(hem - v * 3.4, hem + v * 3.4, INK, 4.0)
	_c.draw_line(hem - v * 3.0, hem + v * 3.0, c.darkened(0.1), 2.4)


## Where the mouth of the thing on his shoulder is.
func _mouth(neck: Vector2, up: Vector2) -> Vector2:
	var ahead := -up.orthogonal() * (1.0 if flip >= 0 else -1.0)
	return neck - ahead * 12.6 + up * (6.4 + sin(tick_at * 0.06) * 0.5)


## The purple worm that keeps his weapons: its tail down his back, its body over both shoulders and across the chest.
func _worm(neck: Vector2, up: Vector2, behind: bool) -> void:
	var ahead := -up.orthogonal() * (1.0 if flip >= 0 else -1.0)
	var flesh := Color("6b4274")
	var on := func(x: float, y: float) -> Vector2: return neck + ahead * x + up * y
	var lag := clampf(sway, -30.0, 60.0) * 0.04
	var path := [on.call(-17 - lag * 2.0, -27), on.call(-19 - lag * 1.5, -22), on.call(-16 - lag, -16), on.call(-14 - lag, -11), on.call(-14 - lag, -6), on.call(-13, 1)] if behind \
		else [on.call(11.5, 1.6), on.call(11.0, -3.6), on.call(6.5, -8.0), on.call(0, -9.4), on.call(-6.5, -7.4), on.call(-10.5, -2.6), on.call(-12.5, 3.0)]
	var curve := Curve2D.new()
	for i in path.size():
		var way: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]) * 0.18
		curve.add_point(path[i], -way, way)
	var long := curve.get_baked_length()
	var rings := int(long / 3.4)
	for i in rings + 1:  # fat rings, each over the last
		var p := curve.sample_baked(long * i / rings)
		var way := (curve.sample_baked(minf(long, long * i / rings + 1.0)) - curve.sample_baked(maxf(0.0, long * i / rings - 1.0))).normalized()
		var side := way.orthogonal()
		if side.y > 0.0:
			side = -side
		var fat := (3.9 if not behind else lerpf(1.6, 3.9, minf(1.0, i / 6.0))) + sin(tick_at * 0.08 - i * 0.7) * 0.25
		Shape.circle(_c, p, fat + 1.1, INK)
		Shape.circle(_c, p, fat, flesh.darkened(0.3 if behind else 0.12 * (i % 2)))
		if not behind:
			_c.draw_line(p + side * fat * 0.62 - way * 1.2, p + side * fat * 0.62 + way * 1.2, flesh.lightened(0.28), 1.3)
	if behind:
		return
	var m := _mouth(neck, up)  # an old baby's face, asleep
	var face := func(x: float, y: float) -> Vector2: return m + ahead * x + up * y
	Shape.circle(_c, face.call(-0.6, 2.4), 6.7, INK)
	Shape.circle(_c, face.call(-0.6, 2.4), 5.5, flesh.lightened(0.06))
	Shape.circle(_c, face.call(-1.6, 4.2), 3.0, flesh.lightened(0.2))
	for x in [-2.6, 2.4]:
		_c.draw_line(face.call(x - 1.5, 2.6), face.call(x + 1.5, 2.2), INK, 1.2)
		_c.draw_line(face.call(x - 1.4, 4.3), face.call(x + 1.4, 4.0), flesh.darkened(0.3), 0.9)
	Shape.circle(_c, face.call(0, -0.4), 1.7, INK)


## The heavy blade on his back, handle over the shoulder.
func _stowed(neck: Vector2, root: Vector2) -> void:
	var out := 1.0 if flip >= 0 else -1.0
	var d := Vector2(0.62 * out, 1.0).normalized() if absf(neck.y - root.y) > 12.0 else Vector2(-out, 0.3).normalized()
	_cleaver(neck + Vector2(-9.0 * out, -6.0), Vector2(d.x * -0.5, d.y).normalized(), 0.78)


func _cleaver(hand: Vector2, d: Vector2, size := 1.0) -> void:  # his usual sword: long, bent, wide at the end, grey fur round the guard
	var way := edge if flip >= 0 else -edge
	var on := func(x: float, y: float) -> Vector2: return hand + (d * x + d.orthogonal() * y * way) * size
	_c.draw_line(on.call(-15, 0), on.call(7, 0), INK, 6.0 * size)
	_c.draw_line(on.call(-14, 0), on.call(7, 0), Color("6a7748"), 3.4 * size)
	for x in [-11.0, -7.5, -4.0]:
		_c.draw_line(on.call(x, -1.7), on.call(x + 1.6, 1.7), Color("454f30"), 1.0)
	Shape.circle(_c, on.call(-15.5, 0), 3.2 * size, INK)
	Shape.circle(_c, on.call(-15.5, 0), 2.0 * size, Color("7a4a5a"))
	_fill([on.call(8, -2.4), on.call(24, -1.4), on.call(38, -3.0), on.call(50, -7.4), on.call(54, -5.4), on.call(50, 0.6), on.call(40, 3.8), on.call(24, 4.4), on.call(8, 2.8)], Color("8b939e"), 1.8)
	_fill([on.call(9, 1.2), on.call(24, 2.4), on.call(39, 1.2), on.call(52, -4.4), on.call(50, 0.6), on.call(40, 3.8), on.call(24, 4.4), on.call(9, 2.8)], Color("e8edf2"), 0.0)
	var tuft := []  # it hangs from the guard, down over the fist
	for i in 16:
		var a := i * TAU / 16.0
		tuft.append(on.call(6.0 + cos(a) * (8.6 if i % 2 else 5.4), sin(a) * (7.6 if i % 2 else 4.8)))
	_fill(tuft, Color("a3a8b0"), 1.2)
	for q in [[9, -3, 1, -5], [10, 0, 0, -1], [9, 3, 1, 5]]:
		_c.draw_line(on.call(q[0], q[1]), on.call(q[2], q[3]), Color("dfe2ea") if q[1] < 1 else Color("6d717e"), 1.1)


## Undyed linen, with a breath of the fighter's own colour so two of them can be told apart.
func _linen() -> Color:
	if look.has("stalker"):
		return Color("b9b2b4").lerp(tint, 0.05 if tint.g > tint.r else 0.3)
	if look.has("tee"):
		return Color("e5e6ee").lerp(tint, 0.06 if tint.b > tint.r else 0.25)
	return Color("f3ecde").lerp(tint, 0.07 if tint.r > tint.g else 0.28)


## The black shirt of Gozo's second outfit, and the dark cloth tied round his waist.
func _shirt() -> Color:
	return Color(look.dark).lerp(tint, 0.05 if tint.b > tint.r or look.has("stalker") else 0.2)


func _sash() -> Color:
	return Color("26283a" if look.has("stalker") else "3e3b48").lerp(tint, 0.05 if tint.b > tint.r or look.has("stalker") else 0.3)


## A short sleeve to just above the elbow.
func _short_sleeve(shoulder: Vector2, elbow: Vector2, far: bool) -> void:
	var c := _shirt().darkened(0.3 if far else 0.0)
	var hem := shoulder.lerp(elbow, 0.62)
	var n := (elbow - shoulder).normalized().orthogonal() * 4.5
	Shape.circle(_c, shoulder, 6.5, INK)
	_c.draw_line(shoulder, hem, INK, 11.0)
	Shape.circle(_c, shoulder, 5.2, c)
	_c.draw_line(shoulder, hem - (elbow - shoulder).normalized() * 0.8, c, 9.0)
	_c.draw_line(hem - n, hem + n, c.lightened(0.22), 1.1)
	var d := (elbow - shoulder).normalized()
	_fill([shoulder - d * 4, shoulder - n, hem - n, shoulder - n * 0.5], c.lightened(0.18), 0.0)
	_fill([hem - n * 0.8, elbow - n * 0.7, elbow + n * 0.4, elbow - d * 2.2], Color("bb8074").darkened(0.2 if far else 0.0), 0.0)


func _cloth(lower: bool) -> Color:
	if look.has("gi") or look.has("tee"):
		return _linen()
	if look.has("trousers"):
		return Color(look.trousers).lightened(0.05 if lower else 0.0)
	if look.has("coat"):
		return _navy().darkened(0.22 if lower else 0.16)
	if look.has("stalker"):
		return _linen()
	return Color(look.dark).lightened(0.12 if lower else 0.0)


## Two black bands above the elbow, two at the wrist, and black nails on open fingers.
func _marked_arm(s: String, shoulder: Vector2, elbow: Vector2, hand: Vector2) -> void:
	var black := Color("1a161e")
	var n := (elbow - shoulder).normalized().orthogonal() * 2.9
	var m := (hand - elbow).normalized().orthogonal() * 2.4
	for u in [0.42, 0.68]:
		_c.draw_line(shoulder.lerp(elbow, u) - n, shoulder.lerp(elbow, u) + n, black, 1.5)
	for u in [0.3, 0.56] if praying else [0.5, 0.7]:
		_c.draw_line(elbow.lerp(hand, u) - m, elbow.lerp(hand, u) + m, black, 2.0 if praying else 1.3)
	_c.draw_arc(shoulder, 2.0, 0.4, 4.2, 8, black, 1.2)
	if s == "r" and fingers or praying:
		return
	var d := (hand - elbow).normalized()
	var skin := Color(look.skin)
	for i in 3:
		var a := d.rotated((i - 1) * 0.45)
		_c.draw_line(hand + a * 3.0, hand + a * 7.2, INK, 3.4)
		_c.draw_line(hand + a * 3.0, hand + a * 6.0, skin, 1.7)
		_c.draw_line(hand + a * 6.0, hand + a * 7.2, black, 1.5)


## Lit runes on the upper arm, a white gauntlet edged with gold round a blue crystal, fur on the shoulder.
func _gauntlet(shoulder: Vector2, elbow: Vector2, hand: Vector2, far: bool) -> void:
	var dim := 0.18 if far else 0.0
	_c.draw_line(shoulder.lerp(elbow, 0.55) - Vector2(1.2, 0), shoulder.lerp(elbow, 0.85) + Vector2(0.8, 0), Color("6cc4ff"), 1.2)
	var d := (hand - elbow).normalized()
	var n := d.orthogonal()
	if n.x * flip < 0.0:
		n = -n
	var top: Vector2 = elbow - d * 2.4
	var end: Vector2 = elbow.lerp(hand, 0.8)
	Shape.circle(_c, hand, 4.4, INK)
	Shape.circle(_c, hand, 3.1, Color(look.skin).darkened(dim))
	_c.draw_line(end, hand - d * 0.6, Color("2b2a33"), 5.0)
	_fill([top - n * 5.4, top + n * 3.4, top + n * 7.2 - d * 3.0, end + n * 4.6, end - n * 4.0], Color("e8e8ee").darkened(dim), 1.4)
	_fill([top + n * 1.0, top + n * 6.6 - d * 2.4, end + n * 3.8 - d * 1.4, end + n * 0.4 - d * 3.0], Color("3f86d8").darkened(dim), 0.0)
	_c.draw_line(top + n * 5.4 - d * 1.0, end + n * 2.6 - d * 2.0, Color("a4dcff"), 1.1)
	_c.draw_line(top + n * 0.8, end + n * 0.2 - d * 2.0, Color(look.trim).darkened(dim), 1.2)
	_c.draw_line(end - n * 3.6, end + n * 4.2, Color(look.trim).darkened(dim), 1.5)
	_c.draw_line(top - n * 3.4 + d * 3.0, top - n * 0.6 + d * 4.4, Color("4a4854"), 1.2)
	_fur(shoulder + Vector2(0, -1.6), 6.6, Color("3a3742").darkened(dim))


func _arm(s: String, shoulder: Vector2, far: bool) -> void:
	var lv: int = level["arm_" + s]
	var sleeve := tint.darkened(0.3 if far else 0.05)
	if look.has("coat"):
		sleeve = _navy().darkened(0.25) if far else _navy().lightened(0.05)
	if look.has("hunter"):
		sleeve = _hood_blue().darkened(0.25 if far else 0.0)
	if look.has("gi") or look.has("outcast") or look.has("tee") or look.has("stalker"):  # bare arms
		sleeve = Color(look.skin).darkened(0.18 if far else 0.0)
	if lv == 3:
		var cut: Vector2 = shoulder + _dir(now["u" + s]) * 4.0
		_bone(shoulder, cut, 6.0, _shirt() if look.has("tee") or look.has("stalker") else sleeve)
		_stump(cut)
		return
	var long: float = ARM * sprout.get("arm_" + s, 1.0)
	var elbow: Vector2 = shoulder + _dir(now["u" + s]) * long
	var hand: Vector2 = elbow + _dir(now["f" + s]) * long
	if shine > 0.0 and bare:
		Shape.circle(_c, hand, 9.0, Color(Chains.SOUL[1] if look.has("chains") else Color("ff4050") if s == "r" else Color("4080ff"), shine))
	if s == "r" and not hands_full and not bare and not shouldered:
		_weapon(hand, now.wp)
	elif s == "l" and look.weapon == "daggers" and not hands_full and not bare:
		Shade.dagger(_c, hand, _dir(now.fl + (34.0 if doll == null else 0.0)), shine * 0.6)
	_bone(shoulder, elbow, 7.6 if look.has("gozo") else 8.0 if look.has("stalker") else 6.0, sleeve)
	if look.has("coat"):
		_coat_sleeve(s, shoulder, elbow, hand, sleeve, far)
	elif look.has("gozo"):
		var d := (hand - elbow).normalized()
		var n := d.orthogonal()
		var muscle := elbow.lerp(hand, 0.34)
		_fill([elbow - n * 3, muscle - n * 3.7, hand - n * 2, hand + n * 2, muscle + n * 3.7, elbow + n * 3], sleeve, 1.2)
		_fill([elbow + n * 2.8, muscle + n * 3.7, hand + n * 2, muscle + n], Color("bb8074").darkened(0.2 if far else 0.0), 0.0)
		_short_sleeve(shoulder, elbow, far)
		_gozo_hand(hand, d, sleeve, rekindling and s == ("r" if level.arm_l == 3 else "l"))
	else:
		var skin := Color(look.skin).darkened(0.2 if far else 0.0)
		_bone(elbow, hand, 6.2 if look.has("stalker") else 5.0, skin)
		if look.has("stalker"):  # a heavy forearm out of a tight short sleeve
			var n := (hand - elbow).orthogonal().normalized()
			_fill([elbow - n * 3.2, elbow.lerp(hand, 0.34) - n * 4.3, hand - n * 2.4, hand + n * 2.4, elbow.lerp(hand, 0.34) + n * 4.3, elbow + n * 3.2], skin, 1.2)
			_c.draw_line(elbow.lerp(hand, 0.12) - n * 1.6, elbow.lerp(hand, 0.7) - n * 0.6, skin.lightened(0.14), 1.6)
			_c.draw_line(elbow.lerp(hand, 0.2) + n * 2.2, elbow.lerp(hand, 0.75) + n * 1.2, skin.darkened(0.2), 1.0)
			_short_sleeve(shoulder, elbow, far)
		if look.has("hunter"):  # the sleeve pushed up in folds
			_bone(elbow, elbow.lerp(hand, 0.24), 6.4, sleeve)
			var fold := (hand - elbow).orthogonal().normalized() * 3.4
			for k in [0.06, 0.34]:
				_c.draw_line(elbow.lerp(hand, k) - fold, elbow.lerp(hand, k) + fold, sleeve.darkened(0.4), 1.1)
		var d := (hand - elbow).normalized()  # a fist, wider than the wrist
		Shape.circle(_c, hand + d, 5.2, INK)
		Shape.circle(_c, hand + d, 3.8, skin)
		_c.draw_line(hand + d * 2.4 - d.orthogonal() * 2.4, hand + d * 2.4 + d.orthogonal() * 2.4, skin.darkened(0.35), 0.9)
	if look.has("ring") and s == "l":
		var along := (hand - elbow).normalized()
		_c.draw_line(hand + along * 2.0 - along.orthogonal() * 2.0, hand + along * 2.0 + along.orthogonal() * 2.0, Color(look.trim), 1.6)
	hands[s] = _spun() * hand - FEET
	if look.has("gi"):
		_marked_arm(s, shoulder, elbow, hand)
	if look.has("outcast"):
		_gauntlet(shoulder, elbow, hand, far)
	if look.has("chains"):  # what is left of the chain
		if not chain_out:
			var p := hand
			for i in 5:
				var q := p + Vector2(-sway * 0.045 * flip * (i + 1) * 0.5 + sin(tick_at * 0.09 + i * 0.7) * 0.9, 5.2)
				if doll != null:  # it lies where the arm points
					q = p + (hand - elbow).normalized() * 5.2
				q.y = minf(q.y, FEET.y + 1.0) if stage_y else q.y
				_c.draw_line(p, q, INK, 6.0)
				_c.draw_line(p, q, Color(look.trim).darkened(0.25 * (i % 2)), 3.4 if i % 2 == 0 else 2.0)
				p = q
	_wound(elbow, hand, lv)
	if s == "r" and fingers:
		_two_fingers(hand)
	if praying:
		if s == "r":
			_palms((hand + joined) / 2.0 + Vector2(0, 1) if joined != Vector2.ZERO else hand)
		joined = hand if s == "l" else Vector2.ZERO
	if s == "l" and look.get("shield", false) and not hide_shield and not bare:
		_shield(hand)
	if s == ("r" if level.arm_l == 3 else "l"):
		hold_at = hand - FEET
	if not rekindling and glow.a > 0.0 and s == ("r" if level.arm_l == 3 else "l"):
		Shape.circle(_c, hand, 8.0 * glow.a, Color(glow, 0.5))
		Shape.circle(_c, hand, 5.0 * glow.a, Color.WHITE)


func _gozo_hand(hand: Vector2, d: Vector2, skin: Color, lit: bool) -> void:
	if lit:
		_kindled_hand(hand, d, skin)
		return
	var n := d.orthogonal()
	var palm := hand + d
	var shade := skin.darkened(0.27)
	_fill([hand - d * 2 - n * 2, palm - n * 3.4, palm + d * 3 - n * 2.6, palm + d * 3.5 + n * 2, palm + n * 3.5, hand - d * 2 + n * 2], skin, 1.0)
	_c.draw_line(palm - n * 2.8, palm + d * 1.4 + n, shade, 1.2)
	_c.draw_line(palm + d * 2, palm + d * 3.4, shade, 0.9)


func _kindled_hand(hand: Vector2, d: Vector2, skin: Color) -> void:
	var n := d.orthogonal()
	var palm := hand + d * 2
	var aqua := Color("a0faff")
	for i in 5:
		Shape.circle(_c, palm, 13 - i * 2, Color(0.1, 0.87, 1, 0.055 + i * 0.024))
	for q in [[-7, 3, 9], [-6, -8, 6], [2, -11, 5], [8, -2, 11], [6, 5, 5]]:
		var wave := sin(tick_at * 0.24 + q[0])
		var base := palm + Vector2(q[0] * flip, q[1])
		var mid := base + Vector2(wave * 1.3, -q[2] * 0.45)
		var tip := base + Vector2(-wave * 2, -q[2] + wave)
		var edge := mid - Vector2(1.5, 0)
		_fill([base, edge, tip, mid + Vector2(1.5, -1), base + Vector2(1, -1)], aqua, 0.0)
		_c.draw_line(base, edge, Color("164363"), 0.8)
		_c.draw_line(tip, tip.lerp(edge, 0.42), Color("164363"), 0.7)
		_c.draw_line(base, mid, Color.WHITE, 1.0)
	var light := skin.lerp(aqua, 0.55)
	for outline in [true, false]:
		var col := Color("174059") if outline else light
		for i in 4:
			var length: float = [7, 8.4, 7.6, 5.6][i]
			var tip := palm + d * length + n * (i - 1.5) * 2.8
			_c.draw_line(palm + n * (i - 1.5) * 1.7, tip + d * (0.8 if outline else 0.0), col, 2.9 if outline else 1.5)
		_c.draw_line(hand, palm + n * 5.2 + d * 1.5, col, 3.4 if outline else 1.9)
		_fill([hand - n * 2 - d, palm - n * 3 + d * 2, palm + n * 3 + d * 2, hand + n * 2 - d], col, 0.8 if outline else 0.0)


## A sleeve down to the wrist with its folds, then a bare hand.
func _coat_sleeve(s: String, shoulder: Vector2, elbow: Vector2, hand: Vector2, sleeve: Color, far: bool) -> void:
	var wrist: Vector2 = elbow.lerp(hand, 0.78)
	var n := (hand - elbow).orthogonal().normalized()
	var u := (elbow - shoulder).normalized().orthogonal()
	var violet := Color(look.get("accent", "8469ad")).darkened(0.35 if far else 0.0)
	Shape.circle(_c, shoulder, 5.7, INK)
	Shape.circle(_c, shoulder, 4.6, sleeve)
	_fill([shoulder - u * 4, shoulder - u, elbow - u * 3.6], violet, 0.0)
	_gozo_hand(hand, (hand - elbow).normalized(), Color(look.skin).darkened(0.15 if far else 0.0), false)
	_fill([elbow - n * 4, wrist - n * 3.6, wrist + n * 3.6, elbow + n * 4], sleeve, 1.2)
	Shape.circle(_c, elbow, 3.8, sleeve)
	_fill([elbow - n * 4, elbow.lerp(wrist, 0.5) - n * 3.6, elbow.lerp(wrist, 0.22) + n * 2], violet, 0.0)
	_c.draw_line(wrist - n * 3.4, wrist + n * 3.4, violet, 1.4)
	if s == "l" and only == "" and absf(now.ul - 52.0) < 6.0 and absf(now.fl - 158.0) < 6.0:
		_two_fingers(hand)


## Two long fingers of each hand meet in a tall narrow peak, the others lie folded between the palms.
func _palms(at: Vector2) -> void:
	var skin := Color(look.skin)
	var put := func(q: Array) -> Array:
		return q.map(func(v): return at + Vector2(v[0] * flip, v[1]) * 0.82)
	var near := skin.lightened(0.1)
	var far := skin.darkened(0.1)
	var line := skin.darkened(0.42)
	_fill(put.call([[2.0, -3], [7.4, -4], [3.0, -17.4], [0.6, -17]]), far, 1.3)
	_fill(put.call([[1.0, -4], [6.0, -6], [10.6, -1], [10.4, 4.4], [5.0, 6.4], [0.8, 3]]), far, 1.3)
	_fill(put.call([[-7.4, -3], [-1.8, -4], [0.6, -17], [-1.6, -17.6]]), near, 1.3)
	_fill(put.call([[-7.6, -4], [-1.4, -5], [0.8, 0], [0.2, 5.4], [-4.0, 8.0], [-9.4, 4.6]]), near, 1.3)
	for q in [[[-4.6, -4], [-0.8, -14.6]], [[4.8, -5], [2.0, -14.4]], [[-6.6, 3.4], [-3.0, 0.6]]]:  # between the fingers, and a palm line
		var on: Array = put.call(q)
		_c.draw_line(on[0], on[1], line, 0.9)
	for q in [[-1.6, -2.2, near], [2.2, -2.0, far], [2.8, 1.2, far]]:  # folded fingers
		var knuckle: Vector2 = put.call([[q[0], q[1]]])[0]
		_c.draw_line(knuckle + Vector2(0, -1), knuckle + Vector2(0, 1.4), INK, 3.7)
		_c.draw_line(knuckle + Vector2(0, -0.8), knuckle + Vector2(0, 1.2), q[2], 2.1)
	for x in [-0.6, 1.7]:
		var tip: Vector2 = put.call([[x, -16.6]])[0]
		_c.draw_line(tip, tip + Vector2(0, 1.8), Color("1a161e"), 1.3)


## Raised index and middle fingers, the rest folded.
func _two_fingers(hand: Vector2) -> void:
	var skin := Color(look.skin)
	var up := hand + Vector2(0, -3)
	for pass_no in 2:
		for i in 2:
			var from := up + Vector2((i * 3.4 - 1.7) * flip, 0)
			var to := up + Vector2((1.3 - i * 2.2) * flip, -12.0 + i)
			if look.has("gozo") and only == "" and not fingers:
				to.x = up.x + (i * 4.8 - 2.4) * flip
			_c.draw_line(from, to + Vector2(0, -1.5 if pass_no == 0 else 0.0), INK if pass_no == 0 else skin.lightened(0.18 - i * 0.12).darkened(0.1 * i if look.has("gozo") else 0.0), (4.4 if look.has("gozo") else 5.5) if pass_no == 0 else 2.6)
	Shape.circle(_c, hand, 5.0, INK)
	Shape.circle(_c, hand, 3.6, skin)
	for i in 2:
		_c.draw_line(hand + Vector2(-1.5 * flip, 0.2 + i * 1.8), hand + Vector2(3.0 * flip, 0.2 + i * 1.8), INK, 0.8)


func _wound(a: Vector2, b: Vector2, lv: int) -> void:
	if lv == 1:
		_c.draw_line(a.lerp(b, 0.3) + Vector2(-2, -1), a.lerp(b, 0.5) + Vector2(2, 1), BLOOD, 2.0)
	elif lv == 2:  # the break: swollen joint, splint and bandage
		var n := (b - a).orthogonal().normalized()
		Shape.circle(_c, a, 5.5, INK)
		Shape.circle(_c, a, 4.0, BLOOD)
		_c.draw_line(a.lerp(b, 0.1) + n * 4, b + n * 4, INK, 4.0)
		_c.draw_line(a.lerp(b, 0.1) + n * 4, b + n * 4, Color("c08048"), 2.0)
		for u in [0.35, 0.7]:
			_c.draw_line(a.lerp(b, u) - n * 4, a.lerp(b, u) + n * 5, WRAP, 3.0)


func _stump(p: Vector2) -> void:
	Shape.circle(_c, p, 6.5, INK)
	Shape.circle(_c, p, 5.0, WRAP)
	Shape.circle(_c, p, 3.5, BLOOD)
	_c.draw_line(p + Vector2(-3, 1), p + Vector2(2, -2), Color("ff9078"), 1.5)


## Half of a coated body, from its whole end to the clean cut.
func _trunk(from: Vector2, cut: Vector2, wide: float, narrow: float) -> void:
	var d := (cut - from).normalized()
	var n := d.orthogonal()
	var w: float = look.wide * 1.08
	var c := _navy() if look.has("coat") else _shirt()
	if n.x * flip < 0.0:
		n = -n  # n points to his front
	_fill([from - n * w * wide, from + n * w * wide, cut + n * w * narrow, cut - n * w * narrow], c)
	_fill([from - n * w * wide, from - n * w * wide * 0.4, cut - n * w * narrow * 0.4, cut - n * w * narrow], c.darkened(0.28), 0.0)
	_c.draw_line(from + n * w * 0.7, cut + n * w * 0.62, c.lightened(0.2), 1.3)
	if look.has("tee") and only == "bottom":  # the cloth round the waist stays with the legs
		_c.draw_line(from.lerp(cut, 0.35) - n * w * 0.98, from.lerp(cut, 0.35) + n * w * 0.98, INK, 8.0)
		_c.draw_line(from.lerp(cut, 0.35) - n * w * 0.92, from.lerp(cut, 0.35) + n * w * 0.92, _sash(), 5.6)
	for ring in [[1.0, 3.6, INK], [0.86, 2.7, BLOOD], [0.5, 1.5, Color("ff9078")]]:  # the cut face, seen at a slant
		var pts := []
		for i in 14:
			var v := Vector2.from_angle(i * TAU / 14.0)
			pts.append(cut + n * v.x * w * narrow * ring[0] + d * v.y * ring[1])
		_fill(pts, ring[2], 0.0)
	Shape.circle(_c, cut, 1.7, WRAP)


func _torso(root: Vector2, neck: Vector2, up: Vector2) -> void:
	var n := Vector2(1, 0) if absf(up.y) > 0.5 else Vector2(0, 1)
	if look.has("gozo"):
		n = -up.orthogonal()
	var w: float = look.wide * 1.08
	var chest: Vector2 = neck + up * 1.0
	if look.has("coat"):
		_coat(root, chest, up, n, w)
	elif look.has("tee") or look.has("stalker"):
		_tee(root, chest, up, n, w)
	elif look.has("gi"):
		_gi(root, chest, up, n, w)
	elif look.has("outcast"):
		_bare_chest(root, chest, up, n, w)
	elif look.has("hunter"):
		_open_coat(root, chest, up, n, w)
	elif look.get("robe", false):
		var low: Vector2 = root - up * 13.0
		_fill([chest - n * w, chest + n * w, root + n * w * 0.8, low + n * (w + 4) - Vector2(sway * 0.08 * flip, 0), low - n * (w + 4) - Vector2(sway * 0.12 * flip, 0), root - n * w * 0.8], tint)
		_c.draw_line(low - n * (w + 2), low + n * (w + 2), Color(look.trim), 2.0)
	else:
		_fill([chest - n * w, chest + n * w, root + n * w * 0.7, root - up * 4 + n * w * 0.8, root - up * 4 - n * w * 0.8, root - n * w * 0.7], tint)
	if not (look.has("coat") or look.has("gi") or look.has("outcast") or look.has("tee") or look.has("hunter") or look.has("stalker")):  # an open collar, a belt and a buckle
		_c.draw_line(chest + n * (w - 2) * signf(flip + 0.01) * -1.0, root - n * (w * 0.6) * signf(flip + 0.01), tint.darkened(0.25), 3.0)
		_c.draw_line(root - n * w * 0.7, root + n * w * 0.7, Color(look.trim), 3.0)
		var mid := Vector2(flip * 1.4, 0)
		_fill([chest - n * 4.0 + mid + up, chest + n * 4.0 + mid + up, chest - up * 7.5 + mid], Color(look.skin).darkened(0.12), 0.9)
		_c.draw_line(chest - up * 8 + mid, root + up * 3 + mid, tint.darkened(0.35), 1.1)
		_fill([root - n * 2.4 + mid + up * 2.2, root + n * 2.4 + mid + up * 2.2, root + n * 2.4 + mid - up * 2.2, root - n * 2.4 + mid - up * 2.2], Color(look.trim).lightened(0.3), 0.9)
	if level.torso >= 1:
		_c.draw_line(root + up * 14 - n * 4, root + up * 9 + n * 4, BLOOD, 2.0)
	if level.torso == 2:
		for u in [0.3, 0.55, 0.8]:
			_c.draw_line(root + up * BODY * u - n * w * 0.85, root + up * (BODY * u + 3) + n * w * 0.85, WRAP, 3.0)


## A close black shirt with a round neck, wide grey trousers, a dark cloth tied in a bow at the waist.
func _tee(root: Vector2, chest: Vector2, up: Vector2, n: Vector2, w: float) -> void:
	var c := _shirt()
	var out := 1.0 if flip >= 0 else -1.0
	var grey := _linen()
	var sash := _sash()
	var waist: Vector2 = root + up * 4.6
	var skin := Color(look.skin)
	_c.draw_line(chest - up, chest + up * 7.0, INK, 8.6)
	_c.draw_line(chest - up, chest + up * 7.0, skin.darkened(0.14), 5.8)
	_fill([waist - n * 7.6, waist + n * 7.6, root + n * 9, root - up * 4.6, root - n * 9], grey, 0.0)
	_fill([chest - n * w * 0.55 + up * 1.2, chest + n * w * 0.55 + up * 1.2, chest + n * w - up * 1.6, waist + n * w * 0.8, waist - n * w * 0.8, chest - n * w - up * 1.6], c)
	var across := n * out
	var sternum := chest + across * 2
	var lit := c.lightened(0.15)
	_fill([chest - n * 4 + up, chest + n * 4 + up, sternum - up * 1.6, chest - n * 2 - up], skin.darkened(0.2), 0.0)
	for side in [-1.0, 1.0]:
		var edge: Vector2 = across * side
		var width := 5.8 if side > 0 else 9.4
		_fill([sternum + edge * 0.6 - up * 3, sternum + edge * width - up * 1.8, sternum + edge * (width - 0.8) - up * 7, sternum + edge * 3 - up * 8.8, sternum + edge * 0.5 - up * 7.5], lit, 0.0)
		for row in 2:
			var ab := sternum - up * (9.6 + row * 3.5)
			_fill([ab + edge * 0.5, ab + edge * 4, ab + edge * 3 - up * 2.4, ab + edge * 0.5 - up * 3], c.lightened(0.1), 0.0)
	_c.draw_line(waist - n * w * 0.88, waist + n * w * 0.88, INK, 7.4)
	_c.draw_line(waist - n * w * 0.82, waist + n * w * 0.82, sash, 5.2)
	_c.draw_line(waist - n * w * 0.8 + up * 0.6, waist + n * w * 0.8 + up * 0.2, sash.darkened(0.35), 0.9)
	var knot: Vector2 = waist + n * out * 2.6
	var blow := Vector2(-clampf(sway, -30.0, 60.0) * 0.08 * flip, sin(tick_at * 0.1) * 0.6)
	for side in [-1.0, 1.0]:
		_fill([knot, knot - up * 7.0 + n * side * 1.4 + blow, knot - up * 8.6 + n * side * 4.0 + blow, knot + n * side * 1.8], sash.darkened(0.1), 0.9)
		_fill([knot, knot + n * side * 5.8 + up * 2.6 + blow * 0.4, knot + n * side * 6.6 - up * 1.6 + blow * 0.4], sash.lightened(0.1), 0.9)
	Shape.circle(_c, knot, 2.2, INK)
	Shape.circle(_c, knot, 1.4, sash.lightened(0.18))


## A sleeveless wrapped jacket over black, tied with a black belt whose ends hang free.
func _gi(root: Vector2, chest: Vector2, up: Vector2, n: Vector2, w: float) -> void:
	var c := _linen()
	var black := Color(look.dark)
	var out := 1.0 if flip >= 0 else -1.0
	var mid := Vector2(flip * 1.4, 0)
	var belt: Vector2 = root + up * 4.0
	_fill([belt - n * w * 0.8, belt + n * w * 0.8, root - up * 4.4 + n * w * 0.98, root - up * 4.4 - n * w * 0.98], c, 1.8)
	_fill([chest - n * w, chest + n * w, belt + n * w * 0.8, belt - n * w * 0.8], c)
	_fill([chest - n * out * w, chest - n * out * w * 0.6, belt - n * out * w * 0.5, belt - n * out * w * 0.8], c.darkened(0.16), 0.0)
	_fill([chest - n * 4.2 + mid + up, chest + n * 4.2 + mid + up, chest - up * 7.5 + mid], black, 0.8)
	_c.draw_line(chest - n * out * 4.8 + mid + up, belt + n * out * w * 0.42, c.darkened(0.32), 1.1)
	_c.draw_line(chest + n * out * 4.8 + mid + up, belt - n * out * w * 0.3 + up * 1.5, c.darkened(0.32), 1.1)
	_c.draw_line(chest + n * out * 6.6 + mid * 0.4, belt - n * out * w * 0.02 + up * 1.5, c.darkened(0.18), 0.9)
	_c.draw_line(belt - n * w * 0.86, belt + n * w * 0.86, black, 3.6)
	var knot: Vector2 = belt - n * out * 2.0
	var blow := Vector2(-clampf(sway, -30.0, 60.0) * 0.1 * flip, sin(tick_at * 0.1) * 0.6)
	_c.draw_polyline(PackedVector2Array([knot, knot - up * 5.5 + n * out * 1.6 + blow * 0.5, knot - up * 11.0 + n * out * 3.0 + blow]), black, 2.6)
	_c.draw_polyline(PackedVector2Array([knot, knot - up * 4.5 - n * out * 1.8 + blow * 0.6, knot - up * 8.5 - n * out * 2.4 + blow * 1.2]), black, 2.2)
	Shape.circle(_c, knot, 2.4, black)
	Shape.circle(_c, knot, 1.0, Color("4a4454"))


## The grey coat behind him, slit into two long tails.
func _tails(neck: Vector2, root: Vector2) -> void:
	var c := Color("86838a").lerp(tint, 0.0 if tint.g > tint.r else 0.3).darkened(0.15)
	var blow := clampf(sway, -20.0, 60.0) * flip
	for side in [-1.0, 1.0]:
		var low: Vector2 = root + Vector2(side * 10.5 - blow * 0.28, 21.0 - absf(blow) * 0.12 + sin(tick_at * 0.09 + side) * 0.8)
		_fill([neck + Vector2(side * 2.0, 2), neck + Vector2(side * 9.0, 2), root + Vector2(side * 10.0, 0), low + Vector2(side * 2.6, -2.0), low, low + Vector2(-side * 3.0, -3.0), low + Vector2(-side * 5.6, -0.6), root + Vector2(side * 2.0, 0)], c, 1.6)
		_c.draw_line(root + Vector2(side * 8.0, 0), low + Vector2(side * 0.6, -3.0), c.darkened(0.3), 1.1)


## Navy, or shifted by the fighter's own colour in a mirror match.
func _hood_blue() -> Color:
	return Color("2b3563").lerp(tint, 0.0 if tint.b > tint.r else 0.4)


## The back of a coat down to the calves; one side always catches more wind.
func _long_tails(neck: Vector2, root: Vector2) -> void:
	var c := _hood_blue().darkened(0.38)
	var blow := clampf(sway, -20.0, 60.0) * flip
	var air := sin(tick_at * 0.08) * 1.2
	var back := -signf(flip + 0.01)
	var low := root + Vector2(-blow * 0.34, 21.0 - absf(blow) * 0.14)
	_fill([neck + Vector2(-8, 2), neck + Vector2(8, 2), root + Vector2(9, 0), low + Vector2(9 + (7.0 + air if back > 0 else 0.0), -1), low + Vector2(4, 1.6), low + Vector2(0, -3), low + Vector2(-4, 1.6), low + Vector2(-9 - (7.0 + air if back < 0 else 0.0), -1), root + Vector2(-9, 0)], c, 1.6)


## A white shirt under a long coat left open; the fronts hang past the hips.
func _open_coat(root: Vector2, chest: Vector2, up: Vector2, n: Vector2, w: float) -> void:
	var c := _hood_blue()
	var white := Color("f2f3f7")
	var mid := Vector2(flip * 1.4, 0)
	_fill([root + n * w * 0.74 + up * 3, root + n * w * 0.78 - up * 4.4, root - n * w * 0.78 - up * 4.4, root - n * w * 0.74 + up * 3], Color(look.dark), 1.4)
	_fill([chest - n * w * 0.8, chest + n * w * 0.8, root + n * w * 0.74 - up * 0.6, root - n * w * 0.74 - up * 0.6], white, 1.4)
	_fill([chest - n * 3.4 + mid + up, chest + n * 3.4 + mid + up, chest - up * 2.6 + mid], Color(look.skin).darkened(0.12), 0.8)
	for k in [[14.0, -3.0, 1.5], [8.5, 0.5, 4.0], [4.0, -4.0, 1.0]]:  # creases
		_c.draw_line(root + up * k[0] + n * k[1], root + up * (k[0] - 1.6) + n * k[2], Color("b9bfd0"), 1.1)
	var blow := Vector2(-clampf(sway, -30.0, 60.0) * 0.1 * flip, 0)
	for side in [-1.0, 1.0]:
		var edge := [chest + n * side * w * 0.42 + up * 1.4, chest + n * side * (w + 0.8), root + n * side * (w + 0.8), root + n * side * (w + 2.0) - up * 14.0 + blow, root + n * side * w * 0.66 - up * 13.0 + blow, root + n * side * w * 0.56 + up * 5.0]
		_fill(edge, c if side * flip > 0.0 else c.darkened(0.16), 1.4)
		_c.draw_line(edge[0] - up * 3.0 + n * side * 0.8, edge[4] + n * side * 0.8 + up * 2.0, c.lightened(0.2), 1.0)


## Bare and scarred under the open coat, a broad belt with a silver knot.
func _bare_chest(root: Vector2, chest: Vector2, up: Vector2, n: Vector2, w: float) -> void:
	var skin := Color(look.skin)
	var line := skin.darkened(0.32)
	var mid := Vector2(flip * 1.4, 0)
	_fill([chest - n * w, chest + n * w, root + n * w * 0.72 + up * 2, root + n * w * 0.74 - up * 4, root - n * w * 0.74 - up * 4, root - n * w * 0.72 + up * 2], skin)
	_c.draw_line(chest - up * 3 + mid, root + up * 5 + mid, line, 1.1)
	for side in [-1.0, 1.0]:
		_c.draw_polyline(PackedVector2Array([chest - up * 8.0 + mid + n * side * 0.8, chest - up * 8.6 + mid + n * side * 3.4, chest - up * 6.6 + mid + n * side * 5.4]), line, 1.1)
	for k in [9.4, 6.4]:
		_c.draw_line(root + up * k + mid - n * 2.8, root + up * k + mid + n * 2.8, line, 0.9)
	var c := Color("86838a").lerp(tint, 0.0 if tint.g > tint.r else 0.3)
	for side in [-1.0, 1.0]:  # the open edges of the coat
		_fill([chest + n * side * w * 0.62, chest + n * side * (w + 0.6), root + n * side * (w * 0.98) + up * 1, root + n * side * w * 0.9 - up * 5, root + n * side * w * 0.6 - up * 4, root + n * side * w * 0.66 + up * 6], c, 1.1)
	_c.draw_line(root - n * w * 0.8 + up * 1.2, root + n * w * 0.8 + up * 1.2, INK, 6.0)
	_c.draw_line(root - n * w * 0.74 + up * 1.2, root + n * w * 0.74 + up * 1.2, Color("38343c"), 4.0)
	_fill([root + mid + up * 4.0, root + mid + n * 3.2 + up * 1.2, root + mid - up * 1.6, root + mid - n * 3.2 + up * 1.2], Color("c4c8d0"), 0.9)
	Shape.circle(_c, root + mid + up * 1.2, 0.9, INK)


## A straight coat to the hips: covered buttons down the front, a slanted pocket, light on the chest side.
func _coat(root: Vector2, chest: Vector2, up: Vector2, n: Vector2, w: float) -> void:
	var c := _navy()
	var out := 1.0 if flip >= 0 else -1.0
	var drag := Vector2(-sway * 0.05 * flip, 0)
	var hem: Vector2 = root - up * 1.5 + drag
	_fill([chest - n * w * 0.7 + up * 1.5, chest + n * w * 0.7 + up * 1.5, chest + n * w - up * 2, root + n * w * 0.82 + up * 3, hem + n * w * 0.98, hem - n * w * 0.98, root - n * w * 0.82 + up * 3, chest - n * w - up * 2], c)
	_fill([chest - n * out * w - up * 2, chest - n * out * w * 0.62, hem - n * out * w * 0.58, hem - n * out * w * 0.98, root - n * out * w * 0.82 + up * 3], c.darkened(0.28), 0.0)
	var across := n * out
	var front := across * 2
	var violet := Color(look.get("accent", "856bb2"))
	for side in [-1.0, 1.0]:
		var edge: Vector2 = across * side
		_fill([chest + edge * w - up * 2, chest + edge * 5, chest + front - up * 5, chest + front - up * 7], violet, 0.0)
	_c.draw_line(chest + front, hem + front, c.darkened(0.55), 1.6)
	_fill([chest + front - up * 4, chest + front + across * 2 - up * 4, root + front + up * 6], violet, 0.0)
	_fill([root - across * 7 + up * 10, root - across * 4 + up * 5, root + front + up * 3], violet, 0.0)
	_c.draw_line(root + up * 3 - n * out * w * 0.1, root - up * 1.5 - n * out * w * 0.42, c.darkened(0.55), 1.3)
	_c.draw_line(hem - n * w * 0.9 + up * 1.4, hem + n * w * 0.9 + up * 1.4, c.lightened(0.1), 0.9)
	_c.draw_line(root + up * 7 + front, root + up * 9 - n * out * w * 0.3, c.darkened(0.35), 0.9)


## Gozo's head.
func _blindfold(put: Callable, front: Callable) -> void:
	var skin := Color(look.skin)
	var hair := Color("fcfcff")
	var shade := Color("b2b8d6")
	var wave := sin(tick_at * 0.08) * 0.5 + clampf(sway, -20.0, 40.0) * 0.05
	_fill([front.call(-8, -6), front.call(7.6, -6), front.call(7.6, 2), front.call(5.2, 7), front.call(0.6, 10), front.call(-4.6, 7.4), front.call(-8, 2)], skin, 1.0)
	_fill([put.call(-5.6, -2), put.call(-2.6, 0), put.call(-1.4, 7), put.call(0.5, 9.4), put.call(-2.6, 7.6), put.call(-5.4, 2)], skin.darkened(0.16), 0.0)
	_c.draw_line(front.call(0.6 * flip, 2.2), front.call(1.5 * flip, 3.7), skin.darkened(0.4), 1.0)
	if mood != "thrill" and not rekindling:
		_c.draw_polyline(PackedVector2Array([front.call(-2.6, 5.6), front.call(0.2, 6.5), front.call(3.2, 5.2)]), Color("8e4a48"), 1.1)
	# A windswept crown above the wrap, loose and swept back when freed.
	var tips := [[-8, 2], [-13, -3], [-10, -4], [-16, -9], [-11, -8], [-16, -15], [-9, -12], [-12, -19], [-6, -15], [-7, -22], [-3, -16], [0, -24], [2, -17], [7, -23], [6, -15], [12, -20], [9, -12], [15, -15], [11, -9], [15, -9], [8, -3]]
	if look.has("tee"):
		tips = [[-7, 1], [-12, 0], [-10, -3], [-15, -4], [-11, -6], [-14, -10], [-9, -9], [-12, -15], [-6, -13], [-6, -18], [-2, -14], [2, -19], [3, -14], [9, -17], [7, -13], [14, -12], [10, -10], [15, -6], [10, -7], [12, 0], [7, -4]]
	var crown := []
	for i in tips.size():
		crown.append(put.call(tips[i][0] - (wave if i % 2 else 0.0), tips[i][1]))
	crown.append(put.call(-4, -5))
	_fill(crown, shade, 1.1)
	for i in range(1, tips.size(), 2):
		var base: Vector2 = crown[i - 1].lerp(crown[i + 1], 0.55)
		var root := base.lerp(put.call(2, -5), 0.72 if i % 4 == 1 else 0.48)
		_fill([crown[i - 1], crown[i], crown[i + 1], root], hair, 0.0)
	_fill([put.call(-9, -9), put.call(-3, -14), put.call(5, -14), put.call(9, -10), put.call(3, -7), put.call(0, -11), put.call(-1, -7)], hair, 0.0)
	# Break up the lavender roots with fine, overlapping white locks.
	for i in range(3, tips.size() - 2, 2):
		var stem := Vector2(crown[i]).lerp(put.call(0, -5), 0.65)
		_c.draw_line(stem, Vector2(crown[i]).lerp(crown[i + 1], 0.28), Color("e0e5fa"), 0.85)
	# an ear on the far side of the turn, then the cloth over both eyes
	Shape.circle(_c, put.call(-7.4, 1.6), 1.9, INK)
	Shape.circle(_c, put.call(-7.4, 1.6), 1.2, skin.darkened(0.08))
	if look.has("tee"):
		_open_eyes(put, front, hair, shade)
		return
	_fill([put.call(-9.8, -6.8), put.call(0, -7.8), put.call(10.4, -6.7), put.call(10.4, -0.6), front.call(0, 1.9), put.call(-9.2, -0.4)], Color("0c0b15"), 0.8)
	_c.draw_line(put.call(-7.6, -4.2), front.call(0, -5.0), Color("44445c"), 1.0)
	_c.draw_line(front.call(0, -5.0), put.call(9, -4.2), Color("44445c"), 1.0)
	_c.draw_line(put.call(-7, -2.0), front.call(-1, -0.6), Color("34344a"), 0.8)
	_c.draw_line(front.call(1, -0.8), put.call(9, -2.0), Color("292938"), 0.8)
	if mood == "thrill":  # the cloth pushed up off one blazing eye, and a grin from ear to ear
		_fill([front.call(0.4, -6.4), front.call(7.4, -5.4), front.call(7.6, 1.6), front.call(1.2, 2.2)], skin, 0.0)
		_c.draw_line(front.call(0.4, -6.6), front.call(7.8, -5.0), Color("14131c"), 2.4)
		Shape.circle(_c, front.call(4.0, -1.8), 4.6, Color(0.1, 0.76, 1.0, 0.16))
		_fill([front.call(1.2, -2.0), front.call(3.6, -4.4), front.call(6.6, -2.8), front.call(5.4, 0.4), front.call(2.4, 0.6)], Color.WHITE, 0.8)
		Shape.circle(_c, front.call(3.9, -1.8), 1.7, Color("18a8ff"))
		Shape.circle(_c, front.call(3.9, -1.8), 0.7, Color("06182c"))
		_c.draw_line(front.call(1.0, -4.2), front.call(6.6, -5.0), hair, 1.2)
	_burning(front)  # his eyes burn through it
	# the collar stands up round the chin, open a little in front
	var c := _navy()
	_fill([put.call(-11, 3.4), front.call(-4, 7.6), front.call(0.4, 9.4), front.call(4.6, 7.4), put.call(11, 3.8), put.call(9, 16), put.call(-9, 16)], c.lightened(0.06), 1.2)
	_fill([put.call(-9.4, 5.8), put.call(-5, 7.8), put.call(-5.5, 13.6), put.call(-8.6, 13.6)], c.darkened(0.25), 0.0)
	_c.draw_line(put.call(-9, 5.8), front.call(0.4, 10.4), Color("9277be"), 1.3)
	_c.draw_line(front.call(0.4, 10.4), put.call(9.2, 6.0), c.lightened(0.3), 1.0)
	_c.draw_line(front.call(0.8, 10.4), front.call(0.8, 13.8), c.darkened(0.45), 1.1)
	_grin(front)


## No cloth: pale blue eyes under loose strands of hair.
func _open_eyes(put: Callable, front: Callable, hair: Color, shade: Color) -> void:
	var wide := 1.0 if mood == "thrill" or rekindling else 0.0
	for x in [-1.0, 1.0]:
		_fill([front.call(x * 1.5, -0.9), front.call(x * 3.4, -2.6 - wide), front.call(x * 6.0, -1.9 - wide), front.call(x * 5.4, 0.5 + wide * 0.6), front.call(x * 2.6, 0.7 + wide * 0.6)], Color.WHITE, 0.0)
		Shape.circle(_c, front.call(x * 3.7 + 0.4 * flip, -0.8), 1.55, Color("39dfff"))
		Shape.circle(_c, front.call(x * 3.7 + 0.4 * flip, -0.8), 0.45, Color("12527c"))
		Shape.circle(_c, front.call(x * 3.7 + 0.9 * flip, -1.4), 0.5, Color.WHITE)
		_c.draw_line(front.call(x * 1.3, -1.6 - wide * 0.8), front.call(x * 6.3, -2.4 - wide), Color("3c3a50"), 1.1)
		_c.draw_line(front.call(x * 1.5, -3.6 - wide), front.call(x * 6.2, -4.4 - wide), shade.darkened(0.25), 1.2)
	_fill([put.call(-8, -8), put.call(-6, -1), put.call(-5, -6), put.call(-1, -5.6), put.call(1, -8), put.call(4, -5.7), put.call(8, -7), put.call(6, -10)], hair, 0.0)
	for lock in [[-8, -6, -7, 1], [-5, -4, -4, -2], [-3, 0, -2, -3], [0, 2, 0, -1], [3, 6, 5, -3], [6, 9, 8, 1]]:
		var tip: Vector2 = put.call(lock[2], lock[3])
		_fill([put.call(lock[0], -8), tip, put.call(lock[1], -7)], hair, 0.0)
		_c.draw_line(put.call(lock[0], -7), tip, shade, 0.7)
	_burning(front)
	_grin(front)


func _burning(front: Callable) -> void:
	if casting or rekindling:
		for x in [-3.8, 3.8]:
			Shape.circle(_c, front.call(x, -2.2 if look.has("coat") else -0.8), 3.1 if rekindling else 5.0, Color(0.1, 0.76, 1.0, 0.36))
			_c.draw_line(front.call(x - 2.2, -2.2 if look.has("coat") else -0.8), front.call(x + 2.2, -2.2 if look.has("coat") else -0.8), Color("9cf2ff"), 2.0)
			Shape.circle(_c, front.call(x, -2.2 if look.has("coat") else -0.8), 1.0, Color.WHITE)


func _grin(front: Callable) -> void:
	if mood == "thrill" or rekindling:
		_fill([front.call(-4.6, 3.4), front.call(-0.8, 4.6), front.call(3.8, 4.1), front.call(1.6, 6.3), front.call(-1.6, 6.5)], Color.WHITE, 0.48)


func _head(neck: Vector2, up: Vector2) -> void:
	if level.head == 3:
		_stump(neck + up * 2)
		return
	var tilt := deg_to_rad(now.lean * 0.45 + now.nod) * flip
	var at: Vector2 = neck + up * 3 + Vector2(sin(tilt), -cos(tilt)) * 9.0
	var scale_head := 0.79 if look.has("gozo") else 0.76 if look.has("stalker") else 0.82 if look.head == "hunter" else 1.0
	if look.has("gozo"):
		at += up * -1.6
	var put := func(x: float, y: float) -> Vector2: return at + Vector2(x * flip, y).rotated(tilt) * scale_head
	var flat := func(x: float, y: float) -> Vector2: return at + Vector2(x, y).rotated(tilt) * scale_head
	var front := func(x: float, y: float) -> Vector2: return at + Vector2(x + LOOK * flip, y).rotated(tilt) * scale_head  # on the face, which turns
	var skin := Color(look.skin)
	var trim := Color(look.trim)
	if look.has("outcast"):  # fur over both shoulders, under the chin
		_fill([neck + Vector2(-13, 4), neck + Vector2(-11.5, -1), neck + Vector2(-9, -2.6), neck + Vector2(-7, -5), neck + Vector2(7, -5), neck + Vector2(9, -2.6), neck + Vector2(11.5, -1), neck + Vector2(13, 4), neck + Vector2(9.6, 3), neck + Vector2(9, 6.4), neck + Vector2(6, 3.4), neck + Vector2(-6, 3.4), neck + Vector2(-9, 6.4), neck + Vector2(-9.6, 3)], Color("3a3742"), 1.3)
	if look.has("hunter"):  # the hood lies folded round the neck
		var blue := _hood_blue()
		_fill([neck + Vector2(-9.6, 3), neck + Vector2(-9, -3), neck + Vector2(-5, -6.4), neck + Vector2(5, -6.4), neck + Vector2(9, -3), neck + Vector2(9.6, 3), neck + Vector2(4.6, 3.6), neck + Vector2(3.4, 0.6), neck + Vector2(-3.4, 0.6), neck + Vector2(-4.6, 3.6)], blue.darkened(0.1), 1.3)
		_c.draw_polyline(PackedVector2Array([neck + Vector2(-7.6, 1.6), neck + Vector2(-6.4, -2.6), neck + Vector2(-3.4, -4.4)]), blue.lightened(0.18), 1.1)
		_c.draw_line(neck + up * -1.0, at, skin.darkened(0.2), 5.0)
	elif look.head != "blindfold":
		Shape.circle(_c, at, 11.0, INK)
		Shape.circle(_c, at, 9.0, skin)
	match look.head:
		"shaggy":  # straight black hair hanging into the eyes, a scar over the mouth
			var black := Color("17161c")
			_c.draw_line(neck + up * -1.0, at, skin.darkened(0.2), 6.0)
			_fill([flat.call(-9.6, -5), flat.call(9.6, -5), flat.call(11.4, 5.6), flat.call(8.6, 4.6), flat.call(8.2, 9.0), flat.call(-8.2, 9.0), flat.call(-8.6, 4.6), flat.call(-11.8, 6.2)], black, 1.0)
			for x in [-1.0, 1.0]:
				Shape.circle(_c, put.call(x * 8.4, 1.6), 2.4, INK)
				Shape.circle(_c, put.call(x * 8.4, 1.6), 1.5, skin.darkened(0.1))
			_fill([flat.call(-8.4, -6), flat.call(8.4, -6), flat.call(8.2, 3.4), flat.call(5.8, 8.6), flat.call(2.4, 11), flat.call(-2.4, 11), flat.call(-5.8, 8.6), flat.call(-8.2, 3.4)], skin, 1.0)
			_fill([put.call(-8.0, -5), put.call(-5.2, -3), put.call(-4.2, 9.0), put.call(-7.6, 3.6)], skin.darkened(0.16), 0.0)
			for x in [-1.0, 1.0]:
				_c.draw_line(front.call(x * 1.6, -1.5), front.call(x * 6.0, -2.6), black, 1.6)
				_c.draw_line(front.call(x * 1.8, 0.5), front.call(x * 5.4, 0.3), Color("f2ece6"), 1.7)
				_c.draw_line(front.call(x * 1.7, -0.5), front.call(x * 5.8, -0.8), black, 1.1)
				Shape.circle(_c, front.call(x * 3.6, 0.4), 1.0, Color("35523c"))
			_c.draw_line(front.call(0.2, 1.6), front.call(0.9 * flip, 4.0), skin.darkened(0.32), 1.1)
			_c.draw_line(front.call(-2.4, 6.6), front.call(3.0, 6.0), Color("7a3f38"), 1.3)
			_c.draw_line(front.call(2.0 * flip, 4.8), front.call(3.4 * flip, 8.0), Color("8e4a42"), 1.3)
			_fill([flat.call(-10.8, 7.4), flat.call(-10.8, 3.6), flat.call(-13.0, 4.4), flat.call(-11.6, -1.6), flat.call(-11.4, -6.4), flat.call(-8.6, -11.0), flat.call(-4.0, -13.6), flat.call(0.6, -14.4), flat.call(5.4, -13.4), flat.call(9.4, -10.4), flat.call(11.4, -6.0), flat.call(11.8, -1.0), flat.call(13.2, 4.0), flat.call(10.8, 3.4), flat.call(10.4, 7.2), flat.call(8.4, 0.8), flat.call(7.8, -4.0),
				front.call(6.6, 0.2), front.call(4.8, -4.4), front.call(3.2, -1.2), front.call(1.6, -4.8), front.call(-0.2, 1.8), front.call(-2.0, -4.6), front.call(-4.0, -0.6), front.call(-5.6, -4.2), flat.call(-7.8, -3.0), flat.call(-8.4, 1.6)], black, 1.0)
			_c.draw_polyline(PackedVector2Array([put.call(7.0, -8.6), put.call(3.0, -11.0), put.call(-1.6, -10.6)]), Color("565264"), 1.4)
			for q in [[4.0, -8.6, 4.8, -3.6], [0.4, -9, -0.2, -2.6], [-4.0, -8.4, -4.4, -3.4]]:
				_c.draw_line(front.call(q[0], q[1]), front.call(q[2], q[3]), Color("3a3744"), 1.0)
		"hunter":  # short black hair falling over the brow, a calm narrow look
			var black := Color("16161e")
			for x in [-1.0, 1.0]:
				Shape.circle(_c, put.call(x * 8.6, 1.4), 2.5, INK)
				Shape.circle(_c, put.call(x * 8.6, 1.4), 1.6, skin.darkened(0.1))
			_fill([flat.call(-8.4, -6), flat.call(8.4, -6), flat.call(8.0, 3), flat.call(5.0, 8.2), flat.call(0, 10.8), flat.call(-5.0, 8.2), flat.call(-8.0, 3)], skin, 1.0)
			_fill([put.call(-8.0, -5), put.call(-5.4, -3), put.call(-4.0, 8.4), put.call(-7.6, 3)], skin.darkened(0.14), 0.0)
			for x in [-1.0, 1.0]:
				_c.draw_line(front.call(x * 1.6, -2.2), front.call(x * 5.8, -3.0), black, 1.5)
				_c.draw_line(front.call(x * 1.8, 0.3), front.call(x * 5.4, -0.2), Color("fbf6f2"), 2.0)
				_c.draw_line(front.call(x * 1.7, -0.7), front.call(x * 5.6, -1.2), black, 1.1)
				Shape.circle(_c, front.call(x * 3.6, 0.1), 1.25, Shade.VIOLET if shine > 0.0 else Color("3a2a26"))  # they light up at full power
			_c.draw_line(front.call(0.2, 1.6), front.call(0.8 * flip, 3.8), skin.darkened(0.3), 1.0)
			_c.draw_line(front.call(-2.0, 6.4), front.call(2.2, 6.2), Color("8a4a44"), 1.2)
			_fill([flat.call(-9.4, 1.6), flat.call(-11.2, -4), flat.call(-9.8, -9), flat.call(-6.4, -12.6), flat.call(-5.6, -14.6), flat.call(-1.6, -13.8), flat.call(2.2, -15.4), flat.call(5.6, -13.0), flat.call(9.6, -10.6), flat.call(11.4, -5), flat.call(9.4, 1.6), flat.call(8.4, -3),
				front.call(5.0, -2.2), front.call(4.2, -5.4), front.call(1.8, -1.6), front.call(0.6, -5.4), front.call(-2.2, -1.8), front.call(-3.4, -5.2), front.call(-6.0, -2.4), flat.call(-8.4, -3.4)], black, 1.0)
			_c.draw_polyline(PackedVector2Array([put.call(6.4, -10.6), put.call(2.8, -12.2), put.call(-1.0, -11.4)]), Color("4a5070"), 1.4)
			_c.draw_line(front.call(2.4, -9.0), front.call(3.6, -5.4), Color("3a3e58"), 1.0)
			if look.has("collar"):  # stands up round the chin
				_fill([neck + Vector2(-7.4, 3), neck + Vector2(-7, -5.6), neck + Vector2(-2.6 + 2.0 * flip, -2.4), neck + Vector2(2.6 + 2.0 * flip, -2.4), neck + Vector2(7, -5.6), neck + Vector2(7.4, 3)], _navy().darkened(0.06), 1.2)
		"blindfold":  # white hair standing up, a black cloth over the eyes, the chin down in a high collar
			_blindfold(put, front)
		"cursed":  # short black hair on end, black marks over the brow, cheeks, nose and jaw
			var black := Color("17131b")
			for x in [-1.0, 1.0]:
				Shape.circle(_c, put.call(x * 8.6, 1.0), 2.6, INK)
				Shape.circle(_c, put.call(x * 8.6, 1.0), 1.7, skin.darkened(0.1))
			_fill([flat.call(-8.4, -5), flat.call(8.4, -5), flat.call(8.2, 2.4), flat.call(5.4, 7.4), flat.call(0, 10.2), flat.call(-5.4, 7.4), flat.call(-8.2, 2.4)], skin, 0.8)
			_fill([put.call(-8.0, -4), put.call(-5.6, -3), put.call(-4.4, 7.6), put.call(-7.8, 2.6)], skin.darkened(0.14), 0.0)
			for x in [-1.0, 1.0]:
				if mood == "scorn":  # heavy lids, one brow up, eyes turned down to whoever stands there
					_c.draw_line(front.call(x * 1.8, -2.2 if x * flip > 0.0 else -3.4), front.call(x * 5.8, -2.6 if x * flip > 0.0 else -5.4), black, 1.6)
					_c.draw_line(front.call(x * 2.0, 0.0), front.call(x * 5.4, -0.2), Color("fff4ec"), 1.5)
					_c.draw_line(front.call(x * 1.8, -1.1), front.call(x * 5.6, -1.3), black, 1.1)
					Shape.circle(_c, front.call(x * 3.4 + 0.9 * flip, 0.1), 1.0, Color("ff2840"))
				else:
					_c.draw_line(front.call(x * 1.8, -2.4), front.call(x * 5.8, -3.8), black, 1.3)
					_c.draw_line(front.call(x * 2.2, -0.5), front.call(x * 5.2, -0.9), Color("fff4ec"), 1.8)
					Shape.circle(_c, front.call(x * 3.6, -0.7), 1.1, Color("c02838"))
				_c.draw_line(front.call(x * 2.6, 1.4), front.call(x * 6.4, 0.6), black, 0.9)
				_c.draw_line(front.call(x * 6.2, 1.0), front.call(x * 4.6, 7.0), black, 0.9)
				_c.draw_line(front.call(x * 1.2, 7.4), front.call(x * 1.6, 9.0), black, 1.0)
				_c.draw_line(front.call(x * 1.6, -4.6), front.call(x * 2.0, -7.6), black, 1.0)
			_c.draw_line(front.call(0, -4.8), front.call(0, -7.0), black, 1.0)
			_c.draw_line(front.call(-1.6, 2.4), front.call(1.6, 2.4), black, 1.0)
			if mood == "scorn":  # one corner of the mouth pulled up over the teeth
				_fill([front.call(-3.6 * flip, 5.8), front.call(0.6 * flip, 5.0), front.call(5.4 * flip, 2.6), front.call(4.8 * flip, 5.4), front.call(1.4 * flip, 7.0)], Color("4a0f18"), 0.7)
				_fill([front.call(-1.8 * flip, 5.7), front.call(0.8 * flip, 5.3), front.call(4.8 * flip, 3.4), front.call(4.4 * flip, 4.9), front.call(1.2 * flip, 6.2)], Color("fff8f0"), 0.0)
			else:
				_c.draw_polyline(PackedVector2Array([front.call(-2.8, 5.0), front.call(0.2, 5.8), front.call(3.2, 4.4)]), Color("8a4440"), 1.1)
			var hair := Color("211c28")
			_fill([put.call(-9.4, 0.6), put.call(-12.6, -3), put.call(-10.6, -5), put.call(-14.6, -9.6), put.call(-10, -10.4), put.call(-11, -16), put.call(-6, -13.6), put.call(-4.4, -19.4), put.call(-0.6, -14.8), put.call(3, -20), put.call(5, -14.2), put.call(10, -17), put.call(9.6, -10.8), put.call(14, -9.4), put.call(10.4, -5), put.call(12, -2.4), put.call(9.2, 0.4), put.call(7.8, -4.6), front.call(4.4, -7.2), front.call(2.2, -9.4), front.call(-2.2, -9.4), front.call(-4.6, -7.2), put.call(-7.6, -4.6)], hair, 1.3)
			for q in [[-7, -8, -9.6, -13], [-3, -10, -3.8, -16], [2, -10, 3, -16.4], [6, -9, 8.6, -14], [-9, -5, -12, -8]]:
				_c.draw_line(put.call(q[0], q[1]), put.call(q[2], q[3]), Color("5a5068"), 1.1)
		"outlaw":  # black hair combed back to the shoulders, heavy brows, a beard, a broken ring round the neck
			var hair := Color("22212b")
			var beard := skin.lerp(hair, 0.55)
			_fill([flat.call(-8.2, -6), flat.call(8.2, -6), flat.call(8, 2.6), flat.call(5.4, 7.8), flat.call(2, 10.2), flat.call(-2, 10.2), flat.call(-5.4, 7.8), flat.call(-8, 2.6)], skin, 0.8)
			_fill([front.call(-6.4, 2.4), front.call(-4.2, 4.2), front.call(0, 3.6), front.call(4.2, 4.2), front.call(6.0, 2.4), front.call(4.6, 7.8), front.call(1.6, 10.2), front.call(-1.6, 10.2), front.call(-4.8, 7.8)], beard, 0.0)
			_c.draw_line(front.call(-2.4, 5.6), front.call(2.4, 5.6), Color("7a4238"), 1.2)
			for x in [-1.0, 1.0]:
				_c.draw_line(front.call(x * 1.4, -1.6), front.call(x * 6.0, -3.4), hair, 1.9)
				_c.draw_line(front.call(x * 2.2, -0.1), front.call(x * 5.2, -0.5), Color("f4ece4"), 1.6)
				Shape.circle(_c, front.call(x * 3.5, -0.3), 1.0, Color("2a6ab0"))
			_c.draw_line(front.call(0, 0), front.call(0.9 * flip, 2.9), skin.darkened(0.35), 1.1)
			var blow := clampf(sway, 0.0, 60.0) * 0.14
			Shape.circle(_c, put.call(-7.8, 0.8), 2.4, INK)
			Shape.circle(_c, put.call(-7.8, 0.8), 1.5, skin.darkened(0.12))
			_fill([put.call(8.4, -1), put.call(9.6, -6), put.call(7.6, -11), put.call(3, -13.6), put.call(-3, -14), put.call(-8.6, -11.6), put.call(-12, -6), put.call(-11.6, 0), put.call(-14 - blow, 5), put.call(-11.8 - blow * 0.6, 5.4), put.call(-13.6 - blow, 11 - blow * 0.5), put.call(-10.4 - blow * 0.6, 9), put.call(-9.6 - blow * 0.6, 13.4 - blow * 0.6), put.call(-8.2, 6), put.call(-9.6, 1), put.call(-7.4, -3), front.call(-5.4, -6.6), front.call(0, -8.4), front.call(4.4, -7.0), put.call(7.8, -4.6)], hair, 1.3)
			for q in [[5, -8.4, 0, -12], [1, -9, -5.6, -11], [-3, -8.6, -9.4, -7], [-6.6, -5.4, -10.4, -1], [-9.8, 0, -11.6 - blow * 0.6, 7]]:
				_c.draw_line(put.call(q[0], q[1]), put.call(q[2], q[3]), Color("6a687e"), 1.1)
			_c.draw_line(front.call(2.6, -7.8), front.call(4.6, -3.6), hair, 1.3)  # one loose strand
			var ring := PackedVector2Array([put.call(-9.0, 8.4), flat.call(-6.4, 11.8), flat.call(-2.2, 13.8), flat.call(2.2, 13.8), flat.call(6.4, 11.8), put.call(9.0, 8.4)])
			for pass_no in 3:
				_c.draw_polyline(ring, [INK, Color("c6cad4"), Color(look.trim)][pass_no], [6.2, 3.8, 0.9][pass_no])
			_fill([flat.call(-1.8, 12.4), flat.call(1.8, 12.4), flat.call(0, 17.4)], Color("c6cad4"), 0.9)
	if level.head == 1:
		_c.draw_line(put.call(3, -7), put.call(7, -3), BLOOD, 2.0)
	elif level.head == 2:
		_c.draw_line(flat.call(-9, -5), flat.call(9, -7), WRAP, 5.0)
		Shape.circle(_c, put.call(5, -6), 2.5, BLOOD)
		_c.draw_line(put.call(6, -3), put.call(6, 5), BLOOD, 2.0)


func _cape(neck: Vector2, root: Vector2) -> void:
	var back := -signf(flip) if flip != 0.0 else -1.0
	var drift := 8.0 + maxf(0.0, sway) * 0.42
	var low := root + Vector2(back * drift, 18.0 - maxf(0.0, sway) * 0.3)
	_fill([neck + Vector2(-5, 0), neck + Vector2(5, 0), root + Vector2(4, 4), low + Vector2(5, 2), low + Vector2(back * 7, -3), neck.lerp(low, 0.45) + Vector2(back * 5, 0)], tint.darkened(0.35))


func _at(from: Vector2, d: Vector2, along: float, off := 0.0) -> Vector2:
	return from + d * along + d.orthogonal() * off


func _weapon(hand: Vector2, deg: float) -> void:
	var d := _dir(deg)
	if d.length() < 0.2:
		d = Vector2(0, -1)
	var metal := Color("dff4f0")
	if look.weapon == "daggers":
		Shade.dagger(_c, hand, d, shine * 0.6)
		return
	if look.weapon == "arsenal":
		_from_arsenal(hand, d)
		return
	if shine > 0.0:
		_c.draw_line(_at(hand, d, -16), _at(hand, d, 44), Color(Color(look.get("glow", "ffcc40")), shine), 16.0)
	match look.weapon:
		"sword":
			_fill([_at(hand, d, 4, -3), _at(hand, d, 36, -3), _at(hand, d, 43), _at(hand, d, 36, 3), _at(hand, d, 4, 3)], metal)
			_c.draw_line(_at(hand, d, 6, 1.5), _at(hand, d, 37, 1.5), Color("8cc0c4"), 2.0)
			_c.draw_line(_at(hand, d, 4, -8), _at(hand, d, 4, 8), INK, 6.0)
			_c.draw_line(_at(hand, d, 4, -7), _at(hand, d, 4, 7), Color(look.trim), 3.0)
			_c.draw_line(_at(hand, d, -7), _at(hand, d, 2), INK, 5.0)
		"katana":  # long, slim and slightly bent, a small round guard, a dark grip
			var bend := 1.0 if flip >= 0 else -1.0
			_fill([_at(hand, d, 4, -1.8), _at(hand, d, 26, -1.8 - bend * 0.8), _at(hand, d, 48, bend * 3.0), _at(hand, d, 26, 1.8 - bend * 0.8), _at(hand, d, 4, 1.8)], metal)
			_c.draw_line(_at(hand, d, 4, -4.5), _at(hand, d, 4, 4.5), INK, 5.0)
			_c.draw_line(_at(hand, d, 4, -3.5), _at(hand, d, 4, 3.5), Color(look.trim), 2.4)
			_c.draw_line(_at(hand, d, -10), _at(hand, d, 2), INK, 5.0)
			_c.draw_line(_at(hand, d, -9), _at(hand, d, 1), Color("4a4660"), 2.0)
		"staff":
			_c.draw_line(_at(hand, d, -26), _at(hand, d, 32), INK, 6.0)
			_c.draw_line(_at(hand, d, -25), _at(hand, d, 32), Color("a87048"), 3.0)
			Shape.circle(_c, _at(hand, d, 36), 8.0, INK)
			Shape.circle(_c, _at(hand, d, 36), 6.0, Color("ff7a3c"))
			Shape.circle(_c, _at(hand, d, 35), 2.5, Color("fff0a0"))
		"bow":
			var way := 1.0 if flip >= 0 else -1.0
			var arc := PackedVector2Array()
			var turn: Vector2 = Vector2(way, 0) if now.pull > 0.05 or deg < 100.0 and deg > 80.0 else d.rotated(way * PI / 2.0)
			for i in 9:
				var a := lerpf(-1.25, 1.25, i / 8.0)
				arc.append(hand + turn * (cos(a) * 14 - 11) + turn.orthogonal() * sin(a) * 25)
			var nock: Vector2 = hand - turn * (6.0 + now.pull * 14.0)
			_c.draw_polyline(PackedVector2Array([arc[0], nock, arc[8]]), Color("fff4e0"), 1.0)
			_c.draw_polyline(arc, INK, 7.0)
			_c.draw_polyline(arc, Color("c87838"), 3.0)
			if now.pull > 0.3:
				_c.draw_line(nock, hand + turn * 14, INK, 3.0)


## Plain steel, whichever piece is out.
func _from_arsenal(hand: Vector2, d: Vector2) -> void:
	var way := edge if flip >= 0 else -edge
	var on := func(x: float, y := 0.0) -> Vector2: return _at(hand, d, x, y * way)
	var steel := Color("c9d0d8")
	match wield:
		"cleaver": _cleaver(hand, d)
		"dagger":
			_fill([on.call(3, -2.4), on.call(16, -2.2), on.call(23, 1.4), on.call(15, 2.6), on.call(3, 2.4)], steel, 1.4)
			_c.draw_line(on.call(5, 1.4), on.call(19, 1.6), Color("7f8894"), 1.2)
		"fang":  # broad and forked: a long point, a short one beside it, a seal cut into the root
			_fill([on.call(3, -2.6), on.call(8, -5.2), on.call(19, -5.2), on.call(21, -4.0), on.call(36, -4.0), on.call(42, 0.8), on.call(24, 0.8), on.call(22, -0.2), on.call(15, 0.2),
				on.call(15, 2.6), on.call(27, 2.6), on.call(22, 7.4), on.call(14, 7.4), on.call(11, 5.4), on.call(6, 5.4), on.call(3, 2.6)], Color("b4b8c0"), 1.4)
			_c.draw_line(on.call(9, -3.6), on.call(35, -2.8), Color("eef1f5"), 1.3)
			_c.draw_line(on.call(8, 0.4), on.call(12.6, 0.4), Color("5b606a"), 2.0)
			for x in [8.6, 11.8]:
				_c.draw_line(on.call(x, -1.6), on.call(x, 2.4), Color("5b606a"), 0.8)
			_c.draw_arc(on.call(-14.6), 2.4, 0, TAU, 10, INK, 3.0)
			_c.draw_arc(on.call(-14.6), 2.4, 0, TAU, 10, Color("a8983a"), 1.4)
			_c.draw_line(on.call(-12), on.call(2), INK, 6.0)
			_c.draw_line(on.call(-11), on.call(2), Color("5a2c38"), 3.8)
			for x in [-10.0, -7.5, -5.0]:
				_c.draw_line(on.call(x, -1.8), on.call(x, 1.8), Color("36181f"), 0.9)
			_c.draw_line(on.call(2, -7), on.call(2, 7), INK, 5.2)
			_c.draw_line(on.call(2, -6), on.call(2, 6), Color("737a84"), 2.8)
			_c.draw_line(on.call(4, -2.6), on.call(4, 2.6), Color("a8983a"), 1.6)
		"hook":  # three points on a chain
			for side in [-1.0, 1.0]:
				_fill([on.call(6, side * 2), on.call(8, side * 8.4), on.call(19, side * 7.0), on.call(11, side * 5.0), on.call(10, side * 2)], steel, 1.3)
			_fill([on.call(3, -2.8), on.call(12, -3.6), on.call(28), on.call(12, 3.6), on.call(3, 2.8)], steel, 1.4)
			_c.draw_line(on.call(6), on.call(24), Color("6f7884"), 1.4)
	if not wield in ["none", "cleaver", "fang"]:
		_c.draw_line(on.call(3, -5), on.call(3, 5), INK, 4.4)
		_c.draw_line(on.call(3, -4), on.call(3, 4), Color(look.trim), 2.2)
		_c.draw_line(on.call(-6), on.call(1), INK, 4.6)


func _shield(at: Vector2) -> void:
	var w := 11.0 * lerpf(1.0, 0.75, absf(flip))
	var rim := [Vector2(-w, -14), Vector2(0, -17), Vector2(w, -14), Vector2(w, 3), Vector2(0, 17), Vector2(-w, 3)]
	_fill(rim.map(func(p): return at + p), Color(look.trim))
	_fill(rim.map(func(p): return at + p * 0.65), tint.lightened(0.2), 0.0)
	Shape.circle(_c, at, 3.0, Color(look.trim))


func _spun() -> Transform2D:
	if absf(now.roll) <= 0.5:
		return Transform2D.IDENTITY
	var mid := FEET + Vector2(0, -36)
	return Transform2D(0, mid) * Transform2D(deg_to_rad(now.roll) * signf(flip), Vector2.ZERO) * Transform2D(0, -mid)


## A body, half of one, or a limb, hung on its own bones. The body lies as its spine does; the rest is told from there.
func _severed() -> void:
	flip = doll.flip
	var mid: Vector2 = doll.center()
	var at: Dictionary = doll.at
	var lie := 0.0
	if at.has("N") and at.has("H"):
		lie = Vector2.UP.angle_to(at.N - at.H)
	elif only == "head":
		lie = Vector2.UP.angle_to(at.D - at.N)
	now.lean = 0.0
	now.nod = 0.0
	if at.has("D") and only != "head":
		now.nod = wrapf(180.0 - doll.angle("N", "D", lie), -180.0, 180.0)
	for s in ["l", "r"]:
		if at.has("E" + s):
			now["u" + s] = doll.angle("N", "E" + s, lie)
			now["f" + s] = doll.angle("E" + s, "A" + s, lie)
		if at.has("K" + s):
			now["t" + s] = doll.angle("H", "K" + s, lie)
			now["s" + s] = doll.angle("K" + s, "F" + s, lie)
	now.wp = doll.angle("Ar", "W", lie) if at.has("W") else now.fr
	_c.draw_set_transform_matrix(Transform2D(lie, MID + (at.H if at.has("H") else at.N) - mid))
	var root := Vector2.ZERO
	var up := Vector2.UP
	var neck := up * BODY
	match only:
		"head":
			_stump(root)
			_head(root, up)
		"top", "body":
			var in_two: bool = only == "top"
			if in_two and not look.has("gozo"):
				_stump(root)
			if not in_two:
				_leg("l", root + Vector2(HIP * flip, 0), true)
			_arm("l", neck + _shoulder("l"), true)
			if not in_two:
				_leg("r", root + Vector2(-HIP * flip, 0), false)
			if look.has("stalker"):
				_worm(neck, up, true)
			if in_two and look.has("gozo"):
				_trunk(neck + up, up * BODY * 0.5, 1.0, 0.9)
			else:
				_torso(root, neck, up)
			if look.has("stalker"):
				_worm(neck, up, false)
			_head(neck, up)
			_arm("r", neck + _shoulder("r"), false)
		"bottom":
			_leg("l", root + Vector2(HIP * flip, 0), true)
			_leg("r", root + Vector2(-HIP * flip, 0), false)
			if look.has("gozo"):
				_trunk(Vector2(0, 4.5), up * BODY * 0.5, 0.98, 0.88)
			else:
				_bone(root + Vector2(-3, 0), root + Vector2(3, 0), 9.0, _linen() if look.has("gi") or look.has("stalker") else tint)
				_stump(root + up * 6.0)
		_:
			if only.begins_with("leg"):
				_leg(only[-1], root, false)
			else:
				_arm(only[-1], root, false)
			_stump(root)
	_c.draw_set_transform_matrix(Transform2D.IDENTITY)
