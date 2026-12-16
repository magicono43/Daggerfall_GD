extends "res://tests/ph_door_cases.gd"
## Focused input cases. Use the real PH geometry, source door and stock HUD.
const LOCK := "placement-00001/record-00284"
const LOW := "This lock has nothing to fear from you..."
var loc: Node
var door := {}
var hud: Control
var draws := 0

func result() -> Dictionary:
	var r := super.result()
	r.fixture = "ph-hud-v1"
	return r

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	if stage in ["locks-mod","locks-invalid"]: install_review(stage == "locks-invalid")
	if stage in ["locks-modes","locks-prepared"]:
		patch_file("Overrides/prepared.json","magic.definitions","starter-open",{"target":"self"},"catalog")
		patch_file("Overrides/prepared-lock.json","magic.definitions","starter-lock",{"target":"self"},"catalog")
		host.controller.mods.rescan()
	host.controller.select_folder(fixture.classic_source)
	if stage == "locks-invalid":
		var failure: Dictionary = host.controller.prepared_content
		observations.issues = failure.get("issues",[])
		check("unsafe Info cannot publish",true,not failure.ok and not host.controller.menu_entered)
		check("invalid provider and field identified",true,str(observations.issues).contains(PACKAGE) and str(observations.issues).contains("scoped WORLD pile"))
		invalid_fields()
		return result()
	check("complete PH composition",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok:
		observations.failure = host.controller.prepared_content
		return result()
	host.controller.continue_to_menu("save"); host.render(); shell.synchronize_startup()
	if stage == "locks-mod":
		seed_for(15)
		if await landing():
			await review_mods()
			await return_title()
		core.randomness._material_provider = host.fixture_actor_material
		return result()
	if stage == "locks-edges":
		seed_for(5)
		if await landing():
			await swing_edges()
			await return_title()
		core.randomness._material_provider = host.fixture_actor_material
		return result()
	if stage == "locks-modes":
		await explore()
		return result()
	if stage == "locks-reader":
		var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(sandbox.path_join("pick.json")))
		await load_slot(saved.identity)
		await settle_view()
		check("cold lock visit restored",true,core.snapshot().ready)
		if not core.snapshot().ready: return result()
		loc = shell.dungeon_assembly.mechanism_owner(); door = loc._states[LOCK]; hud = shell.gameplay_hud
		check("cold failed skill, lock, practice and mode",[10,2,1,"steal"],[door.failed_skill,door.lock,lock_facts()[5],core.interactions.mode])
		if await aim_lock(): await retry_pick()
		await return_title()
		return result()
	if stage in ["locks-open","locks-prepared"]:
		for level in [1,2]:
			seed_for(-1 if stage == "locks-open" and level == 1 else 0)
			if not await landing(): return result()
			if stage == "locks-prepared": await try_open(level)
			else: await direct_open(level)
			await return_title()
		core.randomness._material_provider = host.fixture_actor_material
		return result()
	if stage == "locks-bash":
		for roll in [19,18]:
			seed_for(roll)
			if not await landing(): return result()
			await bash_checks(roll)
			await return_title()
		core.randomness._material_provider = host.fixture_actor_material
		return result()
	if stage == "locks-physical":
		seed_for(5)
		if not await landing(): return result()
		await pick_success()
		await return_title()
		core.randomness._material_provider = host.fixture_actor_material
		return result()
	if await landing():
		await messages()
		await mode_checks()
		await pick_checks()
		await return_title()
	return result()

func landing() -> bool:
	select_control("Survey: Physical lock — review landing")
	await wait_entry(); await frames(12)
	await settle_view()
	check("source landing ready",true,core.snapshot().ready)
	if not core.snapshot().ready: return false
	loc = shell.dungeon_assembly.mechanism_owner()
	hud = shell.gameplay_hud
	door = loc._states[LOCK]
	return await aim_lock()

func aim_lock() -> bool:
	# The scene can be ready while the entry overlay still owns input.
	# Wait on that gate only. A real target miss must fail on the first ray.
	for i in 120:
		if core.gates.gameplay_input(): break
		await host.get_tree().process_frame
	aim_at(door.node.global_transform*door.centre)
	await settle_view()
	var t: Dictionary = core.interactions.target().get("target",{})
	if t.is_empty():
		observations.missed = {"view":shell.view.ray_context(core.snapshot().session),"aim":shell.view.combat_aim(core.snapshot().session),"windows":shell.windows.top().get("window"),"input":core.gates.gameplay_input()}
		if DisplayServer.get_name() != "headless": await capture(host,"miss")
	var a: Dictionary = core.actors.physical_projection(core.snapshot().session,core.player_actor)
	observations.entry = {"target":t.get("key"),"distance":t.get("distance"),"position":shell.placement.snapshot().position,"centre":door.node.global_transform*door.centre,"lock":door.lock,"level":a.level,"skill":a.skills.lockpicking,"identity":door.identity}
	check("source door in physical reach",true,t.get("key") == LOCK and t.distance <= 3.2)
	return t.get("key") == LOCK and t.distance <= 3.2

func settle_view() -> void:
	await frames(2)
	for i in 2: await host.get_tree().process_frame

func tap(code: Key) -> void:
	key(code,true); await frames(1); key(code,false); await settle_view()

func mouse(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT; event.pressed = down
	event.position = host.controller.providers.view_composition.world_center()
	host.get_viewport().push_input(event)
	await settle_view()

func click_target() -> void:
	await mouse(true); await mouse(false)

func lock_facts() -> Array:
	var player: Dictionary = core.actors.projection(core.snapshot().session,core.player_actor).record
	return [door.lock,door.failed_skill,door.revision,door.open,door.motion.duplicate(true),player.progression.practice.lockpicking,core.randomness.snapshot().sources.combat.logical_count,core.object_spells.prepared_projection()]

func redraw() -> void: draws += 1

func messages() -> void:
	var facts := lock_facts()
	check("fresh source lock",2,door.lock)
	check("source high nibble, lookup, no correction",[16,2,{}],[door.trigger,int(loc.profile.lock_lookup[door.trigger >> 4]),core.items.definitions.query("loc.mechanisms","layouts","privateers-hold").record.value.overrides])
	var starts := [0,30,35,45,50,55,60,65,70,75,80,85,90]
	for i in starts.size():
		for chance in [starts[i],starts[i+1]-1 if i+1 < starts.size() else 100]:
			check("lock band at "+str(chance),loc.profile.difficulty_labels[i].text,loc.difficulty_text(chance))
	check("95 stays in the last band","This lock is an insult to your abilities...",loc.difficulty_text(95))
	hud.canvas.draw.connect(redraw)
	var submitted: int = hud.submitted
	await frames(12)
	observations.idle = [draws,hud.submitted-submitted]
	draws = 0
	observations.messages = []
	for attempt in 3: await click_target()
	observations.repeated = [draws,hud.submitted-submitted]
	hud.canvas.draw.disconnect(redraw)
	for code in [KEY_2,KEY_3,KEY_4]:
		await tap(code)
		await click_target()
		var mode: String = core.interactions.mode
		var label: Label = hud.canvas._announcement
		observations.messages.append({"mode":mode,"operation":core.interactions.last_result.duplicate(true),"text":label.text,"visible":label.is_visible_in_tree(),"lines":label.get_line_count(),"limit":label.max_lines_visible})
		check("locked response "+mode,LOW,label.text)
		check("visible lock text "+mode,true,label.is_visible_in_tree() and label.get_line_count() <= label.max_lines_visible)
		if DisplayServer.get_name() != "headless" and code != KEY_4: await capture(host,"lock-"+mode)
	check("inspection does not spend, roll, train or move",facts,lock_facts())
	check("only the current announcement survives",0,hud.notices.queued.size())

func mode_checks() -> void:
	var facts := lock_facts()
	for pair in [[KEY_1,"steal"],[KEY_2,"grab"],[KEY_3,"info"],[KEY_4,"talk"]]:
		await tap(pair[0])
		check("direct mode "+pair[1],[pair[1],pair[1]],[core.interactions.mode,hud.canvas.model.mode])
		var label: String = "dialogue" if pair[1] == "talk" else pair[1]
		check("DFU announcement "+label,"Interaction is now in "+label+" mode.",hud.canvas._announcement.text)
		if pair[1] == "talk" and DisplayServer.get_name() != "headless": await capture(host,"mode-dialogue")
		var submitted: int = hud.submitted
		await tap(pair[0])
		check("same mode stays quiet",submitted,hud.submitted)
	for code in [KEY_BRACKETRIGHT,KEY_BRACKETLEFT]:
		for expected in (["steal","grab","info","talk"] if code == KEY_BRACKETRIGHT else ["info","grab","steal","talk"]):
			await tap(code)
			check("cycle "+str(code)+" "+expected,expected,core.interactions.mode)
	await tap(KEY_1); await mouse(true); await tap(KEY_3)
	var serial: int = core.interactions._serial
	var count: int = hud.submitted
	await mouse(false); await mouse(false)
	check("one release at Info after holding Steal",[serial,count+1,"mechanism.lock_info",LOW],[core.interactions._serial,hud.submitted,core.interactions.last_result.get("notice_key"),hud.canvas._announcement.text])
	await mouse(true); await tap(KEY_B)
	check("inventory owns input",true,shell.inventory_view.active())
	await mouse(false); await tap(KEY_ESCAPE)
	check("modal cancels held activation",count+1,hud.submitted)
	check("all control changes safe",facts,lock_facts())
	var t: Dictionary = core.interactions.target().get("target",{})
	if t.is_empty(): check("door remains targeted",true,false); return
	var wall := blocker()
	await settle_view(); await click_target()
	check("Info stops at a nearer solid","blocked",core.interactions.last_result.kind)
	check("blocked Info never returns a lock","",core.interactions.last_result.reason)
	check("old ray fails current reach/sight",false,core.interactions._current(t,true))
	wall.free(); await settle_view()
	check("no operation across obstruction",facts,lock_facts())

func blocker() -> StaticBody3D:
	var wall := StaticBody3D.new(); var shape := CollisionShape3D.new(); var box := BoxShape3D.new()
	box.size = Vector3(0.2,2,2); shape.shape = box; wall.add_child(shape)
	shell.dungeon_assembly._live.add_child(wall)
	var eye: Vector3 = shell.view.combat_aim(core.snapshot().session).origin
	wall.global_position = eye+(door.node.global_transform*door.centre-eye).normalized()*0.6
	return wall

func retry_pick() -> void:
	var facts := lock_facts()
	await click_target()
	check("same skill has no draw, practice or movement",facts,lock_facts())
	check("retry feedback",loc.profile.lock_text.retry,hud.canvas._announcement.text)

func pick_checks() -> void:
	await tap(KEY_1)
	var facts := lock_facts()
	await click_target()
	check("real failed pick",[2,10,1,facts[6]+1,"mechanism.pick_failed"],[door.lock,door.failed_skill,lock_facts()[5],lock_facts()[6],core.interactions.last_result.get("notice_key")])
	if door.failed_skill == null: return
	await retry_pick()
	await save_extra("Failed at skill 10")
	if not extra_saves.is_empty(): write(sandbox.path_join("pick.json"),JSON.stringify({"identity":extra_saves[0].identity}))
	# Controlled live modifier after the real native capture. Never persist it.
	var skill: Dictionary = core.actors._actors[core.player_actor].derived.skills.lockpicking
	skill.live = 11
	facts = lock_facts()
	await click_target()
	check("improved live skill admits one further attempt",[2,facts[6]+1],[lock_facts()[5],lock_facts()[6]])
	observations.improved = {"lock":door.lock,"failed_skill":door.failed_skill,"operation":core.interactions.last_result}

func magicka() -> int:
	return core.actors.vital_projection(core.snapshot().session,core.player_actor).current.magicka

func prepare_power(action: String, level: int) -> bool:
	var actor: String = core.player_actor
	var scope: String = core.snapshot().session
	# Controlled progression only. PH fresh-entry captures require level one.
	var progress: Dictionary = core.actors._actors[actor].record.progression
	progress.actual_level = level; progress.earned_target = level
	await tap(KEY_F)
	check("stock spellbook opens for "+action,true,shell.spellbook_view.active())
	if not shell.spellbook_view.active(): return false
	var entries: Array = core.magic.browse(scope,actor).entries.filter(func(e: Dictionary): return e.spell == "starter-"+action)
	check("shipped grant for "+action,1,entries.size())
	if entries.size() != 1: return false
	var entry: String = entries[0].id
	shell.spellbook_view.highlight(entry)
	var quote: Dictionary = core.casting.selection_quote(core.magic.capture(scope,actor,entry).intent)
	var before := magicka()
	shell.spellbook_view.activate("ready")
	await settle_view()
	for tick in 180:
		if not core.casting.casting(actor): break
		await frames(1)
	var prepared: Dictionary = core.object_spells._prepared.get(action,{})
	observations.get_or_add("casts",[]).append({"spell":action,"before":before,"after":magicka(),"cost":quote.cost,"power":prepared.get("level"),"charges":prepared.get("charges")})
	check("exact stock payment for "+action,before-int(quote.cost),magicka())
	check("real paid preparation "+action,level,prepared.get("level"))
	return prepared.get("level") == level

func direct_facts() -> Array:
	var p: Dictionary = core.actors._actors[core.player_actor].record.progression.practice
	return [magicka(),p.mysticism,p.lockpicking,core.randomness.snapshot().sources.magic.logical_count,door.lock]

func direct_open(level: int) -> void:
	var actor: String = core.player_actor
	var progress: Dictionary = core.actors._actors[actor].record.progression
	progress.actual_level = level; progress.earned_target = level
	var start := direct_facts()
	check("raw natural landing lock",[16,2],[door.trigger,door.lock])
	core.casting.world.sweep_probe = {"enabled":true}
	await tap(KEY_F)
	var book: Control = shell.spellbook_view
	check("F reaches actual selector",true,book.active())
	if not book.active(): return
	var rows: Array = book.model.entries.filter(func(e): return e.spell == "starter-open")
	check("one Open grant",1,rows.size())
	if rows.size() != 1: return
	book.highlight(rows[0].id)
	check("projectile price and target",[5,"projectile"],[book._quotes[rows[0].id].cost,book.intent.settings.target])
	await tap(KEY_ENTER)
	check("free manual aim",[true,false,start],[core.casting.readied(actor),core.casting.casting(actor),direct_facts()])
	check("visible aim prompt","Cast at a locked door.",hud.canvas._announcement.text)
	if DisplayServer.get_name() != "headless": await capture(host,"open-aim-"+str(level))
	if level == 1:
		await mouse(true); await tap(KEY_C); await mouse(false)
		check("Abort dismisses only the aim prompt",false,hud.notices.announcement.get("aim",false))
		check("Abort stops unpaid windup",[false,false,start],[core.casting.readied(actor),core.casting.casting(actor),direct_facts()])
		await tap(KEY_F)
		if not book.active(): check("selector after Abort",true,false); return
		book.highlight(rows[0].id); await tap(KEY_ENTER)
		var wall := blocker()
		await settle_view(); await click_target(); await frames(30)
		check("nearer wall refunds with no draw or practice",start,direct_facts())
		check("visible obstruction","You must target a door.",hud.canvas._announcement.text)
		wall.free(); await settle_view()
		await tap(KEY_Q)
		check("Recast readies actual release without payment",[true,start,"Cast at a locked door."],[core.casting.readied(actor),direct_facts(),hud.canvas._announcement.text])
		await click_target(); await frames(30)
		check("paid failed chance",[start[0]-5,start[1]+1,start[2],start[3]+1,2],direct_facts())
		check("visible failed roll","Unlock Failed.",hud.canvas._announcement.text)
		if DisplayServer.get_name() != "headless": await capture(host,"open-failed")
		await tap(KEY_Q)
	var before := direct_facts()
	var old: Dictionary = core.interactions.target().get("target",{})
	await click_target()
	for i in 45:
		if not core.casting.visible_flights().is_empty(): break
		await frames(1)
	var seen: Dictionary = core.casting.visible_flights()
	check("actual magic flight with no early practice",[before[0]-5,before[1],before[2],before[3],2],direct_facts())
	check("no prepared source",{},core.object_spells.prepared_projection())
	if not seen.is_empty() and level == 2:
		check("same Magic presentation","magic",seen.values()[0].element)
		aim_at(shell.view.combat_aim(core.snapshot().session).origin+Vector3.FORWARD)
	await frames(25)
	var success := level == 2
	check("exact valid attempt",[before[0]-5,before[1]+1,before[2],before[3]+1,0 if success else 2],direct_facts())
	check("actual lock result","Unlock Successful." if success else "Lock is too powerful.",hud.canvas._announcement.text)
	check("motion only after unlock",success,not door.motion.is_empty() or door.open)
	observations.get_or_add("direct",[]).append([level,seen,direct_facts(),hud.canvas._announcement.text,core.casting.world.sweep_probe])
	if DisplayServer.get_name() != "headless": await capture(host,"open-"+str(level))
	if success and door.lock == 0:
		if not old.is_empty(): check("old target stale",false,loc.target_current(old))
		await passage()

func try_open(level: int) -> void:
	check("fresh natural lock for Open",2,door.lock)
	if not await prepare_power("open",level): return
	var paid := magicka()
	await tap(KEY_3); await click_target()
	check("Info does not use Open",[true,2,"mechanism.lock_info"],[core.object_spells._prepared.has("open"),door.lock,core.interactions.last_result.get("notice_key")])
	await tap(KEY_2)
	var wall := blocker()
	await settle_view(); await click_target()
	check("ineligible hit preserves Open",true,core.object_spells._prepared.has("open"))
	wall.free(); await settle_view()
	if not await aim_lock(): return
	var old: Dictionary = core.interactions.target().target
	var practice: int = core.actors._actors[core.player_actor].record.progression.practice.mysticism
	await click_target(); await mouse(false)
	check("prepared practice after MOVE settlement",[practice+1,true],[core.actors._actors[core.player_actor].record.progression.practice.mysticism,core.gates.gameplay_input()])
	var success := level >= 2
	check("one Open operation",["mechanism.opened" if success else "mechanism.open-failed",false,paid,0 if success else 2,success],[core.interactions.last_result.get("notice_key"),core.object_spells._prepared.has("open"),magicka(),door.lock,not door.motion.is_empty()])
	check("visible spell result",core.interactions.last_result.reason,hud.canvas._announcement.text)
	observations.get_or_add("open",[]).append({"level":level,"lock":door.lock,"motion":door.motion.duplicate(true),"result":core.interactions.last_result.duplicate(true)})
	if DisplayServer.get_name() != "headless": await capture(host,"open-"+str(level))
	if not success:
		await both_powers()
		return
	check("old target revision no longer operates",false,core.interactions._current(old))
	if await prepare_power("open",level):
		if not door.motion.is_empty():
			aim_at(door.node.global_transform*door.centre); await settle_view()
			await click_target()
			check("moving door rejects without use",["mechanism.busy",true],[core.interactions.last_result.get("notice_key"),core.object_spells._prepared.has("open")])
	await passage()

func passage() -> void:
	await frames(100)
	check("open endpoint, no blocker",[true,true,0],[door.open,door.motion.is_empty(),door.body.collision_layer])
	if not door.open: return
	var start: Vector3 = shell.placement.snapshot().position
	check("walk through actual doorway",true,await walk_path([Vector3(13.65,start.y,-41.6)]))
	check("capsule on other side",true,shell.placement.snapshot().position.x > 13.2)
	observations.passage = shell.placement.snapshot().position

func both_powers() -> void:
	if not await prepare_power("open",1) or not await prepare_power("lock",1): return
	var before := lock_facts()
	await click_target()
	var top: Dictionary = shell.windows.top()
	check("both powers defer to real modal","door",top.get("data",{}).get("kind"))
	if top.get("data",{}).get("kind") != "door": return
	check("cancel accepted",true,shell.respond_object_choice(top,[],true).ok)
	await settle_view()
	check("cancel preserves both",before,lock_facts())
	await click_target()
	var again: Dictionary = shell.windows.top()
	check("old token cannot operate new choice",false,core.object_spells.choose(top.data.token,["open"]).ok)
	var wall := blocker()
	await settle_view()
	check("stale target rejects prepared choice",false,shell.respond_object_choice(again,["open"]).ok)
	check("no retarget or charge loss",before,lock_facts())
	wall.free()

## Choose the initial material offline. No draw injection or mutation of live RNG.
func seed_for(roll: int) -> void:
	var bytes := PackedByteArray(); bytes.resize(32)
	for trial in 20000:
		bytes.encode_u32(0,trial)
		var combat: RefCounted = Seeds.derive(bytes,"combat").source
		if roll > 0 and combat.bounded(100).value+1 != roll: continue
		if roll == 19 and combat.bounded(100).value+1 > 18: continue
		var magic: RefCounted = Seeds.derive(bytes,"magic").source
		if roll == -1 and magic.bounded(100).value < 80: continue
		if magic.bounded(100).value >= 60 or magic.bounded(100).value >= 60 or magic.bounded(100).value >= 60: continue
		core.randomness._material_provider = func(_ticket, _mode): return Seeds.validate_material(bytes)
		observations.get_or_add("materials",[]).append(bytes.hex_encode())
		return
	check("bounded search found control seed",true,false)

func armed() -> bool:
	await tap(KEY_B); shell.render()
	var ui: RefCounted = shell.inventory_view
	check("stock Inventory opens",true,ui.active())
	if not ui.active(): return false
	ui.buttons["mode-equip"].pressed.emit(); shell.render()
	var entries: Array = core.items.collections._records(ui.context.inventory).filter(func(r): return r.profile == "dfu-item-113" and r.material == "steel")
	check("steel review possession",1,entries.size())
	if entries.size() != 1: return false
	var id: Dictionary = entries[0].id
	ui.buttons["item-carried-"+id.category+"-"+id.number].grab_focus(); await frames(2)
	ui.buttons["slot-right-hand"].pressed.emit(); shell.render()
	check("stock equipment handler",true,core.items.inspect(core.snapshot().session,id).record.state.equipped)
	ui.buttons["exit"].pressed.emit(); shell.render(); await settle_view()
	return await aim_lock()

var cue_count := -1
var impact_count := -1
func before_bash(key: String, kind: String, _point: Vector3) -> void:
	if key == LOCK and kind == "bash": cue_count = core.randomness.snapshot().sources.combat.logical_count

func on_impact(event: Dictionary) -> void:
	if event.actor != core.player_actor: return
	impact_count = core.randomness.snapshot().sources.combat.logical_count
	_strike_event(event)
	var work: Dictionary = core.physical._environment_pending[event.operation]
	var other: Dictionary = work.request.duplicate(true); other.target = "changed"
	check("cannot change committed target","changed_environment_delivery",core.physical._player_mechanism(other).kind)
	check("same impact returns assigned result",work.result,core.physical._player_mechanism(work.request))
	check("delivery retry never redraws",impact_count,core.randomness.snapshot().sources.combat.logical_count)

func watch_strikes() -> void:
	strike_events.clear(); strike_costs.clear()
	loc.cue.connect(before_bash)
	if not core.physical.environment_struck.is_connected(on_impact): core.physical.environment_struck.connect(on_impact)
	if not core.physical.attack_settled.is_connected(_strike_settled): core.physical.attack_settled.connect(_strike_settled)

func committed_strike(expected: String, draws_expected: int) -> void:
	var before := lock_facts()
	cue_count = -1; impact_count = -1
	var delivered := strike_events.size()
	var costs := strike_costs.size()
	# A moving leaf returns before the cue. Deny only LOC's random lease for
	# this strike, since other actors can draw between input and contact.
	var consumer := loc.get_instance_id()
	var binding: Dictionary = core.randomness._consumers[consumer]
	if expected == "busy":
		core.randomness._consumers.erase(consumer)
		check("moving contact has no LOC random lease",false,core.randomness.source(core.snapshot().session,loc,"combat").ok)
	await swing()
	if expected == "busy": core.randomness._consumers[consumer] = binding
	var event: Dictionary = strike_events.back() if strike_events.size() > delivered else {}
	var result: String = event.get("outcome",{}).get("kind","missing")
	# Combat is shared with nearby enemies. Count only the synchronous LOC
	# operation, before the rest of the physics step and attack recovery.
	var spent: Variant = "lease denied" if expected == "busy" else impact_count-cue_count
	if expected == "busy": check("moving contact never reaches bash cue",-1,cue_count)
	else: check("synchronous bash draw count",draws_expected,spent if cue_count >= 0 else -1)
	observations.get_or_add("strikes",[]).append({"before":before[0],"after":door.lock,"outcome":result,"motion":not door.motion.is_empty(),"source":event.get("source",{}).get("kind"),"target":event.get("target"),"draws":spent,"costs":strike_costs.size()-costs})
	check("single impact "+expected,[expected,door.id,1,1,0],[result,event.get("target"),strike_events.size()-delivered,strike_costs.size()-costs,core.physical._environment_pending.size()])

func bash_checks(roll: int) -> void:
	watch_strikes()
	if roll == 18 and not await armed(): return
	var state: Dictionary = core.randomness.snapshot()
	check("first combat percentile",roll,Seeds.derive(state.material_hex.hex_decode(),"combat").source.bounded(100).value+1)
	check("nothing has drawn ahead of the strike",0,state.sources.combat.logical_count)
	check("fresh stock lock for bash",2,door.lock)
	core.physical.faults.after_mechanism = true
	if roll == 19:
		await committed_strike("bash_failed",1)
		check("19 leaves lock untouched",[2,false,true],[door.lock,door.open,door.motion.is_empty()])
		if not await aim_lock(): return
	await committed_strike("bashed",1)
	check("eligible success unlocks",0,door.lock)
	if door.lock != 0: return
	await passage()

func pick_success() -> void:
	watch_strikes()
	var origin: Vector3 = shell.placement.snapshot().position
	await tap(KEY_1); await click_target()
	check("five succeeds once",[0,1,1,true],[door.lock,lock_facts()[5],lock_facts()[6],not door.motion.is_empty()])
	if door.lock != 0: return
	await passage()
	check("walk back before closing",true,await walk_path([origin]))
	if not await aim_lock(): return
	await tap(KEY_2); await click_target(); await frames(100)
	check("closed unlocked before Lock",false,door.open)
	if not await aim_lock() or not await prepare_power("lock",20): return
	await click_target()
	check("live Lock reaches held strength",20,door.lock)
	if door.lock != 20: return
	var prior := lock_facts()
	await tap(KEY_1); await click_target()
	check("held lock never picks",prior,lock_facts())
	check("held message",loc.profile.lock_text.held,hud.canvas._announcement.text)
	await committed_strike("held",0)
	check("held lock remains",20,door.lock)

func explore() -> void:
	select_control("Explore Privateer's Hold")
	await wait_entry(); await frames(12); await settle_view()
	check("ordinary title enters PH",true,core.snapshot().ready)
	if not core.snapshot().ready: return
	loc = shell.dungeon_assembly.mechanism_owner(); hud = shell.gameplay_hud
	door = loc._states["placement-00001/record-00091"]
	var centre: Vector3 = door.node.global_transform*door.centre
	aim_at(centre); await settle_view()
	var ray: Dictionary = core.interactions.target().get("target",{})
	observations.distant = {"key":ray.get("key"),"distance":ray.get("distance")}
	if ray.get("key") == door.key and ray.distance > 3.2:
		await click_target()
		check("ordinary out of reach","too_far",core.interactions.last_result.get("notice_key"))
		check("too far visible",core.interactions.policy().record.value.feedback.far,hud.canvas._announcement.text)
	var path := plan(Vector3(centre.x,0.92,centre.z))
	check("ordinary cave walk",true,not path.is_empty() and await walk_path(path))
	aim_at(centre); await settle_view()
	var target: Dictionary = core.interactions.target().get("target",{})
	check("aimed cave door",door.id,target.get("id"))
	if target.get("id") != door.id: return
	if not await prepare_power("open",1): return
	await tap(KEY_3)
	var count: int = hud.submitted
	await click_target()
	check("Info opens unlocked door without a popup",["mechanism.moving",count,0,false,false],[core.interactions.last_result.get("notice_key"),hud.submitted,door.lock,door.open,door.motion.is_empty()])
	check("Info does not consume prepared Open on a toggle",true,core.object_spells._prepared.has("open"))
	await tap(KEY_C)
	check("old binding no longer resolves",false,core.interactions._current(target,true))
	await frames(100)
	check("ordinary door reached open endpoint",true,door.open)
	aim_at(door.node.global_transform*door.centre); await settle_view()
	await mouse(true); await tap(KEY_4); await mouse(false); await mouse(false)
	check("single Talk toggle by release on physical door",["mechanism.moving",true],[core.interactions.last_result.get("notice_key"),not door.motion.is_empty()])
	await frames(100)
	check("Talk closes once",false,door.open)
	observations.cave = {"key":target.key,"distance":target.distance,"result":core.interactions.last_result}
	await dropped_pile()
	await return_title()
	if not await landing(): return
	key(KEY_S,true); await frames(16); key(KEY_S,false); await settle_view()
	var pile: Dictionary = core.world.treasure.records.values().filter(func(r): return r.identity.record == "record-00218")[0]
	aim_at(Vector3(pile.placement[0],pile.placement[1]+0.12,pile.placement[2])); await settle_view()
	target = core.interactions.target().get("target",{})
	check("real pile aimed",pile.id,target.get("id"))
	if target.get("id") != pile.id: return
	var prior: Array = core.items.collections._records(pile.container).duplicate(true)
	for code in [KEY_1,KEY_4,KEY_3,KEY_2]:
		await tap(code); await click_target()
		check("pile opens in "+str(code),true,shell.inventory_view.active())
		if not shell.inventory_view.active(): return
		check("requested remote in Remove mode",[pile.container,"remove"],[shell.inventory_view.context.remote.inventory,shell.inventory_view.mode])
		check("no automatic taking",prior,core.items.collections._records(pile.container))
		await tap(KEY_ESCAPE)
	await return_title()
	select_control("Survey: Upper central hall"); await wait_entry(); await frames(12)
	if not core.snapshot().ready: check("control entry",true,false); return
	loc = shell.dungeon_assembly.mechanism_owner()
	var control: Dictionary = loc._states["placement-00001/record-00231"]
	var panel: Dictionary = loc._states["placement-00001/record-00230"]
	check("linked panel is inspect-only",[["inspect"],false],[loc.target_binding(core.interactions,panel.key).get("capabilities"),loc.info_operates(panel.key)])
	aim_at(control.node.global_transform*control.centre); await settle_view()
	check("direct control in sight",control.id,core.interactions.target().get("target",{}).get("id"))
	await tap(KEY_3); await click_target()
	check("Info sends the direct trigger",false,panel.motion.is_empty())
	await frames(120)
	check("linked rotation reaches endpoint",true,panel.open)
	aim_at(control.node.global_transform*control.centre); await settle_view()
	await tap(KEY_1); await click_target()
	check("Steal triggers the same control",false,panel.motion.is_empty())
	await frames(120)
	check("panel closes from second activation",false,panel.open)
	await return_title()

func dropped_pile() -> void:
	await tap(KEY_B)
	var ui: RefCounted = shell.inventory_view
	check("inventory before dropping",true,ui.active())
	if not ui.active(): return
	ui.buttons.gold.pressed.emit(); shell.render(); await frames(2)
	var dropped: Dictionary = ui.submit_quantity_text("4",ui.quantity_draft.prompt)
	check("stock gold drop committed",true,dropped.get("committed",false))
	if not dropped.get("committed",false): return
	shell.render(); await settle_view()
	var remote: Dictionary = ui.context.remote.inventory.duplicate(true)
	await tap(KEY_ESCAPE)
	key(KEY_S,true); await frames(18); key(KEY_S,false); await settle_view()
	shell.interaction_targets.synchronize(); await frames(2)
	var record: Dictionary = core.world.piles.records.values()[0]
	var point := Vector3(record.placement[0],record.placement[1]+0.1,record.placement[2])
	aim_at(point); await settle_view()
	var aimed: Dictionary = core.interactions.target().get("target",{})
	observations.drop = {"point":str(point),"target":aimed.get("id"),"distance":aimed.get("distance")}
	check("aimed at the actual drop",record.id,aimed.get("id"))
	if aimed.get("id") != record.id: return
	await tap(KEY_3); await click_target()
	check("dropped pile Info opens original remote",true,ui.active() and ui.context.remote.inventory == remote and ui.mode == "remove")
	if ui.active(): await tap(KEY_ESCAPE)

const LONG := "The tumblers resist your touch. A steadier hand might have better luck."
const PACKAGE := "interaction.fixture"
func patch_file(path: String, domain: String, id: String, value: Dictionary, resource := "profiles") -> void:
	write(host.controller.mods.root.path_join(path),JSON.stringify({"domain":domain,"path":resource,"operation":"patch","entries":[{"id":id,"value":value}]}))

func install_review(invalid: bool) -> void:
	var folder := "Mods/Interactions/"
	var package := manifest(PACKAGE)
	package.content = ["prepared.json","doors.json","layout.json","move.json","hud.json","magic.json"]
	patch_file(folder+"prepared.json","magic.definitions","starter-open",{"target":"self"},"catalog")
	package.capabilities = ["data.magic-definitions-v1","data.nonmagical-mechanisms-v1","data.world-interaction-v1","data.hud-profiles-v1","data.magic-objects-v1"]
	write(host.controller.mods.root.path_join(folder+"mod.json"),JSON.stringify(package))
	var physical: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_profiles.json")).entries[0].value
	physical.pick.offset = 65
	physical.bash.offset = 25
	physical.modes.talk = "unavailable"
	physical.lock_text.open_failed = "The tumblers hold fast."
	var policy := {"pick":physical.pick,"bash":physical.bash,"modes":physical.modes,"lock_text":physical.lock_text,"duration":4,"show_exact":true,"difficulty_labels":[{"minimum":0,"text":"Package wording."}]}
	patch_file(folder+"doors.json","loc.mechanisms","ordinary",policy)
	var correction := {"model":55005,"raw_lock":16,"lock":9}
	patch_file(folder+"layout.json","loc.mechanisms","privateers-hold",{"overrides":{LOCK:correction}},"layouts")
	correction.lock = 10
	patch_file("Overrides/locks.json","loc.mechanisms","privateers-hold",{"overrides":{LOCK:correction}},"layouts")
	patch_file("Overrides/labels.json","loc.mechanisms","ordinary",{"difficulty_labels":[{"minimum":0,"text":"Very difficult."},{"minimum":30,"text":LONG}]})
	var move: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/interactions.json")).entries[0].value
	move.mode_labels.info = "Examine"
	move.description.ordinary = "A weathered cache."
	move.reach.ordinary = 0.5
	move.modes.info = "inspect" if invalid else "describe"
	patch_file(folder+"move.json","move.interactions","ordinary",{"mode_labels":move.mode_labels,"description":move.description,"reach":move.reach,"modes":move.modes})
	var notices: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/ui/hud.json")).entries[0].value.notices
	notices.routes["interaction.description"] = "announcement"
	patch_file(folder+"hud.json","ui.hud","minimal",{"notices":notices})
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries.filter(func(e): return e.id == "open")[0].value.value
	model.options.charges = 2
	patch_file(folder+"magic.json","magic.objects","open",{"value":model})
	host.controller.mods.rescan()
	if not host.controller.mods.rows().any(func(r): return r.id == PACKAGE and r.enabled): host.controller.mods.edit(PACKAGE,"toggle")

func review_mods() -> void:
	var record: Dictionary = core.items.definitions.query("loc.mechanisms","profiles","ordinary").record
	check("field winners",[PACKAGE,"@loose",PACKAGE],[record.fields.pick.provider,record.fields.difficulty_labels.provider,record.fields.bash.provider])
	check("lock override exact winner","@loose",core.items.definitions.query("loc.mechanisms","layouts","privateers-hold").record.fields.overrides.provider)
	check("guarded lock reaches original identity",[16,10],[door.trigger,door.lock])
	await tap(KEY_3)
	check("mode template","Interaction is now in Examine mode.",hud.canvas._announcement.text)
	await click_target()
	var label: Label = hud.canvas._announcement
	check("loose label and installed exact chance",LONG+" (30%)",label.text)
	check("long announcement fits",true,label.is_visible_in_tree() and label.get_line_count() <= label.max_lines_visible)
	observations.long_text = {"actual":label.text,"lines":label.get_line_count(),"capacity":label.max_lines_visible}
	if DisplayServer.get_name() != "headless": await capture(host,"review-lock")
	if not await prepare_power("open",1): return
	await tap(KEY_4); await click_target()
	check("disabled Talk cannot spend preparation",2,core.object_spells._prepared.get("open",{}).get("charges"))
	await tap(KEY_2); await click_target()
	check("installed response for insufficient power","The tumblers hold fast.",hud.canvas._announcement.text)
	check("mod Open spends only one",1,core.object_spells._prepared.get("open",{}).get("charges"))
	await tap(KEY_C)
	watch_strikes()
	await committed_strike("bashed",1)
	check("roll 15 uses tuned 25 - 10",0,door.lock)
	await frames(250)
	# The nearby real treasure has separate inspection and retrieval ranges.
	aim_at(Vector3(13,20.7,-41.6))
	key(KEY_S,true); await frames(16); key(KEY_S,false); await settle_view()
	var pile: Dictionary = core.world.treasure.records.values().filter(func(r): return r.identity.record == "record-00218")[0]
	aim_at(Vector3(pile.placement[0],pile.placement[1]+0.12,pile.placement[2])); await settle_view()
	check("pile is the original source",pile.id,core.interactions.target().get("target",{}).get("id"))
	await tap(KEY_3); await click_target()
	check("permitted Info text and route",["A weathered cache.",true],[hud.canvas._announcement.text,shell.windows.top().is_empty()])
	await tap(KEY_2); await click_target()
	check("mod retrieval out of reach",["too_far","You are too far away...",true],[core.interactions.last_result.get("notice_key"),hud.canvas._announcement.text,shell.windows.top().is_empty()])

func invalid_fields() -> void:
	var validator := preload("res://scripts/data/mechanisms.gd").new()
	var v: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/loc/mechanism_profiles.json")).entries[0].value
	for field in ["lock_text","modes","direct_modes","difficulty_labels","pick","bash","lock_lookup"]:
		var bad := v.duplicate(true)
		match field:
			"lock_text": bad.lock_text.retry = "  "
			"modes": bad.modes.info = "pick"
			"direct_modes": bad.direct_modes = ["grab","info","info"]
			"difficulty_labels": bad.difficulty_labels[1].minimum = 0
			"pick": bad.pick.minimum = 99
			"bash": bad.bash.difficulty = 0.5
			"lock_lookup": bad.lock_lookup.pop_back()
		check("reject invalid "+field,true,not validator.validate_record("ordinary",bad).is_empty())
	v.erase("lock_text")
	v.erase("direct_modes")
	v.modes.info = "info"
	check("legacy profile remains valid","",validator.validate_record("ordinary",v))
	var interactions := preload("res://scripts/data/interactions.gd").new()
	var visible: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/move/interactions.json")).entries.filter(func(e): return e.id == "npc-visible")[0].value
	visible.sight.an = "Missing name"
	check("reject malformed enemy sight",true,not interactions.validate_record("npc-visible",visible).is_empty())
	visible.erase("sight")
	visible.modes.grab = "unavailable"; visible.modes.talk = "unavailable"
	check("legacy generic NPC policy remains valid","",interactions.validate_record("npc-visible",visible))
	visible.modes.steal = "inspect"
	check("no NPC inventory route",true,not interactions.validate_record("npc-visible",visible).is_empty())
	var enemy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/archers.json")).entries.filter(func(e): return e.value.kind == "archetype")[0].value
	enemy.public_name = "Archer\nInjected"
	check("reject multiline public name",true,not preload("res://scripts/data/enemy_archetypes.gd").new().validate_record("archer",enemy).is_empty())
	var model: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/object_models.json")).entries[0].value
	model.value.options.charges = 0
	check("invalid Open rejected",true,not preload("res://scripts/data/object_spell_rules.gd").new().validate_record("open",model).is_empty())

func swing_edges() -> void:
	watch_strikes()
	await tap(KEY_X); await frames(110)
	await tap(KEY_1); await click_target()
	if door.lock != 0: check("prepared unlocked fixture",0,door.lock); return
	# Strike immediately after the pick, while the leaf is still across the
	# original ray. A swing after melee recovery can miss the departing leaf.
	await committed_strike("busy",0)
	await frames(105)
	check("moving strike never queues a close",true,door.open)
	if not await aim_lock(): return
	await committed_strike("moving",0)
	await frames(100)
	check("open strike closes",false,door.open)
	if not await aim_lock(): return
	await committed_strike("moving",0)
	check("unlocked stationary strike opens",true,not door.motion.is_empty())
	await frames(100)
	check("unlocked strike finishes opening",true,door.open)
