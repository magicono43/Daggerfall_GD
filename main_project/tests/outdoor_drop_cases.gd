extends "res://tests/portable_light_cases.gd"
## Short real entry, controlled approach, stock door and current TIME scheduler.
const Files = preload("res://tests/ph_crossing_mods.gd")
const Calendar = preload("res://scripts/time/calendar.gd")
const MINUTE := 60000
const PACKAGE := "expiry.trial"
var timer: RefCounted
var ms := Calendar.DAY
var protection := "none"
var invalid := {}

func _policy(fields: Dictionary) -> Dictionary:
	return Files.envelope("item.collections","policies","patch",[{"id":"outdoor-drop","value":fields}])

func install(test, _fixture: Dictionary) -> bool:
	h = test
	var library: RefCounted = h.host.controller.mods
	if h.stage == "expiry-changed":
		if h.case_mode != "expiry-writer": return false
		var changed := Files._put(library.root.path_join("Overrides/changed.json"),_policy({"lifetime_ms":Calendar.DAY+1}))
		library.rescan()
		return changed
	if h.stage == "expiry-boundary" and not Files.install_neighbors(library): return false
	if h.case_mode in ["expiry-smoke","expiry-stock","expiry-play","expiry-cost","expiry-writer"]: return true
	ms = 60*MINUTE
	if h.case_mode in ["expiry-mod","expiry-loose","expiry-review"]: protection = "stacked"
	if h.case_mode in ["expiry-loose","expiry-review"]: ms = 30*MINUTE
	if h.stage in ["reader","outside","returned"]: return library.rows().any(func(row): return row.id == PACKAGE and row.enabled)
	var root: String = library.root.path_join("Mods/ExpiryTrial")
	var manifest := {"manifest_version":1,"id":PACKAGE,"name":"Outdoor trial","version":"1.0.0",
		"capabilities":["data.item-collections-v1"],"content":["drop.json"]}
	if not Files._put(root.path_join("drop.json"),_policy({"lifetime_ms":60*MINUTE,"protection":protection})): return false
	if h.case_mode == "expiry-review":
		for spec in [["text","3600"],["zero",0],["negative",-1],["fraction",1.25],["overflow",9007199254740992],["boolean",true],["unknown","always"],["owner","absent"]]:
			var file: String = spec[0]+".json"
			var key := "protection" if spec[0] == "unknown" else "owner" if spec[0] == "owner" else "lifetime_ms"
			invalid[file] = key
			if not Files._put(root.path_join(file),_policy({key:spec[1]})): return false
			manifest.content.append(file)
	if not Files._put(root.path_join("mod.json"),manifest): return false
	if ms == 30*MINUTE and not Files._put(library.root.path_join("Overrides/later.json"),_policy({"lifetime_ms":ms})): return false
	return Files._enable(library,PACKAGE)

func recover() -> bool:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var library: RefCounted = controller.mods
	h.observations.issues = []
	while not invalid.is_empty():
		var failed: Dictionary = controller.prepared_content
		var issues: Array = failed.get("issues",[])
		h.observations.issues.append(issues)
		h.check("atomic refusal "+str(invalid.size()),true,not failed.ok and not issues.is_empty() and registry.content_ticket() < 0 and not registry.check_commit(failed.ticket,library).ok)
		if not _ok(): return false
		var issue: Dictionary = issues.front()
		var file: String = issue.get("provider",{}).get("file","")
		h.check("specific source "+file,true,issue.get("omittable",false) and issue.provider.provider == PACKAGE and invalid.has(file) and issue.reason.contains(invalid[file]))
		if not _ok(): return false
		h.check("omit "+file,true,registry.omit(issue.token,failed.ticket,library).ok)
		if not _ok(): return false
		invalid.erase(file)
		controller.check_content()
		h.check("stale ticket "+file,false,registry.omit(issue.token,failed.ticket,library).ok)
	return _ok()

func _now() -> int: return c.calendar.query().timestamp

## Supply eligible ordinary intervals, including large jumps. Keep intermediate
## products within int64. No direct timestamp write and no alternate scheduler.
func _until(at: int) -> bool:
	var before := _now()
	if before >= at:
		h.check("future endpoint",true,false)
		return false
	var passes := 0
	while _now() < at and passes < 200:
		var state: Dictionary = c.calendar.query()
		var delta := mini(at-int(state.timestamp),8000000)
		var ns: int = (delta*state.fraction_scale-state.fraction+state.rate_units-1)/state.rate_units
		var interval: Dictionary = c.calendar_interval(h.shell,ns)
		var result: Dictionary = c.calendar.ordinary(h.shell,interval) if not interval.is_empty() else {"ok":false}
		passes += 1
		while result.ok and c.calendar.pending() and passes < 200:
			result = c.calendar.continue_pending(h.shell,c.calendar.scheduler.ticket())
			passes += 1
		if not result.ok or c.calendar.pending() or _now() != int(state.timestamp)+delta:
			h.observations.time_failure = {"result":result,"gates":c.gates._holds,"now":_now(),"target":at}
			h.check("eligible TIME advance",true,false)
			return false
		if result.get("required_due_work",false):
			var retry: Dictionary = c.calendar.ordinary(h.shell,interval)
			h.check("settled interval retry",true,retry.ok and retry.new == _now())
	h.observations.last_passes = passes
	h.check("committed game ms",at,_now())
	return _ok()

func _drop_item(r: Dictionary, count := 1) -> Dictionary:
	sequence += 1
	var request := {"session":scope,"context":actor,"request":"expiry-"+str(sequence),"id":r.id,"quantity":count}
	var result: Dictionary = c.world.piles.drop(owner,request,r.revision)
	if not result.has("pile"): h.observations.drop_failure = result
	h.check("committed exterior pile",true,result.has("pile"))
	return result.get("pile",{})

func _verify_pile(pile: Dictionary) -> bool:
	if pile.is_empty(): return false
	var rows: Array = a.collections._records(pile.container)
	var clock: Dictionary = timer.snapshot().get(pile.id,{})
	h.check("stock exterior custody and support",true,rows.size() == 1 and rows[0].custody.owner == pile.id and pile.support.ok and pile.layout == c.world._state.traversal.exterior)
	h.check("WORLD snapshot uses transport-safe keys",true,preload("res://scripts/save/bounded_json.gd").plain(c.world.piles.snapshot()))
	h.check("clock bound to actual placement",true,clock.get("container") == pile.container and clock.get("last_ms") == str(pile.dropped_at_ms) and timer.deadline(pile.id) == pile.dropped_at_ms+ms)
	h.check("scheduled through qualified facade",true,c.calendar._continuous_effects and c.timed_effects.calendar_next_due({"endpoint":timer.deadline(pile.id),"reason":"eligible-simulation"}).get("timestamp") == timer.deadline(pile.id))
	return _ok()

func _absent(pile: Dictionary) -> bool:
	var key: String = a._id_key(pile.container)
	var id: String = pile.id
	return not c.world.piles.records.has(id) and not timer._clocks.has(id) and not timer._slots.has(id) and not a.collections._containers.has(key) and not a.collections._ordered.has(key) and not a.collections._members.has(key) and not c.interactions._containers.has(id) and not h.shell.interaction_targets.instances.has(id)

func play(test) -> bool:
	h = test
	_bind()
	timer = a.outdoor
	h.check("locked units and protection",{"id":"outdoor-drop","lifetime_ms":ms,"protection":protection},timer.policy())
	var resolved: Dictionary = a.definitions.query("item.collections","policies","outdoor-drop").record
	if ms < Calendar.DAY:
		h.observations.winners = resolved.fields
		h.check("winning duration and protection sources",["@loose" if ms == 30*MINUTE else PACKAGE,PACKAGE],[resolved.fields.lifetime_ms.provider,resolved.fields.protection.provider])
	resolved.value.erase("owner")
	h.check("missing owner refused and detached reads harmless",true,not timer.Policies.new().validate_record("outdoor-drop",resolved.value).is_empty() and a.definitions.query("item.collections","policies","outdoor-drop").record.value.owner == "item")
	h.check("clock, kit and custody ready",true,_now() > 0 and c.calendar.query().settled and timer.next_due() == Calendar.MAX and entries("gold").size() == 1 and entries("dfu-item-252").size() == 1)
	if not _ok() or not await h._approach() or not await h._cross("exit"): return false
	if h.stage == "expiry-owner": return await _examples()
	if h.stage == "expiry-boundary": return _boundary()
	if h.stage == "expiry-play": return await _play_expiry()
	if h.stage == "expiry-cost": return await _cost()
	if h.stage in ["expiry-smoke","expiry-stock"]:
		var gear: Dictionary = entries("dfu-item-113")[0]
		var start := Time.get_ticks_usec()
		var pile := _drop_item(gear)
		h.observations.first_drop_usec = Time.get_ticks_usec()-start
		if not _verify_pile(pile): return false
		h.shell.interaction_targets.synchronize()
		h.check("reachable resident target",true,h.shell.interaction_targets.instances.has(pile.id))
		if h.stage == "expiry-smoke": return _ok()
		var due: int = timer.deadline(pile.id)
		if not _until(due-1): return false
		h.check("day minus 1 ms preserves exact identity",pile.container,_read(gear.id).custody.container)
		if not _until(due): return false
		h.check("inclusive day removes item, placement, collider and clock",true,_absent(pile) and _read(gear.id).is_empty())
		if not _until(due+1): return false
		h.check("day plus 1 ms stays empty",true,_absent(pile) and timer.next_due() == Calendar.MAX)
		return _ok()
	return await _write_course()

func facts(core: RefCounted) -> Dictionary:
	var clocks: Dictionary = core.items.outdoor.snapshot()
	var remaining := {}
	for id: String in clocks: remaining[id] = str(core.items.outdoor.deadline(id)-core.calendar.query().timestamp)
	return {"outdoor":clocks,"timestamp":str(core.calendar.query().timestamp),"remaining":remaining}

func _tampering(pile: Dictionary) -> bool:
	var hold: int = c.gates.acquire("expiry-check",scope,["simulation","input"])
	var checkpoint: Dictionary = a.persistence.capture_native_checkpoint(c.provider,scope)
	var saved: Dictionary = c.world.capture_records(c.provider,scope)
	c.gates.release(hold,"expiry-check")
	h.check("coherent settled capture",true,checkpoint.ok and saved.ok)
	if not checkpoint.ok or not saved.ok:
		h.observations.capture_failure = {"item":checkpoint.get("reason",""),"world":saved.get("reason",""),"pile":pile}
	if not _ok(): return false
	var present := {"timestamp":str(_now())}
	var world: Dictionary = saved.payload
	var item: Dictionary = checkpoint.payload
	h.check("valid joint clock",true,timer.validate_links(world,item,present).ok)
	var prior: Dictionary = world.duplicate(true)
	prior.piles.records[pile.id].erase("exterior")
	h.check("prior exterior format resolves by saved host",true,c.world.save_validate(prior).ok and timer.validate_links(prior,item,present).ok)
	for fault in ["number","leading","future","early","max","overflow","missing","orphan","duplicate","site","layout","container","policy","past"]:
		var bad: Dictionary = item.duplicate(true)
		var clocks: Dictionary = bad.native.outdoor
		var clock: Dictionary = clocks[pile.id]
		var time := present.duplicate()
		match fault:
			"number": clock.last_ms = _now()
			"leading": clock.last_ms = "0"+str(clock.last_ms)
			"future": clock.last_ms = str(_now()+1)
			"early": clock.last_ms = str(pile.dropped_at_ms-1)
			"max": clock.last_ms = str(Calendar.MAX-ms)
			"overflow": clock.last_ms = "9223372036854775808"
			"missing": clocks.erase(pile.id)
			"orphan":
				clocks["pile-999"] = clock.duplicate(true)
				clocks["pile-999"].container.number = "999"
			"duplicate": clocks["pile-999"] = clock.duplicate(true)
			"site": clock.site += "-same-pixel-neighbour"
			"layout": clock.layout = world.traversal.dungeon
			"container": clock.container.number = "777"
			"policy": clock.policy.lifetime_ms += 1
			"past":
				time.timestamp = str(timer.deadline(pile.id))
				bad.source_context[pile.id+":"+pile.id].instant = int(time.timestamp)
		h.check("refuse "+fault,false,timer.validate_links(world,bad,time).ok)
	var bad_support := world.duplicate(true)
	bad_support.piles.records[pile.id].support.record.layout.local = world.traversal.dungeon
	h.check("foreign ground support refused",false,c.world.save_validate(bad_support).ok)
	bad_support = world.duplicate(true)
	bad_support.piles.records[pile.id].support.record.record = "absent"
	h.check("unknown surface refused",false,c.world.save_validate(bad_support).ok)
	var duplicate := item.duplicate(true)
	duplicate.containers.append(duplicate.containers.filter(func(v): return v.id == pile.container).front().duplicate(true))
	h.check("duplicate container refused",false,c.world.piles.validate_links(world,duplicate).ok)
	var high := 9007199254740993
	var value: Dictionary = item.native.outdoor[pile.id]
	value.last_ms = str(high)
	world.piles.records[pile.id].dropped_at_ms = str(high-1)
	h.check("requester clock mismatch",false,timer.validate_links(world,item,{"timestamp":str(high)}).ok)
	item.source_context[pile.id+":"+pile.id].instant = str(high)
	h.check("exact high timestamp",true,timer.validate_links(world,item,{"timestamp":str(high)}).ok and c.world.save_validate(world).ok)
	h.check("high timestamp adjacent millisecond",false,timer.validate_links(world,item,{"timestamp":str(high-1)}).ok)
	h.check("reserve sentinel",true,timer.representable(Calendar.MAX-ms-1,ms) and not timer.representable(Calendar.MAX-ms,ms))
	return _ok()

func _pack_pile(oil: Dictionary) -> Dictionary:
	var pile := _drop_item(oil)
	if not _verify_pile(pile): return {}
	if not _until(_now()+ms*3/4): return {}
	if not h.shell.open_inventory().ok or not _lease(pile): return {}
	var source: Dictionary = entries("gold")[0]
	if not _move_row(source,pile.container,3).ok: return {}
	var stack: Dictionary = a.collections._records(pile.container).filter(func(r): return r.profile == "gold")[0]
	_release(pile)
	inv.close()
	if not _until(_now()+MINUTE): return {}
	if not h.shell.open_inventory().ok or not _lease(pile): return {}
	var rest: Dictionary = _read(source.id)
	if not _move_row(rest,pile.container,rest.quantity).ok: return {}
	h.check("merged all remaining coins, incoming ID consumed",true,_read(source.id).is_empty() and _read(stack.id).quantity == 150 and timer.deadline(pile.id) == _now()+ms)
	if not _move_row(_read(stack.id),pack,143).ok: return {}
	_release(pile)
	inv.close()
	var due: int = timer.deadline(pile.id)
	if not _until(_now()+ms/4): return {}
	h.check("split pickup leaves seven and does not renew",true,_read(stack.id).quantity == 7 and entries("gold")[0].quantity == 143 and timer.deadline(pile.id) == due)
	h.expected.witness = {"pile":pile,"oil":oil.id,"stack":stack.id,"due":str(due)}
	return pile if _ok() else {}

func _loiter(due: int, stop: bool) -> bool:
	var stamp := _now()
	var opened: Dictionary = h.shell.rest_view.open()
	h.check("ordinary indoor rest available",true,opened.ok)
	if not opened.ok:
		h.observations.rest_failure = opened
		return false
	var started: Dictionary = c.rest.start("loiter","1")
	h.check("one-hour loiter starts",true,started.ok and started.kind == "started")
	if not _ok():
		h.observations.rest_failure = started
		h.shell.rest_view.close()
		return false
	var stopped := false
	for step in 30000:
		if not c.rest.active() or c.rest.projection().phase == "failed": break
		c.rest.advance(0.05,true)
		if stop and not stopped and c.rest.projection().elapsed_ms > 0:
			stopped = c.rest.stop(c.rest.projection().activity).ok
	var actual := _now()-stamp
	h.observations["stop" if stop else "loiter"] = {"elapsed_ms":actual,"rest":c.rest.projection()}
	h.check("rest commits only elapsed time",true,not c.rest.active() and actual == c.rest.projection().elapsed_ms and actual > 0)
	if stop:
		h.check("Stop before deadline retains unexpired outdoor items",true,stopped and _now() < due and timer.next_due() == due)
	else:
		h.check("one loiter crosses deadline",true,stamp < due and _now() >= due and timer.next_due() == Calendar.MAX)
	h.shell.rest_view.close()
	return _ok()

func _check_dormant() -> bool:
	var witness: Dictionary = h.expected.witness
	var pile: Dictionary = witness.pile
	h.check("ordinary oil expired inside",true,_read(witness.oil).is_empty() and not h.shell.interaction_targets.instances.has(pile.id))
	if protection == "stacked":
		h.check("only protected seven coins survive overdue",true,_read(witness.stack).get("quantity") == 7 and a.collections._records(pile.container).size() == 1 and timer.deadline(pile.id) == int(witness.due) and timer.next_due() == Calendar.MAX)
	else: h.check("empty retired while dormant",true,_absent(pile))
	return _ok()

func _return_to_ground() -> bool:
	var witness: Dictionary = h.expected.witness
	var pile: Dictionary = witness.pile
	if not await h._approach() or not await h._cross("exit"): return false
	if protection == "none":
		h.check("permanent absence after return",true,_absent(pile) and _read(witness.oil).is_empty() and _read(witness.stack).is_empty())
		return _ok()
	if not await _reopen(pile.id): return false
	var coins := _read(witness.stack)
	var art: RefCounted = h.host.controller.providers.inventory_art
	var sounds: int = art.pickup_submissions
	var result: Dictionary = inv.activate(inv._capture(coins,inv.context.remote),6)
	h.check("partial transfer ends last protection at same instant",true,result.ok and entries("gold")[0].quantity == 149 and _read(witness.stack).is_empty() and _absent(pile))
	h.check("only committed pickup plays one coin cue",true,art.pickup_submissions == sounds+1 and not inv.context.has("remote"))
	inv.close()
	return _ok()

func _write_course() -> bool:
	if not await h._walk_outside(): return false
	var oil := _partial_oil()
	if oil.is_empty(): return false
	var pile := _pack_pile(oil)
	if pile.is_empty() or not _tampering(pile): return false
	h.key(KEY_S,true)
	await h.frames(13)
	h.key(KEY_S,false)
	await h.frames(4)
	var due: int = timer.deadline(pile.id)
	var carried := entries()
	if h.stage != "expiry-review" and not await h._save("outside"): return false
	var before: Dictionary = timer.snapshot()
	if h.stage == "expiry-loose":
		var random: Dictionary = c.randomness.snapshot().sources
		c.world.visit.faults.after_assignment = true
		if not await h._cross("enter",false): return false
		c.world.visit.faults.clear()
		h.check("rollback preserves clock, custody and reserved selection",true,timer.snapshot() == before and _read(oil.id).custody.container == pile.container and c.randomness.snapshot().sources == random)
		if not _ok(): return false
	if not await h._cross("enter"): return false
	h.check("rebind preserves outdoor placement and renewal",true,timer.snapshot() == before and c.world.piles.records[pile.id].dropped_at_ms == pile.dropped_at_ms and c.world.piles.records[pile.id].visit != pile.visit and not h.shell.interaction_targets.instances.has(pile.id))
	if not _ok(): return false
	if h.stage != "expiry-review" and not await h._save("reader"): return false
	# The arch is within hostile range. Use the original, MOVE-validated cave
	# opening as the controlled rest point, with normal sensing and guards.
	if ms < Calendar.DAY and not await h._approach(true): return false
	var knowledge: Dictionary = c.automap.memory.dungeon(c.world._state.location,c.world._state.traversal.dungeon).duplicate(true)
	var rng: Dictionary = c.randomness.snapshot().sources
	if ms < Calendar.DAY:
		if not _loiter(due,true) or not _loiter(due,false): return false
	else:
		if not _until(due+1): return false
		h.check("cleanup consumes no RNG",rng,c.randomness.snapshot().sources)
	h.check("cleanup preserves dungeon map and carried possessions",true,knowledge == c.automap.memory.dungeon(c.world._state.location,c.world._state.traversal.dungeon) and carried == entries())
	if not _check_dormant(): return false
	await h.frames(3)
	if h.stage != "expiry-review" and not await h._save("returned"): return false
	return await _return_to_ground()

func read_back() -> bool:
	_bind()
	timer = a.outdoor
	var witness: Dictionary = h.expected.witness
	var pile: Dictionary = witness.pile
	var due := int(witness.due)
	if h.stage == "returned": return _check_dormant() and await _return_to_ground()
	h.check("cold remaining interval and 23 oil",true,timer.next_due() == due and _read(witness.oil).state.contents.volume == 23 and _read(witness.stack).quantity == 7)
	if not _ok(): return false
	if h.stage == "reader":
		h.check("indoor dormant before expiry",true,not h.shell.interaction_targets.instances.has(pile.id))
		if not _until(due-1): return false
		h.check("cold minus one",pile.container,_read(witness.oil).custody.container)
		if not _until(due): return false
		return _check_dormant()
	if not await _reopen(pile.id): return false
	var oil := _read(witness.oil)
	var art: RefCounted = h.host.controller.providers.inventory_art
	var cues: int = art.pickup_submissions
	var picked: Dictionary = inv.activate(inv._capture(oil,inv.context.remote),1)
	h.check("pre-expiry pickup same bottle state",true,picked.ok and _read(oil.id).custody.container == pack and _read(oil.id).state.contents.volume == 23 and timer.deadline(pile.id) == due)
	var coins := _read(witness.stack)
	var taken: Dictionary = inv.activate(inv._capture(coins,inv.context.remote),7)
	h.check("last pickup retains active lease until close",true,taken.ok and timer.next_due() == Calendar.MAX and entries("gold")[0].quantity == 150 and art.pickup_submissions == cues+1 and c.world.piles.records.has(pile.id))
	inv.close()
	h.check("close releases empty leased placement",true,_absent(pile))
	var fresh := _drop_item(_read(oil.id))
	if fresh.is_empty(): return false
	h.check("redrop new identity and full interval",true,fresh.id != pile.id and timer.deadline(fresh.id) == _now()+ms)
	if not _until(due): return false
	h.check("old deadline has no effect",true,_absent(pile) and _read(oil.id).custody.container == fresh.container)
	return _ok()

func _partial_oil() -> Dictionary:
	var lamp: Dictionary = entries("dfu-item-248")[0].id
	var oil: Dictionary = entries("dfu-item-252")[0].id
	if not _toggle(lamp).ok: return {}
	_advance(40000000001)
	if not _toggle(lamp).ok: return {}
	var result: Dictionary = a.use_item(owner,_pour(oil,lamp))
	h.check("partial oil after refuelling",23,result.get("remaining"))
	return _read(result.id) if result.ok else {}

func _gold_prompt() -> bool:
	if not is_instance_valid(inv.buttons.get("gold")): return false
	_click(inv.buttons.gold)
	await h.frames(3)
	h.check("stock numeric Gold prompt",true,inv.quantity_draft.get("quantity_action") == "gold" and is_instance_valid(inv._quantity) and inv._quantity.has_focus())
	return _ok()

func _give_gold(count: int) -> bool:
	if not await _gold_prompt(): return false
	inv._quantity.text = str(count)
	_tap(KEY_ENTER)
	await h.frames(3)
	h.check("accepted gold amount "+str(count),true,inv.quantity_draft.is_empty() and inv.active() and inv.feedback.is_empty())
	return _ok()

func _reopen(id: String) -> bool:
	var area: Area3D = h.shell.interaction_targets.instances.get(id)
	if not is_instance_valid(area): return false
	h.aim(area.global_position)
	await h.frames(3)
	var hit: Dictionary = c.interactions.target()
	h.check("one visible reachable pile",true,hit.get("target",{}).get("id") == id and area.visible and area.get_child_count() == 2 and c.interactions._bindings.get(id,{}).get("collider").get_ref() == area)
	if not _ok():
		h.observations.target_failure = {"hit":str(hit),"eye":h.shell.view.committed_eye,"point":area.global_position}
		return false
	await _capture("expiry-ground")
	await h.activate_door()
	await h.frames(3)
	h.check("Grab reopens in Remove",true,inv.active() and inv.mode == "remove" and inv.context.get("remote",{}).get("context") == id)
	return _ok()

func _ui_drop(oil: Dictionary) -> Dictionary:
	if not await _open("remove"): return {}
	var ui: RefCounted = h.host.controller.providers.inventory_art
	var sounds := [ui.pickup_submissions,ui.equip_submissions]
	var control := _button(oil.id)
	h.check("partly used bottle visible",true,is_instance_valid(control))
	if not _ok(): return {}
	_click(control)
	await h.frames(3)
	var id: String = inv.context.get("remote",{}).get("context","")
	var pile: Dictionary = c.world.piles.records.get(id,{})
	h.check("Remove creates exactly one live remote",true,not pile.is_empty() and c.interactions._lease.get("target",{}).get("id") == id and inv.active() and _read(oil.id).state.contents.volume == 23)
	if not _ok(): return {}
	var initial: int = timer.deadline(id)
	if not await _give_gold(3): return {}
	var one: int = timer.deadline(id)
	var coins: Dictionary = a.collections._records(pile.container).filter(func(r): return r.profile == "gold").front()
	if not await _give_gold(4): return {}
	h.check("partial coins merge into original stack",true,_read(coins.id).quantity == 7 and a.collections._records(pile.container).size() == 2 and _read(coins.id).custody.container == pile.container)
	h.check("both deposits renew, no pickup or equip sound",true,initial < one and one < timer.deadline(id) and sounds == [ui.pickup_submissions,ui.equip_submissions])
	await _capture("expiry-inventory")
	_tap(KEY_ESCAPE)
	await h.frames(3)
	h.check("back releases pile",true,not inv.active() and c.interactions._lease.is_empty())
	if not _ok(): return {}
	return pile

func _play_expiry() -> bool:
	h.shell.windows.no_ui_pause = true
	var oil := _partial_oil()
	if oil.is_empty(): return false
	var pile := await _ui_drop(oil)
	if pile.is_empty(): return false
	var due: int = timer.deadline(pile.id)
	if not await h._walk_outside() or not await _reopen(pile.id): return false
	var button: Button = inv.buttons.get("item-remote-"+oil.id.category+"-"+oil.id.number)
	h.check("actual remote oil button",true,is_instance_valid(button))
	if not _ok(): return false
	_click(button)
	await h.frames(3)
	h.check("partial pickup preserves identity, oil and deadline",true,_read(oil.id).custody.container == pack and _read(oil.id).state.contents.volume == 23 and timer.deadline(pile.id) == due)
	if not _ok(): return false
	var coins: Dictionary = a.collections._records(pile.container)[0]
	var old: Dictionary = inv._capture(coins,inv.context.remote)
	if not await _gold_prompt(): return false
	var prompt: String = inv.quantity_draft.prompt
	inv.cancel_quantity(prompt)
	await h.frames(3)
	h.check("cancellation does not refresh",due,timer.deadline(pile.id))
	if not await _gold_prompt(): return false
	prompt = inv.quantity_draft.prompt
	await _capture("expiry-prompt")
	var art: RefCounted = h.host.controller.providers.inventory_art
	var sounds := [art.pickup_submissions,art.equip_submissions,h.host.controller.providers.creation_art.click_submissions]
	var area: Area3D = h.shell.interaction_targets.instances[pile.id]
	var old_collider := area.get_instance_id()
	if not _until(due): return false
	h.check("expiry retires query shape and visible representation before next tick",true,_absent(pile) and not area.visible and area.collision_layer == 0 and not c.interactions._targets.has(old_collider))
	h.check("prompt, lease and stale click invalidated",true,c.interactions._lease.is_empty() and inv.active() and not inv.context.has("remote") and inv.quantity_draft.is_empty() and inv.submit_quantity(1,false,prompt).kind == "stale_prompt" and inv.activate(old).kind == "stale_ui")
	h.check("silent expiry with no pickup reward",true,[art.pickup_submissions,art.equip_submissions,h.host.controller.providers.creation_art.click_submissions] == sounds and entries("gold")[0].quantity == 143)
	await h.frames(3)
	h.check("focus returns to backpack",true,inv.active() and inv._focus.begins_with("filter-") and not is_instance_valid(area))
	_tap(KEY_ESCAPE)
	await h.frames(3)
	h.check("cleared ground and normal input",true,not inv.active() and c.gates.gameplay_input() and c.interactions.target().get("target",{}).get("id") != pile.id)
	await _capture("expiry-cleared")
	h.shell.windows.no_ui_pause = false
	return _ok()

func _bench(size: int) -> bool:
	var packet := {"endpoint":_now()+1000,"reason":"eligible-simulation"}
	var facade: RefCounted = c.timed_effects.calendar_facade
	var loops := 4000
	var initial := Time.get_ticks_usec()
	var first: Dictionary = facade.next_due(packet)
	var first_us := Time.get_ticks_usec()-initial
	var seen := 0
	var t := Time.get_ticks_usec()
	for i in loops:
		if facade.next_due(packet).kind != "none": seen += 1
	var facade_us := Time.get_ticks_usec()-t
	t = Time.get_ticks_usec()
	for i in loops:
		if timer.next_due() <= packet.endpoint: seen += 1
	var index_us := Time.get_ticks_usec()-t
	t = Time.get_ticks_usec()
	for i in loops:
		var instant := Calendar.MAX
		for id: String in timer._clocks: instant = mini(instant,timer.deadline(id))
		if instant <= packet.endpoint: seen += 1
	var scan_us := Time.get_ticks_usec()-t
	h.check("no due, exact index "+str(size),[size,size,size,0,"none"],[timer._heap.size(),timer._slots.size(),timer._clocks.size(),seen,first.kind])
	h.observations["probe_"+str(size)] = {"iterations":loops,"facade_usec":facade_us,"first_usec":first_us,"index_usec":index_us,"scan_usec":scan_us,"scan_visits":size*loops,"index_visits":mini(1,size)*loops}
	return _ok()

func _cost() -> bool:
	if not await h._walk_outside(): return false
	var first := _drop_item(entries("gold")[0])
	if not _verify_pile(first) or not h.shell.open_inventory().ok or not _lease(first): return false
	for i in 24:
		if not _move_row(entries("gold")[0],first.container).ok: return false
	_release(first)
	inv.close()
	h.check("renewals keep one indexed clock",[1,1,1],[timer._heap.size(),timer._slots.size(),timer._clocks.size()])
	var start := Time.get_ticks_usec()
	var piles := [first]
	for i in 62:
		var row := _drop_item(entries("gold")[0])
		if row.is_empty(): return false
		piles.append(row)
	h.observations.create_62_usec = Time.get_ticks_usec()-start
	# Leave one later clock for the one-pile probe in the same dormant
	# layout. The last two seconds are still genuine ordinary TIME.
	if not _until(_now()+2000): return false
	var last := _drop_item(entries("gold")[0])
	if last.is_empty(): return false
	piles.append(last)
	if not await h._cross("enter"): return false
	h.check("all dormant after reset",true,piles.all(func(p): return not h.shell.interaction_targets.instances.has(p.id)))
	if not _bench(64): return false
	var lamp: Dictionary = entries("dfu-item-248")[0].id
	if not _toggle(lamp).ok: return false
	var serial: int = a._serial
	var version: int = timer.revision
	var due: int = timer.next_due()
	var hits := 0
	var packet := {"endpoint":_now()+1000,"reason":"eligible-simulation"}
	c.timed_effects.calendar_next_due(packet)
	start = Time.get_ticks_usec()
	for i in 128:
		a.light.advance(c.calendar_interval(h.shell,1000000))
		if c.timed_effects.calendar_next_due(packet).kind == "none": hits += 1
	h.observations.burn_usec = Time.get_ticks_usec()-start
	h.check("live light revisions do not displace or rescan clocks",[128,128,version,due],[a._serial-serial,hits,timer.revision,timer.next_due()])
	var survivor: Dictionary = a.collections._records(first.container)[0]
	if not _hold(first,survivor,"protection",true) or not _until(due-1): return false
	start = Time.get_ticks_usec()
	if not _until(due): return false
	var elapsed := Time.get_ticks_usec()-start
	var retired := piles.filter(func(p): return _absent(p)).size()
	h.observations.simultaneous = {"elapsed_usec":elapsed,"passes":h.observations.last_passes,"removed":retired,"remaining":timer._clocks.size(),"scheduled":timer._heap.size(),"budget":c.calendar.scheduler.budget}
	h.check("bounded simultaneous dispatch leaves sleeper and later clock",true,retired == 62 and timer._clocks.size() == 2 and h.observations.last_passes > 1 and timer.next_due() == due+2000)
	if not _hold(first,survivor,"protection",false): return false
	if not _bench(1) or not _until(due+2000) or not _bench(0): return false
	h.check("last release no residue",true,_absent(first) and _absent(last) and timer._clocks.is_empty() and timer._slots.is_empty())
	return _ok()

## Controlled required consumer. Its first delivery loses the acknowledgement.
## It never authorizes a placement or supplies the transfer result.
class Delayed:
	extends RefCounted
	var world: RefCounted
	var calls := 0
	var acknowledge := false
	func interaction_revision() -> int: return world.interaction_revision()
	func interaction_access(packet: Dictionary) -> Dictionary:
		var result: Dictionary = world.interaction_access(packet)
		if result.ok: result.required = ["QUEST"]
		return result
	func interaction_complete(packet: Dictionary) -> Dictionary:
		calls += 1
		return {"ok":true,"request":packet,"receipt":{"accepted":true}} if acknowledge else {"ok":false}

func _transfer_request(from: Dictionary, dest: Dictionary, count: int) -> Dictionary:
	sequence += 1
	return {"session":scope,"context":from.custody.context,"request":"deposit-"+str(sequence),"action":"transfer","id":from.id,"quantity":count,"destination":dest,"mode":"automatic"}

func _move_row(row: Dictionary, dest: Dictionary, count := 1) -> Dictionary:
	var moved: Dictionary = c.interactions.transfer(owner,_transfer_request(row,dest,count),row.revision)
	if not moved.ok: h.observations.move_failed = moved
	h.check("committed positive move",true,moved.get("committed",false) and moved.ok)
	return moved

func _lease(pile: Dictionary) -> bool:
	h.shell.interaction_targets.synchronize()
	var opened: Dictionary = c.interactions.dropped_inventory(owner,pile.id)
	h.check("original pile lease",true,opened.ok)
	if not opened.ok: h.observations.lease_failure = opened
	return opened.ok

func _release(pile: Dictionary) -> void:
	if c.interactions._lease.get("target",{}).get("id") == pile.id: c.interactions.close_world(owner,c.interactions._lease.id)

func _hold(pile: Dictionary, row: Dictionary, claim: String, enabled: bool) -> bool:
	var accepted: Dictionary = timer.set_hold(c.world,scope,pile.id,row.id,row.revision,claim,enabled)
	h.check("explicit "+claim+" "+str(enabled),true,accepted.ok)
	return _ok()

func _examples() -> bool:
	h.shell.windows.no_ui_pause = true
	if not h.shell.open_inventory().ok: return false
	var first: Dictionary = entries("dfu-item-113")[0]
	var protected: Dictionary = entries("dfu-item-253")[0]
	var last: Dictionary = entries("dfu-item-247")[0]
	var zero := _now()
	var pile := _drop_item(first)
	if not _verify_pile(pile) or not _lease(pile): return false
	var guard: int = c.gates.acquire("open-pile",scope,["simulation","input"])
	var blocked: Dictionary = c.interactions.persistence.capture_records(c.provider,scope)
	c.gates.release(guard,"open-pile")
	h.check("open transfer lease blocks crossing and capture",true,not blocked.ok and not c.interactions.crossing_ready() and _read(first.id).custody.container==pile.container)
	if not _ok(): return false
	if not _move_row(protected,pile.container).ok: return false
	protected = _read(protected.id)
	h.check("UI cannot grant protection",false,timer.set_hold(inv,scope,pile.id,protected.id,protected.revision,"test",true).ok)
	if not _hold(pile,protected,"quest",true) or not _hold(pile,protected,"property",true): return false
	h.check("required owner blocks pickup",false,c.interactions.transfer(owner,_transfer_request(protected,pack,1),protected.revision).ok)
	_release(pile)
	var rejected := _drop_item(entries("gold")[0],3)
	var neighbour := _drop_item(entries("gold")[0],2)
	if not _lease(rejected): return false
	var early: Dictionary = a.collections._records(rejected.container)[0]
	if not _hold(rejected,early,"early",true): return false
	if not _until(zero+45*MINUTE): return false
	var before: Dictionary = timer.snapshot()
	for count in [0,2]:
		var bad: Dictionary = c.interactions.transfer(owner,_transfer_request(last,rejected.container,count),last.revision)
		h.check("reject invalid quantity "+str(count),false,bad.ok)
	h.check("failed and zero leave original clocks",before,timer.snapshot())
	if not _hold(rejected,early,"early",false): return false
	_release(rejected)
	if not _lease(pile): return false
	var deposit := _transfer_request(last,pile.container,1)
	var moved: Dictionary = c.interactions.transfer(owner,deposit,last.revision)
	h.check("minute 45 committed",true,moved.ok)
	h.check("original placement and new deadline",[zero,zero+105*MINUTE],[c.world.piles.records[pile.id].dropped_at_ms,timer.deadline(pile.id)])
	h.check("no displacement residue",3,timer._heap.size())
	if not _until(zero+60*MINUTE): return false
	h.check("minute 60 renewal survives, failed and neighbour expire",true,a.collections._records(pile.container).size() == 3 and _absent(rejected) and _absent(neighbour))
	h.check("stale deposit refused",false,c.interactions.transfer(owner,deposit,last.revision).ok)
	_release(pile)
	if not _until(zero+105*MINUTE): return false
	h.check("minute 105 only C at unchanged pose",true,_read(first.id).is_empty() and _read(last.id).is_empty() and _read(protected.id) == protected and c.world.piles.records[pile.id] == pile)
	h.check("no repeated overdue wake",Calendar.MAX,timer.next_due())
	if not _hold(pile,protected,"quest",false): return false
	h.check("overlap still holds",true,_read(protected.id) == protected)
	if not _until(zero+120*MINUTE) or not _hold(pile,protected,"property",false): return false
	h.check("last release immediate",true,_absent(pile) and _read(protected.id).is_empty())
	if not _ok(): return false
	var renewal := _drop_item(entries("gold")[0],4)
	var coin: Dictionary = a.collections._records(renewal.container)[0]
	if not _hold(renewal,coin,"guard",true) or not _until(_now()+ms): return false
	if not _lease(renewal) or not _move_row(entries("dfu-item-248")[0],renewal.container).ok: return false
	if not _hold(renewal,coin,"guard",false): return false
	h.check("overdue survivor renewed by valid deposit",true,not _read(coin.id).is_empty() and timer.deadline(renewal.id) == _now()+ms)
	_release(renewal)
	if not _until(_now()+ms+1): return false
	h.check("overdue renewal actually ends",true,_absent(renewal))
	if not _ok() or not _delayed(): return false
	return await _legacy_dismissal()

## Controlled replacement exposing the original dismissal methods only.
class LegacyView:
	extends RefCounted
	var view: RefCounted
	var calls := []
	func active() -> bool: return view.active()
	func cancel_quantity() -> void:
		calls.append("cancel")
		view.cancel_quantity()
	func close() -> void:
		calls.append("close")
		view.close()

func _legacy_dismissal() -> bool:
	h.shell.windows.no_ui_pause = true
	var pile := _drop_item(entries("gold")[0])
	if pile.is_empty() or not h.shell.open_inventory().ok or not _lease(pile): return false
	inv.context.remote = c.interactions._lease.remote.duplicate(true)
	inv.context.world_access = c.interactions._lease.id
	await h.frames(3)
	if not await _gold_prompt(): return false
	var prior := LegacyView.new()
	prior.view = inv
	h.shell.inventory_view = prior
	var expired := _until(timer.deadline(pile.id))
	h.shell.inventory_view = inv
	h.shell.windows.no_ui_pause = false
	h.check("legacy replacement dismisses stale prompt and pane",true,expired and _absent(pile) and prior.calls == ["cancel","close"] and not inv.active() and inv.quantity_draft.is_empty() and not inv.context.has("remote"))
	return _ok()

func _delayed() -> bool:
	var pile := _drop_item(entries("gold")[0],3)
	var delayed := Delayed.new()
	delayed.world = c.world
	var access: RefCounted = c.interactions
	var prior: WeakRef = access._provider
	h.shell.interaction_targets.synchronize()
	access._provider = weakref(delayed)
	var passed := _pending_delivery(pile,delayed)
	access._provider = prior
	inv.close()
	h.shell.windows.no_ui_pause = false
	return passed

func _pending_delivery(pile: Dictionary, delayed: Delayed) -> bool:
	if not _lease(pile) or not _until(_now()+5*MINUTE): return false
	var row: Dictionary = entries("dfu-item-248")[0]
	var add := _transfer_request(row,pile.container,1)
	var pending: Dictionary = c.interactions.transfer(owner,add,row.revision)
	h.check("lost acknowledgement after real commitment",true,pending.get("committed",false) and not pending.ok and _read(row.id).custody.container == pile.container)
	var due := _now()+ms
	h.check("committed despite missing acknowledgement",due,timer.deadline(pile.id))
	if not _until(_now()+MINUTE): return false
	h.check("unaccepted followup repeats no mutation",false,c.interactions.transfer(owner,add,row.revision).ok)
	h.check("no second renewal",due,timer.deadline(pile.id))
	_release(pile)
	if not _until(due+1): return false
	h.check("unfinished delivery defers without stalling",true,not timer.capture_ready() and timer.next_due() == Calendar.MAX and _read(row.id).custody.container == pile.container)
	h.check("contested capture refused",false,a.persistence.native.capture(scope).ok)
	h.check("expired access refused",false,c.interactions.dropped_inventory(owner,pile.id).ok)
	delayed.acknowledge = true
	var accepted: Dictionary = c.interactions.transfer(owner,add,row.revision)
	h.check("retry only satisfies delivery then cleans immediately",true,accepted.ok and delayed.calls == 3 and _absent(pile) and timer.capture_ready() and c.interactions._moves.is_empty())
	h.check("late callback cannot repeat",false,c.interactions.transfer(owner,add,row.revision).ok)
	return _ok()

func _boundary() -> bool:
	var peer: String = "packs/"+Files.NEIGHBOR+"#site-0"
	var resolved: Dictionary = c.world.routes().resolve(peer,"gate-0","exit")
	var state: Dictionary = c.world._state
	var here: Dictionary = c.world.routes().resolve(state.location,state.traversal.doorway,"enter")
	h.check("distinct site in same map pixel",true,resolved.ok and here.ok and resolved.route.pixel == here.route.pixel and peer != state.location)
	if not _ok(): return false
	var pile := _drop_item(entries("gold")[0],3)
	if not _verify_pile(pile) or not _tampering(pile): return false
	h.shell.interaction_targets.synchronize()
	var piles: RefCounted = c.world.piles
	var live: Dictionary = piles.resident()
	h.check("one bound resident with reusable projection",true,live.has(pile.id) and is_same(live,piles.resident()) and piles.can_retire())
	var home: String = timer._clocks[pile.id].site
	timer._clocks[pile.id].site = peer
	h.check("foreign clock blocks retirement without losing placement",true,not piles.can_retire() and piles.records[pile.id]==pile and h.shell.interaction_targets.instances.has(pile.id))
	timer._clocks[pile.id].site = home
	h.check("corrected binding permits retirement",true,piles.can_retire())
	h.check("stale session cannot verify placement",false,c.placement.validate_ground_pile(c.world,scope+"-old",c.world._ticket,pile).ok)
	if not _ok(): return false
	var coins: Dictionary = a.collections._records(pile.container)[0]
	var take := _transfer_request(coins,pack,1)
	h.check("no direct WORLD withdrawal",false,a.collections.execute(c.world,take).ok)
	var due: int = timer.deadline(pile.id)
	if not _until(due-1): return false
	# A controlled missing binding at dispatch. Never replace a resident
	# WORLD or mutate state inside a calendar observer.
	var original: String = timer._clocks[pile.id].site
	timer._clocks[pile.id].site = peer
	var q: Dictionary = c.calendar.query()
	var ns: int = (q.fraction_scale-q.fraction+q.rate_units-1)/q.rate_units
	var interval: Dictionary = c.calendar_interval(h.shell,ns)
	var seen := []
	var observe := func(_outcome): seen.append([_now(),timer.accessible(pile.id),_read(coins.id).quantity])
	c.calendar.committed.connect(observe)
	var failed: Dictionary = c.calendar.ordinary(h.shell,interval)
	c.calendar.committed.disconnect(observe)
	h.observations.refusal = failed
	h.check("committed observer sees locked unmodified pile",[[due,false,3]],seen)
	h.check("foreign scope refuses before deletion",true,not failed.ok and c.calendar.pending() and _read(coins.id) == coins and not timer.capture_ready() and not a.persistence.native.capture(scope).ok)
	timer._clocks[pile.id].site = original
	if not _ok(): return false
	var recovered: Dictionary = c.calendar.scheduler.recover(h.shell,c.calendar.scheduler.ticket())
	h.observations.recovered = recovered
	h.check("exact recovery once",true,recovered.ok and not c.calendar.pending() and _now() == due and _absent(pile) and c.calendar.ordinary(h.shell,interval).ok)
	if not _ok(): return false
	# Controlled MAGIC selection. ITEM creates real temporary ammunition and
	# schedules its independent intrinsic expiry at the same millisecond.
	var model: Dictionary = c.object_spells.model("create-item")
	var choice: Dictionary = a.definitions.query("magic.objects","profiles","create-arrows")
	if not model.ok or not choice.ok or not c.object_spells._choice.is_empty(): return false
	var token := {"session":scope,"actor":actor}
	c.object_spells._choice = {"token":token,"kind":"create-item","effect":"create-item","model":model.value}
	var made: Dictionary = a.utility.create(c.object_spells,token,choice.record.value.value,ms,{"selection":"create-arrows"})
	c.object_spells._choice = {}
	h.observations.summoned = made
	if not made.ok: return false
	var arrows := _read(made.item)
	var mixed := _drop_item(arrows,arrows.quantity)
	if mixed.is_empty() or not h.shell.open_inventory().ok or not _lease(mixed): return false
	if not _move_row(entries("gold")[0],mixed.container).ok: return false
	_release(mixed)
	inv.close()
	var next: Dictionary = c.timed_effects.calendar_next_due({"endpoint":made.expiry,"reason":"eligible-simulation"})
	h.check("intrinsic expiry first",true,str(next.get("occurrence","")).begins_with("object-") and next.timestamp == timer.deadline(mixed.id))
	if not _ok() or not _until(made.expiry): return false
	h.check("both owners finished once",true,_read(made.item).is_empty() and _absent(mixed) and timer.next_due() == Calendar.MAX and a.utility._expiry.is_empty())
	return _ok()
