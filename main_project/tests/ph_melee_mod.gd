extends "res://tests/ph_melee.gd"
## Managed contact precedence, a new loose publication and cold continuation.
const PACKAGE := "melee.review"
const ContactProfile = preload("res://scripts/data/player_contact_profile.gd")

func contact_patch(path: String, cap: int) -> void:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/player_attacks.json"))
	var contact: Dictionary = base.entries[0].value.contact
	contact.profiles.direct = contact.profiles.stock.duplicate(true)
	contact.profiles.direct.cap = cap
	contact.profiles.sweep = contact.profiles.stock.duplicate(true)
	contact.profiles.sweep.geometry = "discrete-sweep"
	contact.profiles.sweep.samples.append({"frame":2,"yaw":-30,"pitch":0})
	if cap == 0:
		contact.profiles.direct.horizontal_radius = 0.45
		contact.profiles.direct.vertical_radius = 0.30
	else:
		# A complete package authored against the original single-radius v1.
		for profile: Dictionary in contact.profiles.values():
			profile.erase("horizontal_radius")
			profile.erase("vertical_radius")
			profile.radius = 0.25
	contact.mappings = {"dfu-item-122":{"down":"direct","*":"sweep"}}
	write(path,JSON.stringify({"domain":base.domain,"path":base.path,"operation":"patch",
		"entries":[{"id":"stock","value":{"contact":contact}}]}))

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	var mods: RefCounted = host.controller.mods
	var defs: RefCounted = host.controller.providers.definitions
	var writer := stage != "prop-melee-reader"
	var folder: String = mods.root.path_join("Mods/MeleeReview")
	if writer:
		preload("res://tests/ph_border_slopes.gd").install_markers(self,mods,{"junction":arrival_marker()})
		install_overrides(mods)
		var package: Dictionary = manifest(PACKAGE)
		package.capabilities = ["data.player-attacks-v2"]
		package.content = ["attacks.json"]
		write(folder+"/mod.json",JSON.stringify(package))
		contact_patch(folder+"/attacks.json",-1 if stage == "prop-cap" else 1)
		if stage == "prop-loose":
			contact_patch(mods.root.path_join("Overrides/contact.json"),0)
			write(mods.root.path_join("Overrides/rat.json"),JSON.stringify({"domain":"npc.archetypes","path":"catalog",
				"operation":"patch","entries":[{"id":"dungeon-rat-loadout","value":{"entries":[fixed_weapon()]}}]}))
		mods.rescan()
		mods.edit(PACKAGE,"toggle")
		check("isolated profile",true,mods.save_profile().ok)
	core.saves.terminal.connect(func(r: Dictionary): terminals.append(r.duplicate(true)))
	host.controller.select_folder(fixture.classic_source)
	if stage == "prop-cap":
		var bad: Dictionary = host.controller.prepared_content
		observations.issues = bad.get("issues",[])
		var rejected: bool = not bad.ok and defs._active.is_empty() and core.enemies._actors.is_empty()
		check("no partial definitions or actors",true,rejected)
		if not rejected: return result()
		var attributed := false
		for issue: Dictionary in observations.issues:
			if issue.kind != "invalid" or not issue.omittable: continue
			var provider: Variant = JSON.parse_string(issue.source)
			if provider is Dictionary and provider.file == "attacks.json" and "Unsupported contact policy" in issue.reason:
				attributed = true
		check("invalid cap attributed to package file",true,attributed)
		contact_patch(folder+"/attacks.json",1)
		mods.rescan()
		host.controller.check_content()
	check("valid publication",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("run")
	host.render()
	shell.synchronize_startup()
	host.set_physics_process(false)
	var expected := {}
	if writer:
		start_scenario("border-0")
		await wait_entry()
		await frames(3)
	else:
		var decoded: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("population-expected.json")))
		check("saved evidence",true,decoded.ok)
		if not decoded.ok: return result()
		expected = decoded.value
		await load_slot(expected.identity)
		close_picker()
	check("ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	scope = core.snapshot().session
	play_doors = shell.dungeon_assembly.mechanism_owner()
	play_doors.set_physics_process(false)
	var record: Dictionary = defs.query("combat.player-attacks","profiles","stock").record
	var provider_id := PACKAGE if stage == "prop-cap" else "@loose"
	check("locked winning field",[provider_id,"locked"],[record.fields.contact.provider,defs.preparation_gate().get("kind")])
	var fallback := ContactProfile.select(record.value.contact,"dfu-item-113","down")
	check("unmapped source fallback","stock",fallback.id)
	if writer:
		if not ready_pair(): return result()
		core.corpses.changed.connect(observe_death)
		observations.trials = {}
		trial = "pair" if stage == "prop-cap" else "cleave"
		await fight()
		if not data.get("verified",false) or data.hits.is_empty(): return result()
		check("captured content and timing",[provider_id,defs.content_ticket(),"direct",1 if stage == "prop-cap" else 0,397959184],
			[data.origin.fields.contact.provider,data.origin.content,data.admission.id,int(data.admission.value.cap),ticks[4].attack.marker_ns])
		if stage == "prop-cap":
			check("legacy circle retained",0.25,data.admission.value.radius)
			check("other direction captures wildcard sweep",["sweep","discrete-sweep",2],
				[data.wildcard.id,data.wildcard.value.geometry,data.wildcard.value.samples.size()])
			check("other rat untouched",data.initial.hp[second],health(second))
		else:
			check("loose ellipse retained",[0.45,0.30],[data.admission.value.horizontal_radius,data.admission.value.vertical_radius])
			await save_fight()
	else:
		rat = expected.actor
		second = expected.second
		await read_fight(expected.state)
	await return_title()
	check("retired",0,core.enemies._residents.size())
	observations.melee_complete = true
	return finish_population()

func settled_state() -> Dictionary:
	var access: Dictionary = core.corpses.access(scope,rat)
	check("one accessible corpse",[1,true],[core.corpses.roster(scope).size(),access.ok])
	if not access.ok: return {}
	var weapon: Dictionary = core.player_combat.source().source
	var p: Dictionary = core.actors.activity_projection(scope,core.player_actor).practice
	return {"hp":health(second),"serial":core.player_combat._serial,"corpse":access.corpse,
		"rolls":core.randomness.snapshot().sources.combat.logical_count,"practice":[p["long-blade"],p["critical-strike"]],
		"weapon":[weapon.id,weapon.profile,weapon.hand,weapon.material,weapon.condition,core.player_combat._drawn],
		"loot":possessions(core.items.collections._records(access.container))}

func save_fight() -> void:
	var ready := await settle_play_boundary()
	check("after recovery",true,ready)
	if not ready: return
	var state := settled_state()
	check("loot transferred once from victim",true,death_contents.has(rat) and state.loot.size() == 1 and death_contents[rat] == state.loot)
	var identity := await save_named("Melee recovery")
	if not identity.is_empty():
		write(sandbox.path_join("population-expected.json"),Bundle.json_bytes({"identity":identity,"actor":rat,"second":second,"state":state}).get_string_from_utf8())
	close_picker()

func read_fight(expected: Dictionary) -> void:
	var state := settled_state()
	observations.restored = state
	# Session diagnostics start at zero on load. Completed draws are never replayed.
	check("no combat draws during restore",[16,0],[expected.rolls,state.rolls])
	for key in ["hp","serial","corpse","practice","weapon","loot"]:
		check("restored "+key,true,Equal.equal_input(expected[key],state[key]))
	var pc: RefCounted = core.player_combat
	check("quiet restore",true,pc._active.is_empty() and pc._receipts.is_empty() and core.physical._targets.is_empty()
		and shell.combat_feedback._blood.is_empty() and shell.combat_feedback.decisions.is_empty()
		and not shell.action_input.held("attack") and shell.view._gestures.is_empty())
	data = {"edges":[]}
	drag(Vector2(0,160))
	await tick(1,STEP)
	check("motion alone cannot replay",state.serial,pc._serial)
	button_edge(true)
	await tick(1,STEP)
	drag(Vector2(0,160))
	await tick(1,STEP)
	check("fresh gesture under restored loose profile",[state.serial+1,"direct",0],
		[pc._serial,pc._active.contact_profile.id,int(pc._active.contact_profile.value.cap)])
	check("restored radii",[0.45,0.30],[pc._active.contact_profile.value.horizontal_radius,pc._active.contact_profile.value.vertical_radius])
	button_edge(false)
