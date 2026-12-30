# PROTOTYPE - NOT FOR PRODUCTION
# Question: is crippling limbs, then knocking someone off the stage, fun?
# Date: 2026-12-25
extends SceneTree
## Balance report after a tuning change, CPU against CPU. It judges nothing.
## Run: godot --headless --path . -s tests/balance.gd [-- saku|gozo|... [rival [map]]]
## All of them at once, one process each, is much faster than one run without a name.

const World := preload("res://scripts/world.gd")
const Cpu := preload("res://scripts/cpu.gd")
const SEEDS := 8


func _init() -> void:
	var t: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tuning.json"))
	var people: Array = t.fighters.keys().filter(func(p): return not t.fighters[p].has("dev"))
	if OS.get_cmdline_user_args().size() > 2:
		t.stage = t.maps[OS.get_cmdline_user_args()[2]]
	var swings := {}
	var kos := {}
	var how := {}
	var mends := 0
	var ups := 0
	var backfires := 0
	var lead := [0, 0]
	var regrown := 0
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
			if only.size() > 1 and only[1] != b:
				continue
			var won := 0
			for s in SEEDS:
				var w = World.new(t, [a, b], s)
				var brains := [Cpu.new(0, t.cpu.normal, s), Cpu.new(1, t.cpu.normal, s + 500)]
				var last := ["nothing", "nothing"]
				var dmg := [0.0, 0.0]
				var had := [0.0, 0.0]
				var first := -1
				while not w.over and w.frame < 24000:
					w.step([brains[0].think(w), brains[1].think(w)])
					for i in 2:
						var f = w.fighters[i]
						if f.damage > dmg[i]:
							var o = w.fighters[1 - i]
							last[i] = o.cls + " " + (o.move_id if o.move_id != "" else "hurl" if o.state == "hurl" else "shot")
							dealt[last[i]] = dealt.get(last[i], 0.0) + f.damage - dmg[i]
							had[i] = f.damage
						dmg[i] = f.damage
						mends += int(f.state == "mend" and f.st == int(f.mender.start) + 1)
					for e in w.events:
						if e.kind == "ko":
							how[e.how] = how.get(e.how, 0) + 1
							kos[last[e.id]] = kos.get(last[e.id], 0) + 1
							at.append(had[e.id])
							last[e.id] = "nothing"
							had[e.id] = 0.0
						if e.kind in ["wreck", "art", "scrap_gone"]:
							swings[e.kind] = swings.get(e.kind, 0) + 1
						ups += int(e.kind == "upgrade")
						backfires += int(e.kind == "backfire")
						if e.kind == "upgrade" and e.what == "might" and first < 0:
							first = e.id
						regrown += int(e.kind == "regrow")
						cuts += int(e.kind == "sever")
						topples += int(e.kind == "topple")
					w.events.clear()
				frames.append(w.frame)
				won += int(w.winner == 0)
				if first >= 0 and w.winner >= 0:
					lead[int(w.winner == first)] += 1
			wins.append("%s %d" % [b, won])
		print("%-6s wins of %d: %s" % [a, SEEDS, ", ".join(wins)])
	at.sort()
	frames.sort()
	if not swings.is_empty():
		print("wreckage: %s" % swings)
	print("match seconds: %d / %d / %d   damage at a fall: %d / %d / %d   limbs cut per match: %.1f   stumbled off: %.1f" % [frames[0] / 60, frames[frames.size() / 2] / 60, frames[-1] / 60, at[at.size() / 10], at[at.size() / 2], at[at.size() * 9 / 10], cuts / float(frames.size()), topples / float(frames.size())])
	print("lives lost by: %s   healed %.1f times a match, limbs grown back %.1f" % [how, mends / float(frames.size()), regrown / float(frames.size())])
	print("upgrades taken per match %.1f, backfires in all %d, first to the power light won %d of %d" % [ups / float(frames.size()), backfires, lead[1], lead[0] + lead[1]])
	for d in [["last blow", kos], ["damage", dealt]]:
		var k: Array = d[1].keys()
		k.sort_custom(func(x, y): return d[1][x] > d[1][y])
		print(d[0], ": ", ", ".join(k.slice(0, 9).map(func(x): return "%s %d" % [x, d[1][x]])))
	quit()
