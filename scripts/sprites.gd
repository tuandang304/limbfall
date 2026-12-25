# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends RefCounted
## Which sheet frame shows what. The sheets face LEFT and have no run, jump or
## missing-limb frames: view.gd fakes those. "native" = classes the drawing itself
## holds the weapon of; for the other class gear.gd draws the weapon.

const SHEETS := {
	"knight": {
		"tex": [preload("res://assets/warrior.png"), preload("res://assets/warrior_b.png")], "native": ["warrior"],
		"w": 182, "h": 123, "cols": 6, "foot": Vector2(88, 110), "feet": 26, "arms": 24, "face": Rect2(76, 20, 44, 44),
		"idle": [0, 1, 2, 3, 4, 5], "wind": [7, 8], "act": [9, 10], "rec": [11, 11, 7], "guard": [15, 16, 17], "hit": [22, 23, 24],
	},
	"viking": {
		"tex": [preload("res://assets/viking.png"), preload("res://assets/viking_b.png")], "native": ["warrior"],
		"w": 240, "h": 104, "cols": 5, "foot": Vector2(140, 101), "feet": 24, "arms": 22, "face": Rect2(112, 16, 44, 44),
		"idle": [0, 1, 2, 3, 4, 5], "wind": [6, 7], "act": [8, 9], "rec": [10, 11], "guard": [12, 13, 14, 15], "hit": [16, 17],
	},
	"archer": {
		"tex": [preload("res://assets/archer.png"), preload("res://assets/archer_b.png")], "native": ["archer"],
		"w": 158, "h": 173, "cols": 8, "foot": Vector2(96, 171), "feet": 26, "arms": 17, "face": Rect2(84, 86, 44, 44),
		"idle": [0, 1, 2, 3, 4, 5, 6, 7], "wind": [8], "act": [43], "rec": [42], "guard": [18], "hit": [43, 44, 45],
		"shot_wind": [9, 11, 13], "shot_act": [15], "shot_rec": [16, 17],
		"kf_wind": [34, 35, 36, 37, 38], "kf_act": [39], "kf_rec": [40, 41],
		"super_wind": [20, 21, 22, 23, 24, 25, 26, 28, 30, 37], "super_act": [39], "super_rec": [40, 41],
	},
	"mage": {
		"tex": [preload("res://assets/mage.png"), preload("res://assets/mage_b.png")], "native": ["mage"], "casts": true,
		"w": 161, "h": 106, "cols": 6, "foot": Vector2(86, 96), "feet": 17, "arms": 15, "face": Rect2(66, 5, 44, 44),
		"idle": [0, 1, 2, 3, 4, 5, 6], "wind": [7, 8], "act": [10, 11, 12], "rec": [12, 13], "guard": [15], "hit": [32, 33, 34, 35],
		"shot_wind": [15, 17, 19, 21, 23, 25], "shot_act": [27], "shot_rec": [28, 29, 30, 31],
	},
	"duelist": {
		"tex": [preload("res://assets/duelist.png"), preload("res://assets/duelist_b.png")], "native": ["warrior", "mage"], "casts": true,
		"w": 249, "h": 100, "cols": 6, "foot": Vector2(150, 97), "feet": 18, "arms": 11, "face": Rect2(124, 8, 44, 44),
		"idle": [0, 1, 2, 3, 4, 5, 6, 7], "wind": [8, 9, 10], "act": [12, 13, 14], "rec": [15, 16, 17], "guard": [0, 1, 2, 3], "hit": [19, 20, 21],
		"mage_guard": [24, 25], "shot_wind": [23, 24, 25, 26, 28, 29, 31, 33], "shot_act": [35, 36], "shot_rec": [37, 38, 39, 22],
	},
}


static func of(f) -> Dictionary:
	return SHEETS[f.me.sheet]


static func _at(list: Array, u: float) -> int:
	return list[clampi(int(u * list.size()), 0, list.size() - 1)]


static func frame_of(f, clock: int) -> int:
	var s := of(f)
	match f.state:
		"attack":
			var m: Dictionary = f.move
			var pre := ""
			if m.has("shot") and (s.has("casts") or f.cls in s.native):
				pre = f.move_id + "_" if s.has(f.move_id + "_wind") else "shot_" if s.has("shot_wind") else ""
			if f.st < m.windup:
				return _at(s[pre + "wind"], f.st / float(m.windup))
			if f.st < m.windup + m.active:
				return _at(s[pre + "act"], (f.st - m.windup) / float(m.active))
			return _at(s[pre + "rec"], (f.st - m.windup - m.active) / float(m.recover))
		"block":
			var g: Array = s.get(f.cls + "_guard", s.guard)
			return g[clock / 6 % g.size()]
		"hitstun", "daze", "stumble":
			return s.hit[clock / 6 % s.hit.size()]
	return s.idle[clock / 7 % s.idle.size()]
