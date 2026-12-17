extends "res://tests/ph_back_room_cases.gd"
## Managed additions, a later loose winner and two local random-source bindings.
const PACKAGE := "junction.review"
var package_dir := ""

func expected_actor(marker: String) -> String:
	return "junction-tall" if marker == "00000" else "junction-east"

func file(path: String, domain: String, resource: String, entries: Array, operation := "add") -> void:
	write(path,JSON.stringify({"domain":domain,"path":resource,"operation":operation,"entries":entries}))

func mod_row(id: String, value: Dictionary) -> Dictionary:
	return {"id":id,"value":value}

func install_overrides(mods: RefCounted) -> void:
	package_dir = mods.root.path_join("Mods/Junction")
	var package: Dictionary = manifest(PACKAGE)
	package.capabilities = ["data.npc-archetypes-v1","data.npc-movement-v1","data.npc-sensing-v1","data.enemy-attacks-v1"]
	package.content = ["motion.json","actor.json","sense.json","melee.json"]
	write(package_dir+"/mod.json",JSON.stringify(package))
	var catalog := {}
	for entry: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/dungeon_enemies.json")).entries:
		catalog[entry.id] = entry.value
	# The east resident starts across the solid door, just inside the
	# extended start range and outside the unextended commitment range.
	var attacks: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/enemy_attacks.json")).entries
	var melee: Dictionary = attacks.filter(func(entry): return entry.id == "orc")[0].value
	melee.reach = 6.75; melee.metres_per_reference = 2.0; melee.prediction_metres = 0.0
	file(package_dir+"/melee.json","combat.enemy-attacks","profiles",[mod_row("junction-reach",melee)])
	file(mods.root.path_join("Overrides/prediction.json"),"combat.enemy-attacks","profiles",[mod_row("junction-reach",{"prediction_metres":1.0})],"patch")
	var profiles: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/movement.json")).entries
	var motion: Dictionary = profiles.filter(func(p): return p.id == "door-capable")[0].value
	var sense: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/sensing.json")).entries[0].value
	sense.noise_acquisition = true
	sense.stealth_requires_clear_path = false
	sense.hearing_grid = 0.4
	sense.hearing_radius = 1.0
	file(package_dir+"/sense.json","npc.sensing","policies",[mod_row("junction-hearing",sense)])
	file(mods.root.path_join("Overrides/cover.json"),"npc.sensing","policies",[mod_row("junction-hearing",{"stealth_requires_clear_path":true})],"patch")
	var layout_path: String = mods.root.path_join("Overrides/border-layout.json")
	var layout: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
	var additions := [mod_row("junction-body",catalog["dungeon-orc-body"].merged({"height":2.4},true))]
	for source: Dictionary in layout.entries[0].value.data.population.sources:
		if source.placement != "placement-00004" or source.record not in ["record-00000","record-00001"]: continue
		var id := expected_actor(source.record.trim_prefix("record-"))
		var actor: Dictionary = catalog["dungeon-orc"].duplicate(true)
		actor.movement = id; actor.sensing = "junction-hearing"
		if id == "junction-tall": actor.body = "junction-body"
		else: actor.attack = "junction-reach"
		additions.append(mod_row(id,actor))
		source.selection.id = id+"-source"
		var profile: Dictionary = catalog["ground-melee-baseline"].duplicate(true)
		profile.correlation = "source"
		profile.candidates = [{"archetype":id,"weight":1}]
		additions.append(mod_row(source.selection.id,profile))
	write(layout_path,JSON.stringify(layout))
	file(package_dir+"/actor.json","npc.archetypes","catalog",additions)
	var refusal := stage == "back-rooms-refusal"
	var tall: Dictionary = motion.merged({"speed":1.0,"door_reach":1.0,"bash_doors":false,"automatic_clearance":not refusal,"clearance_height":1.55,"detour_probes":0},true)
	var east: Dictionary = motion.merged({"open_doors":not refusal,"bash_doors":refusal,"detour_probes":0,"speed":6.0},true)
	file(package_dir+"/motion.json","npc.movement","profiles",[mod_row("junction-east",east),mod_row("junction-tall",tall)])
	file(mods.root.path_join("Overrides/reach.json"),"npc.movement","profiles",[mod_row("junction-east",{"door_reach":1.5 if refusal else 0.1})],"patch")
	if stage == "back-rooms-invalid":
		package.content.append_array(["z-bad-link.json","z-bad-reach.json","z-bad-stealth.json","z-bad-melee.json"])
		file(package_dir+"/z-bad-melee.json","combat.enemy-attacks","profiles",[mod_row("junction-reach",{"reach":-1})],"patch")
		write(package_dir+"/mod.json",JSON.stringify(package))
		file(package_dir+"/z-bad-stealth.json","npc.sensing","policies",[mod_row("stock",{"stealth_requires_clear_path":1})],"patch")
		file(package_dir+"/z-bad-link.json","npc.archetypes","catalog",[mod_row("junction-tall",{"movement":"missing"})],"patch")
		file(package_dir+"/z-bad-reach.json","npc.movement","profiles",[mod_row("junction-tall",{"door_reach":-1})],"patch")
		file(mods.root.path_join("Overrides/name.json"),"npc.archetypes","catalog",[mod_row("junction-tall",{"public_name":"Tower Guard"})],"patch")
	mods.rescan(); mods.edit(PACKAGE,"toggle")

func invalid() -> void:
	var defs: RefCounted = host.controller.providers.definitions
	var failed: Dictionary = host.controller.prepared_content
	observations.rejections = failed.get("issues",[])
	check("invalid candidate unpublished",true,not failed.ok and defs._active.is_empty() and core.enemies._actors.is_empty())
	if failed.ok: return
	check("missing link attributed before later name edit",true,observations.rejections.any(func(issue): return issue.get("provider",{}).get("file") == "z-bad-link.json" and issue.get("target") == "missing" and issue.omittable))
	var invalid_reach := false
	var invalid_flag := false
	var invalid_melee := false
	for issue: Dictionary in observations.rejections:
		if issue.kind != "invalid" or not issue.omittable: continue
		var source: Variant = JSON.parse_string(issue.source)
		if source is Dictionary and source.file == "z-bad-stealth.json" and "Boolean Stealth" in issue.reason: invalid_flag = true
		if source is Dictionary and source.file == "z-bad-reach.json" and "Bounded metres" in issue.reason: invalid_reach = true
		if source is Dictionary and source.file == "z-bad-melee.json" and "Bounded reach" in issue.reason: invalid_melee = true
	check("invalid melee reach attributed despite later loose prediction",true,invalid_melee)
	check("invalid Stealth rule attributed to the managed patch",true,invalid_flag)
	check("out-of-range reach attributed to the patch",true,invalid_reach)
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(package_dir+"/mod.json"))
	package.content.erase("z-bad-link.json"); package.content.erase("z-bad-reach.json"); package.content.erase("z-bad-stealth.json")
	package.content.erase("z-bad-melee.json")
	write(package_dir+"/mod.json",JSON.stringify(package))
	host.controller.mods.rescan()
	host.controller.check_content()
	check("corrected candidate prepares",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	var actor: Dictionary = defs.query("npc.archetypes","catalog","junction-tall").record
	check("later name survives repaired link",["Tower Guard","junction-tall"],[actor.value.public_name,actor.value.movement])

	var attack: Dictionary = defs.query("combat.enemy-attacks","profiles","junction-reach").record
	check("prediction survives correction",[6.75,1.0,"@loose"],[attack.value.reach,attack.value.prediction_metres,attack.fields.prediction_metres.provider])

func course() -> void:
	var defs: RefCounted = host.controller.providers.definitions
	var attack: Dictionary = defs.query("combat.enemy-attacks","profiles","junction-reach").record
	check("managed melee and loose prediction",[PACKAGE,"@loose"],[attack.fields.reach.provider,attack.fields.prediction_metres.provider])
	var melee: Dictionary = core.combat.profile(actors[1]).value
	var contact = preload("res://scripts/combat/melee_contact.gd")
	check("prediction applies only at start",[14.5,13.5],[contact.contact_reach(melee,true),contact.contact_reach(melee,false)])
	var base := melee.duplicate(true); base.prediction_metres = 0.0
	check("live capsule falls inside only the extended start",[true,false],[
		contact.outside_player_reach(core,scope,actors[1],core.world._ticket,base),
		contact.outside_player_reach(core,scope,actors[1],core.world._ticket,melee)])
	var senses: Dictionary = defs.query("npc.sensing","policies","junction-hearing").record
	check("stable sensing identity, loose cover winner",[PACKAGE,"@loose",true],[senses.identity.package,senses.fields.stealth_requires_clear_path.provider,senses.value.stealth_requires_clear_path])
	var policy: Dictionary = defs.query("npc.movement","profiles","junction-east").record
	var refusal := stage == "back-rooms-refusal"
	check("stable origin, loose reach", [PACKAGE,"@loose"],[policy.identity.package,policy.fields.door_reach.provider])
	var p: Dictionary = core.movement.profile(actors[1]).value
	check("winner at consumer",[not refusal,refusal,1.5 if refusal else 0.1,0],[p.open_doors,p.bash_doors,p.door_reach,int(p.detour_probes)])
	await step("idle",20)
	for actor: String in actors:
		check("cover winner reaches "+actor,true,core.sensing._profiles[actor].stealth_requires_clear_path)
	if stopped or samples.is_empty(): return
	# Settling onto the floor is performed vertical motion. A profile with
	# noise acquisition can hear it on the south side, before player input.
	check("both start undetected",true,samples.front().pair.all(func(b): return not b.prior))
	check("cover blocks Stealth during arrival",true,samples.all(func(r): return r.pair.all(func(b): return b.stealth.is_empty())))
	check("arrival audible only on south side",true,samples.any(func(r): return r.pair[0].sense == "hearing") and samples.all(func(r): return not r.pair[1].prior))
	if stopped: return
	var south: String = actors[0]
	core.combat._prepare_step_read()
	check("distant audible player misses before admission",true,core.combat._outside_start_reach(south,core.combat.profile(south).value))
	check("extended initiation needs full contact",false,core.combat._outside_start_reach(south,melee))
	core.combat._waiting_read = null
	await walk_to(Vector3(60.8,0,-22.4),"noise")
	# Stay aligned until the long-room actor reaches the panel. An early
	# withdrawal leaves a legitimate hearing area behind the frame.
	await step("aligned",110)
	key(KEY_SHIFT,true); key(KEY_S,true)
	await step("back",50)
	key(KEY_SHIFT,false); key(KEY_S,false)
	await step("pursuit",55)

func verify_course() -> void:
	var refusal := stage == "back-rooms-refusal"
	for i in 2:
		var first := samples.find_custom(func(r): return r.pair[i].prior)
		check("noise acquires through door "+actors[i],true,first >= 0 and samples[first].pair[i].sense == "hearing" and samples[first].pair[i].door[0] == 0 and samples[first].pair[i].stealth.is_empty())
		check("validated body "+actors[i],true,samples.all(func(r): return r.pair[i].clear))
	var expected := "door_ineligible" if refusal else "door_wait"
	check("opening permission and reach are independent",true,samples.any(func(r): return r.pair[1].action == expected and r.pair[1].first == BLOCK+"00006"))
	check("east cannot open or bash unlocked door",0,play_doors._states[BLOCK+"00006"].revision)
	check("only south opens",true,observations.cues.size() == 1 and observations.cues[0][3].get("actor") == actors[0] and play_doors._states[BLOCK+"00007"].open)
	check("shortening follows the winning policy",not refusal,samples.any(func(r): return is_equal_approx(r.pair[0].shape,1.55)))
	check("physical passage needs clearance",not refusal,samples.any(func(r): return r.pair[0].crossed))
	check("full height at rest",true,is_equal_approx(samples.back().pair[0].shape,2.4))
