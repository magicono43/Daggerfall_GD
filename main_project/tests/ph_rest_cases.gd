extends "res://tests/ph_geometry_cases.gd"
## Bounded production PH rest course. Controlled hooks are explicitly labelled.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "ph-rest-v1"; return r
func press(code: Key) -> void:
	key(code,true); await frames(2); key(code,false); await frames(2)
func pools() -> Dictionary: return core.actors.vital_projection(core.snapshot().session,core.player_actor).current
func medical() -> int: return core.actors.activity_projection(core.snapshot().session,core.player_actor).practice.medical
func drive(limit := 30000) -> void:
	for i in limit:
		if not core.rest.active() or core.rest.projection().phase == "failed": break
		core.rest.advance(0.05,true)
func reopen() -> void:
	if shell.rest_view.active(): shell.rest_view.close()
	check("rest reopens through stock view",true,shell.rest_view.open().ok)
func start_owned(mode: String, hours := "1") -> Dictionary:
	var r: Dictionary = core.rest.start(mode,hours)
	check("production TIME request starts "+mode,true,r.get("ok",false) and r.get("kind") == "started")
	return r
class Hook:
	extends RefCounted
	var core: RefCounted
	var scope := ""
	var cutoff := -1
	var blocked := false
	var query_failed := false
	var recovery := {}
	var pending := {}
	var effects := 0
	var lost := false
	var release_failed := false
	var seen: Array = [] # Test evidence only, never production/save state.
	var stop_on_apply := false
	var stop_on_progress := false
	var reason_id := "restricted"
	func service(id: String, roles: Array, owner := "CHAR", required := true) -> Dictionary:
		return {"role":id,"owner":owner,"provider":self,"lifetime":"session","ready":true,"required":required,"rest_participant":{"id":id,"version":1,"roles":roles,"required":required,"fallback":"allow"}}
	func rest_current(s: String, version: int) -> bool: return s == scope and version == 1
	func rest_query(p: Dictionary) -> Dictionary:
		return {"kind":"failed" if query_failed else "blocked" if blocked or (cutoff >= 0 and p.timestamp >= cutoff) else "allowed","reason":reason_id if blocked or cutoff >= 0 else "complete","revision":1,"cutoff":cutoff,"recovery":recovery.duplicate()}
	func rest_observe(p: Dictionary) -> Dictionary:
		seen.append({"event":p.event,"elapsed":p.get("elapsed_ms",0)})
		if stop_on_progress and p.event == "progress" and p.elapsed_ms > 0 and p.elapsed_ms%3600000 == 0: core.rest.stop(p.activity)
		return {"ok":false} # Controlled failed informational observer.
	func rest_apply_end(p: Dictionary) -> Dictionary:
		if not core.rest.end_current(self,p): return {"kind":"stale"}
		if pending.is_empty(): pending = {"kind":"completed","request":p.duplicate(true)}; effects += 1; seen.append(p.duplicate(true))
		if stop_on_apply: core.rest.stop(p.activity)
		if lost: lost = false; return {}
		return pending.duplicate(true)
	func rest_end_outcome(p: Dictionary) -> Dictionary:
		return pending.duplicate(true) if core.rest.end_current(self,p) else {"kind":"stale"}
	func rest_release_end(p: Dictionary) -> Dictionary:
		if not core.rest.end_current(self,p): return {"ok":false}
		if release_failed: release_failed = false; return {"ok":false}
		pending.clear(); return {"ok":true}
class Due:
	extends RefCounted
	var core: RefCounted
	var scope := ""
	var at := 0
	var done := false
	var pending := {}
	var hook: RefCounted
	var failed_query := false
	var damage: RefCounted
	func service() -> Dictionary: return {"role":"controlled-due","owner":"QUEST","provider":self,"lifetime":"session","ready":true,"calendar_due_work":true,"calendar_schedule":{"id":"controlled-due","version":1,"after":[],"interacts":[]}}
	func calendar_schedule_current(s: String, version: int) -> bool: return s == scope and version == 1
	func calendar_next_due(p: Dictionary) -> Dictionary:
		if failed_query: return {"kind":"bad-projection"}
		return {"kind":"due","timestamp":at,"occurrence":"event","revision":1} if not done and at > p.start and at <= p.endpoint else {"kind":"none"}
	func calendar_due_current(_p: Dictionary) -> Dictionary: return {"kind":"current","revision":1}
	func calendar_apply_due(p: Dictionary) -> Dictionary:
		done = true; hook.blocked = true; pending = p.duplicate(true); pending.kind = "interrupted"
		if damage != null: damage.apply(core.player_actor,100000)
		return pending.duplicate(true)
	func calendar_due_outcome(_p: Dictionary) -> Dictionary: return pending.duplicate(true)
	func calendar_release_due(_p: Dictionary) -> Dictionary: pending.clear(); return {"ok":true}
func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.get("stage","preview")
	if stage in ["encounter","encounter-writer"]:
		# The default opening maps positive flags without advancing the ambient
		# stream. Control only initialization, leaving every real roll intact.
		core.randomness._material_provider = func(_ticket: Dictionary, _mode: String):
			return preload("res://scripts/rule/seed_derivation.gd").validate_material(fixture.inputs.seed.hex_decode())
	if stage in ["mod","invalid"]: install_rest_mod(stage == "invalid")
	if stage in ["encounter-mod","encounter-invalid","encounter-edges","encounter-uncapped"]: install_encounter_mod()
	var started := Time.get_ticks_usec()
	host.controller.select_folder(fixture.classic_source)
	observations.prepare_usec = Time.get_ticks_usec()-started
	check("ordinary complete PH composition publication",stage not in ["invalid","encounter-invalid"],host.controller.prepared_content.ok)
	if stage in ["invalid","encounter-invalid"]:
		check("malformed candidate never publishes DATA",true,not host.controller.prepared_content.ok and host.controller.providers.definitions.content_ticket() < 0)
		if stage == "encounter-invalid":
			var bad_mode: Dictionary = _valid_mod.duplicate(true)
			bad_mode.entries[0].value.encounters.alert_mode = "unknown"
			write(_mod_path,JSON.stringify(bad_mode))
			host.controller.mods.rescan(); host.controller.check_content()
			check("unknown alert mode blocks publication despite loose odds patch",true,not host.controller.prepared_content.ok and host.controller.providers.definitions.content_ticket() < 0)
		write(_mod_path,JSON.stringify(_valid_mod))
		host.controller.mods.rescan(); host.controller.check_content()
		check("corrected candidate recovers atomically",true,host.controller.prepared_content.ok)
		observations.invalid_recovered = host.controller.prepared_content.ok
		return result()
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	var controlled_focus: bool = DisplayServer.get_name() != "headless" and not fixture.get("interactive",false)
	if controlled_focus:
		observations.startup_focus_hold = shell._focus_hold != 0
		shell.focus_changed(true)
	if stage == "encounter-reader":
		await encounter_reader(); await return_title(); return result()
	if stage == "reader":
		await native_reader(); await return_title(); return result()
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(5)
	check("ordinary PH ready",true,core.snapshot().ready)
	if not core.snapshot().ready: observations.state = core.snapshot(); return result()
	# Rendered automation can start in a background window. Exercise the
	# normal focus-return handler before injecting the real rest binding.
	if controlled_focus:
		observations.entry_focus_hold = shell._focus_hold != 0
		shell.focus_changed(true)
	await press(KEY_R)
	check("stock R opens real rest window","rest",shell.windows.top().get("window"))
	if shell.windows.top().get("window") != "rest": observations.message = shell.message; return result()
	observations.capabilities = core.rest.capabilities.duplicate(true)
	observations.participants = core.rest.participants.inventory.duplicate(true)
	for choice in ["timed","healed","loiter"]: observations[choice] = core.rest.query(choice)
	if DisplayServer.get_name() != "headless": await capture(host,"rest-selection-early")
	await press(OS.find_keycode_from_string(core.rest.policy.shortcuts.timed))
	check("resolved DFU choice shortcut opens numeric prompt",true,shell.rest_view.prompt)
	if DisplayServer.get_name() != "headless": await capture(host,"rest-duration-early")
	await press(KEY_ESCAPE); await press(KEY_ESCAPE)
	check("Back closes without activity",false,core.rest.active())
	if stage not in ["preview","threat-writer"]:
		reopen()
		if stage == "mod": await mod_checks()
		elif stage == "polish": await polish_checks()
		elif stage == "followup": await followup_checks()
		elif stage == "threat": await threat_checks()
		elif stage in ["encounter","encounter-mod","encounter-writer","encounter-edges","encounter-uncapped"]: await encounter_checks()
		elif stage == "ui": await ui_checks()
		else:
			await ui_checks()
			await behavior_checks()
	if stage == "threat-writer" and not prepare_rest_band(): return result()
	if stage in ["writer","threat-writer"]: await native_writer()
	if fixture.get("interactive",false):
		await press(KEY_R)
		while is_instance_valid(host): await host.get_tree().process_frame
	if stage == "threat":
		shell.request("return"); await wait_entry(); return result()
	if shell.rest_view.active(): shell.rest_view.close()
	await return_title()
	return result()

func behavior_checks() -> void:
	var rest: RefCounted = core.rest
	var scope: String = core.snapshot().session
	# Controlled full-pool starting fixture after the independent input course.
	var fixture_actor: Dictionary = core.actors._actors[core.player_actor]
	for pool in ["health","fatigue","magicka"]: fixture_actor.record.current[pool] = fixture_actor.derived.limits[pool]
	fixture_actor.record.revision += 1
	var initial_clock: Dictionary = core.calendar.query()
	var initial_pools: Dictionary = pools()
	var initial_practice := medical()
	var query_started := Time.get_ticks_usec()
	var content_ticket: int = core.actors.definitions.content_ticket()
	for i in 100: rest.query("timed")
	observations.point_queries = {"count":100,"elapsed_usec":Time.get_ticks_usec()-query_started,"real_residents":core.enemies._residents.size(),"content_ticket":content_ticket}
	check("point queries preserve locked publication",content_ticket,core.actors.definitions.content_ticket())
	for i in 25: rest.query("timed"); rest.query("loiter"); rest.query("healed")
	check("pure admission does not spend time",initial_clock,core.calendar.query())
	check("pure admission does not heal",initial_pools,pools())
	check("pure admission does not award",initial_practice,medical())
	for mode in ["timed","loiter"]:
		for bad in ["-1","1.5","","NaN","99999999999999999999",str(int(rest.policy.modes[mode].limit)+1)]: check("invalid duration rejects "+mode+" "+bad,false,rest.start(mode,bad).ok)
		check("zero cancels "+mode,"cancelled",rest.start(mode,"0").kind)
		for valid in ["1",str(int(rest.policy.modes[mode].limit))]: check("duration boundary "+mode+valid,true,rest.duration(mode,valid).ok)
	check("invalid and zero requests spend nothing",initial_clock,core.calendar.query())
	check("heal-until already full starts",true,rest.start("healed").ok)
	check("heal-until full ends at zero",0,rest.projection().elapsed_ms)
	check("zero-time rest grants no practice",initial_practice,medical())
	reopen()
	# Full-pool timed hours are genuine eligible Medical hours.
	var before_clock: int = core.calendar.query().timestamp
	var before_medical := medical()
	start_owned("timed"); drive()
	check("full timed hour completes",true,rest.projection().get("settled",false))
	check("one exact clock hour",3600000,core.calendar.query().timestamp-before_clock)
	check("full-pool timed hour Medical",before_medical+1,medical())
	check("full pools remain capped",initial_pools,pools())
	check("acknowledged TIME activity does not retain segments",0,core.calendar._receipts.size()+core.calendar._scheduled_receipts.size())
	check("acknowledged CHAR hour released",{},core.actors.rest.pending)
	check("stale hour cannot replay",false,core.actors.rest.apply_hour(rest,{"session":scope}, {},"darkness").ok)
	reopen()
	# Controlled deficit setup; production recovery still owns every tested gain.
	var actor: Dictionary = core.actors._actors[core.player_actor].record
	actor.current.health -= 4; actor.current.fatigue -= 1000; actor.current.magicka -= 4; actor.revision += 1
	var breath: Dictionary = actor.breath.duplicate(true)
	var ordinary: Dictionary = actor.activity.duplicate(true)
	var rates: Dictionary = rest.query("timed").healing.rates
	var before := pools(); before_medical = medical(); before_clock = core.calendar.query().timestamp
	start_owned("timed","2")
	check("save rejects active rest",false,core.begin_save_capture(core.saves,scope).ok)
	check("replacement cannot abandon rest","busy",core.request({"id":"controlled-rest-load","mode":"return","origin":scope}).kind)
	for i in 6: rest.advance(0.05,true)
	check("counter has actual partial progress",1800000,rest.projection().elapsed_ms)
	if DisplayServer.get_name() != "headless":
		var photo: int = core.gates.acquire("controlled-photo",scope,["simulation"])
		await capture(host,"rest-active-counter"); core.gates.release(photo,"controlled-photo")
	var hold: int = core.gates.acquire("controlled-independent-pause",scope,["simulation"])
	var blocked_at: int = core.calendar.query().timestamp
	for i in 20: rest.advance(10.0,true)
	check("independent pause blocks fresh rest time",blocked_at,core.calendar.query().timestamp)
	core.gates.release(hold,"controlled-independent-pause")
	var covering: Dictionary = shell.windows.open("prompt",scope,{"required_choice":true})
	for i in 20: rest.advance(10.0,false)
	check("covering required prompt blocks time",blocked_at,core.calendar.query().timestamp)
	shell.windows.close(covering.id,true)
	var id: String = rest.projection().activity
	check("Stop accepts actual activity",true,rest.stop(id).ok); drive()
	check("Stop seals actual partial time",1800000,rest.projection().elapsed_ms)
	check("partial hour grants no pools",before,pools())
	check("partial hour grants no Medical",before_medical,medical())
	check("stale Stop rejects",false,rest.stop(id).ok)
	if DisplayServer.get_name() != "headless": await capture(host,"rest-stopped-message")
	reopen(); start_owned("timed"); drive()
	check("new request does not bank previous half hour",before_medical+1,medical())
	for pool in before: check("coherent current-rate recovery "+pool,mini(int(initial_pools[pool]),int(before[pool])+int(rates[pool])),pools()[pool])
	check("rest preserves breath",breath,actor.breath)
	check("ordinary fatigue/practice clocks unchanged by rest",ordinary,actor.activity)
	reopen(); before = pools(); before_medical = medical(); before_clock = core.calendar.query().timestamp
	start_owned("loiter"); drive()
	check("loiter commits exact hour",3600000,core.calendar.query().timestamp-before_clock)
	check("loiter grants no recovery",before,pools()); check("loiter grants no Medical",before_medical,medical())
	reopen(); start_owned("healed"); drive()
	check("heal-until completes recoverable deficits",true,rest.projection().get("settled",false) and pools() == initial_pools)
	await hook_checks()
	await recovery_trait_checks()
	# Current record count stays constant over many real activities.
	for i in 20: reopen(); start_owned("timed"); drive()
	check("repeated activities leave no segment records",0,core.calendar._receipts.size()+core.calendar._scheduled_receipts.size())
	check("repeated activities leave no hour records",{},core.actors.rest.pending)
	check("scheduler has no completed-pass records",0,core.calendar.scheduler._terminal_passes.size()+core.calendar.scheduler._passes.size())
	shell.rest_view.close()
	await frames(3)
	check("ordinary TIME delivery remains bounded",true,core.calendar.receipt_count() <= 1)

func hook_checks() -> void:
	var rest: RefCounted = core.rest
	var scope: String = core.snapshot().session
	var guard := Hook.new(); guard.core = core; guard.scope = scope
	var observer := Hook.new(); observer.core = core; observer.scope = scope
	var end := Hook.new(); end.core = core; end.scope = scope
	var high := Hook.new(); high.core = core; high.scope = scope; high.blocked = true; high.reason_id = "threat"
	var low := Hook.new(); low.core = core; low.scope = scope; low.blocked = true
	rest.participants.bind(scope,[low.service("z-low",["guard"]),high.service("a-high",["guard"])])
	var priority_policy: Dictionary = rest.policy.duplicate(true)
	priority_policy.reasons.threat.message = "AAA"; priority_policy.reasons.restricted.message = "ZZZ"
	var packet := {"session":scope,"timestamp":core.calendar.query().timestamp}
	check("reason priority is independent of message text","threat",rest.participants.guards(packet,priority_policy).reason)
	priority_policy.reasons.threat.priority = priority_policy.reasons.restricted.priority
	check("equal reason priority uses stable reason ID","restricted",rest.participants.guards(packet,priority_policy).reason)
	high.query_failed = true
	var optional := high.service("optional-query",["guard"],"CHAR",false)
	rest.participants.bind(scope,[optional])
	check("optional failed guard uses declared allow fallback","allowed",rest.participants.guards(packet,rest.policy).kind)
	optional.rest_participant.fallback = "block"; rest.participants.bind(scope,[optional])
	check("optional failed guard uses declared block fallback","blocked",rest.participants.guards(packet,rest.policy).kind)
	check("controlled scoped future consumers bind",true,rest.participants.bind(scope,[guard.service("controlled-guard",["guard"]),observer.service("controlled-observer",["observer"],"CHAR",false),end.service("controlled-char-checkpoint",["checkpoint"])]).ok)
	reopen(); var before := medical()
	guard.cutoff = core.calendar.query().timestamp+3600000
	start_owned("timed","2"); drive()
	check("exact shared-boundary veto prevents Medical",before,medical())
	check("cutoff preserves actual hour",3600000,rest.projection().elapsed_ms)
	check("living interrupted sleep submits checkpoint",1,end.effects)
	check("checkpoint payload contains actual elapsed",3600000,end.seen.back().elapsed_ms)
	check("future consumer never mutates levels",1,core.actors._actors[core.player_actor].record.progression.actual_level)
	check("optional observer failure preserves settlement",true,rest.projection().settled)
	guard.cutoff = -1; end.seen.clear()
	reopen(); start_owned("healed"); drive(); check("zero time excluded from future checkpoint",1,end.effects)
	reopen(); start_owned("loiter"); drive(); check("loiter excluded from future checkpoint",1,end.effects)
	observer.stop_on_progress = true; before = medical()
	reopen(); start_owned("timed","2"); drive()
	check("Stop during committed hour settlement retains its Medical",before+1,medical())
	check("Stop prevents next uncommitted segment",3600000,rest.projection().elapsed_ms)
	check("Stop outcome carries checkpoint payload","stopped",end.seen.back().reason)
	observer.stop_on_progress = false
	reopen(); guard.query_failed = true
	check("required failed admission is never safe",false,rest.start("timed","1").ok)
	guard.query_failed = false; start_owned("timed","1"); guard.query_failed = true
	for i in 3: rest.advance(0.05,true)
	check("required continue failure holds explicit recovery","failed",rest.projection().phase)
	check("technical recovery blocks save",false,core.begin_save_capture(core.saves,scope).ok)
	guard.query_failed = false; check("query recovery can be retried",true,rest.retry().ok); drive()
	check("retry does not auto-resume sleep",0,rest.projection().elapsed_ms)
	# A required future checkpoint loses its return after an assigned effect.
	reopen(); end.lost = true; end.release_failed = true; var effects: int = end.effects
	start_owned("timed"); drive()
	check("lost required end acknowledgement holds recovery","failed",rest.projection().phase)
	check("lost acknowledgement already mutated once",effects+1,end.effects)
	check("end reconciliation retry",true,rest.retry().ok); drive()
	check("failed required release remains recoverable","failed",rest.projection().phase)
	check("release reconciliation retry",true,rest.retry().ok); drive()
	check("reconciliation never repeats effect",effects+1,end.effects)
	check("required end receipt released",{},end.pending)
	check("settled end callback is stale","stale",end.rest_apply_end(end.seen.back()).kind)
	check("observer removal releases subscription",true,rest.participants.remove(observer,scope,"controlled-observer"))
	check("observer registry contains only required consumers",2,rest.participants.entries.size())
	# Real TIME chronological scheduler settles a labelled due event before CHAR.
	reopen(); var due := Due.new(); due.core = core; due.scope = scope; due.hook = guard
	due.at = core.calendar.query().timestamp+3600000
	check("controlled exact due participant binds",true,core.calendar.scheduler.bind([due.service()]).ok)
	before = medical(); start_owned("timed","2"); drive()
	check("due consequence settled before coincident recovery",before,medical())
	check("due event actually applied",true,due.done)
	check("due receipt released",{},due.pending)
	core.calendar.scheduler.retire(); guard.blocked = false
	# Six versus seven actual elapsed sleep hours; no production advancement.
	check("controlled reroll binds",true,rest.participants.bind(scope,[end.service("controlled-item-reroll",["reroll"],"ITEM")]).ok)
	effects = end.effects
	reopen(); start_owned("timed","6"); drive(); check("six sleep hours do not reroll",effects,end.effects)
	reopen(); start_owned("timed","7"); drive(); check("seven sleep hours qualify once",effects+1,end.effects)
	check("reroll payload has seven elapsed sleep hours",7,end.seen.back().completed_sleep_hours)
	reopen(); start_owned("loiter","3"); drive(); check("loiter excluded from sleep-end reroll",effects+1,end.effects)
	check("scoped consumers retire",true,rest.participants.bind(scope,[]).ok)
	# Pure scheduler planning failure can retry from current owner cursors.
	reopen(); due.done = false; due.failed_query = true; due.at = core.calendar.query().timestamp+300000
	guard.blocked = false; rest.participants.bind(scope,[guard.service("controlled-guard",["guard"])])
	core.calendar.scheduler.bind([due.service()]); start_owned("timed")
	for i in 3: rest.advance(0.05,true)
	check("failed required due query holds recovery","failed",rest.projection().phase)
	due.failed_query = false; check("required due query retry authorized",true,rest.retry().ok); drive()
	check("retry settles one exact due event",true,due.done and rest.projection().get("settled",false))
	core.calendar.scheduler.retire(); guard.blocked = false; rest.participants.bind(scope,[])

func recovery_trait_checks() -> void:
	var rest: RefCounted = core.rest
	var scope: String = core.snapshot().session
	reopen()
	var entry: Dictionary = core.actors._actors[core.player_actor]
	var custom: Dictionary = entry.record.choices.custom_career
	var old_medical: int = entry.derived.skills.medical.live
	entry.record.choices.custom_career = {"traits":["no_spell_point_regeneration"]}
	entry.record.current.magicka -= 2; entry.record.revision += 1
	var before := medical(); var at: int = core.calendar.query().timestamp
	start_owned("healed"); drive()
	check("NoRegen magicka excluded from heal-until target",0,rest.projection().elapsed_ms)
	check("NoRegen zero time preserves practice",before,medical())
	check("NoRegen zero time preserves deficit",2,entry.derived.limits.magicka-entry.record.current.magicka)
	reopen(); start_owned("timed"); drive()
	check("NoRegen timed hour does not grant magicka",2,entry.derived.limits.magicka-entry.record.current.magicka)
	check("NoRegen still credits eligible Medical",before+1,medical())
	entry.record.choices.custom_career = {"traits":["rapid_healing/darkness"]}
	reopen()
	var rapid: Dictionary = rest.query("timed").healing
	check("PH is explicit Darkness independent of lamp brightness","darkness",rapid.context.environment)
	check("actual Rapid Healing flag is consumed","darkness",rapid.context.rapid)
	check("Rapid Healing replaces coefficient with 100",4,rapid.rates.health)
	entry.derived.skills.medical.live = -65
	check("negative live Medical follows safe truncation/minimum",1,rest.query("timed").healing.rates.health)
	entry.derived.skills.medical.live = 40
	check("rates reevaluate current live Medical",6,rest.query("timed").healing.rates.health)
	entry.derived.skills.medical.live = old_medical
	entry.record.choices.custom_career = custom
	entry.record.current.health -= 1; entry.record.revision += 1
	var restriction := Hook.new(); restriction.core = core; restriction.scope = scope; restriction.recovery = {"health_allowed":false}
	rest.participants.bind(scope,[restriction.service("controlled-no-health",["guard"])])
	check("unrecoverable deficit explains and rejects heal-until","unrecoverable",rest.start("healed").get("reason"))
	check("unrecoverable rejection spends no time",at+3600000,core.calendar.query().timestamp)
	rest.participants.bind(scope,[])
	start_owned("healed"); drive()
	check("new request after restriction removal heals normally",true,rest.projection().get("settled",false))

class Damage:
	extends RefCounted
	var core: RefCounted
	var issued := {}
	var serial := 0
	func vital_operation_current(r: Dictionary) -> bool: return r == issued
	func apply(actor: String, amount: int) -> Dictionary:
		serial += 1
		var v: Dictionary = core.actors.vital_projection(core.snapshot().session,actor)
		issued = {"schema":"vital-intake-v1","session":core.snapshot().session,"actor":actor,"caller":"controlled-rest-damage","operation":"controlled-damage-"+str(serial),"content":v.content,"revision":v.revision,"action":"damage","pool":"health","unit":"points","amount":amount,"attribution":{"source":"controlled-rest-fixture","cause":"fixture-damage","component":"health"}}
		var result: Dictionary = core.actors.vital_intake(self,issued)
		if result.get("phase") != "dead" and result.ok: core.actors.acknowledge_vital(self,issued)
		if result.ok: core.actors.release_vital(self,issued)
		return result
func threat_checks() -> void:
	var scope: String = core.snapshot().session
	var rest: RefCounted = core.rest
	var candidates: Array = core.enemies.sensory_roster(scope)
	var enemy := ""
	var nearest := INF
	var player_pose: Dictionary = shell.placement.sensory_pose(scope,core.world._ticket)
	for id: String in candidates:
		var read: Dictionary = core.enemies.sensory_actor(scope,id)
		if not read.ok or not read.activated or read.reaction != "hostile": continue
		var pose: Dictionary = core.enemies.placement.sensory_pose(scope,id,core.world._ticket)
		if pose.ok and pose.position.distance_to(player_pose.position) < nearest: enemy = id; nearest = pose.position.distance_to(player_pose.position)
	check("real source population supplies a hostile test actor",false,enemy.is_empty())
	if enemy.is_empty(): return
	var body: CharacterBody3D = core.enemies.placement._bodies[enemy].node
	var original: Transform3D = body.global_transform
	var resident: Dictionary = core.enemies._residents[core.enemies._actors[enemy]]
	# Controlled placement input, real current MOVE/NPC/COMBAT/CHAR query owners.
	body.global_position = player_pose.position+Vector3(0,0,-2)
	body.look_at(Vector3(player_pose.position.x,body.global_position.y,player_pose.position.z),Vector3.UP)
	var before: int = core.calendar.query().timestamp
	var visit: String = core.world.nonmagical_context(scope).visit
	# Isolate sight from the independent denial trigger.
	rest.policy.encounters.alert_on_denial = false
	check("adjacent real hostile denied before a new sensing pass","threat",rest.start("timed","1").get("reason"))
	check("real denial spends no time",before,core.calendar.query().timestamp)
	check("disabled denial trigger keeps the dungeon quiet",false,core.sensing.alert(scope,visit).active)
	var guard := Hook.new(); guard.core = core; guard.scope = scope; guard.blocked = true
	var original_priority: int = rest.policy.reasons.restricted.priority
	rest.policy.reasons.restricted.priority = rest.policy.reasons.threat.priority
	rest.participants.bind(scope,[guard.service("controlled-tie",["guard"])])
	check("native threat and guard ties use stable reason identity","restricted",rest.query("timed").get("reason"))
	rest.policy.reasons.restricted.priority = original_priority; rest.participants.bind(scope,[])
	resident.activated = false
	check("inactive owner state excludes adjacent actor","allowed",rest.query("timed").get("kind"))
	resident.activated = true
	body.global_transform = original
	start_owned("timed","2")
	for i in 3: rest.advance(0.05,true)
	var committed: int = rest.projection().elapsed_ms
	body.global_position = player_pose.position+Vector3(0,0,-2)
	drive()
	check("changed real proximity interrupts before another segment","threat",rest.projection().reason)
	check("interruption retains exactly prior committed time",committed,rest.projection().elapsed_ms)
	if DisplayServer.get_name() != "headless": await capture(host,"rest-real-enemy-interruption")
	shell.rest_view.close()
	# Let the real scheduler enter its retained band and acquire the player.
	if not sense_steps(4): return
	var track: Dictionary = core.sensing.history(scope,enemy,core.player_actor).track
	check("real sensing establishes pursuit memory",true,track.get("remaining",0) > 0)
	var memory: int = track.get("remaining",0)
	var centre: Vector3 = player_pose.position
	var clear := false
	for i in 32:
		body.global_position = centre+Vector3.FORWARD.rotated(Vector3.UP,TAU*i/32.0)*13.0
		body.look_at(centre)
		var sight: Dictionary = core.sensing._geometry(enemy,core.player_actor,true)
		if sight.ok and sight.visible:
			clear = true
			break
	check("13 m fixture has clear actual sight",true,clear)
	observations.rest_lane = {"actor":enemy,"original":nearest,"player":str(centre),"enemy":str(body.global_position),"memory":memory}
	if not clear or not sense_steps(1): return
	track = core.sensing.history(scope,enemy,core.player_actor).track
	check("player is the actual visible target",true,core.sensing.presentation_target(scope,enemy) == core.player_actor and track.get("visual_sequence",false))
	if not track.get("visual_sequence",false): return
	check("sight alone raises shared alert before any further rest action",true,core.sensing.alert(scope,visit).active and core.sensing.alert(scope,"other-visit").active)
	rest.policy.encounters.alert_on_denial = true
	memory = track.remaining
	reopen()
	check("visible targeting hostile beyond 12 m denies","threat",rest.query("timed").get("reason"))
	check("stock R admission projects the generic blocker","rest-blocked",shell.windows.top().get("window"))
	var short_sight: Dictionary = rest.policy.safety.merged({"sight_blocks":false},true)
	check("distance-only option ignores sight beyond radius",false,core.sensing.rest_threat(scope,core.player_actor,short_sight).get("blocked"))
	var lane := body.global_transform
	body.global_position = original.origin
	body.look_at(centre)
	check("original dungeon blocks this facing ray",false,core.sensing._geometry(enemy,core.player_actor,true).get("visible"))
	check("solid cover breaks distant sight immediately","allowed",rest.query("timed").kind)
	body.global_transform = lane
	body.rotate_y(PI)
	check("facing away beyond 12 m permits despite pursuit","allowed",rest.query("timed").kind)
	body.global_position = centre+Vector3.RIGHT*12.0
	body.look_at(centre+Vector3.RIGHT*13.0)
	check("exactly 12 m still denies after sight loss","threat",rest.query("timed").get("reason"))
	body.global_position = centre+Vector3.RIGHT*12.01
	var prior: Dictionary = core.randomness.snapshot()
	var membership: Dictionary = core.sensing.relevance.native_capture().near
	var check_start := Time.get_ticks_usec()
	for i in 20: rest.query("timed")
	observations.rest_lane.twenty_queries_usec = Time.get_ticks_usec()-check_start
	check("queries do not draw",prior,core.randomness.snapshot())
	check("queries leave membership unchanged",membership,core.sensing.relevance.native_capture().near)
	check("queries do not age pursuit",memory,core.sensing.history(scope,enemy,core.player_actor).track.get("remaining",0))
	for mode in ["timed","loiter","healed"]:
		var verdict: Dictionary = rest.query(mode)
		check("beyond 12 m no threat "+mode,true,verdict.ok and (verdict.kind == "allowed" or (mode == "healed" and verdict.get("reason") == "unrecoverable")))
	shell.rest_view.close()
	if not sense_steps(1): return
	track = core.sensing.history(scope,enemy,core.player_actor).track
	check("lost sight leaves pursuit alive",true,not track.visual_sequence and track.remaining > 0)
	check("lost sight still permits a rest encounter",true,core.sensing.alert(scope,visit).active)
	reopen()
	check("fresh nonvisual observation cannot veto at distance","allowed",rest.query("timed").kind)
	var previous := {"near_metres":6,"aware_metres":24,"pursuit":"simulation-memory"}
	check("legacy override can still block pursuit",true,core.sensing.rest_threat(scope,core.player_actor,previous).get("blocked"))
	check("exhaustion uses independent pursuit",true,core.sensing.exhaustion_threat(scope,core.player_actor,{"near_metres":1,"aware_metres":1,"pursuit":true}).get("blocked"))
	start_owned("timed","2")
	if not rest.active(): return
	for i in 3: rest.advance(0.05,true)
	var slept: int = rest.projection().elapsed_ms
	check("pursuit alone permits committed time",true,slept > 0)
	body.global_position = centre+Vector3.RIGHT*12.0
	drive()
	check("crossing into 12 m interrupts ongoing rest","threat",rest.projection().reason)
	check("interruption spends no further time",slept,rest.projection().elapsed_ms)
	check("rest does not exhaust simulation pursuit",track.remaining,core.sensing.history(scope,enemy,core.player_actor).track.remaining)
	body.global_position = centre+Vector3.UP*10.0
	check("different floor outside retained band permits rest","allowed",rest.query("timed").kind)
	var ignore_band: Dictionary = rest.policy.safety.merged({"require_spawn_band":false},true)
	check("band switch restores pure proximity",true,core.sensing.rest_threat(scope,core.player_actor,ignore_band).get("blocked"))
	body.global_position = centre+Vector3.UP*5.0
	check("retention survives beyond 3.2 m entry height","threat",rest.query("timed").get("reason"))
	body.global_position = centre+Vector3.RIGHT*11.99
	check("close and unseen still prevents rest","threat",rest.query("timed").get("reason"))
	body.global_transform = original
	var damage := Damage.new(); damage.core = core
	var bound: Dictionary = core._validate_vital_bindings([{"role":"controlled-rest-damage","owner":"COMBAT","provider":damage,"lifetime":"session","ready":true,"vital_intake":"controlled-rest-damage"}])
	core._vital_bindings.merge(bound.bindings,true)
	check("victim still targets player at death",core.player_actor,core.sensing.presentation_target(scope,enemy))
	var defeated: Dictionary = damage.apply(enemy,100000)
	check("actual CHAR lethal request confirms source defeat","dead",defeated.get("phase"))
	check("defeated source no longer supplies a threat","allowed",rest.query("timed").get("kind"))
	check("source defeat remains an actual gameplay fact",true,core.enemies._defeated.has(enemy))
	check("targeting death clears the shared alert",false,core.sensing.alert(scope,visit).active)
	# Death while resting uses the actual CHAR/CORE death path, with no end awards.
	var end := Hook.new(); end.core = core; end.scope = scope
	rest.participants.bind(scope,[end.service("controlled-char-checkpoint",["checkpoint"])])
	var medical_before := medical()
	var due := Due.new(); due.core = core; due.scope = scope; due.hook = end; due.damage = damage
	due.at = core.calendar.query().timestamp+3600000
	core.calendar.scheduler.bind([due.service()])
	start_owned("timed","7")
	drive()
	check("actual player lethal due input reaches CORE death","dead",core.snapshot().status)
	check("dead rest settles without progression checkpoint",0,end.effects)
	check("death seals urgent reason","dead",rest.projection().get("reason"))
	check("same-instant death precedes recovery and Medical",medical_before,medical())
	check("death stops at exact committed hour",3600000,rest.projection().get("elapsed_ms"))
	check("death releases all unfinished rest work",false,rest.active())
	core.calendar.scheduler.retire()
	core._vital_bindings.erase(damage.get_instance_id())

func sense_steps(count: int) -> bool:
	for i in count:
		var packet: Dictionary = core.calendar_interval(shell,20000000)
		core.calendar.ordinary(shell,packet)
		var observed: Dictionary = core.sensing.advance(packet)
		if not observed.ok:
			observations.sensing_failure = observed
			check("real sensing settles",true,false)
			return false
	return true

# The stock landing starts with an empty band. Exercise a real entry before
# saving and restore the authored placement before any persistent MOVE capture.
func prepare_rest_band() -> bool:
	var scope: String = core.snapshot().session
	var centre: Vector3 = shell.placement.sensory_pose(scope,core.world._ticket).position
	for source: Dictionary in core.world.population.state.sources.values():
		if source.get("archetype") != "dungeon-archer": continue
		var body: CharacterBody3D = core.enemies.placement._bodies[source.actor].node
		var original := body.global_transform
		body.global_position = centre+Vector3.RIGHT*8.0
		body.look_at(centre+Vector3.RIGHT*10.0)
		var observed := sense_steps(4)
		body.global_transform = original
		if not observed: return false
		var entered: bool = core.sensing.relevance.native_capture().near.has(source.actor)
		check("real scheduler enters Archer band",true,entered)
		return entered
	check("Archer available for band restore",true,false)
	return false

func native_values() -> Dictionary:
	var record: Dictionary = core.actors._actors[core.player_actor].record
	var relevance: Dictionary = core.sensing.relevance.native_capture()
	var facts := {"actors":relevance.get("actors",{}),"near":relevance.get("near",{}),"permission":core.rest.query("timed").kind}
	return {"threat":facts,"timestamp":str(core.calendar.query().timestamp),"fraction":core.calendar.query().fraction,"pools":pools(),"practice":record.progression.practice.duplicate(),"breath":record.breath.duplicate(true),"ordinary":record.activity.duplicate(true)}
func native_writer() -> void:
	if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
	reopen(); start_owned("timed","2")
	for i in 6: core.rest.advance(0.05,true)
	core.rest.stop(core.rest.projection().activity); drive(); shell.rest_view.close()
	var stopped: Dictionary = await save_named("PH rest stopped at thirty minutes")
	check("settled Stop native generation created",false,stopped.is_empty())
	var branches: Array = [{"identity":stopped,"values":native_values()}]
	var facts: Dictionary = branches.front()["values"].threat
	if stage == "threat-writer": check("rest writer has active band data",true,not facts.near.is_empty())
	for source: Dictionary in core.world.population.state.sources.values():
		if source.get("archetype") == "dungeon-archer":
			check("Archer has saved band binding","dungeon-ground",facts.actors.get(source.actor))
	if shell.save_picker != null and shell.save_picker.active(): shell.save_picker.back()
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	# Reopen before any ordinary physics frame, then complete a real recovery hour.
	reopen(); start_owned("timed"); drive(); shell.rest_view.close()
	var completed: Dictionary = await save_named("PH rest completed hour")
	check("settled completion native generation created",false,completed.is_empty())
	branches.append({"identity":completed,"values":native_values()})
	write(sandbox.path_join("rest-native.json"),JSON.stringify({"branches":branches}))
	if DisplayServer.get_name() != "headless": await capture(host,"rest-native-writer")
func native_reader() -> void:
	var expected: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("rest-native.json"))).value
	var observation_hold: int = core.gates.acquire("controlled-cold-observation","",["simulation","input"])
	for branch: Dictionary in expected.branches:
		await load_slot(branch.identity)
		check("independent cold native rest load ready",true,core.snapshot().ready)
		if not core.snapshot().ready: observations.load_failure = core.snapshot(); return
		check("cold load preserves current facts without offline gains",branch["values"],native_values())
		check("cold load has no resumed rest UI",true,not core.rest.active() and shell.rest_view.layer.is_empty())
		check("cold load has no pending recovery",{},core.actors.rest.pending)
		for actor: String in branch["values"].threat.near:
			var band: Dictionary = core.sensing.relevance.rest_proximity(core.snapshot().session,actor,Vector3.UP*5.0)
			check("cold band uses retained height before simulation",true,band.get("near"))
		core.gates.release(observation_hold,"controlled-cold-observation")
		if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
		reopen(); var before := medical(); start_owned("timed"); drive()
		check("fresh request after cold load earns exactly one hour",before+1,medical())
		if DisplayServer.get_name() != "headless": await capture(host,"rest-cold-completion-"+branch.identity.slot)
		shell.rest_view.close()
		observation_hold = core.gates.acquire("controlled-cold-observation","",["simulation","input"])
	core.gates.release(observation_hold,"controlled-cold-observation")

var _mod_path := ""
var _valid_mod := {}
var _factory := RestFactory.new()
class RestFactory:
	extends RefCounted
	var calls := 0
	func create() -> Control:
		calls += 1
		var view := preload("res://scripts/ui/rest_view.gd").new()
		view.set_meta("controlled_replacement",true)
		return view
func install_rest_mod(invalid: bool) -> void:
	var root: String = host.controller.mods.root
	var package := manifest("rest.fixture")
	package.content = ["rest.json"]; package.capabilities = ["data.rest-policy-v1"]
	write(root.path_join("Mods/Rest/mod.json"),JSON.stringify(package))
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/time/rest.json")).entries[0].value
	profile.modes.timed.limit = 5; profile.modes.loiter.limit = 4
	profile.safety.near_metres = 9.0
	profile.environment = "interior-light"
	profile.view = "rest.fixture"
	profile.labels.timed = "Sleep briefly"
	profile.shortcuts.timed = "B"
	_valid_mod = {"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":profile}]}
	_mod_path = root.path_join("Mods/Rest/rest.json")
	var candidate := _valid_mod.duplicate(true)
	if invalid: candidate.entries[0].value.segment_ms = 0
	write(_mod_path,JSON.stringify(candidate))
	if not invalid:
		# Preserve the continuous-update override and its independent rest band.
		var ids: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/relevance.json")).entries[0].value.archetypes
		ids.erase("dungeon-archer")
		write(root.path_join("Overrides/continuous.json"),JSON.stringify({"domain":"npc.relevance","path":"profiles","operation":"patch","entries":[{"id":"dungeon-ground","value":{"archetypes":ids,"full_updates":["dungeon-archer"]}}]}))
		var modes: Dictionary = profile.modes.duplicate(true); modes.timed.limit = 2; modes.loiter.limit = 2
		write(root.path_join("Overrides/rest.json"),JSON.stringify({"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":{"modes":modes,"safety":{"near_metres":8.5}}}]}))
	host.controller.mods.rescan(); host.controller.mods.edit("rest.fixture","toggle")
	check("package-attested rest replacement staged",true,host.controller.providers.rest_views.stage("rest.fixture","1.0.0",_factory.create).ok)
func mod_checks() -> void:
	var read: Dictionary = host.controller.providers.definitions.query("time.rest","policies","dungeon")
	check("real installed rest policy attribution","rest.fixture",read.record.fields.environment.provider)
	check("captured loose precedence attribution","@loose",read.record.fields.modes.provider)
	check("captured loose limit reaches actual owner",2,int(core.rest.policy.modes.timed.limit))
	check("real mod environment override reaches owner","light",core.rest.environment())
	check("loose safety attribution","@loose",read.record.fields.safety.provider)
	check("radius-only patch preserves the other fields",{"rule":"target-sight","near_metres":8.5,"require_spawn_band":true,"sight_blocks":true},core.rest.policy.safety)
	var scope: String = core.snapshot().session
	var actors: Array = core.world.population.state.sources.values().filter(func(s): return s.get("archetype") == "dungeon-archer")
	check("actual PH Archer available",true,not actors.is_empty())
	if actors.is_empty(): return
	var actor: String = actors.front().actor
	var body: CharacterBody3D = core.enemies.placement._bodies[actor].node
	var original := body.global_transform
	var centre: Vector3 = shell.placement.sensory_pose(scope,core.world._ticket).position
	check("Archer remains scheduled at distance",true,actor in core.sensing.relevance.scheduled(scope,core.sensing._last_packet))
	body.global_position = centre+Vector3.RIGHT*8.5
	body.look_at(centre+Vector3.RIGHT*10)
	check("mod radius inclusive at 8.5 m","threat",core.rest.query("timed").get("reason"))
	body.global_position = centre+Vector3.RIGHT*8.51
	check("mod permits rest inside stock 12 m","allowed",core.rest.query("timed").kind)
	body.global_position = centre+Vector3.UP*5.0
	check("Archer obeys source entry height despite full AI","allowed",core.rest.query("timed").kind)
	body.global_transform = original
	check("whole view validated before menu and created for real entry",true,_factory.calls >= 2 and shell.rest_view.get_meta("controlled_replacement",false))
	check("visible semantic mod label","Sleep briefly",shell.rest_view.buttons.timed.get_meta("accessible_label"))
	await host.get_tree().process_frame; await host.get_tree().process_frame
	for choice in ["timed","healed","loiter"]:
		var control: Button = shell.rest_view.buttons[choice]
		for child in control.get_children():
			if child is Label:
				observations["mod_label_"+choice] = {"size":str(child.size),"scale":str(child.scale),"line_height":child.get_line_height(),"spacing":child.get_theme_constant("line_spacing"),"lines":child.get_line_count(),"visible":child.get_visible_line_count()}
				check("mod label remains inside "+choice,true,control.get_global_rect().encloses(child.get_global_rect()))
				check("all mod label lines visible for "+choice,child.get_line_count(),child.get_visible_line_count())
	await press(KEY_B)
	# All labels, including replacements, remain inside their actual button.
	check("modded dialog shortcut works",true,shell.rest_view.prompt)
	if is_instance_valid(shell.rest_view._edit): shell.rest_view._edit.text = "3"; shell.rest_view.submit()
	check("above loose limit leaves numeric prompt",true,shell.rest_view.prompt and not core.rest.active())
	if DisplayServer.get_name() != "headless": await capture(host,"rest-real-mod-override")
	await press(KEY_ESCAPE)
	var policy_class := preload("res://scripts/data/rest_policy.gd")
	var bad: Dictionary = read.record.value.duplicate(true); bad.partial_hour = "execute-script"
	check("unsupported executable partial policy rejects",false,policy_class.reason(bad).is_empty())
	bad = read.record.value.duplicate(true); bad.modes.timed.pace_seconds = INF
	check("nonfinite pacing rejects",false,policy_class.reason(bad).is_empty())
	for change in [{"near_metres":0},{"near_metres":INF},{"near_metres":257},{"sight_blocks":1},{"require_spawn_band":"yes"},{"rule":"unknown"},{"pursuit":"simulation-memory"}]:
		bad = read.record.value.duplicate(true)
		bad.safety.merge(change,true)
		check("invalid safety "+str(change),false,policy_class.reason(bad).is_empty())
	var legacy := {"near_metres":6,"aware_metres":24,"pursuit":"simulation-memory"}
	var previous: Dictionary = policy_class.new().patch_record(read.record.value,{"safety":legacy})
	check("complete legacy rest override still validates","",policy_class.reason(previous.value))
	shell.rest_view.close()

func install_encounter_mod() -> void:
	var root: String = host.controller.mods.root
	var package := manifest("rest.encounters")
	package.content = ["rest.json"]
	package.capabilities = ["data.rest-policy-v1"]
	if stage == "encounter-uncapped":
		package.content.append("sensing.json")
		package.capabilities.append("data.npc-sensing-v1")
		var tuning := {"domain":"npc.sensing","path":"policies","operation":"patch","entries":[{"id":"stock","value":{"alert_minutes":73}}]}
		write(root.path_join("Mods/Encounter/sensing.json"),JSON.stringify(tuning))
	write(root.path_join("Mods/Encounter/mod.json"),JSON.stringify(package))
	var policy := {"period_minutes":1,"window_minutes":1,"tables":{"2":["dungeon-thief"]},"living_limit":1,"numerator":0}
	if stage == "encounter-mod": policy.alert_mode = "contributors"
	if stage == "encounter-uncapped": policy = {"period_minutes":1,"window_minutes":1,"numerator":0}
	var patch := {"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":{"encounters":policy}}]}
	_mod_path = root.path_join("Mods/Encounter/rest.json")
	_valid_mod = patch.duplicate(true)
	if stage == "encounter-invalid": policy.tables["2"] = ["missing-monster"]
	write(_mod_path,JSON.stringify(patch))
	patch.entries[0].value.encounters = {"numerator":1,"denominator":1}
	write(root.path_join("Overrides/rest.json"),JSON.stringify(patch))
	host.controller.mods.rescan()
	host.controller.mods.edit("rest.encounters","toggle")

func encounter_edges(visit: String) -> void:
	var c: RefCounted = core
	var scope: String = c.snapshot().session
	var rest: RefCounted = c.rest
	var p: Dictionary = rest.policy.encounters
	var draws := population_draws()
	# A deliberately impossible radius forces exhaustion, once for each
	# ten-minute batch. No placement is registered and time can still pass.
	p.min_metres = 256
	p.max_metres = 256
	p.attempts = 2
	var before_serial: int = c.enemies._serial
	var before_count: int = c.enemies._actors.size()
	var start := Time.get_ticks_usec()
	start_owned("loiter")
	drive()
	observations.exhaustion_usec = Time.get_ticks_usec()-start
	check("placement exhaustion permits rest","complete",rest.projection().get("reason"))
	check("one placement request per passed batch",6,c.enemies._serial-before_serial)
	check("two blocked directions per gate, no selection replay",30,population_draws()-draws)
	check("no pending placement after exhaustion",true,c.enemies._operations.is_empty() and c.enemies.ambient._pending.is_empty())
	check("exhaustion registers no foe",before_count,c.enemies._actors.size())
	check("exhaustion has no encounter event",0,activations.size())
	reopen()
	p.numerator = 0
	draws = population_draws()
	start_owned("timed","7")
	drive()
	check("zero odds still consume one gate per eligible minute",420,population_draws()-draws)
	check("eight hours exactly remains alerted",true,c.sensing.alert(scope,visit).active)
	reopen()
	draws = population_draws()
	start_owned("loiter")
	drive()
	check("expired alert suppresses all further draws",draws,population_draws())
	check("alert expires after eight hours",false,c.sensing.alert(scope,visit).active)
	check("expired shared alert released",true,c.sensing._alerts.is_empty())
	# Controlled tuning against the actual PH clock and a real recovery deficit.
	p.require_alert = false
	p.period_minutes = 144
	p.window_minutes = 12
	p.min_metres = 8
	p.max_metres = 20
	p.attempts = 48
	draws = population_draws()
	reopen()
	start_owned("timed","12")
	drive()
	check("five full 144-minute periods give sixty rolls",60,population_draws()-draws)
	p.period_minutes = 1
	p.window_minutes = 1
	p.numerator = 1
	p.tables["2"] = ["dungeon-bat"]
	p.modes = ["healed"]
	reopen()
	draws = population_draws()
	start_owned("loiter")
	drive()
	check("excluded loiter spends no rolls",draws,population_draws())
	var entry: Dictionary = c.actors._actors[c.player_actor]
	entry.record.current.health -= 1
	entry.record.revision += 1
	var before := pools()
	reopen()
	start_owned("healed")
	drive()
	check("heal-until interrupted before first full hour","threat",rest.projection().get("reason"))
	check("no healing on interrupted partial hour",before,pools())
	check("one flying encounter",1,activations.size())
	if activations.size() == 1:
		var resident: Dictionary = c.enemies._residents[activations.front().operation]
		check("actual flying archetype","dungeon-bat",resident.request.archetype)
		check("qualified flight body","flying",resident.body.locomotion)

func uncapped_encounters(visit: String, centre: Vector3) -> void:
	var scope: String = core.snapshot().session
	var enemies: RefCounted = core.enemies
	var rest: RefCounted = core.rest
	var sense: RefCounted = core.sensing
	var p: Dictionary = rest.policy.encounters
	check("odds mod preserves stock capacity and placement budget",[0,48],[int(p.living_limit),int(p.attempts)])
	check("odds mod keeps stock table",20,p.tables["2"].size())
	var deadline: int = sense.alert_deadline(scope,visit)
	@warning_ignore("integer_division")
	var start_minute: int = int(core.calendar.query().timestamp)/60000
	check("installed sensing duration reaches shared denial",start_minute+73,deadline)
	var bodies := []
	var actors := []
	observations.growth = []
	for i in 4:
		var before := population_draws()
		var t := Time.get_ticks_usec()
		if not start_owned("loiter").ok: return
		drive()
		var elapsed := Time.get_ticks_usec()-t
		check("committed ambush interrupts loiter "+str(i+1),"threat",rest.projection().get("reason"))
		check("exactly one new encounter "+str(i+1),i+1,activations.size())
		if activations.size() != i+1: return
		var actor: String = activations.back().actor
		var body: CharacterBody3D = enemies.placement._bodies[actor].node
		var delta := body.global_position-centre
		var metres := Vector2(delta.x,delta.z).length()
		observations.growth.append({"actor":actor,"draws":population_draws()-before,"duration_usec":elapsed,"metres":metres})
		check("new living combatant in range",true,actor not in actors and metres >= 7.999 and metres <= 20.001 and core.actors.encounter_capabilities(scope,actor).get("living"))
		check("all previous ambient actors still alive",i+1,enemies.ambient.living(core.world._ticket))
		check("no lingering construction",true,enemies.ambient._pending.is_empty() and enemies._operations.is_empty())
		actors.append(actor)
		bodies.append(body)
		# Controlled escape from each foe. Keep every actor resident and
		# living while removing the normal sight and 12 m rest vetoes.
		body.global_position = centre+Vector3.RIGHT*(14.0+2.0*i)
		body.look_at(body.global_position+Vector3.RIGHT)
		if i < 3: reopen()
	check("all authored sources and four ambient residents",[42,46],[core.world.population.state.sources.size(),enemies._actors.size()])
	check("activation alone does not refresh the timer",deadline,sense.alert_deadline(scope,visit))
	var damage := Damage.new()
	damage.core = core
	var bound: Dictionary = core._validate_vital_bindings([{"role":"controlled-rest-damage","owner":"COMBAT","provider":damage,"lifetime":"session","ready":true,"vital_intake":"controlled-rest-damage"}])
	core._vital_bindings.merge(bound.bindings,true)
	check("unrelated foe has no player target",false,sense.presentation_target(scope,actors[3]) == core.player_actor)
	check("settle unrelated defeat","dead",damage.apply(actors[3],100000).get("phase"))
	check("unrelated death leaves the player timer intact",deadline,sense.alert_deadline(scope,visit))
	shell.rest_view.close()
	for i in 2:
		var body: CharacterBody3D = bodies[i]
		body.global_position = centre+Vector3.RIGHT*(-2.0 if i == 0 else 2.0)
		body.look_at(centre)
	if sense_steps(4):
		for i in 2:
			check("live observer targets the player",core.player_actor,sense.presentation_target(scope,actors[i]))
			check("live observer has sight",true,sense.history(scope,actors[i],core.player_actor).get("track",{}).get("visual_sequence",false))
		@warning_ignore("integer_division")
		var sight_minute: int = int(core.calendar.query().timestamp)/60000
		check("installed duration applies to sight too",sight_minute+73,sense.alert_deadline(scope,visit))
		check("new sightings refresh one shared timer",true,sense.alert_deadline(scope,visit) > deadline and sense.alert(scope,visit).contributors.is_empty())
		check("settle one targeting enemy death","dead",damage.apply(actors[0],100000).get("phase"))
		check("shared alert drops even with another observer",false,sense.alert(scope,visit).active)
		check("survivor still targets the player",core.player_actor,sense.presentation_target(scope,actors[1]))
		if sense_steps(2):
			check("surviving observer raises shared alert again",true,sense.alert(scope,visit).active)
	core._vital_bindings.erase(damage.get_instance_id())

func cap_and_release(actor: String, visit: String, contributor: String) -> void:
	var scope: String = core.snapshot().session
	var rest: RefCounted = core.rest
	var enemies: RefCounted = core.enemies
	var body: CharacterBody3D = enemies.placement._bodies[actor].node
	var original := body.global_transform
	var centre: Vector3 = shell.placement.sensory_pose(scope,core.world._ticket).position
	body.global_position = centre+Vector3.RIGHT*14.0
	body.look_at(centre+Vector3.RIGHT*15.0)
	reopen()
	var draws := population_draws()
	start_owned("loiter")
	drive()
	check("living cap suppresses all encounter rolls",draws,population_draws())
	check("cap allows completion","complete",rest.projection().get("reason"))
	check("one initial activation",1,activations.size())
	body.global_transform = original
	reopen()
	check("second alert contributor on actual denial",true,core.sensing.alert(scope,visit).contributors.has(actor))
	var damage := Damage.new()
	damage.core = core
	var bound: Dictionary = core._validate_vital_bindings([{"role":"controlled-rest-damage","owner":"COMBAT","provider":damage,"lifetime":"session","ready":true,"vital_intake":"controlled-rest-damage"}])
	core._vital_bindings.merge(bound.bindings,true)
	check("settle ambient defeat","dead",damage.apply(actor,100000).get("phase"))
	check("confirmed defeat frees capacity",0,enemies.ambient.living(core.world._ticket))
	check("defeat preserves other contributor",[contributor],core.sensing.alert(scope,visit).contributors)
	reopen()
	start_owned("timed")
	drive()
	check("fresh opportunity creates a different identity",true,activations.size() == 2 and activations.back().actor != actor)
	check("new body does not revive previous foe",true,enemies._defeated.has(actor))
	check("cap reflects only the new living encounter",1,enemies.ambient.living(core.world._ticket))
	check("last alert contributor defeated","dead",damage.apply(contributor,100000).get("phase"))
	check("final contributor clears without waiting",false,core.sensing.alert(scope,visit).active)
	core._vital_bindings.erase(damage.get_instance_id())

func encounter_facts(actor: String) -> Dictionary:
	var scope: String = core.snapshot().session
	var visit: String = core.world.nonmagical_context(scope).visit
	var enemies: RefCounted = core.enemies
	var r: Dictionary = enemies._residents.get(enemies._actors.get(actor,""),{})
	if r.is_empty(): return {}
	var pose: Dictionary = enemies.placement.sensory_pose(scope,actor,core.world._ticket)
	return {"operation":r.request.operation,"context":r.request.context,"archetype":r.request.archetype,"generation":r.assignment,"health":core.actors.vital_projection(scope,actor).current,"living":enemies.ambient.living(core.world._ticket),"timestamp":str(core.calendar.query().timestamp),"position":str(pose.position),"alert":core.sensing.alert(scope,visit),"deadline":core.sensing.alert_deadline(scope,visit)}

func encounter_reader() -> void:
	var hold: int = core.gates.acquire("controlled-cold-observation","",["simulation","input"])
	var branch: Dictionary = Plain.new().decode(FileAccess.get_file_as_bytes(sandbox.path_join("encounter-native.json"))).value
	core.enemies.encounter_activated.connect(encounter_notice)
	var restored := []
	core.enemies.actor_available.connect(func(fact: Dictionary):
		if fact.origin == "restoration": restored.append(fact.actor))
	await load_slot(branch.identity)
	check("cold encounter loaded",true,core.snapshot().ready)
	if not core.snapshot().ready:
		observations.load_failure = core.snapshot()
		return
	var actor: String = branch.actor
	check("same actor, level, pools, pose, cap and alert after cold restore",branch.facts,encounter_facts(actor))
	check("RULE-003 load uses fresh stream with no encounter rerolls",0,population_draws())
	check("restore emits no fresh ambient activation",0,activations.size())
	check("one availability with restoration origin",[actor],restored)
	check("no encounter request resumes",true,core.enemies.ambient._pending.is_empty() and not core.rest.active())
	core.gates.release(hold,"controlled-cold-observation")
	if shell.windows.top().get("window") == "pause": shell.windows.close(shell.windows.top().id)
	await frames(10)
	check("restored foe in active roster",true,actor in core.enemies.sensory_roster(core.snapshot().session))
	check("restored foe joins tactical simulation",true,core.combat._states.has(actor))
	check("restored foe joins live presentation",true,shell.enemy_visuals.instances.has(actor))
	check("no repeated encounter during play",0,activations.size())

func encounter_rules(p: Dictionary) -> void:
	var rule := preload("res://scripts/rule/dungeon_encounter.gd")
	var validator := preload("res://scripts/data/rest_policy.gd")
	for change in [{"numerator":-1},{"denominator":0},{"numerator":37},{"modes":["unknown"]},{"window_minutes":145},{"min_metres":21},{"attempts":0},{"living_limit":-1},{"living_limit":257},{"living_limit":1.5},{"alert_mode":"local"},{"alert_mode":true},{"require_alert":1},{"alert_on_denial":0},{"tables":{"2":[]}},{"tables":{"2":["?"]}}]:
		check("reject malformed encounter "+str(change),false,validator.encounter_reason(p.merged(change,true)).is_empty())
	check("uncapped stock still bounds placement",["shared",0,48],[p.alert_mode,int(p.living_limit),int(p.attempts)])
	var previous := p.duplicate(true)
	previous.erase("alert_mode")
	previous.living_limit = 3
	check("older complete replacement remains valid","",validator.encounter_reason(previous))
	check("older complete replacement keeps contributors",false,validator.shared_alerts({"encounters":previous}))
	var table: Array = p.tables["2"]
	check("level one uses first six positions",["dungeon-rat","dungeon-archer"],rule.candidates(table,1,80))
	check("level one narrower band",["dungeon-rat"],rule.candidates(table,1,95))
	check("full high roll preserves repeated weights",["dungeon-rat","dungeon-archer","dungeon-bat","dungeon-archer","dungeon-orc-shaman"],rule.candidates(table,6,96))
	check("upper level uses final six",["dungeon-archer","dungeon-orc-shaman"],rule.candidates(table,25,1))
	check("empty eligible window closes",[],rule.candidates(["",""],1,80))

var activations := []
func encounter_notice(fact: Dictionary) -> void:
	if fact.get("origin") == "ambient-rest": activations.append(fact)

func population_draws() -> int:
	return core.randomness.snapshot().sources["npc-population"].logical_count

func encounter_checks() -> void:
	var scope: String = core.snapshot().session
	var rest: RefCounted = core.rest
	var visit: String = core.world.nonmagical_context(scope).visit
	var enemies: RefCounted = core.enemies
	enemies.encounter_activated.connect(encounter_notice)
	var vanilla := stage in ["encounter","encounter-writer"]
	var p: Dictionary = rest.policy.encounters
	if vanilla:
		encounter_rules(p)
		check("stock time window",[144,12],[int(p.period_minutes),int(p.window_minutes)])
	check("actual rest encounter capability","dungeon-rest",rest.capabilities.encounters)
	check("correct probability denominator",36 if vanilla else 1,int(p.denominator))
	check("fresh dungeon is quiet",false,core.sensing.alert(scope,visit).active)
	var draws := population_draws()
	if vanilla: check("classic flag assignments leave the rest stream untouched",0,draws)
	if not vanilla:
		var read: Dictionary = host.controller.providers.definitions.query("time.rest","policies","dungeon")
		check("loose encounter patch attribution","@loose",read.record.fields.encounters.provider)
		if stage != "encounter-uncapped":
			check("installed table survives loose odds override",["dungeon-thief"],p.tables["2"])
		start_owned("loiter")
		var before := Time.get_ticks_usec()
		drive()
		observations.quiet_usec = Time.get_ticks_usec()-before
		check("unalerted full window never draws",draws,population_draws())
		check("unalerted loiter completes","complete",rest.projection().get("reason"))
		reopen()
	var source: Dictionary = core.world.population.state.sources.values().filter(func(s): return s.get("archetype") == "dungeon-archer").front()
	var body: CharacterBody3D = enemies.placement._bodies[source.actor].node
	var original := body.global_transform
	var centre: Vector3 = shell.placement.sensory_pose(scope,core.world._ticket).position
	body.global_position = centre+Vector3.RIGHT*2
	body.look_at(centre+Vector3.RIGHT*3)
	for i in 3: rest.query("timed")
	check("eligibility probes do not create an alert",false,core.sensing.alert(scope,visit).active)
	reopen()
	var shared := stage != "encounter-mod"
	check("resolved alert mode","shared" if shared else "contributors",p.alert_mode)
	var actual: Dictionary = core.sensing.alert(scope,visit)
	check("real denial raises an alert",true,actual.active)
	check("only contributor mode keeps source IDs",[] if shared else [source.actor],actual.contributors)
	check("denial cannot draw",draws,population_draws())
	check("visit scope follows mode",shared,core.sensing.alert(scope,"other-visit").active)
	body.global_transform = original
	reopen()
	if stage == "encounter-uncapped":
		uncapped_encounters(visit,centre)
		return
	if stage == "encounter-edges":
		encounter_edges(visit)
		return
	var mode := "timed" if vanilla else "loiter"
	var started := start_owned(mode,"9" if vanilla else "1")
	if not started.ok: return
	var before_count: int = enemies._actors.size()
	if not vanilla:
		# Pause after real physical commitment. Recovery must reuse the chosen
		# enemy, body, minute and random assignments before any more time passes.
		enemies.faults.after_physics = true
	var t := Time.get_ticks_usec()
	drive()
	if not vanilla:
		enemies.faults.erase("after_physics")
		check("technical hold before activation","failed",rest.projection().phase)
		if rest.projection().phase != "failed": return
		var committed: int = core.calendar.query().timestamp
		var assigned_draws := population_draws()
		var pending_id: String = enemies.ambient._pending.request.operation
		check("pending body is not a living encounter",0,enemies.ambient.living(core.world._ticket))
		check("no notification before registration",0,activations.size())
		check("retry acknowledged",true,rest.retry().ok)
		drive()
		check("no second gate, selection or placement roll",assigned_draws,population_draws())
		check("no additional calendar advance",committed,core.calendar.query().timestamp)
		check("original selected request settles",true,enemies._residents.has(pending_id))
	observations.encounter = {"duration_usec":Time.get_ticks_usec()-t,"outcome":rest.projection(),"draws":population_draws()-draws,"events":activations.size(),"living":enemies.ambient.living(core.world._ticket)}
	if rest.active():
		observations.unfinished = {"phase":rest._work.phase,"retry":rest._work.get("retry_phase"),"pending":str(enemies.ambient._pending),"work":str(enemies._operations).left(1200)}
	check("exactly one committed encounter",1,activations.size())
	if activations.size() != 1: return
	var actor: String = activations[0].actor
	var resident: Dictionary = enemies._residents[enemies._actors[actor]]
	var pose: Dictionary = enemies.placement.sensory_pose(scope,actor,core.world._ticket)
	var distance := Vector2(centre.x,centre.z).distance_to(Vector2(pose.position.x,pose.position.z))
	observations.encounter.merge({"actor":actor,"archetype":resident.request.archetype,"distance":distance,"position":str(pose.position)})
	if vanilla:
		check("fixed seed selects rat","dungeon-rat",resident.request.archetype)
		check("stock elapsed window across rest segments",4200000,rest.projection().elapsed_ms)
		check("one completed hour credited before interruption",1,rest.projection().recovered_hours)
	check("actual chosen archetype in resolved table",true,resident.request.archetype in p.tables["2"])
	check("spawned within horizontal band",true,distance >= p.min_metres-0.001 and distance <= p.max_metres+0.001)
	check("interruption wins","threat",rest.projection().get("reason"))
	check("settled once",false,rest.active())
	check("one additional resident",before_count+1,enemies._actors.size())
	check("no authored marker replaced",42,core.world.population.state.sources.size())
	check("construction released",true,enemies._operations.is_empty() and enemies.ambient._pending.is_empty())
	check("actual NPC participates in sensing",true,actor in enemies.sensory_roster(scope))
	check("combat actor actually living",true,core.actors.encounter_capabilities(scope,actor).get("living"))
	if not vanilla:
		check("first committed segment interrupts loiter",600000,rest.projection().elapsed_ms)
	if DisplayServer.get_name() != "headless": await capture(host,"rest-ambient-encounter")
	if not vanilla: cap_and_release(actor,visit,source.actor)
	if stage == "encounter-writer":
		if not core.saves.terminal.is_connected(_record_save_terminal): core.saves.terminal.connect(_record_save_terminal)
		shell.rest_view.close()
		var saved: Dictionary = core.sensing.native_capture()
		check("current alert is serializable",true,saved.ok)
		if not saved.ok: return
		var invalid: Dictionary = saved.payload.duplicate(true)
		invalid.alerts = {visit:{source.actor:{"minute":0,"decay":480}}}
		check("shared mode rejects contributor payload",false,core.sensing.native_validate(invalid).ok)
		invalid.alerts = {"minute":-1,"decay":480}
		check("shared mode rejects invalid time",false,core.sensing.native_validate(invalid).ok)
		invalid.alerts = {"minute":0,"decay":481}
		check("shared mode rejects unsupported duration",false,core.sensing.native_validate(invalid).ok)
		var identity: Dictionary = await save_named("PH ambient encounter")
		check("rest encounter generation saved",false,identity.is_empty())
		if identity.is_empty(): return
		write(sandbox.path_join("encounter-native.json"),JSON.stringify({"identity":identity,"actor":actor,"facts":encounter_facts(actor)}))

func mouse_at(point: Vector2, click := false) -> void:
	var motion := InputEventMouseMotion.new(); motion.position = point; motion.global_position = point
	host.get_viewport().push_input(motion)
	await host.get_tree().process_frame
	if click:
		var event := InputEventMouseButton.new(); event.button_index = MOUSE_BUTTON_LEFT; event.position = point; event.global_position = point; event.pressed = true
		host.get_viewport().push_input(event); await host.get_tree().process_frame
		event.pressed = false; host.get_viewport().push_input(event); await host.get_tree().process_frame
func polish_capture(name: String) -> void:
	if DisplayServer.get_name() != "headless": await capture(host,name)
func polish_checks() -> void:
	var view: Control = shell.rest_view
	var rest: RefCounted = core.rest
	check("stock selection has no visible Back/Exit button",false,view.buttons.has("back"))
	check("opening shortcut does not show navigation borders",false,view._keyboard_navigation)
	await press(KEY_TAB)
	check("Tab enables navigation focus",true,view._keyboard_navigation)
	check("keyboard focus style is visible",1,view.buttons.timed.get_theme_stylebox("focus").border_width_left)
	await mouse_at(view.buttons.timed.get_global_rect().get_center())
	check("mouse motion clears keyboard decoration",0,view.buttons.timed.get_theme_stylebox("focus").border_width_left)
	await polish_capture("rest-polish-selection")
	if DisplayServer.get_name() == "headless": view.buttons.timed.pressed.emit()
	else: await mouse_at(view.buttons.timed.get_global_rect().get_center(),true)
	await host.get_tree().process_frame; await host.get_tree().process_frame
	check("actual selection handler opens timed prompt",true,view.prompt and view.mode == "timed")
	check("inline numeric prompt begins at zero","0",view._edit.text)
	check("numeric prompt has no visible OK/Cancel row",false,view.buttons.has("confirm") or view.buttons.has("cancel"))
	check("inline input remains focused",true,view._edit.has_focus())
	var question: Label
	for child in view._popup.get_children():
		if child is Label and child.name != "RestHourReadout": question = child
	check("stock timed question preserves full wording","Rest how many hours :",question.text if question != null else "")
	await polish_capture("rest-polish-rest-prompt")
	var typed := InputEventKey.new(); typed.physical_keycode = KEY_2; typed.keycode = KEY_2; typed.unicode = 50; typed.pressed = true
	host.get_viewport().push_input(typed); await host.get_tree().process_frame
	typed.pressed = false; host.get_viewport().push_input(typed); await host.get_tree().process_frame
	check("native typing replaces initial zero","2",view._edit.text)
	check("bitmap readout follows native text handler","2",view._popup.get_node("RestHourReadout").text)
	await press(KEY_ESCAPE)
	check("Esc cancels prompt to choices",true,view.active() and not view.prompt and not rest.active())
	await press(KEY_L)
	await polish_capture("rest-polish-loiter-prompt")
	view._edit.text = "1"; await press(KEY_ENTER)
	check("Enter submits real Loiter handler",true,rest.active() and rest.projection().mode == "loiter")
	check("active stock view has no granular elapsed panel",true,view._elapsed == null and view._popup == null)
	check("rest HUD requests vitals only",true,shell.gameplay_hud._last_packet.get("vitals_only",false))
	await polish_capture("rest-polish-active")
	view.show_elapsed = true; view.rebuild()
	check("replacement can opt into exact elapsed presentation",true,is_instance_valid(view._elapsed))
	view.show_elapsed = false; view.rebuild()
	drive(); view.refresh()
	check("Loiter completion text","You have finished loitering.",view.result_text(rest.projection()))
	await polish_capture("rest-polish-loiter-result")
	if DisplayServer.get_name() == "headless": view.buttons.dismiss.pressed.emit()
	else: await mouse_at(view.buttons.dismiss.get_global_rect().get_center(),true)
	check("result control dismissal closes entire rest window",false,view.active())
	check("dismissal releases presentation outcome",{},rest.projection())
	reopen(); await press(KEY_F); view._edit.text = "2"; await press(KEY_ENTER)
	for i in 3: rest.advance(0.05,true)
	await press(KEY_S)
	check("stopped sleep wording","You wake up.",view.result_text(rest.projection()))
	check("stopped exact elapsed still available",true,rest.projection().elapsed_ms > 0 and view.buttons.dismiss.tooltip_text.contains("Elapsed"))
	await polish_capture("rest-polish-wake-result")
	await press(KEY_ENTER)
	check("Enter result dismissal closes entire rest window",false,view.active())
	# Controlled full pools isolate the zero-time healed presentation.
	reopen()
	var actor: Dictionary = core.actors._actors[core.player_actor]
	for pool in ["health","fatigue","magicka"]: actor.record.current[pool] = actor.derived.limits[pool]
	actor.record.revision += 1
	observations.presentation_control = "Full pools only for zero-time healed popup; normal TIME/CHAR handlers throughout."
	await press(KEY_U)
	check("already healed result is truthful zero time",0,rest.projection().elapsed_ms)
	check("healed result wording","You are healed.",view.result_text(rest.projection()))
	await polish_capture("rest-polish-healed-result")
	await press(KEY_ESCAPE)
	check("Esc result dismissal closes entire window",false,view.active())
	reopen(); await press(KEY_R)
	check("opening binding closes selection",false,view.active())
	await host.get_tree().process_frame; await host.get_tree().process_frame
	check("ordinary HUD returns after closing",false,shell.gameplay_hud._last_packet.get("vitals_only",true))
	reopen(); view.feedback = "A long localized message. ".repeat(40); view.rebuild()
	check("long feedback remains within viewport",true,host.get_viewport_rect().encloses(view._popup.get_global_rect()))
	var scroller: ScrollContainer
	for child in view._popup.get_children():
		if child is ScrollContainer: scroller = child
	await host.get_tree().process_frame; await host.get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		scroller.scroll_vertical = 40
		check("headless overflow has logical scroll range",true,scroller.get_v_scroll_bar().max_value > scroller.size.y and scroller.scroll_vertical > 0)
	else:
		await mouse_at(scroller.get_global_rect().get_center())
		var wheel := InputEventMouseButton.new(); wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN; wheel.position = scroller.get_global_rect().get_center(); wheel.pressed = true
		host.get_viewport().push_input(wheel); await host.get_tree().process_frame
		check("overflow message has usable mouse-wheel scrolling",true,scroller.get_v_scroll_bar().max_value > scroller.size.y and scroller.scroll_vertical > 0)
	var composition: Node = host.controller.providers.view_composition
	var original_scale: float = composition.configuration.ui_scale
	check("large UI scale accepted through preference owner",true,composition.select("ui_scale",1.5).ok)
	await host.get_tree().process_frame; await host.get_tree().process_frame
	check("long popup fits at large UI scale",true,host.get_viewport_rect().encloses(view._popup.get_global_rect()))
	if DisplayServer.get_name() != "headless":
		var original_size := DisplayServer.window_get_size()
		DisplayServer.window_set_size(Vector2i(960,720))
		await host.get_tree().process_frame; await host.get_tree().process_frame; await host.get_tree().process_frame
		check("long popup fits resized viewport",true,host.get_viewport_rect().encloses(view._popup.get_global_rect()))
		DisplayServer.window_set_size(original_size)
	composition.select("ui_scale",original_scale)
	await press(KEY_ENTER)
	check("blocked feedback returns to selection",true,view.active() and view.feedback.is_empty())
	# Controlled selected-device input tests the current remappable UI handler;
	# this is not physical-controller qualification.
	var old_device: int = shell.action_input.selected_controller
	shell.action_input._connected[77] = true; shell.action_input.selected_controller = 77
	view.choose("loiter"); view._edit.text = "0"
	var confirm := InputEventJoypadButton.new(); confirm.device = 77; confirm.button_index = JOY_BUTTON_A; confirm.pressed = true
	host.get_viewport().push_input(confirm); await host.get_tree().process_frame
	confirm.pressed = false; host.get_viewport().push_input(confirm); await host.get_tree().process_frame
	check("mapped controller Confirm submits inline prompt",false,view.prompt or rest.active())
	shell.action_input.selected_controller = old_device; shell.action_input._connected.erase(77)
	view.close()

func followup_checks() -> void:
	var view: Control = shell.rest_view
	var rest: RefCounted = core.rest
	view.close()
	# Controlled physical input, actual current NPC/CHAR/MOVE safety facts.
	var scope: String = core.snapshot().session
	var player: Dictionary = shell.placement.sensory_pose(scope,core.world._ticket)
	var enemy := ""
	for id: String in core.enemies.sensory_roster(scope):
		var read: Dictionary = core.enemies.sensory_actor(scope,id)
		if read.ok and read.activated and read.reaction == "hostile": enemy = id; break
	check("real source supplies hostile for admission",false,enemy.is_empty())
	if enemy.is_empty(): return
	var body: CharacterBody3D = core.enemies.placement._bodies[enemy].node
	var original: Transform3D = body.global_transform
	body.global_position = player.position+Vector3(0,0,2)
	var before_time: int = core.calendar.query().timestamp
	var before_pools := pools(); var before_medical := medical()
	await press(KEY_R); shell.render()
	check("blocked R opens information only","rest-blocked",shell.windows.top().get("window"))
	check("blocked attempt has no selection/counter",true,not view.buttons.has("timed") and view._counter == null)
	check("blocked attempt never starts activity",false,rest.active())
	check("blocked popup preserves time",before_time,core.calendar.query().timestamp)
	check("blocked popup preserves pools",before_pools,pools())
	check("blocked popup preserves practice",before_medical,medical())
	check("blocked popup keeps gameplay backdrop",false,host.get_node("StartupBackdrop").visible)
	await host.get_tree().process_frame; await host.get_tree().process_frame
	check("blocked popup retains normal HUD",false,shell.gameplay_hud._last_packet.get("vitals_only",true))
	await polish_capture("rest-blocked-gameplay")
	# Click far outside parchment through the actual input route, headless too.
	var observation_hold: int = core.gates.acquire("controlled-threat-placement",scope,["simulation"])
	await mouse_at(Vector2(20,20),true)
	check("outside click dismisses blocked popup",false,view.active())
	check("outside click cannot activate underlying gameplay",{},rest.projection())
	body.global_transform = original
	await press(KEY_R)
	core.gates.release(observation_hold,"controlled-threat-placement")
	check("fresh safe R opens selection","rest",shell.windows.top().get("window"))
	var actor: Dictionary = core.actors._actors[core.player_actor]
	for pool in ["health","fatigue","magicka"]: actor.record.current[pool] = actor.derived.limits[pool]
	actor.record.current.health -= 1; actor.record.revision += 1
	await press(KEY_U)
	check("heal-until starts at counter zero","0",view._counter.text)
	# Drive exactly one game segment while preventing additional presentation
	# frames from requesting a new instant during this controlled observation.
	while rest.projection().elapsed_ms == 0: rest.advance(0.05,true)
	var partial: int = rest.projection().elapsed_ms
	view.refresh()
	check("partial elapsed is strictly below one game hour",true,partial > 0 and partial < 3600000)
	check("subhour heal-until counter remains zero","0",view._counter.text)
	rest.stop(rest.projection().activity); drive(); view.refresh()
	check("subhour stopped counter remains zero","0",view._counter.text)
	check("subhour sleep grants no Medical",before_medical,medical())
	await polish_capture("rest-healed-subhour-zero")
	await press(KEY_W)
	check("ordinary key dismisses result",false,view.active())
	key(KEY_W,false)
	reopen(); start_owned("healed"); drive(); view.refresh()
	check("one-point deficit completes at an actual game hour",3600000,rest.projection().elapsed_ms)
	check("one completed game hour displays one","1",view._counter.text)
	check("completed game hour earns one Medical",before_medical+1,medical())
	await polish_capture("rest-healed-whole-hour-one")
	var before_attack: int = core.player_combat._serial
	var attack := InputEventMouseButton.new(); attack.button_index = MOUSE_BUTTON_RIGHT; attack.position = Vector2(20,20); attack.pressed = true
	host.get_viewport().push_input(attack); await frames(2)
	check("outside right click dismisses result",false,view.active())
	check("dismissal click does not attack",before_attack,core.player_combat._serial)
	attack.pressed = false; host.get_viewport().push_input(attack)
	reopen()
	for pool in ["health","fatigue","magicka"]: actor.record.current[pool] = actor.derived.limits[pool]
	actor.record.revision += 1
	await press(KEY_U)
	check("already healed finishes with zero actual time",0,rest.projection().elapsed_ms)
	check("already healed counter remains zero","0",view._counter.text)
	await mouse_at(Vector2(20,20),true); reopen()
	await press(KEY_F); await mouse_at(Vector2(20,20),true)
	check("outside click does not cancel numeric entry",true,view.prompt and not rest.active())
	await press(KEY_ESCAPE)
	# Required settlement still needs explicit recovery, not dismiss-anywhere.
	var failing := Hook.new(); failing.core = core; failing.scope = scope
	rest.participants.bind(scope,[failing.service("controlled-query-failure",["guard"])])
	start_owned("timed"); failing.query_failed = true
	drive(); view.refresh()
	check("query failure retains required recovery","failed",rest.projection().phase)
	await mouse_at(Vector2(20,20),true)
	check("outside click cannot abandon required settlement",true,rest.active() and view.active() and not view._dismiss_action.is_valid())
	failing.query_failed = false; rest.retry(); drive(); view.refresh()
	await mouse_at(Vector2(20,20),true); reopen()
	# A mode-specific veto must still leave independently eligible Loiter usable.
	var guard := Hook.new(); guard.core = core; guard.scope = scope; guard.recovery = {"health_allowed":false}
	actor.record.current.health -= 1; actor.record.revision += 1
	rest.participants.bind(scope,[guard.service("controlled-recovery-only",["guard"])])
	view.close(); shell.open_rest()
	check("mode-specific recovery veto retains selection","rest",shell.windows.top().get("window"))
	check("independent Loiter stays eligible","allowed",rest.query("loiter").get("kind"))
	rest.participants.bind(scope,[])
	view.close()

func ui_checks() -> void:
	var view: Control = shell.rest_view
	var rest: RefCounted = core.rest
	var controls: RefCounted = host.controller.controls
	# Owner-applied binding configuration; no second hard-coded R close path.
	var original: Dictionary = controls.effective()
	var remapped := original.duplicate(true)
	remapped.actions.rest.keyboard[0] = {"kind":"key","code":KEY_P}
	shell.action_input.configure(remapped)
	await press(KEY_P)
	check("remapped Rest closes the same window",false,view.active())
	await press(KEY_P)
	check("remapped Rest opens the real path",true,view.active())
	await press(KEY_P); shell.action_input.configure(original)
	remapped.actions.rest.keyboard[0] = {"kind":"key","code":KEY_P,"modifier":"%d:%d" % [KEY_CTRL,KEY_LOCATION_LEFT]}
	check("chord binding applies",true,shell.action_input.configure(remapped))
	var modifier := InputEventKey.new(); modifier.physical_keycode = KEY_CTRL; modifier.keycode = KEY_CTRL; modifier.location = KEY_LOCATION_LEFT; modifier.pressed = true
	host.get_viewport().push_input(modifier); await frames(1)
	await press(KEY_P); check("modified Rest opens",true,view.active())
	await press(KEY_P); check("modified opening binding also closes",false,view.active())
	modifier.pressed = false; host.get_viewport().push_input(modifier); await frames(1)
	shell.action_input.configure(original)
	await press(KEY_R)
	await press(KEY_L)
	check("DFU L selects Loiter numeric prompt",true,view.prompt and view.mode == "loiter")
	check("Rest duration prompt allows existing menu sounds",true,core.gates.menu_pause_only())
	view._edit.text = "0"; view.submit(); check("zero prompt cancels without commitment",false,view.prompt or rest.active())
	await press(KEY_U)
	check("DFU U selects zero-time full heal",true,rest.projection().get("settled",false) and rest.projection().elapsed_ms == 0)
	await press(KEY_ENTER); reopen()
	await press(KEY_F); view._edit.text = "1"; view.submit()
	check("numeric Confirm starts actual sleep",true,rest.active())
	check("sleep suspends menu playback",false,core.gates.menu_pause_only())
	var before: int = core.calendar.query().timestamp
	# Delayed presentation grants at most one segment, never catch-up loops.
	rest.advance(30.0,true)
	check("one delayed frame grants no catch-up hour",true,core.calendar.query().timestamp-before <= 600000)
	await press(KEY_S)
	check("DFU S reaches Stop",false,rest.active())
	check("Stop retains settled truthful result",true,rest.projection().settled)
	check("settled Rest window allows menu playback again",true,core.gates.menu_pause_only())
	await press(KEY_ENTER); reopen()
	var composition: Node = host.controller.providers.view_composition
	var original_scale: float = composition.configuration.ui_scale
	# Headless stretches a 1152-wide canvas into 640 pixels. The minimum
	# text scale then puts both requests at the Rest artwork's fit limit.
	# Compare on a 1:1 canvas and restore the fixture window afterwards.
	var window := host.get_window()
	var original_canvas := window.content_scale_size
	if DisplayServer.get_name() == "headless": window.content_scale_size = window.size
	check("UI scale applies through real preference owner",true,composition.select("ui_scale",0.75).ok)
	await host.get_tree().process_frame; await host.get_tree().process_frame
	var small: Rect2 = view.buttons.timed.get_global_rect()
	observations.small_ui = {"rect":str(small),"requested":composition.configuration.ui_scale,"effective":composition.effective_ui_scale(),"view_scale":view._scale,"canvas_scale":str(view._canvas.scale),"viewport":str(view.get_viewport_rect()),"stretch":str(host.get_viewport().get_stretch_transform())}
	check("larger UI scale applies through real preference owner",true,composition.select("ui_scale",1.5).ok)
	await host.get_tree().process_frame; await host.get_tree().process_frame
	var enlarged: Rect2 = view.buttons.timed.get_global_rect()
	observations.large_ui = {"rect":str(enlarged),"requested":composition.configuration.ui_scale,"effective":composition.effective_ui_scale(),"view_scale":view._scale,"canvas_scale":str(view._canvas.scale),"viewport":str(view.get_viewport_rect()),"stretch":str(host.get_viewport().get_stretch_transform())}
	check("effective UI size enlarges artwork and hit target together",true,enlarged.size.x > small.size.x and enlarged.size.y > small.size.y)
	check("scaled required control remains on screen",true,host.get_viewport_rect().encloses(enlarged))
	if DisplayServer.get_name() != "headless":
		var original_size := DisplayServer.window_get_size()
		DisplayServer.window_set_size(Vector2i(960,720)); await frames(3)
		check("resized required controls remain reachable",true,host.get_viewport_rect().encloses(view.buttons.timed.get_global_rect()))
		await capture(host,"rest-resized-scaled")
		DisplayServer.window_set_size(original_size); await frames(3)
	check("UI scale restored through its owner",true,composition.select("ui_scale",original_scale).ok)
	if DisplayServer.get_name() == "headless": window.content_scale_size = original_canvas
	key(KEY_W,true)
	var attack := InputEventMouseButton.new(); attack.button_index = MOUSE_BUTTON_RIGHT; attack.pressed = true; attack.position = host.get_viewport_rect().get_center()
	host.get_viewport().push_input(attack)
	var attack_serial: int = core.player_combat._serial
	view.close()
	var position: Vector3 = shell.placement.snapshot().position
	await frames(5)
	check("held movement cannot leak out of rest",position,shell.placement.snapshot().position)
	check("held attack cannot leak out of rest",attack_serial,core.player_combat._serial)
	attack.pressed = false; host.get_viewport().push_input(attack)
	key(KEY_W,false); await frames(2); reopen()
