extends RefCounted
## Only the disposable DEV-014 root receives the example and Overrides.
const Mods = preload("res://tests/ph_crossing_mods.gd")
const ROOT := "res://tests/fixtures/"
const SITE := "packs/classic#place-04328"
const REGION := "packs/classic#region-17"
const BANK := "packs/night.streets#locals"
const POLICY := {"op":"civilians","host":"packs/ph#exterior"}

static func _patch(data: Dictionary) -> Dictionary:
	return Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"civilians":data}}])

static func _json(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(ROOT+name))

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/NightStreets")
	for id in ["mod.json","people.json"]:
		if not Mods._put(root.path_join(id),_json("NightStreets/"+id)): return false
	var loose: String = mods.root.path_join("Overrides")
	if not Mods._put(loose.path_join("street.json"),_json("night_streets_loose.json")): return false
	var bank: Dictionary = _json("NightStreets/people.json").entries[0].value.civilians.banks[BANK]
	if h.stage=="town-crowd-mod-read":
		bank.female = [["Léa"]]
		if not Mods._put(loose.path_join("names.json"),_patch({"banks":{BANK:bank}})): return false
	if h.stage=="town-crowd-invalid":
		bank.surname = [[]]
		# Loose declarations are pinned at first intake until restart. Use
		# installed files for the corrections and keep a later loose winner.
		var cases := {"z-bad-weights":{"roles":[0,0]},"z-empty":{"banks":{BANK:bank}},
			"z-missing":{"regions":{REGION:"packs/night.streets#absent"}}}
		var manifest := _json("NightStreets/mod.json")
		if FileAccess.file_exists(h.sandbox.path_join("talk")):
			var talk = load("res://tests/talk_mod_cases.gd")
			var invalid := {"z-table":{"groups":[0,1]},"z-order":{"regional":"everything"},"z-link":{"topics":{talk.BAD:{"kind":"place","label":"Gate","answer":"West","region":talk.MISSING}}}}
			for id in invalid:
				manifest.content.append(id+".json")
				if not Mods._put(root.path_join(id+".json"),talk.patch(invalid[id])): return false
			if not Mods._put(loose.path_join("zz-talk.json"),talk.patch({"practice":2})): return false
		for key: String in cases:
			manifest.content.append(key+".json")
			if not Mods._put(root.path_join(key+".json"),_patch(cases[key])): return false
		if not Mods._put(root.path_join("mod.json"),manifest): return false
		if not Mods._put(loose.path_join("zz-later.json"),_patch({"approach":3.75})): return false
	return Mods._enable(mods,"night.streets")

static func stale(h, ticket: int) -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var path: String = controller.mods.root.path_join("Mods/NightStreets/people.json")
	# Omissions belong to the old intake. On rescan the original files
	# participate again, so repair the files at their actual sources.
	var repaired: Dictionary = _json("NightStreets/people.json").entries[0].value.civilians
	var files := {"z-bad-weights":"roles","z-empty":"banks","z-missing":"regions"}
	for file: String in files:
		var field: String = files[file]
		if not Mods._put(path.get_base_dir().path_join(file+".json"),_patch({field:repaired[field]})): return false
	if FileAccess.file_exists(h.sandbox.path_join("talk")):
		for name in ["z-order","z-table","z-link"]:
			if not Mods._put(path.get_base_dir().path_join(name+".json"),load("res://tests/talk_mod_cases.gd").patch({"mark":30})): return false
	var updated := _json("NightStreets/people.json")
	updated.entries[0].value.civilians.threat = 23
	if not Mods._put(path,updated): return false
	controller.mods.rescan()
	h.check("stale street candidate refused",true,registry.check_commit(ticket,controller.mods).get("kind")=="stale" and not registry.reserve_commit(ticket,controller.mods).ok)
	controller.check_content()
	if not controller.prepared_content.ok: h.observations.failure = controller.prepared_content.get("issues",[]).slice(0,2)
	h.check("fresh private preparation",true,controller.prepared_content.ok and controller.prepared_content.ticket!=ticket)
	return h.result().ok

static func recovered(h) -> void:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var ticket: int = registry.content_ticket()
	var before: Dictionary = registry.point_query(Mods.DOMAIN,POLICY)
	h.observations.recovered = before.duplicate(true)
	h.check("recovered installed and loose fields",true,before.ok and preload("res://scripts/data/actor_input_formats.gd").equal_input(before.policy.roles,[1,1]) and before.policy.cap==8 and before.policy.approach==3.75 and before.policy.threat==23 and before.policy.regions[REGION]==BANK)
	if not h.result().ok: return
	if FileAccess.file_exists(h.sandbox.path_join("talk")):
		var read: Dictionary = registry.point_query(Mods.DOMAIN,{"op":"talk","host":POLICY.host})
		h.check("independent Talk fields survive recovery",true,read.ok and read.policy.mark==30 and read.policy.practice==2 and read.policy.topics.is_empty())
	var changed: Dictionary = registry.point_query(Mods.DOMAIN,POLICY)
	changed.policy.banks.clear()
	h.check("active policy locked","locked",registry.prepare(controller.mods,false).get("kind"))
	h.check("locked definitions stay detached and current",true,ticket==registry.content_ticket() and registry.point_query(Mods.DOMAIN,POLICY)==before)

func street(h, course, loaded: bool) -> void:
	var npc: RefCounted = h.core.civilians
	if not await course._fill(h,8): return
	var p: Dictionary = npc.policy
	h.observations.policy = p.duplicate(true)
	h.check("resolved street policy",true,p.night and not h.core.climate.view.daylight and p.density==16 and p.cap==8 and p.pace==1.8 and p.street==96 and p.forward==80 and p.turn==12 and p.approach==3 and p.threat==22 and p.retry==0.3 and p.failures==4 and p.visibility==85 and p.distance==110 and not p.building_return and p.town_return)
	var watch := ""
	var walker := ""
	for id: String in npc.actors:
		var person: Dictionary = npc.actors[id].person
		if person.role=="watch": watch = id
		else: walker = id
		h.check("settled namesake "+id,true,person.name=="Zoë d'Arcy" and person.bank==BANK and person.gender=="female" and person.portrait==24 and person.archive==(399 if person.role=="watch" else 455))
	h.check("mixed roles",true,not watch.is_empty() and not walker.is_empty())
	if not h.result().ok: return
	course._begin(h)
	var start: Dictionary = npc.persistence.snapshot()
	await h.frames(34)
	course._end(h,"package")
	var speed := 0.0
	for id: String in npc.actors:
		if not start.people.has(id): continue
		var at: Array = start.people[id].foot
		speed = maxf(speed,npc.motion.poses[id].foot.distance_to(Vector3(at[0],at[1],at[2])))
	h.observations.metres = speed
	h.check("loose pace in motion",true,speed>0.85 and speed<=1.06)
	if not h.result().ok: return
	var provider: RefCounted = course.provider
	if not loaded:
		var old: Dictionary = npc.actors[watch].token
		var node: int = npc.visuals.live[watch].area.get_instance_id()
		h.check("attempt belongs to original",true,provider.commit(npc,old,"attempted").get("actor")==watch and npc.subject(old).attempted)
		h.check("conversion carries identity",watch,provider.commit(npc,old,"conversion").get("actor",""))
		h.check("no conversion penalty",true,npc.limit()==8 and npc.vacancies.is_empty())
		if not await course._fill(h,8): return
		var new_id: String = npc.actors.keys().back()
		var current: Dictionary = npc.actors[new_id].token
		var fresh: Dictionary = npc.subject(current)
		h.check("same representation and name, new actor",true,watch!=new_id and fresh.name=="Zoë d'Arcy" and not fresh.attempted and npc.visuals.live[new_id].area.get_instance_id()==node)
		h.check("stale interaction and outcome refused",true,npc.subject(old).is_empty() and not npc.interact(h.core.interactions,old,"talk") and provider.commit(npc,old,"death").is_empty() and npc.subject(current)==fresh and provider.spoken.is_empty())
		if not h.result().ok: return
		h.expected.old_person = current
		h.expected.revoked = old
		await h._save("outside")
		return
	h.check("old calls remain expired",true,not npc.interact(h.core.interactions,h.expected.old_person,"talk") and not npc.interact(h.core.interactions,h.expected.revoked,"info") and provider.spoken.is_empty())
	h.check("new source applied without renaming",true,p.banks[BANK].female==[["Léa"]] and npc.actors.has(h.expected.old_person.actor))
	var death: Dictionary = npc.actors[walker].token
	h.check("one death",true,provider.commit(npc,death,"death").get("actor")==walker)
	if not h.result().ok: return
	await course.use._press(h,KEY_2)
	if not await course._trip(h,course.use,"building"): return
	await h.frames(8)
	h.check("released street",true,npc.actors.is_empty() and npc.visuals._spare.is_empty() and npc.visuals.live.is_empty() and npc.motion._buckets.is_empty())
	await course._leave(h)
	if not h.result().ok: return
	if not await course._fill(h,7): return
	await h.frames(32)
	h.check("stricter refill rule",true,npc.actors.size()==7 and npc.limit()==7 and npc.vacancies=={SITE:1})
	h.check("future names only",true,npc.actors.values().all(func(row):return row.person.name=="Léa d'Arcy" and not row.person.attempted))
	if not h.result().ok: return
	await _view(h,course)

func _view(h, course) -> void:
	var npc: RefCounted = h.core.civilians
	var terrain := preload("res://tests/terrain_play_cases.gd").new()
	h.observations.placements = []
	var m: RefCounted = npc.motion
	for id: String in npc.actors:
		if npc.actors[id].person.role!="ordinary": continue
		var pose: Dictionary = m.poses[id]
		for direction: Vector3 in m.DIRECTIONS:
			var stand: Vector3 = m.support(pose.foot+direction*2.65)
			if not stand.is_finite() or not m.clear_segment(id,pose.foot,stand): continue
			if h.core.player_combat.drawn_intent(): h.check("sheathe",true,h.core.player_combat.request_ready().ok)
			if not await terrain._place(h,stand.x,stand.z,0): return
			course._target(h,id)
			await h.frames(5)
			h.check("installed appearance at modified approach",true,npc.actors[id].idle and npc.actors[id].person.archive==455 and npc.visuals.live[id].record==5)
			if h.rendered: await h.capture(h.host,"new-name")
			return
	h.check("ordinary mod subject",true,false)
