extends "res://tests/created_entry_cases.gd"
## Disposable, regular-scheduler New Game and title Load. No prepared ZIP seeds.
const Visit = preload("res://tests/ph_visit_checks.gd")
const Disease = preload("res://tests/condition_disease_cases.gd")
var course := ""
var catalog: RefCounted
var sample := {}
var previous_draw := 0
var last_tick := 0
var baseline := {}
var visit := Visit.new()
var subject := ""
var rendered := false
var captured_damage: Array = []

func fixture_damage(input: Dictionary) -> int:
	if core._save_capture and core.actors.persistence.busy():
		captured_damage.append(core.actors._operation.actor)
	# Distinct result, deliberately mutate the private formula input.
	input.value = 0
	return 7

func stage_formula(audit: RefCounted) -> bool:
	var controller: RefCounted = audit.host.controller
	var mods: RefCounted = controller.mods
	var package := preload("res://tests/mod_cases.gd").new().manifest("capture.formula")
	write(mods.root.path_join("Mods/Capture/mod.json"),JSON.stringify(package))
	mods.rescan()
	if not mods.edit(package.id,"toggle").ok or not mods.save_profile().ok: return false
	return controller.providers.formulas.stage(package.id,package.version,[{"hook":"char.damage","contract":"actor-rational-v1","callback":fixture_damage}]).ok

## Guard the unit of work, not wall time. Drive publication and disposal on
## a separate registry so this test does not warm the playable measurement.
class CountedRegistry extends "res://scripts/data/definition_registry.gd":
	var builds := 0
	func _item_content_signatures() -> Dictionary:
		builds += 1
		return super._item_content_signatures()

	func publish_fixture(ticket: int, provider: String, template := "dfu-item-202") -> bool:
		var source := {"provider":provider,"file":"loot.json","version":"1"}
		var row := {"identity":{"record":"shirt"},"value":{"candidates":[template]},
			"winner":source,"fields":{"candidates":source},"contributors":[source]}
		_candidate = {"ticket":ticket,"resources":{"item.loot:catalog":{"records":{"shirt":row}}}}
		_commit_ticket = ticket
		return not commit(ticket-1,false).ok and not item_persistence_compatibility().ok and commit(ticket,false).ready

func signature_guard() -> void:
	var registry := CountedRegistry.new()
	check("only a reserved publication supplies signatures",true,registry.publish_fixture(1,"loot.wardrobe") and registry.builds==0)
	var original := registry.item_persistence_compatibility()
	var edited := registry.item_persistence_compatibility()
	edited.resources.clear()
	check("detached compatibility reused",true,
		registry.item_persistence_compatibility()==original
		and not original.resources.is_empty()
		and registry.builds==1)
	check("stale publication rejected",true,not registry.commit(1).ok and registry.item_persistence_compatibility()==original)
	registry.dispose()
	check("signature lifetime ends at disposal",true,registry._item_content.is_empty() and not registry.item_persistence_compatibility().ok)
	check("same value from another winner changes compatibility",true,
		registry.publish_fixture(2,"@loose")
		and registry.item_persistence_compatibility()!=original
		and registry.builds==2)
	var loose := registry.item_persistence_compatibility()
	registry.dispose()
	check("edited winner changes compatibility",true,
		registry.publish_fixture(3,"@loose","dfu-item-165")
		and registry.item_persistence_compatibility()!=loose
		and registry.builds==3)
	registry.dispose()


func bind_title(audit: RefCounted) -> void:
	super.bind_title(audit)
	if stage=="created-empty": stage = "created-read"

func exercise(audit: RefCounted) -> void:
	course = audit.fixture.save_case
	checks = audit.checks
	signature_guard()
	preload("res://tests/save_transport_checks.gd").grammar(self)
	rendered = DisplayServer.get_name() != "headless"
	observations = audit.observations
	observations.course = course
	if audit.fixture.stage=="created-invalid":
		await rejected_wardrobe(audit)
		return
	var reader: bool = audit.fixture.stage in ["created-read","created-empty"]
	if course=="smoke" and not stage_formula(audit): return
	if course == "wardrobe" and not reader:
		var install := Time.get_ticks_usec()
		if not wardrobe(audit): return
		observations.install_us = Time.get_ticks_usec()-install
	var start := Time.get_ticks_usec()
	if not await prepare_title(audit): return
	if reader:
		stage = audit.fixture.stage
		if course=="wardrobe":
			var defs: RefCounted = core.items.definitions
			var entry: Dictionary = defs.query("item.loot","catalog","wardrobe-shirt").record
			check("published winner restored",true,
				defs.content_ticket()>=0
				and entry.fields.candidates.provider=="@loose"
				and entry.value.candidates==["dfu-item-202"])
	observations.menu_us = Time.get_ticks_usec()-start
	catalog = core.saves.publication_catalog()
	observations.saves = []
	core.saves.progress.connect(progress)
	core.saves.terminal.connect(terminal)
	catalog.checkpoint = mark
	if rendered: RenderingServer.frame_post_draw.connect(draw)
	check("no idle signatures before save or load",true,core.items.definitions._item_content.is_empty())
	var ok := await restore_case() if reader else await writer()
	if rendered: RenderingServer.frame_post_draw.disconnect(draw)
	catalog.checkpoint = Callable()
	if not ok: return
	var digest_set: Dictionary = core.items.definitions._item_content
	check("published digest work retained once",true,digest_set.get("schema")=="item-content-v1" and not digest_set.resources.is_empty())
	observations.digest_count = digest_set.resources.size()
	if course=="wardrobe" and not reader: break_reference()
	start = Time.get_ticks_usec()
	await return_title()
	await settle()
	observations.retire_us = Time.get_ticks_usec()-start
	observations.retired_memory = OS.get_static_memory_usage()
	check("released world and save work",true,core.world._scope=="" and not core.saves.pending() and not core.saves._busy)
	observations.created_complete = true

func writer() -> bool:
	stage = "save-cost"
	if not await build("list") or not await submit_game(): return false
	check("empty starting catalog",["0",0],[catalog.revision(),catalog.catalog.slots.size()])
	if not result().ok: return false
	for tick in 60:
		if core.calendar.query().timestamp >= expected_opening + 6000: break
		await frames(1)
	check("same settled game instant",expected_opening+6000,core.calendar.query().timestamp)
	shell.pause()
	shell.render()
	await settle()
	observations.initial = [core.calendar.query(),str(shell.placement.snapshot().position),shell.view.capture_facing(core.gates.session)]
	observations.idle_memory = OS.get_static_memory_usage()
	preload("res://tests/save_transport_checks.gd").links(self)
	var character: RefCounted = core.actors.persistence
	check("only pure native gathering",course!="smoke",core.saves.native_collector("base/character",character))
	check("external contributions retain capture validation",false,character._pure_derivation(core.actors,core,{"required_sources":{"custom":{}}}))
	check("form provider retains capture validation",false,character._pure_derivation(core.actors,core,{"required_sources":{},"transformation":{}}))
	captured_damage.clear()
	var slot := {}
	for n in (1 if course=="smoke" else 4):
		if n == 3 and not await branch(): return false
		var overwrite := course == "overwrite" and n>0
		slot = await save_case(slot if overwrite else {},1 if overwrite else n+1,course=="quick" and n==3)
		if slot.is_empty(): return false
	if course=="new" and not await browse(): return false
	if course=="smoke":
		var ids: Array = core.actors._actors.keys()
		check("selected formula winner","capture.formula",core.formulas.active().winners["char.damage"])
		check("custom hooks keep all three passes in actor order",ids+ids+ids,captured_damage)
		observations.formula_calls = captured_damage.size()
	if course in ["new","smoke"] and not await capture_rejections(slot): return false
	if course=="growth":
		var live: Dictionary = catalog.selected(slot).reference
		write(sandbox.path_join("survivor.json"),Bundle.json_bytes({"ref":live,"subject":subject,"state":note_facts()}).get_string_from_utf8())
	if course in ["combined","wardrobe"] and not await survivor(slot): return false
	return await movement()

func mark(id: String) -> void:
	if not sample.is_empty(): sample[id] = Time.get_ticks_usec()-sample.start

func progress(value: Dictionary) -> void:
	mark(value.kind)
	if value.kind == "capturing": sample.operation = value.operation

func terminal(value: Dictionary) -> void:
	mark("terminal")
	check("terminal for this admission",sample.get("operation",""),value.operation)

func draw() -> void:
	var now := Time.get_ticks_usec()
	var tick := Engine.get_physics_frames()
	if not sample.is_empty() and previous_draw and now-previous_draw > sample.gap_us:
		sample.gap_us = now-previous_draw
		sample.ticks = tick-last_tick
		sample.gap_end = now-sample.start
	if not sample.is_empty() and sample.has("encoding") and previous_draw>=sample.start+sample.encoding and not sample.has("committing"):
		sample.worker_gap = maxi(sample.get("worker_gap",0),now-previous_draw)
		sample.worker_frames = sample.get("worker_frames",0)+1
	previous_draw = now
	last_tick = tick

func display_frame() -> void:
	if rendered: await RenderingServer.frame_post_draw
	else: await host.get_tree().process_frame

func press(label: String) -> bool:
	var b := button(label)
	if not is_instance_valid(b) or b.disabled or not b.is_visible_in_tree():
		observations.missing = [label,shell.windows.top(),host.panel.find_children("*","Button",true,false).map(func(v): return v.text)]
		return false
	b.pressed.emit()
	return true

func open_save() -> bool:
	if not press("Save"): return false
	shell.render()
	await display_frame()
	mark("list")
	return shell.save_picker.active() and shell.save_picker.listing.ok and button("New Save") != null

func choose_slot(slot: Dictionary) -> bool:
	var b := host.panel.find_child(("slot-"+catalog.key(slot)).validate_node_name(),true,false) as Button
	if not is_instance_valid(b) or b.disabled: return false
	b.pressed.emit()
	shell.render()
	return shell.save_picker.selection.get("identity") == slot

func back() -> bool:
	if not press("Back"): return false
	shell.render()
	await display_frame()
	return shell.windows.top().get("window") == "pause" and not shell.save_picker.active() and shell.save_picker.preview_texture == null

func browse() -> bool:
	sample = {"start":Time.get_ticks_usec(),"gap_us":0}
	var rev: String = catalog.revision()
	if not await open_save(): return false
	var rows: Array = shell.save_picker.listing.groups.front().slots
	if not choose_slot(rows.front().identity): return false
	await host.get_tree().process_frame
	if not choose_slot(rows.back().identity): return false
	await preview(rows.back().identity)
	observations.browse = sample
	sample = {}
	return await back() and catalog.revision()==rev

func preview(slot: Dictionary) -> void:
	await host.get_tree().process_frame
	for frame in 600:
		if not shell.save_picker._preview_loading: break
		await host.get_tree().process_frame
	await display_frame()
	mark("image")
	check("selected image or headless placeholder",true,
		not shell.save_picker._preview_loading
		and shell.save_picker.preview_identity==(slot if rendered else {}))

func save_case(old: Dictionary, count: int, quick := false, fault := false) -> Dictionary:
	var before := terminals.size()
	var revision: String = catalog.revision()
	sample = {"start":Time.get_ticks_usec(),"gap_us":0,"before":revision,"live":count}
	observations.saves.append(sample)
	if quick:
		if not press("Resume"): return {}
		shell.render()
		mark("confirm")
		key(KEY_F9,true)
		key(KEY_F9,false)
	else:
		if not await open_save(): return {}
		mark("select")
		if not old.is_empty() and not choose_slot(old): return {}
		if not press("New Save" if old.is_empty() else "Overwrite…"): return {}
		shell.render()
		mark("prompt")
		if old.is_empty():
			var field := host.panel.find_child("SaveName",true,false) as LineEdit
			if not is_instance_valid(field): return {}
			field.text = "Cave "+str(count)
			field.text_changed.emit(field.text)
		await display_frame()
		mark("confirm")
		if not press("Confirm"): return {}
	for i in 3600:
		await host.get_tree().process_frame
		if not core.saves.pending() and (quick or not shell.save_picker.pending): break
	mark("refresh")
	await display_frame()
	mark("controls")
	check("one new result",before+1,terminals.size())
	if terminals.size()!=before+1: return {}
	var outcome: Dictionary = terminals.back()
	sample.outcome = outcome
	var slot: Dictionary = outcome.identity
	check("publication outcome",not fault,outcome.committed)
	if outcome.committed == fault: return {}
	check("exact revision and count",[revision if fault else Bundle.IDs.successor(revision),count],[catalog.revision(),catalog.catalog.slots.size()])
	if not old.is_empty():
		check("fresh generation for same slot",true,slot.slot==old.slot and slot.generation!=old.generation)
		if not fault: check("retired selection rejected",false,catalog.selected(old).ok)
	var selected := old if fault else slot
	if not quick:
		var picker: RefCounted = shell.save_picker
		sample.feedback = picker.feedback
		check("refreshed actionable selection",true,
			picker.active()
			and picker.selection.get("identity")==selected
			and picker.selection.get("revision")==catalog.revision()
			and not picker.feedback.is_empty()
			and is_instance_valid(button("Overwrite…"))
			and not button("Overwrite…").disabled)
		await preview(selected)
		if not await back(): return {}
		mark("back")
	else:
		check("default designated quick",slot,core.saves.quick_target().reference.identity)
	if not fault: check("old revision rejected",false,catalog.selected(selected,revision).ok)
	var row: Dictionary = catalog.selected(selected,catalog.revision())
	if not row.ok: return {}
	check("publication released",true,
		not core.saves.pending()
		and not core.saves.storage.adapter.owns_save_work(core.saves)
		and core.saves._held_capture.is_empty())
	check("new generation and revision",true,
		fault or (outcome.revision==catalog.revision()
		and not terminals.slice(0,before).any(func(t): return t.identity.generation==slot.generation)))
	sample.memory = OS.get_static_memory_usage()
	var observation := sample
	sample = {}
	inspect_slot(row.reference,observation,fault)
	return selected if result().ok else {}

func inspect_slot(ref: Dictionary, row: Dictionary, fault: bool) -> void:
	var files := {}
	for path in DirAccess.get_files_at(catalog.root):
		files[path] = FileAccess.open(catalog.root.path_join(path),FileAccess.READ).get_length()
	row.files = files
	check("settled ZIPs, sequence, catalog and witness",row.live+3,files.size())
	for current: Dictionary in catalog.catalog.slots.values():
		check("live generation length",int(current.bytes),files.get(current.file,-1))
	var bytes := FileAccess.get_file_as_bytes(catalog.root.path_join(ref.file))
	check("exact committed bytes",true,str(bytes.size())==ref.bytes and Bundle.digest(bytes)==ref.sha256)
	var archive := Bundle.Zip.decode(bytes)
	check("intact stored archive",true,archive.ok and archive.corrupt.is_empty())
	if not archive.ok: return
	var entries: Dictionary = archive.entries
	if fault and course in ["combined","wardrobe"]:
		preload("res://tests/save_transport_checks.gd").custody(self,entries,subject)
	if course=="smoke":
		var saved: Dictionary = JSON.parse_string(entries["base/character.json"].get_string_from_utf8())
		check("saved formula compatibility",{"provider":"capture.formula","version":"1.0.0","contract":"actor-rational-v1"},saved.compatibility.rules.hooks["char.damage"])
	var manifest: Dictionary = JSON.parse_string(entries["manifest.json"].get_string_from_utf8())
	var sizes := {}
	var tags := {}
	var overhead := 22
	for path: String in entries:
		sizes[path] = entries[path].size()
		overhead += 76+path.length()*2
		if path.begins_with("base/"):
			var id := path.trim_suffix(".json")
			check("manifest "+id,true,str(sizes[path])==manifest.records[id].bytes and Bundle.digest(entries[path])==manifest.records[id].sha256)
			tags[id] = manifest.records[id].sha256
	row.sizes = sizes
	row.tags = tags
	row.overhead = overhead
	check("ZIP32 STORE reconciles",bytes.size(),sizes.values().reduce(func(a,b): return a+b,overhead))
	if rendered and not fault:
		var evidence: Dictionary = row.outcome.preview_evidence
		check("matching world-only render",true,
			evidence.get("stage")=="world-color-before-first-person"
			and manifest.preview.get("identity")==ref.identity
			and evidence.png_sha256==Bundle.digest(entries["preview.png"]))
		if entries.has("preview.png"):
			var png := FileAccess.open(sandbox.path_join(stage+"-"+str(ref.identity.generation)+".png"),FileAccess.WRITE)
			png.store_buffer(entries["preview.png"])
			png.close()
	elif not rendered: check("headless placeholder","absent",manifest.preview.state)
	if not fault:
		var facts := tags.duplicate()
		facts.erase("base/quest")
		var quest: Dictionary = JSON.parse_string(entries["base/quest.json"].get_string_from_utf8())
		check("QUEST generation",ref.identity,quest.identity)
		quest.erase("identity")
		facts["base/quest"] = JSON.stringify(quest).sha256_text()
		if baseline.is_empty(): baseline = facts
		elif row.live<4 or course in ["new","quick"]: check("fixed owner bytes",baseline,facts)

func movement() -> bool:
	var start := Time.get_ticks_usec()
	if not observations.saves.is_empty():
		observations.after_us = start-observations.saves.back().start-observations.saves.back().controls
	if shell.windows.top().get("window")=="pause" and not press("Resume"): return false
	shell.render()
	var origin: Vector3 = shell.placement.snapshot().position
	key(KEY_W,true)
	for i in 30:
		await frames(1)
		if shell.placement.snapshot().position.distance_to(origin)>0.001: break
	key(KEY_W,false)
	observations.movement_us = Time.get_ticks_usec()-start
	check("accepted ordinary movement",true,core.gates.gameplay_input() and shell.placement.snapshot().position.distance_to(origin)>0.001)
	return checks.back().actual


func branch() -> bool:
	if course=="growth": return change_notes(true)
	var scope: String = core.gates.session
	var actors: Array = core.world.population.state.sources.values().filter(func(s): return s.status=="assigned")
	var thieves := actors.filter(func(s): return s.archetype=="dungeon-thief")
	if thieves.is_empty(): return false
	subject = thieves.front().actor
	var thief: Dictionary = core.enemies._residents[core.enemies._actors[subject]]
	var items: Array = core.items.collections._records(thief.inventory)
	observations.spawn = [subject,thief.loot_result,items.map(func(r): return [r.id,r.profile,r.quantity,r.get("body","")])]
	if course=="wardrobe":
		var mod := preload("res://tests/ph_population_loot_cases.gd").new()
		mod.core = core
		mod.stage = "loot-mod"
		mod.checks = checks
		mod.verify_mod(thief,items)
		if not result().ok: return false
	if course in ["kills","combined","looted","wardrobe"]:
		var start := Time.get_ticks_usec()
		# Lethal vital input only. CHAR, NPC, COMBAT and ITEM settle the result.
		for source: Dictionary in actors:
			if source.archetype in ["dungeon-bat","dungeon-rat"]: continue
			if not visit.lethal(self,source.actor): return false
		await settle()
		shell.interaction_targets.synchronize()
		await frames(3)
		observations.lethal_us = Time.get_ticks_usec()-start
		check("majority defeated",true,core.corpses._deaths.size()>actors.size()/2)
		if not verify_remains(): return false
		if course in ["looted","wardrobe"]:
			var pickup_start := Time.get_ticks_usec()
			if not await loot(false): return false
			if course=="looted":
				# Leave the thief partially looted, empty another body completely.
				observations.partial = observations.taken
				var other: String = actors.front().actor
				if other==subject or not core.corpses._deaths.has(other): return false
				if not await loot(true,other): return false
			observations.pickup_us = Time.get_ticks_usec()-pickup_start
	if course in ["illness","combined","looted","wardrobe"]:
		if not infect(): return false
	observations.population = [actors.size(),core.enemies._defeated.size(),core.enemies.sensory_roster(scope).size()]
	observations.conditions = core.conditions.persistence.capture_state()
	observations.before_four = [core.calendar.query(),str(shell.placement.snapshot().position),shell.view.capture_facing(scope)]
	return result().ok

func verify_remains() -> bool:
	var ids := {}
	var empty := 0
	var ready := 0
	for s: Dictionary in core.corpses._deaths.values():
		if not s.ready or not core.corpses.support_current(s):
			observations.failed_remains = [s.actor,s.state,s.reason]
			return false
		ready += 1
		if s.empty: empty += 1
		ids[s.corpse] = s.actor
		if not (s.requests.is_empty() and s.work.is_empty() and s.cleanup.is_empty() and s.transfers.is_empty() and s.late.is_empty()): return false
	observations.remains = [ready,empty,ready-empty]
	check("one ready association per defeat",true,
		ready==ids.size()
		and ready==core.enemies._defeated.size()
		and core.items.loot._states.is_empty()
		and core.items.loot._source_keys.is_empty())
	return checks.back().actual

func infect() -> bool:
	# Level one cannot contract a stock disease through natural selection.
	# Supply only an accepted single-candidate exposure. Run the real owner
	# from matching onward, with the original DATA model and attribution.
	var a: RefCounted = core.conditions
	var effect := "inflict-disease-witches-pox"
	var model: Dictionary = a.model(effect)
	if not model.ok or not a.capture_ready() or model.value.candidates.front().profile!=Disease.POX: return false
	var op := "save-course-dose"
	var source := {"kind":"spell","caster":core.player_actor,"spell":"starter-"+effect,"cast":op,"effect":effect}
	a._application = {"actor":core.player_actor,"operation":op,"source":source,"phase":"matching","model":model.value,
		"profile":Disease.POX,"profile_model":model.value.profiles[Disease.POX].duplicate(true)}
	a._busy = true
	var applied: Dictionary = a._apply()
	a._busy = false
	observations.exposure = applied
	if not applied.get("accepted",false) or not core.conditions.release(op).ok: return false
	var p: Dictionary = core.conditions.persistence.capture_state().states[core.player_actor].values().front()
	check("stock incubation",[Disease.POX,"waiting","hidden",0,(int(core.calendar.query().timestamp)/Disease.DAY+1)*Disease.DAY],
		[p.profile,p.state,p.knowledge,p.next_fraction,int(p.next_ms)])
	return result().ok


func survivor(slot: Dictionary) -> bool:
	var authority: Dictionary = catalog.catalog.duplicate(true)
	var live: Dictionary = catalog.selected(slot).reference
	var file: String = catalog.root.path_join(live.file)
	var document: String = catalog.root.path_join("catalog.json")
	var prior := FileAccess.get_sha256(document)
	observations.draws = core.randomness.snapshot().sources
	var state := facts()
	core.saves.storage.adapter.faults.save_candidate = "short"
	var previous := await save_case(slot,4,false,true)
	core.saves.storage.adapter.faults.erase("save_candidate")
	if previous.is_empty(): return false
	check("short stage fails before commit",true,
		terminals.back().kind=="candidate_read"
		and catalog.catalog==authority
		and FileAccess.get_sha256(document)==prior
		and FileAccess.get_sha256(file)==live.sha256
		and catalog.ready
		and not core.saves.pending())
	check("no new selectable generation",false,catalog.selected(terminals.back().identity).ok)
	write(sandbox.path_join("survivor.json"),Bundle.json_bytes({"ref":live,"subject":subject,"state":state}).get_string_from_utf8())
	return result().ok

func facts() -> Dictionary:
	var scope: String = core.gates.session
	var bodies: Dictionary = core.corpses.persistence.capture_records(core.provider,scope)
	var item: Dictionary = core.items.persistence.capture_native_checkpoint(core.provider,scope)
	check("detached facts available",true,bodies.ok and item.ok)
	var defeated: Array = core.enemies._defeated.keys()
	defeated.sort()
	return {"corpses":bodies.get("payload",{}),"items":item.get("payload",{}),"conditions":core.conditions.persistence.capture_state(),
		"clock":core.calendar.capture_payload().payload,"health":health(),"quests":OpeningCases.facts(core.quests),
		"quest_rng":core.randomness.quest_continuation(scope),"defeated":defeated}

func health() -> int:
	return core.actors.vital_projection(core.gates.session,core.player_actor).current.health

func restore_case() -> bool:
	var saved: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("empty-slot.json" if stage=="created-empty" else "survivor.json"))).value
	subject = saved.subject
	var ref: Dictionary = saved.ref
	observations.saved_reference = ref
	check("survivor exact authority",ref,catalog.selected(ref.identity).reference)
	var file: String = catalog.root.path_join(ref.file)
	var hold: int = core.gates.acquire("save-observe","",["simulation","input"])
	var start := Time.get_ticks_usec()
	await load_slot(ref.identity)
	observations.load_us = Time.get_ticks_usec()-start
	observations.load = outcomes.back()
	if not core.snapshot().ready: return false
	check("fresh preflight resolved compatibility",true,not core.items.definitions._item_content.is_empty())
	observations.draws = core.randomness.snapshot().sources
	check("fresh load consumed no draws",true,
		not observations.draws.is_empty()
		and observations.draws.values().all(func(r): return r.raw_count==0 and r.logical_count==0))
	if course=="growth": return await restore_notes(ref,saved.state,hold)
	var current := facts()
	for id in saved.state:
		check("fresh "+id,true,Equal.equal_input(saved.state[id],current[id]))
		if not checks.back().actual: observations["different_"+id] = [saved.state[id],current[id]]
	if not verify_remains(): return false
	core.gates.release(hold,"save-observe")
	if not result().ok: return false
	if course=="wardrobe":
		var shirts := possessions().filter(func(item): return item.profile=="dfu-item-202" and item.body=="female-human")
		check("same shirt carried once",1,shirts.size())
	if stage=="created-empty":
		check("no refill after second load",true,
			core.corpses._deaths[subject].empty
			and core.items.collections._records(core.corpses._deaths[subject].container).is_empty())
		if not progress_disease(): return false
		return await movement()
	if course=="wardrobe" and not await loot(true): return false
	shell.pause()
	shell.render()
	var retry := await save_case(ref.identity,4)
	if retry.is_empty(): return false
	check("successful retry retires old ZIP",false,FileAccess.file_exists(file))
	if course=="wardrobe":
		var empty: Dictionary = catalog.selected(retry).reference
		write(sandbox.path_join("empty-slot.json"),Bundle.json_bytes({"ref":empty,"subject":subject,"state":facts()}).get_string_from_utf8())
		return await movement()
	if not press("Resume"): return false
	shell.render()
	if not progress_disease(): return false
	if not await loot(true): return false
	return await movement()

func progress_disease() -> bool:
	var record: Dictionary = core.conditions.persistence.capture_state().states.player.values().front()
	var next := int(record.next_ms)
	var clock := preload("res://tests/magic_conditions_cases.gd").CourseClock.new()
	clock.request = {"session":core.gates.session,"owner":"condition-course","operation":"cross-day","reason":"condition-course","duration_ms":next-int(core.calendar.query().timestamp)}
	var before := Disease.draws(self)
	var hp := health()
	core.calendar._activities["condition-course"] = weakref(clock)
	var outcome: Dictionary = core.calendar.activity(clock,clock.request)
	for i in 200:
		if not outcome.ok or not core.calendar.pending(): break
		outcome = core.calendar.continue_pending(clock,core.calendar.scheduler.ticket())
	if outcome.ok and not core.calendar.pending(): outcome = core.calendar.release_activity(clock,clock.request)
	core.calendar._activities.erase("condition-course")
	var now: Dictionary = core.conditions.persistence.capture_state().states.player.values().front()
	observations.progression = [outcome,record,now,before,Disease.draws(self),hp,health()]
	check("one scheduled stock illness tick",true,
		outcome.ok
		and now.id==record.id
		and now.sequence==1
		and now.knowledge=="identified"
		and int(now.next_ms)==next+Disease.DAY
		and Disease.draws(self)==before+1
		and health()<hp)
	return result().ok

func loot(all: bool, other := "") -> bool:
	# Restore the same camera after a controlled short Grab ray.
	var s: Dictionary = core.corpses._deaths[subject if other.is_empty() else other]
	var was_paused: bool = shell.windows.top().get("window")=="pause"
	if was_paused and not press("Resume"): return false
	shell.render()
	shell.interaction_targets.synchronize()
	var target: Area3D = shell.interaction_targets.instances.get(s.corpse)
	var ui: RefCounted = shell.inventory_view
	var eye: Vector3 = shell.view.committed_eye
	var facing: Dictionary = shell.view.capture_facing(core.gates.session)
	if target==null or not visit._activate(self,s.corpse,target.global_position,{},"",true) or not ui.active():
		observations.bad_target = [target!=null,core.interactions._lease,shell.windows.top()]
		return false
	shell.render()
	var purse := gold()
	var taken := []
	var stale := {}
	var money := 0
	var items: Array = core.items.collections._records(s.container)
	for item in items:
		if not all and item.kind!=("clothing" if course=="wardrobe" else "weapon"): continue
		if not ui.feedback.is_empty(): ui.dismiss_feedback()
		var ticket: Dictionary = ui._capture(item,ui.context.remote)
		var transfer: Dictionary = ui.activate(ticket,item.quantity)
		if not transfer.ok:
			observations.pickup_failure = transfer
			return false
		taken.append([item.id,item.profile,item.quantity])
		if item.kind=="money": money += int(item.quantity)
		else: check("same carried item",true,possessions().any(func(r): return r.id==item.id and r.quantity==item.quantity and r.profile==item.profile))
		stale = ticket
		if not all: break
	if not ui.feedback.is_empty(): ui.dismiss_feedback()
	ui.close()
	check("old item ticket rejected","stale_ui",ui.activate(stale).kind)
	shell.view.place_origin(eye)
	shell.view.place_facing(core.gates.session,facing)
	if was_paused: shell.pause()
	shell.render()
	observations.taken = [taken,purse,gold()]
	check("loot moved once",[true,purse+money,all,items.size()-taken.size(),true],
		[not taken.is_empty(),gold(),s.empty,core.items.collections._records(s.container).size(),core.interactions._lease.is_empty()])
	await settle()
	return verify_remains() and result().ok

func gold() -> int:
	var amount := 0
	for item in possessions():
		if item.kind=="money": amount += item.quantity
	return amount

func wardrobe(audit: RefCounted) -> bool:
	var mods: RefCounted = audit.host.controller.mods
	var mod := preload("res://tests/ph_population_loot_cases.gd").new()
	mod.stage = "loot-mod"
	mod.install_wardrobe(mods)
	mods.rescan()
	return mods.edit("loot.wardrobe","toggle").ok and mods.save_profile().ok

func break_reference() -> void:
	# Loose input is locked until restart. Only edit this disposable fixture.
	var file: String = host.controller.mods.root.path_join("Overrides/loot.json")
	var valid := FileAccess.get_file_as_string(file)
	write(sandbox.path_join("valid-loot.json"),valid)
	write(file,valid.replace("dfu-item-202","missing-wardrobe-template"))

func rejected_wardrobe(audit: RefCounted) -> void:
	bind_title(audit)
	var c: RefCounted = host.controller
	var defs: RefCounted = c.providers.definitions
	var bad: Dictionary = c.prepared_content.duplicate(true)
	var issues: Array = bad.get("issues",[])
	observations.issues = issues
	check("bad loose reference cannot publish",true,
		c.route=="package_recovery"
		and not c.menu_entered
		and defs.content_ticket()==-1
		and not defs.item_persistence_compatibility().ok)
	var found := issues.filter(func(i): return (i.get("source")=="wardrobe-shirt" and i.get("target")=="missing-wardrobe-template" and i.get("provider",{}).get("provider")=="@loose" and i.provider.file=="loot.json" and i.omittable))
	check("broken loose candidate attributed",true,not found.is_empty())
	if found.is_empty(): return
	var issue: Dictionary = found.front()
	check("obsolete candidate cannot omit a file",false,defs.omit(issue.token,bad.ticket-1,c.mods).ok)
	var live: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("survivor.json"))).value.ref
	var storage: RefCounted = c.storage.publication
	check("rejection preserved generation",true,
		FileAccess.get_sha256(storage.root.path_join(live.file))==live.sha256
		and storage.selected(live.identity).get("reference")==live)
	write(c.mods.root.path_join("Overrides/loot.json"),FileAccess.get_file_as_string(sandbox.path_join("valid-loot.json")))
	if not select_control("Retry"): return
	await audit.wait_route()
	# Retry rebuilds candidates from this process's pinned loose bytes.
	# Only the next process may publish the repaired input on disk.
	var retry: Dictionary = c.prepared_content
	observations.retry = [c.route,bad.ticket,retry.get("ticket",-1),defs.content_ticket()]
	check("Retry retains original loose intake",true,
		c.route=="package_recovery" and not c.menu_entered
		and defs.content_ticket()==-1 and not defs.item_persistence_compatibility().ok
		and retry.get("issues",[]).any(func(i): return i.get("target")==issue.target and i.get("source")==issue.source))
	check("recovery leaves exact save",true,
		storage.selected(live.identity).get("reference")==live
		and FileAccess.get_sha256(storage.root.path_join(live.file))==live.sha256)
	observations.created_complete = true

# Control only the editor interaction, outside timed publication. The real
# notebook allocates IDs, clock, place, revision, order and deletion.
const NOTE_COUNT := 2048

class NoteEditor extends Control:
	var request := {}
	func editing(token: Dictionary) -> bool: return token==request
	func locale() -> String: return "en"

func change_notes(add: bool) -> bool:
	var journal: RefCounted = core.quests.journal
	if is_instance_valid(journal.view): return false
	var editor := NoteEditor.new()
	journal.view = editor
	var notes: RefCounted = core.notebook
	var done := 0
	for index in NOTE_COUNT:
		editor.request = {"action":"add" if add else "delete","session":core.gates.session,
			"character":core.saves.current_character(),"revision":notes.revision,"id":0 if add else index+1}
		var reply: Dictionary = notes.change(editor,editor.request,"Field note %d — \"west\" near the stone steps."%index)
		if not reply.ok: break
		done += 1
	journal.view = null
	editor.free()
	check("owner accepted note changes",NOTE_COUNT,done)
	return done==NOTE_COUNT

func note_facts() -> Dictionary:
	return core.notebook.snapshot(core.saves.current_character(),core.player_actor)

func restore_notes(ref: Dictionary, saved: Dictionary, hold: int) -> bool:
	var restored := note_facts()
	check("all current notes and order survived",true,restored.notes.size()==NOTE_COUNT and Equal.equal_input(saved,restored))
	core.gates.release(hold,"save-observe")
	shell.pause()
	shell.render()
	if not result().ok or not change_notes(false): return false
	var next := await save_case(ref.identity,4)
	if next.is_empty(): return false
	var current := note_facts()
	check("only allocation cursors remain",[NOTE_COUNT,2*NOTE_COUNT,[],[]],[current.last,current.revision,current.notes,current.order])
	check("no deleted payloads",true,observations.saves.back().sizes["base/notebook.json"]<256)
	return await movement()

# Controlled faults in disposable writers, after the measured attempts.
# Restore each live field before resuming play.
func capture_rejections(slot: Dictionary) -> bool:
	var scope: String = core.gates.session
	var items: RefCounted = core.items.persistence
	var npc: RefCounted = core.enemies.persistence
	var world: RefCounted = core.world
	var saves: RefCounted = core.saves
	var reference: Dictionary = catalog.selected(slot).reference
	var revision: String = catalog.revision()
	var source: Dictionary = items.capture_native_checkpoint(core.provider,scope)
	check("standalone ITEM checkpoint",true,source.ok)
	if not source.ok: return false
	var p: Dictionary = source.payload
	var inputs: Dictionary = items._record_inputs(core.items)
	var profiles := {}
	var policies := {}
	var records := 0
	var constructed := {}
	for item: Dictionary in p.possessions:
		if not items._record(item,p,inputs).ok: return false
		if item.has("money"): continue
		records += 1
		profiles[item.profile] = true
		policies[item.stack_type] = true
		if item.has("visual"): constructed = item
	check("one input per used definition",true,inputs.profiles.size()==profiles.size() and inputs.policies.size()==policies.size() and profiles.size()<records)
	observations.validation_inputs = [records,profiles.size(),policies.size(),inputs.materials.size()]
	var edited := constructed.duplicate(true)
	edited.visual.record += 1
	check("same profile still checks each appearance","invalid_reference",items._record(edited,p,inputs).get("kind"))
	inputs.ticket = -1
	inputs.profiles[constructed.profile] = {"ok":false}
	check("stale definition inputs cannot affect validation",true,items._record(constructed,p,inputs).ok)
	var second: Dictionary = items._record_inputs(core.items)
	check("next pass starts empty",true,second.profiles.is_empty() and second.appearance.is_empty())
	# Lookup by inventory key must still compare the complete typed identity.
	var malformed := p.duplicate(true)
	var inventory: Dictionary = malformed.native.equipment.actors.values().front().inventory
	inventory["extra"] = "invalid"
	check("same key with foreign fields fails","invalid_identity",items.validate_payload(malformed).get("kind"))
	inventory.erase("extra")
	var other: Dictionary = p.containers.filter(func(c): return c.id!=inventory).front()
	inventory.number = other.id.number
	check("valid container of wrong actor fails","invalid_item_native",items.validate_payload(malformed).get("kind"))
	var owners := {"base/item":items,"base/npc":npc,"base/world":world}
	for key in owners:
		var owner: RefCounted = owners[key]
		check("native collection "+key,true,saves.native_collector(key,owner))
		check("intermediate requires SAVE fence",false,owner.collect_for_save(core.provider,scope).ok)
	check("alternate scripts retain capture interface",false,saves.native_collector("base/world",self))
	var original: String = world.save_revision(scope)
	var spatial: RefCounted = world.spatial
	check("WORLD revision matches canonical tree",original,world.Hash.digest([spatial.generation(),spatial.durable(),
		spatial.point() if spatial.active() else {},world._state,world.fixtures.records,world.piles.snapshot(),
		world.treasure.snapshot(),world.population.state,world.visit.dormant]))
	var possession: Dictionary = core.items._possessions.values().front()
	var character: RefCounted = core.actors.persistence
	check("intermediate character needs fence",false,character.collect_for_save(core.provider,scope).ok)
	var player: Dictionary = core.actors._actors[core.player_actor].record
	for id in ["character","item","npc","world"]:
		var target: Dictionary = saves.new_target("Rejected",slot)
		if not target.ok: return false
		var old: Variant
		var local: Dictionary
		match id:
			"character":
				old = player.current.health
				player.current.health = -1
				local = character.capture_records(core.provider,scope)
			"item":
				old = possession.quantity
				possession.quantity = 0
				local = items.capture_native_checkpoint(core.provider,scope)
			"npc":
				old = core.enemies._serial
				core.enemies._serial = -1
				local = npc.capture_records(core.provider,scope)
			"world":
				old = world._state.definition
				world._state.definition = "wrong-layout"
				check("revision catches live change",true,world.save_revision(scope)!=original)
				local = world.capture_records(core.provider,scope)
		sample = {"start":Time.get_ticks_usec(),"gap_us":0}
		var failed: Dictionary = await saves.publish(saves.save_request(target.target))
		match id:
			"character": player.current.health = old
			"item": possession.quantity = old
			"npc": core.enemies._serial = old
			"world": world._state.definition = old
		check("standalone rejects "+id,false,local.ok)
		check("WORLD revision restored",original,world.save_revision(scope))
		check("failed capture "+id,"invalid_record" if id=="item" else "required_capture_failed",failed.kind)
		check("no handoff "+id,true,not failed.ok and not failed.committed and not sample.has("encoding") and not saves.pending()
			and not core._save_capture and not saves.storage.adapter.owns_save_work(saves)
			and catalog.revision()==revision and catalog.selected(slot).reference==reference
			and FileAccess.get_sha256(catalog.root.path_join(reference.file))==reference.sha256)
		sample = {}
		if not result().ok: return false
	return true
