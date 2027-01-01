extends "res://tests/ph_population_play_cases.gd"
## Incoming melee only. Read events synchronously, before the owners release them.
const Files = preload("res://tests/ph_crossing_mods.gd")
const LANE := Vector3(16,38.4,-19.2)
const PACKAGE := "orc.preference"
const DOMAIN := "combat.physical"
var subject := ""
var session := ""
var frame := 0
var hp_before := 0
var moves := {}
var hits := []
var right := {}
var meter: Meter
var variant := ""

class Meter extends "res://scripts/item/equipment.gd":
	var reads := 0
	var visits := 0
	func attack_sources(scope: String, actor: String) -> Dictionary:
		reads += 1
		visits += _actors.get(actor,{}).get("items",{}).size()
		return super.attack_sources(scope,actor)

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h
	shell = host.session_shell
	core = shell.core
	sandbox = fixture.sandbox
	stage = fixture.stage
	variant = stage.trim_suffix("-reader")
	if variant == "orc-cost":
		meter = Meter.new(core.items)
		core.items.equipment = meter
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	var seed_bytes: PackedByteArray = fixture.inputs.seed.hex_decode()
	core.randomness._material_provider = func(_ticket, _mode): return Seeds.validate_material(seed_bytes)
	var c: RefCounted = host.controller
	if not publish(fixture):
		observations.failure = c.prepared_content
		check("publication ready",true,false)
		return finish_population()
	# The compatible reader may already have committed its menu on startup.
	var entered: Dictionary = c.continue_to_menu("save" if stage == "orc-loose" else "run")
	var registry: RefCounted = c.providers.definitions
	check("content locked",true,entered.ok and c.mods.locked and registry.prepare(c.mods).kind == "locked")
	check("installed plan",variant in ["orc-installed","orc-loose","orc-loose-weak"],c.mods.available().has(PACKAGE))
	if not result().ok: return finish_population()
	var policy: Dictionary = registry.query(DOMAIN,"profiles","stock").record
	var preference: String = policy.value.get("source_preference","stronger-average")
	var provider: String = policy.fields.get("source_preference",{}).get("provider","omitted")
	observations.preference = [preference,provider]
	if variant == "orc-installed": check("installed policy",["natural",PACKAGE],observations.preference)
	elif variant.begins_with("orc-loose"): check("loose policy",["weapon","@loose"],observations.preference)
	elif variant == "orc-reset": check("legacy default",["stronger-average","omitted"],observations.preference)
	else: check("shipped policy",["stronger-average","@shipped/physical-combat-v1"],observations.preference)
	host.render()
	shell.synchronize_startup()
	host.set_physics_process(false)
	if stage.ends_with("-reader"):
		await read_settled()
	elif await preload("res://tests/ph_potion_cases.gd").created_player(self):
		session = core.snapshot().session
		await exercise_orc()
	if core.snapshot().ready and core.gates.simulation(): await return_title()
	return finish_population()

func publish(fixture: Dictionary) -> bool:
	var c: RefCounted = host.controller
	var mods: RefCounted = c.mods
	var root: String = mods.root.path_join("Mods/Preference")
	var path := root.path_join("policy.json")
	var loose: String = mods.root.path_join("Overrides/preference.json")
	var installed := variant in ["orc-installed","orc-loose","orc-loose-weak","orc-reset"]
	if stage.ends_with("-reader"):
		if not mods.locked: c.select_folder(fixture.classic_source)
		return c.prepared_content.ok
	if variant == "orc-retry":
		# Ensure the interrupted first marker has a real single-use payload.
		var dose := {"id":"ordinary-weapon-poison","value":{"minimum_level":1,"chance":100,"pool":["inflict-poison-nux-vomica"]}}
		if not Files._put(mods.root.path_join("Overrides/dose.json"),Files.envelope("npc.archetypes","catalog","patch",[dose])): return false
	if variant in ["orc-dual","orc-retry"]:
		# Valid outfit with the off hand allocated first.
		var slots := []
		for pair in [["left-hand","dfu-item-113"],["right-hand","dfu-item-118"]]:
			slots.append({"id":pair[0],"choices":[{"percent":100,"profiles":[pair[1]]}]})
		var data := Files.envelope("npc.archetypes","catalog","patch",[{"id":"dungeon-variant-0","value":{"slots":slots}}])
		if not Files._put(mods.root.path_join("Overrides/hands.json"),data): return false
	if installed:
		var package := manifest(PACKAGE)
		package.capabilities = ["data.physical-combat-v1"]
		package.content = ["policy.json"]
		var patch := Files.envelope(DOMAIN,"profiles","patch",[{"id":"stock","value":{"source_preference":"natural"}}])
		if not Files._put(root.path_join("mod.json"),package) or not Files._put(path,patch): return false
		if variant != "orc-installed":
			var winner := patch.duplicate(true)
			winner.entries[0].value.source_preference = "weapon"
			if not Files._put(loose,winner): return false
		if variant == "orc-reset":
			if not Files._enable(mods,PACKAGE): return false
			if DirAccess.remove_absolute(loose) != OK: return false
			mods.edit(PACKAGE,"toggle")
			check("installed policy disabled",false,mods.rows().any(func(r): return r.id == PACKAGE and r.enabled))
			# Replace addresses the entire resource. Keep all bundled records
			# and omit only the optional field on the shared policy.
			var profiles := []
			for document in preload("res://scripts/data/physical_combat.gd").new().bundled_contributions():
				profiles.append_array(JSON.parse_string(document.bytes.get_string_from_utf8()).entries)
			for entry in profiles:
				if entry.id == "stock": entry.value.erase("source_preference")
			if not Files._put(loose,Files.envelope(DOMAIN,"profiles","replace",profiles)): return false
		var weapon := "dfu-item-114" if variant in ["orc-loose-weak","orc-reset"] else "dfu-item-118"
		var blade := {"id":"blade","mode":"fixed","profile":weapon,"parameters":{"body":"male-human","category":"weapon","material":"steel","style":"default","quantity":1},"equipped":true,"required":true}
		var kit := {"id":"dungeon-orc-loadout","value":{"quality":"fixed","entries":[blade]}}
		if not Files._put(mods.root.path_join("Overrides/kit.json"),Files.envelope("npc.archetypes","catalog","patch",[kit])): return false
		if weapon == "dfu-item-114":
			if not Files._put(mods.root.path_join("Overrides/weak.json"),Files.envelope(DOMAIN,"profiles","patch",[{"id":weapon,"value":{"range":[1,4]}}])): return false
		# Loose records are frozen on first preparation, even on rejection.
		# Repair only the installed package during same-process recovery.
		if variant == "orc-installed":
			var invalid := patch.duplicate(true)
			invalid.entries[0].value.source_preference = "both"
			if not Files._put(path,invalid) or not Files._enable(mods,PACKAGE): return false
			c.select_folder(fixture.classic_source)
			observations.rejected = c.prepared_content.get("issues",[])
			check("unsupported policy fails atomically",[false,-1,false],[c.prepared_content.ok,c.providers.definitions.content_ticket(),mods.locked])
			check("diagnostic identifies installed policy",true,observations.rejected.any(func(issue):
				return issue.get("record") == "stock" and issue.get("provider",{}).get("provider") == PACKAGE and issue.get("reason") == "Unsupported enemy source preference."))
			if not Files._put(path,patch): return false
	if installed and variant != "orc-reset" and not Files._enable(mods,PACKAGE): return false
	mods.rescan()
	if variant == "orc-installed": c.check_content()
	else: c.select_folder(fixture.classic_source)
	return c.prepared_content.ok

func hp() -> int:
	return core.actors.vital_projection(session,core.player_actor).current.health

func gear(actor: String) -> Array:
	var rows := []
	for slot: Dictionary in core.items.equipment._actors.get(actor,{}).get("items",{}).values():
		var record: Dictionary = core.items.inspect(session,slot.id).record
		rows.append([slot.slot,record.id.number,record.profile,record.material,record.condition,record.state.get("coating",{}),record.state.enchanted])
		if actor == subject and slot.slot == "right-hand": right = record
	rows.sort_custom(func(a,b): return a[0] < b[0])
	return rows

func settled_state() -> Dictionary:
	return {"hp":hp(),"gear":gear(subject),"player":gear(core.player_actor),"serial":core.combat._serial,"cooldown":core.combat.melee_remaining_ns(subject)}

func read_settled() -> void:
	var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("orc.json")))
	check("writer state",true,decoded.ok)
	if not decoded.ok: return
	subject = decoded.value.actor
	await load_slot(decoded.value.identity)
	check("settled load",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	session = core.snapshot().session
	observations.restored = settled_state()
	check("HP, condition, equipment and interval",true,Equal.equal_input(decoded.value.state,observations.restored))
	check("no replay",[0,0,0],[core.randomness.snapshot().sources.combat.logical_count,core.physical._targets.size(),core.combat._outcomes.size()])
	observations.orc_complete = true

func on_hit(e: Dictionary) -> void:
	if e.actor != subject or e.target != core.player_actor: return
	var c: Dictionary = e.component
	var n: Dictionary = c.numeric
	var key := JSON.stringify([e.operation,c.id,e.target])
	var decision: Dictionary = shell.combat_feedback.decisions.get(key,{})
	var a: Dictionary = core.combat._states[subject].attack
	var actual := hp()
	var marker := int(a.sequence.markers[a.cursor-1])
	var row := {"tick":frame,"marker":marker,"attack":e.attack,"operation":e.operation,"source":e.source,"component":c,
		"before":hp_before,"after":actual,"decision":decision.duplicate(true),"flash":shell.combat_feedback._flash_remaining,
		"started":shell.combat_feedback.playback.voices.get(key+":impact",{}).get("started",false),
		"distance":e.point.distance_to(e.swing_origin),"gear":gear(subject)}
	hits.append(row)
	check("distinct operation "+e.operation,e.attack+("-m2" if a.cursor == 2 else ""),e.operation)
	check("contact time and reach "+e.operation,true,n.input.elapsed_ms == marker*100 and row.distance <= 2.25001)
	check("one physical debit "+e.operation,[c.D0,c.Dp,c.actual_loss],[c.Dp,c.actual_loss,hp_before-actual])
	var natural := variant in ["orc-installed","orc-reset"]
	check("one route "+e.operation,["monster",0,"first"] if natural else ["weapon",8,"weapon"],[n.input.route,n.input.strength,c.id])
	check("captured source "+e.operation,"natural" if natural else "weapon",e.source.kind)
	if not natural: check("captured right hand "+e.operation,right.id,e.source.get("id"))
	if c.kind == "positive":
		var damage: int = 1+n.draws.damage+(0 if natural else 8+n.input.material_damage)
		check("base plus modifiers "+e.operation,[damage,hp_before,actual],[c.D0,c.physical.before,c.physical.after])
		check("impact cue "+e.operation,true,decision.get("sound") != null and row.flash > 0)
		# During retained delivery the physical recovery hold is still active.
		if variant == "orc-retry" and hits.size() == 1:
			var diagnostic: Dictionary = shell.combat_feedback.diagnostics.get(key+":impact",{})
			check("no late one-shot under hold",[false,false,"paused-one-shot-omitted"],
				[core.gates.simulation(),row.started,diagnostic.get("kind")])
		else: check("impact playback "+e.operation,true,row.started)
		check("wear and hooks "+e.operation,[int(not natural),not natural,not natural],
			[c.outcomes.wear.get("results",[]).size(),n.hooks.has("combat.weapon-hit"),n.hooks.has("combat.weapon-damage")])
	else: check("no damage draw "+e.operation,false,n.draws.has("damage"))
	hp_before = actual

func retry_pair(a: Dictionary) -> void:
	var start: Dictionary = core.combat.presentation(session,subject)
	var hold: int = core.gates.acquire("orc-pause",session,["simulation","input"])
	await tick(1,0.55)
	check("paused windup",start,core.combat.presentation(session,subject))
	core.gates.release(hold,"orc-pause")
	core.physical.faults.after_health_commit = true
	await tick(1,0.55)
	core.physical.faults.clear()
	var packet: Dictionary = shell._attack_recovery_packet.duplicate(true)
	check("lost first health acknowledgement",true,not packet.is_empty() and a.cursor == 1 and a.pending.get("operation") == a.id and hits.is_empty())
	if packet.is_empty(): return
	var committed: Dictionary = core.physical._targets[a.id].component.duplicate(true)
	var before: int = core.randomness.snapshot().sources.combat.logical_count
	var debited := hp()
	var worn := gear(subject)
	var exposure: Dictionary = committed.outcomes.payload
	check("first marker spent right-hand dose",true,exposure.get("spent",false) and right.state.get("coating",{}).is_empty())
	var exposure_draws: int = core.randomness.snapshot().sources["magic-conditions"].logical_count
	check("HP already debited",committed.Dp,hp_before-debited)
	check("SAVE still refused",false,core.combat.native_capture().ok)
	var resumed: Dictionary = shell.retry_enemy_attacks()
	check("resume crossed markers exactly once",[true,[a.id,a.id+"-m2"]],[resumed.ok,hits.map(func(h): return h.operation)])
	if not resumed.ok or hits.size() != 2: return
	var after: int = core.randomness.snapshot().sources.combat.logical_count
	check("only second strike draws",hits[1].component.draws.size(),after-before)
	check("no payload reroll",exposure_draws,core.randomness.snapshot().sources["magic-conditions"].logical_count)
	observations.exposure_draws = exposure_draws
	check("no second exposure","explicit-none",hits[1].component.outcomes.payload.kind)
	check("dose released",true,core.items.coatings.pending.is_empty() and core.conditions.contacts.pending.is_empty())
	check("retained first rolls, payload, wear and HP",[committed.draws,committed.outcomes.payload,worn,debited],
		[hits[0].component.draws,hits[0].component.outcomes.payload,hits[0].gear,hits[0].after])
	var settled := settled_state()
	check("packet replay safe",true,core.combat.advance(packet).ok and settled == settled_state() and hits.size() == 2 and after == core.randomness.snapshot().sources.combat.logical_count)
	check("receipts released",true,core.physical._targets.is_empty() and core.physical._issued.is_empty() and core.items.condition._combat_requests.is_empty())
	observations.retry = {"first_hp":debited,"first_gear":worn,"before":before,"after":after,"elapsed":packet.elapsed_ns}

func sample(label: String, count: int) -> void:
	var readings := 0
	var visited := 0
	if meter != null:
		readings = meter.reads
		visited = meter.visits
	var cost := {"ticks":0,"usec":0,"peak":0,"reads":0,"visits":0}
	observations[label] = cost
	for i in count:
		frame += 1
		if shell._focus_hold != 0: shell.focus_changed(true)
		hp_before = hp()
		var start := Time.get_ticks_usec()
		host._physics_process(1.0/60)
		var elapsed := Time.get_ticks_usec()-start
		cost.ticks += 1
		cost.usec += elapsed
		cost.peak = maxi(cost.peak,elapsed)
		if not core.gates.simulation(): break
		await host.get_tree().physics_frame
		var view: Dictionary = core.combat.presentation(session,subject)
		if view.active:
			var a: Dictionary = core.combat._states[subject].attack
			if not moves.has(a.id):
				moves[a.id] = {"sequence":a.sequence.id,"start":frame,"offset":a.start_offset_ns,"draws":a.draws.duplicate(),"cadence":a.cadence,"images":[],"count":view.marker_count}
				check("active save denied","unfinished_native_enemy_attack",core.combat.native_capture().get("kind"))
				if variant == "orc-retry" and moves.size() == 1:
					await retry_pair(a)
					if not result().ok: return
					continue
			var images: Array = moves[a.id].images
			if images.is_empty() or images.back()[1] != view.image_slot:
				# Physics can run twice before EnemyVisuals._process draws.
				if DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw
				var image: String = shell.enemy_visuals.instances.get(subject,{}).get("image","")
				images.append([frame,view.image_slot,image])
			if DisplayServer.get_name() != "headless" and (view.elapsed_ns < 16666667 or (not hits.is_empty() and hits.back().tick == frame)):
				await capture(host,a.id+"-"+str(frame))
		elif not moves.is_empty():
			if moves.values().any(func(m): return m.sequence == "primary") and moves.values().any(func(m): return m.sequence == "secondary") and hits.any(func(r): return r.before > r.after): break
			var maximum: int = core.actors.vital_projection(session,core.player_actor).maximum.health
			if hp() < maximum:
				observations.refills.append([frame,hp()])
				check("between animations only",true,shell.ground.prepare_save_capture(session).ok and set_population_pool(core.player_actor,"health",maximum).ok)
				if not checks.back().actual: break
	if meter != null:
		cost.reads = meter.reads-readings
		cost.visits = meter.visits-visited

func verify_bindings() -> void:
	var groups := {
		"human-blade":["battlemage","nightblade","bard","burglar","rogue","acrobat","thief","assassin"],
		"human-bow":["archer","ranger"],"human-caster":["mage","healer"],
		"human-warrior":["barbarian","knight","monk","sorcerer","warrior"],"spellsword":["spellsword"],
		"orc":["orc"],"orc-shaman":["orc-shaman"],"centaur":["centaur"],
		"dungeon-orc-sergeant":["orc-sergeant"],"orc-warlord":["orc-warlord"]}
	var registry: RefCounted = core.actors.definitions
	var bindings := {}
	for attack: String in groups:
		var profile: Dictionary = registry.query("combat.enemy-attacks","profiles",attack).record.value
		for name: String in groups[attack]:
			var id := "dungeon-"+name
			var actor: Dictionary = registry.query("npc.archetypes","catalog",id).record.value
			var loadout: Dictionary = registry.query("npc.archetypes","catalog",actor.loadout).record.value
			var model: Dictionary = core.physical.definition(actor.physical,"model").value
			var variants: Array = loadout.entries[0].variants
			var monster := name.begins_with("orc") or name == "centaur"
			var expected := ["dungeon-variant-0","dungeon-variant-1"]
			if monster: expected = ["dungeon-variant-"+str({"centaur":1,"orc-sergeant":1,"orc-warlord":2}.get(name,0))]
			check("bindings "+id,[attack,id,"monster" if monster else "humanoid",expected,true],
				[actor.attack,actor.physical,model.model,variants,loadout.entries.slice(1).all(func(entry): return not entry.equipped)])
			bindings[id] = [attack,profile.get("sequences",[]).map(func(s): return s.markers),model.components,variants]
	observations.bindings = bindings
	for i in 3:
		var outfit: Dictionary = registry.query("npc.archetypes","catalog","dungeon-variant-"+str(i)).record.value
		var hand: Dictionary = outfit.slots.filter(func(s): return s.id == "right-hand").front()
		var weapons: Array = hand.choices[0].profiles
		check("right-hand pool "+str(i),(range(118,121) if i == 0 else range(122,128)).map(func(n): return "dfu-item-"+str(n)),weapons)
		for weapon in weapons:
			check("melee definition "+weapon,weapon,core.physical.definition(weapon,"weapon").value.template)

func exercise_orc() -> void:
	if variant == "orc-damage": verify_bindings()
	var sources: Array = core.world.population.state.sources.values().filter(func(s): return s.identity.placement == "placement-00001" and s.identity.record == "record-00004")
	check("fixed regular Orc",true,sources.size() == 1 and sources[0].archetype == "dungeon-orc")
	if not checks.back().actual: return
	subject = sources[0].actor
	observations.spawn = sources[0]
	observations.population_size = core.enemies._residents.size()
	observations.enemy = core.actors.physical_projection(session,subject)
	observations.player = core.actors.physical_projection(session,core.player_actor)
	observations.reflex = core.actors.combat_reflex(session)
	observations.initial = settled_state()
	if variant in ["orc-installed","orc-loose"]: check("same strong blade",["dfu-item-118","steel"],[right.profile,right.material])
	if variant in ["orc-loose-weak","orc-reset"]: check("same weak blade",["dfu-item-114","steel",[1,4]],[right.profile,right.material,core.physical.definition(right.profile,"weapon").value.range])
	observations.moves = moves
	observations.hits = hits
	observations.refills = []
	var offered: Dictionary = core.items.equipment.attack_sources(session,subject)
	if variant == "orc-retry":
		check("right-hand coating","inflict-poison-nux-vomica",right.state.get("coating",{}).get("effect"))
	if variant in ["orc-dual","orc-retry"]:
		check("two equipped weapons",3,offered.sources.size())
		check("natural remains first","natural",offered.sources.front().kind)
	var selected: Dictionary = core.provider.encounter.movement_attack_source({"session":session,"actor":subject,"target":core.player_actor,"sources":offered.sources})
	observations.offer = selected
	check("right hand independent of allocation",right.id,selected.source.id)
	contact_observer = on_hit
	core.physical.component_settled.connect(contact_observer)
	await sample("idle",12)
	var movement: Node = shell.placement
	movement._actor.position = LANE+Vector3.UP*(movement._shape.shape.height*0.5+0.01)
	movement._state.position = movement._actor.position
	Stronghold.place(self,subject,LANE,4.0)
	face_enemy(subject)
	await sample("distant",24)
	check("no distant admission",0,moves.size())
	Stronghold.place(self,subject,LANE,1.35)
	face_enemy(subject)
	await sample("near",1100)
	observations.status = [core.snapshot().status,shell.message]
	if variant == "orc-retry": check("crossed pair recovered",true,observations.has("retry"))
	check("both stock animations",true,moves.values().any(func(m): return m.sequence == "primary") and moves.values().any(func(m): return m.sequence == "secondary"))
	for id: String in moves:
		check("one event per marker "+id,moves[id].count,hits.filter(func(r): return r.attack == id).size())
		if variant != "orc-retry":
			var images: Array = moves[id].images
			check("authored frames "+id,[0,1,2,3,4,5,0] if moves[id].sequence == "primary" else [4,5,0],images.map(func(r): return r[1]))
			check("real mobile art "+id,true,images.all(func(r): return r[2].begins_with("mobile-262-") and r[2].get_slice("-",3) == str(r[1])))
	check("positive loss reached",true,hits.any(func(r): return r.before > r.after))
	if variant in ["orc-installed","orc-reset"]:
		check("natural route leaves sword intact",observations.initial.gear,gear(subject))
	if variant == "orc-damage":
		check("generated sword",["dfu-item-118","iron",600],observations.initial.gear.back().slice(2,5))
		check("seeded contacts",[[56,3,45,34,599],[68,5,34,16,597],[171,1,45,28,595]],
			hits.map(func(h): return [h.tick,h.marker,h.before,h.after,h.gear.back()[4]]))
	if variant == "orc-dual":
		check("only right sword wore",[50,595],gear(subject).map(func(item): return item[4]))
	check("no residual attack",true,core.combat.native_capture().ok and core.physical._targets.is_empty())
	if core.gates.simulation():
		observations.final = settled_state()
		if stage in ["orc-damage","orc-loose"] and result().ok:
			var identity := await save_named("Settled Orc")
			check("settled native save",true,not identity.is_empty())
			write(sandbox.path_join("orc.json"),Bundle.json_bytes({"actor":subject,"identity":identity,"state":observations.final}).get_string_from_utf8())
	observations.orc_complete = true
