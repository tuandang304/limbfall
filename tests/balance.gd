# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Balance report after a tuning change, CPU against CPU. It judges nothing.
## Run: godot --headless --path . -s tests/balance.gd [-- valen|bram|...]

const World := preload("res://scripts/world.gd")
const Cpu := preload("res://scripts/cpu.gd")
const SEEDS := 8


func _init() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tuning.json"))
	var people: Array = t.fighters.keys()
	var kos := {}
	var topples := 0
	var dealt := {}
	var at := []
	var frames := []
	var cuts := 0
	var only := OS.get_cmdline_user_args()
	for a in people:
		if only.size() > 0 and only[0] != a:
			continue
		var wins := []
		for b in people:
			var won := 0
			for s in SEEDS:
				var w = World.new(t, [a, b])
				var brains := [Cpu.new(0, t.cpu.normal, s), Cpu.new(1, t.cpu.normal, s + 500)]
				var last := ["nothing", "nothing"]
				var dmg := [0.0, 0.0]
				var had := [0.0, 0.0]
				while not w.over and w.frame < 24000:
					w.step([brains[0].think(w), brains[1].think(w)])
					for i in 2:
						var f = w.fighters[i]
						if f.damage > dmg[i]:
							var o = w.fighters[1 - i]
							last[i] = o.cls + " " + (o.move_id if o.move_id != "" else "shot")
							dealt[last[i]] = dealt.get(last[i], 0.0) + f.damage - dmg[i]
							had[i] = f.damage
						dmg[i] = f.damage
					for e in w.events:
						if e.kind == "ko":
							kos[last[e.id]] = kos.get(last[e.id], 0) + 1
							at.append(had[e.id])
							last[e.id] = "nothing"
							had[e.id] = 0.0
						cuts += int(e.kind == "sever")
						topples += int(e.kind == "topple")
					w.events.clear()
				frames.append(w.frame)
				won += int(w.winner == 0)
			wins.append("%s %d" % [b, won])
		print("%-6s wins of %d: %s" % [a, SEEDS, ", ".join(wins)])
	at.sort()
	frames.sort()
	print("match seconds: %d / %d / %d   damage at a fall: %d / %d / %d   limbs cut per match: %.1f   stumbled off: %.1f" % [frames[0] / 60, frames[frames.size() / 2] / 60, frames[-1] / 60, at[at.size() / 10], at[at.size() / 2], at[at.size() * 9 / 10], cuts / float(frames.size()), topples / float(frames.size())])
	for d in [["falls", kos], ["damage", dealt]]:
		var k: Array = d[1].keys()
		k.sort_custom(func(x, y): return d[1][x] > d[1][y])
		print(d[0], ": ", ", ".join(k.slice(0, 9).map(func(x): return "%s %d" % [x, d[1][x]])))
	quit()
