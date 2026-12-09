extends "res://tests/enemy_spellcasting_cases.gd"
## Real package/loose publication to actual NPC selection, MAGIC and AV.
var review_root := ""
var policies := {}
var spell_catalog := {}
var remove_on_start := ""
func remove_started(event: Dictionary) -> void:
	if event.actor != remove_on_start: return
	remove_on_start = ""
	core.enemies.cancel(core.provider,event.session,core.enemies._actors[event.actor])
func envelope(domain: String, path: String, operation: String, entries: Array) -> Dictionary:
	return {"domain":domain,"path":path,"operation":operation,"entries":entries}
func install_casters() -> void:
	super.install_casters()
	review_root = host.controller.mods.root.path_join("Mods/EnemySpells")
	var package: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(review_root.path_join("mod.json")))
	package.content.append_array(["review-spells.json","review-source.json","review-purposes.json","review-actor.json","review-image.json","review-visual.json","review-exports.json","review-av.json"])
	package.capabilities.append_array(["data.magic-definitions-v1","data.item-spell-inputs-v1","data.enemy-visuals-v1","data.media-v1","data.spell-presentation-v1"])
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/enemy_spells.json")).entries
	var bolt: Dictionary = entries.filter(func(e: Dictionary): return e.id == "enemy-fire-dart")[0].value.duplicate(true)
	bolt.name = "Renamed mod bolt"; bolt.effects[0].settings.magnitude.base_min = 7; bolt.effects[0].settings.magnitude.base_max = 7
	var unsafe := bolt.duplicate(true); unsafe.name = "Unsafe mixed bundle"; unsafe.effects.append(component("lesser-damage-health",1000000000)); unsafe.effects[1].settings.magnitude.plus_min = 1000000000; unsafe.effects[1].settings.magnitude.plus_max = 1000000000
	spell_catalog = envelope(Magic.DOMAIN,"catalog","add",[{"id":"review-enemy-bolt","value":bolt},{"id":"review-unsafe-bundle","value":unsafe}])
	write(review_root.path_join("review-spells.json"),JSON.stringify(spell_catalog))
	var bytes := PackedByteArray(); bytes.resize(89)
	bytes[0] = 10; bytes[1] = 8
	for i in range(2,6): bytes[i] = 255
	bytes[6] = 4; bytes[23] = 100; bytes[25] = 1; bytes[32] = 1; bytes[33] = 1; bytes[36] = 1
	var name_bytes := "Mod classic heal".to_ascii_buffer()
	for i in name_bytes.size(): bytes[47+i] = name_bytes[i]
	var decoded: Dictionary = Magic.Inputs.Formats.decode("spells-std-v1",bytes,"controlled://enemy-spell-mod-review")
	var source: Dictionary = decoded.records["0"]; source.erase("kind")
	write(review_root.path_join("review-source.json"),JSON.stringify(envelope(Magic.Inputs.DOMAIN,"catalog","add",[{"id":"review-classic-heal","value":Magic.Inputs.value("spell_source",source,["spell:0"])}])))
	policies = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/spellcasting.json"))
	var tactics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(review_root.path_join("tactics.json"))).entries[0].value
	var review := tactics.duplicate(true); review.order = ["ranged","self","close","melee"]
	policies.entries[0].value = tactics
	policies.entries.append({"id":"review-policy","value":review})
	for id in ["review-enemy-bolt","review-unsafe-bundle","review-classic-heal"]:
		var purpose := {"schema":Tactics.VERSION,"kind":"spell","purpose":"heal-self" if id == "review-classic-heal" else "harm","provenance":{"fixture":"Actual supported family / native and classic stable IDs"}}
		if id == "review-classic-heal": purpose.merge({"below_percent":65,"missing_health":1})
		policies.entries.append({"id":id,"value":purpose})
	policies.operation = "replace"; policies.entries.reverse()
	write(review_root.path_join("review-purposes.json"),JSON.stringify(policies))
	var tiers := []
	for i in 7: tiers.append(["review-unsafe-bundle","review-enemy-bolt","review-classic-heal","enemy-lesser-heal"])
	write(review_root.path_join("review-actor.json"),JSON.stringify(envelope("npc.archetypes","catalog","patch",[{"id":"dungeon-orc-shaman","value":{"spellcasting":"review-policy","spells":{"mode":"class-tiers","entries":[],"tiers":tiers}}}])))
	var image := Image.create(64,64,false,Image.FORMAT_RGBA8); image.fill(Color("ca4fa0")); image.save_png(review_root.path_join("cast.png"))
	write(review_root.path_join("review-exports.json"),JSON.stringify(MediaFixture.envelope("exports","add",[MediaFixture.export_entry("cast","cast.png")])))
	write(review_root.path_join("review-image.json"),JSON.stringify(envelope("av.enemy-visuals","catalog","add",[{"id":"review-cast-image","value":{"schema":"enemy-visuals-v1","kind":"image","source":{"kind":"media","provider":"enemy.spells.fixture","key":"cast"},"world_size":[1.5,2.0],"pivot":[0.5,1],"provenance":{"fixture":"Distinct package cast image, actual MEDIA decoder"}}}])))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/casting_visuals.json")).entries.filter(func(e: Dictionary): return e.id == "classic-21-male")[0].value
	for direction: Dictionary in profile.states.cast.directions: direction.images = ["review-cast-image","review-cast-image"]; direction.strike = 1
	write(review_root.path_join("review-visual.json"),JSON.stringify(envelope("av.enemy-visuals","catalog","patch",[{"id":"classic-21-male","value":{"states":profile.states}}])))
	write(review_root.path_join("review-av.json"),JSON.stringify(envelope("av.spells","profiles","patch",[{"id":"default","value":{"spells":{"review-enemy-bolt":"cold"}}}])))
	write(review_root.path_join("mod.json"),JSON.stringify(package))
	var loose := envelope(Tactics.DOMAIN,"profiles","patch",[{"id":"review-policy","value":{"order":["self","ranged"],"movement":{"mode":"slow","multiplier":0.25}}}])
	write(host.controller.mods.root.path_join("Overrides/enemy-tactics.json"),JSON.stringify(loose))
	write(sandbox.path_join("captured-enemy-tactics.json"),JSON.stringify(loose))
	host.controller.mods.rescan()
func pre_entry_cases() -> bool:
	if stage != "mod-invalid": return true
	var original := policies.duplicate(true)
	var bad_cases := []
	var bad := original.duplicate(true); bad.entries = bad.entries.filter(func(e: Dictionary): return e.id != "review-enemy-bolt"); bad_cases.append(bad)
	bad = original.duplicate(true); bad.entries.filter(func(e: Dictionary): return e.id == "review-policy")[0].value.ranged.odds.denominator = 0; bad_cases.append(bad)
	bad = original.duplicate(true); bad.entries.filter(func(e: Dictionary): return e.id == "review-classic-heal")[0].value.purpose = "buff"; bad_cases.append(bad)
	for i in bad_cases.size():
		write(review_root.path_join("review-purposes.json"),JSON.stringify(bad_cases[i])); host.controller.mods.rescan(); host.controller.check_content()
		check("invalid complete AI candidate rejects "+str(i),false,host.controller.prepared_content.ok)
		check("invalid candidate publishes no MAGIC "+str(i),true,host.controller.providers.magic_data._index.is_empty())
	write(review_root.path_join("review-purposes.json"),JSON.stringify(original)); host.controller.mods.rescan(); host.controller.check_content()
	check("repaired complete AI candidate validates",true,host.controller.prepared_content.ok)
	var actor_path := review_root.path_join("review-actor.json")
	var actor_input: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(actor_path))
	var bad_actor := actor_input.duplicate(true); bad_actor.entries[0].value.spells.tiers[6] = ["missing-spell"]
	write(actor_path,JSON.stringify(bad_actor)); host.controller.mods.rescan(); host.controller.check_content()
	check("unused assigned tier rejects missing spell",false,host.controller.prepared_content.ok)
	write(actor_path,JSON.stringify(actor_input)); host.controller.mods.rescan(); host.controller.check_content()
	check("all repaired tier references validate",true,host.controller.prepared_content.ok)
	return false
func exercise_cast(actor: String) -> void:
	var scope: String = core.snapshot().session
	check("renamed/reordered policy binds by ID","review-policy",core.enemy_spells._states[actor].policy)
	check("loose preference beats package preference",["self","ranged"],core.enemy_spells._policies["review-policy"].order)
	check("loose casting movement reaches actual owner",{"mode":"slow","multiplier":0.25},core.enemy_spells.movement_permission(actor))
	core.gates.release(hold,"casting-test"); hold = 0
	var motion: Dictionary = core.movement._context(actor,core.sensing.movement_intent(scope,actor))
	check("casting slow reaches the real MOVE context",["reduced",true,0.25],[motion.get("attack_movement"),motion.get("casting"),motion.get("attack_multiplier")])
	hold = core.gates.acquire("casting-test",scope,["simulation"])
	await render_frames(2); shell.enemy_visuals.render()
	check("package cast art reaches live sprite","review-cast-image",shell.enemy_visuals.instances[actor].image)
	var unsafe: Dictionary = core.magic.definition("review-unsafe-bundle")
	check("mixed unsafe spell is skipped before admission",false,core.health_effects.ai_useful(scope,actor,core.player_actor,unsafe.spell,{"purpose":"harm"}).useful)
	var classic: Dictionary = core.magic.definition("review-classic-heal")
	check("complete classic spell resolves through real provider",true,classic.ok and not classic.controlled)
	var npc: Dictionary = core.enemies.persistence.capture_records(core.provider,scope).payload
	var payloads := {"base/npc":npc,"base/magic":{"actors":core.magic._actors.duplicate(true)},"base/enemy-spells":core.enemy_spells.persistence.capture_state()}
	check("actual owner links validate",true,core.enemy_spells.persistence.save_validate_links(payloads).ok)
	var missing := payloads.duplicate(true); missing["base/magic"].actors.erase(actor)
	check("orphaned tactical knowledge rejects",false,core.enemy_spells.persistence.save_validate_links(missing).ok)
	missing = payloads.duplicate(true); missing["base/enemy-spells"].states.erase(actor)
	check("autonomous knowledge without cadence rejects",false,core.enemy_spells.persistence.save_validate_links(missing).ok)
	await super.exercise_cast(actor)
	check("custom offensive stable ID actually casts",true,starts.any(func(e: Dictionary): return e.spell == "review-enemy-bolt"))
	check("custom stable spell reaches shared AV mapping","cold",shell.spell_presentation.profile("review-enemy-bolt","fire").id)
	# Editing captured loose bytes after publication cannot hot-swap tactics.
	write(host.controller.mods.root.path_join("Overrides/enemy-tactics.json"),JSON.stringify(envelope(Tactics.DOMAIN,"profiles","patch",[{"id":"review-policy","value":{"order":["melee"]}}])))
	host.controller.check_content()
	check("live tactics remain content locked",["self","ranged"],core.enemy_spells._policies["review-policy"].order)
	check("settled tactical claims have been released",{},core.enemy_spells._claims)
	check("omitted melee fallback reaches COMBAT refusal",true,core.enemy_spells.blocks_melee(actor,core._calendar_current))
	check("next real ranged action is available for callback removal",true,next_ranged(actor))
	if core.casting.casting(actor): check("previous cast can finish before callback removal",true,tick(500).ok)
	core.casting.started.connect(remove_started); remove_on_start = actor
	for i in 16:
		if remove_on_start.is_empty(): break
		var r := tick(50)
		check("actor-removal callback settles exact interval",true,r.ok)
	check("actual coordinator removes selected actor",false,core.enemies.sensory_actor(scope,actor).ok)
	check("removed actor has no dangling tactical decision",{},core.enemy_spells._decision)
	check("removed actor has no recovery hold",0,core.enemy_spells._hold)
	check("removed actor releases assigned knowledge",false,core.magic.initialized(scope,actor))
