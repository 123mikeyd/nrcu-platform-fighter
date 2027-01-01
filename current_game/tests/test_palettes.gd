extends "res://tests/newcomer_kit_base.gd"
# The four looks of Nous Girl, Fleety, RealtimeUK and Sahil: picked by costume id, worn in the match and on the
# results screen, with a select-screen picture each, and kick trails that go with the men's suits.
# Without --headless, "-- <folder>" also saves a still of a match between four looks of each fighter.
const IDS := ["nous_girl", "fleety", "realtimeuk", "sahil"]
const C := preload("res://scripts/match_config.gd")
const INDEX := preload("res://newcomers/index.gd")
func skin(node: Node) -> String:      # the texture on the body
	for m in node.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.mesh.get_surface_count() == 0: continue
		var mat = m.get_active_material(0)
		if mat is BaseMaterial3D and mat.albedo_texture and mat.albedo_texture.get_width() >= 1024: return mat.albedo_texture.resource_path
	return "none"
func run() -> void:
	var out := OS.get_cmdline_user_args()
	for id in IDS:
		check(C.costume_ids(id).slice(0, 4) == ["01", "02", "03", "04"] and C.default_costume(id) == "01", id + " has its four palette looks first, 01 the default")
		if arena: arena.free()
		arena = load("res://scenes/main.tscn").instantiate(); root.add_child(arena); await process_frame
		var slots = C.default_slots()
		for i in 4: slots[i].character = id; slots[i].kind = "human" if i < 2 else "bot"; slots[i].costume = "0%d" % (i + 1)
		var began: bool = arena.start_match(slots, false)
		check(began, "%s: a match of all four looks starts %s" % [id, C.validate(slots, false)])
		if not began: continue
		await ticks(20)      # still in the countdown, so nobody attacks
		var skins := {}; var trails := {}
		for i in 4:
			var f = arena.fighters[i]; var look: Dictionary = INDEX.costume(id, f.costume_id)
			var worn := skin(f.model); skins[worn] = true
			check(f.costume_id == slots[i].costume and (worn == look.albedo if look.has("albedo") else not worn in INDEX.costumes(id).map(func(l): return l.get("albedo", ""))), "%s %s wears %s" % [id, look.name, worn.get_file()])
			check(C.costume_name(id, f.costume_id) == look.name and ResourceLoader.exists(C.costume_portrait(id, f.costume_id)), "%s %s has a name and a picture" % [id, look.name])
			if f.has_method("_cloth"): trails[f._cloth()] = true
			if id == "sahil":
				for style in ["ink", "samurai", "mecha", "chibi", ""]: f.set_form(style, false); await ticks(2)
				check(f.tint == f.LOOKS.PALETTES.of(f.costume_id).accent, "Sahil %s draws in his palette" % look.name)
		check(skins.size() == 4, "%s: four different textures" % id)
		if id in ["fleety", "realtimeuk"]: check(trails.size() == 4, id + ": four kick-trail colours")
		# The real results screen, all four looks at once. (A results body made loose beside a live match logs
		# "material is null" when freed, in the untouched game too, so do not test it that way.)
		var entries: Array = arena.fighters.map(func(f): return {"id": id, "color": f.body_color, "costume": f.costume_id})
		var fighters_wear: Array = arena.fighters.map(func(f): return skin(f.model))
		arena.victory_screen.show_results(entries.slice(0, 2), entries.slice(2), "TEST"); await ticks(30)
		var shown := {}
		for n in arena.victory_screen.find_children("*", "Node3D", true, false):
			if "costume_id" in n and "character_id" in n and n.character_id == id: shown[n.costume_id] = skin(n)
		for i in 4: check(shown.get("0%d" % (i + 1), "") == fighters_wear[i], "%s 0%d keeps the look on the results screen: %s" % [id, i + 1, str(shown.get("0%d" % (i + 1), "not shown")).get_file()])
		arena.victory_screen.clear(); await ticks(5)
		if out.size():
			for i in 4: arena.fighters[i].reset_fighter(Vector3(-2.7 + 1.8 * i, 0, 0), true); arena.fighters[i].facing = 1
			await ticks(70)
			root.get_texture().get_image().save_png(out[0] + "/four_%s.png" % id)
	check(not INDEX.costumes("realtimeuk").any(func(l): return "Green" in l.name), "RealtimeUK has no green look")
	arena.queue_free(); await ticks(3); OS.delay_msec(500); await ticks(2)
	print("PALETTES_COMPLETE checks=%d failures=%d" % [checks, failures]); quit(1 if failures else 0)
