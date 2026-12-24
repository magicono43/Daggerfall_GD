extends RefCounted
## Focused visit fixture. Only the initial lethal CHAR write and view origin
## are controlled. Uses actual MOVE rays, Grab, custody and owner requests.
const Custody = preload("res://scripts/item/visit_custody.gd")
var prior := {}
var note := {}
var subject := ""
var remains := {}
var carried := {}
var depleted := {}
var abandoned := {}
var outdoors := {}
var changed := ""
var actor := ""
var inventory := {}
var equipment := {}
var sources := {}
var treasure := {}
var keep := false
var random_before := {}
var reservation := {}
var possession_before := {}

func setup(h) -> bool:
	var c: RefCounted = h.core
	var scope: String = c.snapshot().session
	var w: RefCounted = c.world
	prior = w._state.visit.duplicate(true)
	actor = c.player_actor
	inventory = c.interactions._context.inventory.duplicate(true)
	sources = w.population.state.sources.duplicate(true)
	treasure = w.treasure.records.duplicate(true)
	h.check("controlled mixed pile decision per item",["retire","keep","requires-owner","requires-owner"],[
		Custody.disposition({},false,true,false,false),
		Custody.disposition({},false,true,true,false),
		Custody.disposition({},true,true,true,true),
		Custody.disposition({"state":{"quest":true}},true,true,true,false)])
	var ready: Dictionary = c.automap.ensure()
	h.check("live map before visit fixture",true,ready.ok)
	if not ready.ok: return false
	var m: Dictionary = c.automap.memory.current()
	if m.discovery.is_empty():
		var pose: Dictionary = c.placement.automap_context(scope,w._ticket)
		if pose.ok: c.automap.scan(h.shell.view.automap_context(scope),pose.excluded)
	h.check("actual cave disclosure",true,not m.discovery.is_empty())
	if m.discovery.is_empty(): return false
	var segment: String = m.discovery.keys()[0]
	var s: Dictionary = c.automap._index.segments[segment]
	var saved: Dictionary = c.automap.edit_note(scope,{"segment":segment,"compatibility":s.compatibility,"anchor":s.points[0],"visit":prior.id,"layout":w._state.layout}.merged(c.automap.selection_context()),"Visit note")
	h.check("current segment note",true,saved.ok)
	if not saved.ok: return false
	note = m.notes[saved.id].duplicate(true)
	for source: Dictionary in sources.values():
		if source.archetype == "dungeon-thief" and source.status == "assigned":
			subject = source.actor
			break
	h.check("armed authored Thief",true,not subject.is_empty())
	if subject.is_empty(): return false
	if not lethal(h,subject): return false
	await h.frames(4)
	remains = c.corpses.projection(scope,subject)
	h.check("actual corpse created",true,remains.get("ready",false))
	if not remains.get("ready",false): return false
	h.shell.interaction_targets.synchronize()
	await h.frames(2)
	var weapons: Array = c.items.collections._records(remains.container).filter(func(row): return row.kind == "weapon")
	h.check("real weapon in corpse",true,not weapons.is_empty())
	if weapons.is_empty(): return false
	carried = weapons[0].id.duplicate(true)
	if not await _take(h,remains.corpse,weapons[0]): return false
	for r: Dictionary in treasure.values():
		if r.status != "assigned": continue
		var rows: Array = c.items.collections._records(r.container)
		if rows.size() == 1 and rows[0].kind == "money":
			depleted = r
			if not await _take(h,r.id,rows[0]): return false
			break
	h.check("real coin pile depleted",true,not depleted.is_empty() and c.items.collections._records(depleted.container).is_empty())
	if depleted.is_empty(): return false
	abandoned = _drop(h,"dungeon")
	if abandoned.is_empty(): return false
	_protected_custody(h)
	var opened := await open_door(h)
	equipment = c.items.equipment._actors[actor].items.duplicate(true)
	h.observations.visit_setup = {"visit":prior.id,"thief":subject,"corpse":remains.corpse,"carried":carried,"treasure":depleted.id,"drop":abandoned.id,"door":changed,"note":note.id}
	return opened

func lethal(h, id: String) -> bool:
	var c: RefCounted = h.core
	var lab := preload("res://tests/magic_casting_cases.gd").Laboratory.new()
	lab.core = weakref(c)
	var bound: Dictionary = c._validate_vital_bindings([{"role":"controlled-population-setup","owner":"CHAR","lifetime":"session","ready":true,"provider":lab,"vital_intake":"casting-laboratory"}])
	h.check("controlled CHAR vital prerequisite",true,bound.ok)
	if not bound.ok: return false
	c._vital_bindings.merge(bound.bindings,true)
	var death: Dictionary = lab.set_pool(id,"health",0)
	for key in bound.bindings: c._vital_bindings.erase(key)
	h.check("controlled lethal state",true,death.ok)
	return death.ok

func open_door(h) -> bool:
	var loc: Node = h.core.placement.assembly.mechanism_owner()
	for state: Dictionary in loc._states.values():
		if not state.ordinary or state.open or state.lock != 0: continue
		if not _activate(h,state.id,state.node.global_transform*state.centre): continue
		changed = state.key
		# Include the tick where LOC commits the endpoint after 1.5 s.
		for frame in ceili(float(loc.profile.duration)*Engine.physics_ticks_per_second)+8:
			if state.motion.is_empty(): break
			await h.frames(1)
		h.observations.visit_motion = state.motion.duplicate(true)
		break
	var opened: bool = not changed.is_empty() and loc.snapshot().records[changed].open
	h.check("real unlocked door opened",true,opened)
	return opened

func _protected_custody(h) -> void:
	# Controlled claim inputs, for the synchronous read-only planning call.
	# No forged item or quest data reaches a transfer, publication or save.
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var current: Dictionary = a._possessions
	var key: String = a._id_key(abandoned.item)
	var test: Dictionary = current[key].duplicate(true)
	test.kind = "soul-container"
	test.profile = "ordinary-soul-container"
	var candidate := current.duplicate()
	candidate["controlled-claim"] = test
	a._possessions = candidate
	var mixed: Dictionary = a.visit_custody.plan(c.world.visit,{"actors":{}},false)
	test.state.quest = true
	var unsupported: Dictionary = a.visit_custody.plan(c.world.visit,{"actors":{}},true)
	a._possessions = current
	h.check("mixed drop retains supported utility only",true,mixed.ok and mixed.retire.has(key) and not mixed.retire.has("controlled-claim") and not mixed.targets.has(abandoned.id))
	h.check("required claim blocks whole disposition",false,unsupported.ok)
	h.check("claim refusal preserves source",true,c.world.piles.records[abandoned.id].container == abandoned.container and a.inspect(c.gates.session,abandoned.item).record == current[key])

func _activate(h, id: String, point: Vector3, row: Dictionary = {}, action := "", keep_view := false) -> bool:
	var c: RefCounted = h.core
	var v: RefCounted = h.shell.view
	var scope: String = c.snapshot().session
	var eye: Vector3 = v.committed_eye
	var facing: Dictionary = v.capture_facing(scope)
	c.interactions.select_mode("grab")
	var success := false
	for j in 8:
		var arm := Vector3(0,0.52,0.84).rotated(Vector3.UP,j*TAU/8)
		var d := -arm.normalized()
		v.place_origin(point+arm)
		v.place_facing(scope,{"version":1,"yaw":rad_to_deg(atan2(d.x,-d.z)),"pitch":-rad_to_deg(asin(d.y))})
		var t: Dictionary = c.interactions.target().get("target",{})
		if t.get("id") != id or not c.interactions._current(t): continue
		var outcome: Dictionary = c.interactions.activate()
		success = outcome.get("ok",false) and outcome.kind != "blocked"
		if success and keep_view: return true # The interactive caller restores both eye and facing after closing.
		if not row.is_empty():
			var ui: RefCounted = h.shell.inventory_view
			success = success and ui.active()
			h.check("actual Grab on "+id,true,success)
			if success:
				h.shell.render()
				v.place_origin(point+arm)
				if not action.is_empty(): ui.set_mode(action)
				var result: Dictionary = ui.activate(ui._capture(row,ui.context.remote),int(row.quantity))
				if not result.ok: h.observations.visit_transfer = str(result)
				h.check("actual transfer from "+id,true,result.ok)
				success = result.ok
				if not ui.feedback.is_empty(): ui.dismiss_feedback()
				ui.close()
		break
	v.place_origin(eye)
	v.place_facing(scope,facing)
	return success

func _take(h, id: String, row: Dictionary, action := "") -> bool:
	var target: Area3D = h.shell.interaction_targets.instances.get(id)
	var opened: bool = target != null and _activate(h,id,target.global_position,row,action)
	h.check("actual item retrieved from "+id,true,opened)
	if not opened: return false
	h.shell.render()
	await h.frames(3)
	return true

func _drop(h, kind: String) -> Dictionary:
	var c: RefCounted = h.core
	var rows: Array = c.items.collections._records(inventory).filter(func(r): return r.id != carried and r.quantity == 1 and not r.state.equipped and c.items.ordinary_encounter_record(r))
	h.check("available ordinary "+kind+" gear",true,not rows.is_empty())
	if rows.is_empty(): return {}
	var item: Dictionary = rows[0]
	var result: Dictionary = c.world.piles.drop(c.provider,{"session":c.snapshot().session,"context":actor,"request":"visit-"+kind+"-drop","id":item.id,"quantity":1},item.revision)
	h.check("owner drop "+kind,true,result.has("pile"))
	if not result.has("pile"): return {}
	return {"id":result.pile.id,"container":result.pile.container,"item":item.id.duplicate(true)}

func _player(h) -> void:
	var c: RefCounted = h.core
	h.check("persistent player and inventory",[actor,inventory,equipment],[c.player_actor,c.interactions._context.inventory,c.items.equipment._actors[actor].items])
	h.check("one carried former corpse weapon",1,c.items.collections._records(inventory).filter(func(r): return r.id == carried).size())

func check_outside(h) -> void:
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	_player(h)
	h.check("same visit due",[prior.id,true],[w._state.visit.id,w._state.visit.reset_due_after_departure])
	h.check("pending real corpse custody",remains.container,w.visit.dormant.get("actors",{}).get(subject,{}).get("container"))
	h.check("no live indoor enemies or deaths",[0,0],[c.enemies._residents.size(),c.corpses._deaths.size()])
	h.check("pending source and pile obligations",true,sources == w.population.state.sources and treasure == w.treasure.records and c.items.collections._records(depleted.container).is_empty() and w.piles.records.has(abandoned.id))
	var map: Dictionary = c.automap.memory.dungeon(w._state.location,w._state.traversal.dungeon)
	h.check("dormant note without live map or highlights",[{},note,{},{}],[c.automap.memory.state.active,map.notes.get(note.id),map.highlights,map.entrance])
	var native: RefCounted = c.placement.assembly.mechanism_native_owner()
	h.check("departed door pending",true,native._departed.get("records",{}).get(changed,{}).get("open"))
	var context: Dictionary = w._state.duplicate(true)
	context["dormant"] = w.visit.dormant.duplicate(true)
	h.check("actual dormant owner records",true,w.visit.validate(context).ok)
	context.dormant.actors[subject].container = context.dormant.actors[subject].inventory
	h.check("duplicate dormant custody is rejected",false,w.visit.validate(context).ok)
	if outdoors.is_empty():
		outdoors = _drop(h,"exterior")
		if not outdoors.is_empty():
			h.check("outdoor timestamp",true,w.piles.records[outdoors.id].has("dropped_at_ms"))
			outdoors.clock = c.items.outdoor.snapshot().get(outdoors.id,{})
			h.check("outdoor clock linked",outdoors.container,outdoors.clock.get("container"))

func before_retry(h) -> void:
	var c: RefCounted = h.core
	# Controlled progression input only. This scenario does not capture a
	# fabricated level or claim the level-up UI or awarding path.
	var p: Dictionary = c.actors._actors[actor].record.progression
	p.actual_level = 2
	p.earned_target = 2
	h.check("change resolved policy before new visit",true,c.world.population.apply_settings({"npc/alternate_random_enemy_selection":true}))
	random_before = c.randomness.snapshot().sources
	possession_before = c.items._possessions.duplicate(true)

func check_retry(h) -> bool:
	var c: RefCounted = h.core
	check_outside(h)
	var current: Dictionary = c.randomness.snapshot().sources
	for purpose: String in ["npc-generation","npc-population","loot"]:
		h.check("failed preparation kept "+purpose,random_before[purpose],current[purpose])
	h.check("failed preparation kept exact possessions",true,c.items._possessions == possession_before)
	var held: bool = c.world.visit.reserving()
	h.check("partial assignments held",true,held)
	if not held: return false
	reservation = c.world.visit._reserved.duplicate(true)
	h.check("all unfinished assignment decisions",sources.size()+treasure.size(),reservation.decisions.size())
	var token: int = c.gates.acquire("fixture-visit-capture",c.gates.session,["simulation","input"])
	var blocked: Dictionary = c.world.capture_records(c.provider,c.gates.session)
	c.gates.release(token,"fixture-visit-capture")
	h.check("unresolved return blocks native capture","Finish the crossing before saving.",blocked.get("reason"))
	return true

func check_return(h) -> void:
	if outdoors.has("clock"):
		h.check("return retains original deposit",outdoors.clock,h.core.items.outdoor.snapshot().get(outdoors.id))
	var c: RefCounted = h.core
	var w: RefCounted = c.world
	_player(h)
	h.check("fresh visit once",true,w._state.visit.id != prior.id and not w._state.visit.reset_due_after_departure and w.visit.dormant.is_empty())
	var active: Dictionary = w.population.state.sources
	if not reservation.is_empty():
		h.check("level and alternate selection at return",[2,true,true],[w.population.state.context.level,active.values().all(func(r): return r.profile == "" or r.slot_index == -1),c.enemies._residents.values().all(func(r): return r.player_level == 2)])
		h.check("reserved selection and presence",true,active.values().all(func(r): return reservation.decisions[r.id].slice(0,3) == [r.archetype,r.slot_index,r.status]))
		h.check("reserved appearance",true,w.treasure.records.values().all(func(r): return reservation.appearances[r.id] == r.appearance))
		h.check("unfinished work released",false,w.visit.reserving())
		for purpose: String in ["npc-generation","npc-population","loot"]:
			h.check("successful return advanced "+purpose,true,c.randomness.snapshot().sources[purpose].logical_count > random_before[purpose].logical_count)
	h.check("all authored slots refreshed",true,active.size() == sources.size() and active.values().all(func(r): return r.status != "assigned" or r.actor != sources[r.id].actor))
	h.check("depleted pile refreshed",true,w.treasure.records.size() == treasure.size() and w.treasure.records[depleted.id].container != depleted.container)
	var route: Dictionary = w.routes().resolve(w._state.location,w._state.traversal.doorway,"exit")
	keep = route.route.retention.keep_abandoned_drops
	h.check("retention controls actual dungeon drop",[keep,keep],[w.piles.records.has(abandoned.id),c.items.inspect(c.snapshot().session,abandoned.item).ok])
	if not outdoors.is_empty(): h.check("outdoor drop independent",true,w.piles.records.has(outdoors.id) and c.items.inspect(c.snapshot().session,outdoors.item).ok)
	var old: Array = [depleted.container,remains.container]
	h.check("prior corpse and source containers released",true,c.items.collections._containers.values().all(func(r): return r.id not in old))
	var map: Dictionary = c.automap.ensure()
	h.check("returned map ready",true,map.ok)
	if map.ok:
		var m: Dictionary = c.automap.memory.current()
		h.check("compatible note and fresh entrance",[note,w._state.visit.id,true],[m.notes.get(note.id),m.visit,not m.entrance.is_empty()])
	var assembly: Node = c.placement.assembly
	h.check("changed door fresh and dormant state released",[false,{}],[assembly.mechanism_owner().snapshot().records[changed].open,assembly.mechanism_native_owner()._departed])
	h.observations.visit_return = {"visit":w._state.visit.id,"old_drop_retained":keep,"outdoor_drop":outdoors.get("id"),"refreshed":active.size()}
