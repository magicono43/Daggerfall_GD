extends RefCounted
const Loc = preload("res://scripts/loc/location_assembly.gd")
const HOST := "packs/ph#exterior"
const CRYPT := "packs/classic#place-04131"
const NEAR := "packs/classic#place-04311"
const LARGE := "packs/classic#place-04467"
const ORSINIUM := "packs/classic#place-08437"

const Mods = preload("res://tests/ph_crossing_mods.gd")

static func install(h) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/Gates")
	var occurrence := "placement-00006/record-00165"
	var installed := {NEAR:{"profile":"classic-dungeon-1","outside_distance":1.8,
		"actions":{occurrence:{"kind":24,"damage":5,"trigger":1},
			"placement-00006/record-00307":{"kind":9,"spell":7},
			"placement-00006/record-00138":{"kind":30,"flag":42,"when":{"flag":42,"set":false},"text":"How many keys open all six doors?","answers":["one","1"]}}}}
	var loose := {NEAR:{"outside_distance":2.25 if h.stage == "rdb-changed" else 2.0,
		"actions":{occurrence:{"damage":7}}}}
	if h.stage == "rdb-mod":
		installed[LARGE] = {"actions":{"placement-00009/record-00317":{"kind":8,"motion_axis":{"raw":10,"use":2}}}}
		loose[LARGE] = {"actions":{"placement-00009/record-00317":{"motion_axis":{"raw":10,"use":4}}}}
		installed[ORSINIUM] = {"actions":{"placement-00001/record-00062":{"kind":29,"trigger":2,"text":"The door is barred."}}}
	if not Mods._put(root.path_join("rules.json"),_patch(installed)): return false
	if not Mods._put(root.path_join("mod.json"),{"manifest_version":1,"id":"gates","version":"1.0.0",
			"name":"Gates","capabilities":["data.dungeon-crossing-v1"],"content":["rules.json"]}): return false
	if not Mods._put(mods.root.path_join("Overrides/entrance.json"),_patch(loose)): return false
	return Mods._enable(mods,"gates")

static func _patch(sites: Dictionary) -> Dictionary:
	return Mods.envelope(Mods.DOMAIN,"packs/ph","patch",[{"id":"entrance","value":{"dungeon_rules":{"sites":sites}}}])

func inputs(h) -> void:
	_action_contracts(h)
	if not h.result().ok: return
	var loc: Node = h.core.world._assembly()
	var registry: RefCounted = loc.registry
	h.observations.examples = {}
	for mapping in [[52,"classic-spell-048","transfer-health"],[66,"classic-spell-061","paralysis"]]:
		var spell: Dictionary = registry.point_query("magic.definitions",{"op":"classic","legacy":mapping[0]})
		h.check("classic creature spell "+str(mapping[0]),true,spell.ok)
		if not spell.ok: return
		h.check("spell ID "+str(mapping[0]),mapping[1],spell.id)
		h.check("resolved effect "+str(mapping[0]),mapping[2],spell.spell.effects[0].effect)
	for pair in [["zombie","disease-zombie-hit",2],["mummy","disease-mummy-hit",5],["spider","spider-touch-hit",100],["giant-scorpion","spider-touch-hit",100],["nymph","fatigue-leech-hit",100],["lamia","fatigue-leech-hit",100]]:
		var profile: Dictionary = registry.query("combat.physical","profiles","dungeon-"+pair[0])
		var phase: Dictionary = registry.query("combat.physical","profiles",pair[1])
		h.check("creature contact "+pair[0],pair[1],profile.get("record",{}).get("value",{}).get("strike"))
		h.check("contact frequency "+pair[0],pair[2],phase.get("record",{}).get("value",{}).get("frequency",{}).get("chance"))
	var coatings: Dictionary = registry.query("npc.archetypes","catalog","starting-weapon-coatings").record.value.loadouts
	h.check("Assassin weapon policy","assassin-weapon-poison",coatings.get("dungeon-assassin-loadout"))
	h.check("Assassin poison chance",60,registry.query("npc.archetypes","catalog","assassin-weapon-poison").record.value.chance)
	h.check("Orc Sergeant equipment",["dungeon-variant-1"],registry.query("npc.archetypes","catalog","dungeon-orc-sergeant-loadout").record.value.entries[0].variants)
	h.check("both Seducer spells",["classic-spell-048","classic-spell-062"],registry.query("npc.archetypes","catalog","dungeon-daedra-seducer").record.value.spells.entries)
	if not h.result().ok: return
	for probe in [[CRYPT,5,1],[NEAR,8,2],[LARGE,14,1]]:
		var site: String = probe[0]
		var t := Time.get_ticks_usec()
		var doors: Dictionary = registry.point_query("world.arrivals",{"layout":site,"side":"dungeon"})
		h.observations.examples[site] = {"routes":doors,"gates_usec":Time.get_ticks_usec()-t}
		h.check("published gates "+site,probe[2],doors.get("routes",[]).size())
		if not h.result().ok: return
		var entrance: Dictionary = doors.routes[0].entrance
		var area: Dictionary = registry.point_query("world.arrivals",{"op":"area","host":HOST,"id":site+"/"+entrance.placement})
		h.check("paired exterior "+site,true,area.ok and area.dungeon.connected and area.portals.has(entrance))
		t = Time.get_ticks_usec()
		var input: Dictionary = loc.layouts.location_inputs(registry,site)
		var row: Dictionary = h.observations.examples[site]
		row.derive_usec = Time.get_ticks_usec()-t
		if not input.ok: row.issue = input
		h.check("generated "+site,true,input.ok and input.data.has("classic_dungeon"))
		if not h.result().ok: return
		if h.stage == "rdb-mod":
			h.check("installed encounter "+site,"classic-dungeon-1" if site == NEAR else "classic-dungeon-"+str(int(doors.type)),doors.rules.profile)
			h.check("loose offset "+site,2.0 if site == NEAR else 1.5,doors.routes[0].outside_distance)
			h.check("effective actor mappings "+site,true,input.data.population.sources.any(func(s: Dictionary):
				return s.selection.kind == "profile" and s.selection.id == doors.rules.profile))
		row.context = input.data.context
		row.placements = input.data.dungeon.placements
		row.selected = input.data.classic_dungeon.secrets.size()
		row.program = input.data.classic_dungeon.program
		if site == LARGE and h.stage == "rdb-mod":
			var key := "placement-00009/record-00317"
			var corrected: Array = input.data.classic_dungeon.secrets.filter(func(s: Dictionary): return s.key == key)
			h.check("actual source model still guarded",true,corrected.size() == 1 and corrected[0].has("motion"))
			if not h.result().ok: return
			h.check("original axis retained",10,row.program[key].axis)
			h.check("loose motion wins",[0,-1,0],corrected[0].motion.axis)
			h.check("replacement no longer waits",false,row.program[key].has("reference"))
			h.check("original amount",true,is_equal_approx(496.0*TAU/2048.0,corrected[0].motion.amount))
			# Exercise the actual reconstructed source rather than the
			# pre-link byte shape kept in the axis diagnostics.
			var placement: Dictionary = row.placements.filter(func(p: Dictionary): return p.id == key.get_slice("/",0))[0]
			var block: Dictionary = loc.layouts.decode_block(registry,placement.block)
			var record: Dictionary = block.definition.records.filter(func(r: Dictionary): return r.id == key.get_slice("/",1))[0]
			var decoded: Dictionary = loc.layouts.classic.decode_model(int(record.model_id))
			h.check("independent model read",true,decoded.ok)
			if not decoded.ok: return
			var resource: Dictionary = decoded.value.projection().provenance
			const Plan = preload("res://scripts/data/mechanism_plan.gd")
			h.check("rebuilt source and geometry match","",Plan.binding_reason(corrected[0],record,"",resource))
			var stale: Dictionary = corrected[0].duplicate(true)
			stale.motion_axis.use = 2
			h.check("changed resolution rejected",false,Plan.binding_reason(stale,record,"",resource).is_empty())
			h.check("changed geometry rejected",false,Plan.binding_reason(corrected[0],record,"",{"sha256":"0".repeat(64)}).is_empty())
		if site == NEAR:
			_contact_rules(h,loc,doors.rules,input.data.classic_dungeon.secrets)
			if not h.result().ok: return
			h.check("source teleporter",14,row.program.get("placement-00003/record-00057",{}).get("kind"))
			h.check("linked flat control",12 if h.stage == "rdb-mod" else 30,row.program.get("placement-00006/record-00138",{}).get("kind"))
			h.check("walking health trap",24,row.program.get("placement-00006/record-00165",{}).get("kind"))
			h.check("walking magicka trap",28,row.program.get("placement-00006/record-00357",{}).get("kind"))
			h.check("original spell",9,row.program.get("placement-00006/record-00307",{}).get("kind"))
			var hurt: Dictionary = row.program.get("placement-00006/record-00165",{})
			h.check("retained trigger",1,hurt.get("trigger"))
			if h.stage == "rdb-mod":
				h.check("gated control",["one","1"],row.program.get("placement-00006/record-00138",{}).get("answers"))
			h.check("effective action parameters",{"kind":24.0,"damage":7.0,"trigger":1.0} if h.stage == "rdb-mod" else {},hurt.get("patch"))
			h.check("fixed species count",60,doors.rules.fixed.size())
			h.check("water population","classic-dungeon-19",doors.rules.underwater)
			for pair in [["0",6,"dungeon-mummy"],["0",8,"dungeon-spider"],["19",0,"dungeon-slaughterfish"]]:
				var read: Dictionary = registry.query("npc.archetypes","catalog","classic-dungeon-"+pair[0])
				h.check("original slot "+pair[0]+"-"+str(pair[1]),pair[2],read.record.value.candidates[pair[1]])
		row.enemies = input.data.population.sources.size()
		row.treasure = input.data.treasure.size()
		h.check("signed RDB grid "+site,probe[1],row.placements.size())
		h.check("all returns "+site,probe[2],input.data.arrivals.routes.size())
		h.check("encounter binding "+site,true,row.enemies > 0)
		input.data.arrivals.clear()
		t = Time.get_ticks_usec()
		var again: Dictionary = loc.layouts.location_inputs(registry,site)
		row.again_usec = Time.get_ticks_usec()-t
		h.check("detached "+site,true,again.ok and not again.data.arrivals.is_empty())
	var orc: Dictionary = loc.layouts.location_inputs(registry,ORSINIUM)
	h.check("Orsinium program",true,orc.ok)
	if orc.ok:
		var trace := {}
		for p: Dictionary in orc.data.dungeon.placements:
			var block: Dictionary = loc.layouts.decode_block(registry,p.block)
			for r: Dictionary in block.definition.records:
				if r.get("action",{}).get("kind",0) == 0: continue
				var key: String = p.id+"/"+r.id
				if orc.data.classic_dungeon.program.has(key): continue
				trace[key] = {"action":r.action,"trigger":r.get("flags",r.get("trigger_starting_lock")),
					"model":r.get("model_id"),"tag":r.get("model",{}).get("description"),"texture":r.get("texture"),"axis":r.get("action_axis_metadata")}
		h.observations.pending = trace
		h.observations.orsinium = orc.data.classic_dungeon.program
		if h.stage == "rdb-mod":
			var dialogue: Dictionary = h.observations.orsinium["placement-00001/record-00062"]
			h.check("explicit dialogue override","The door is barred.",dialogue.patch.get("text"))
			h.check("dialogue trigger",2,dialogue.trigger)
			h.check("explicit message replaces silent default",false,dialogue.has("reference"))
	h.check("cemetery enemies",16,h.observations.examples[CRYPT].enemies)
	h.check("cemetery loot",1,h.observations.examples[CRYPT].treasure)
	h.check("forged gate",false,registry.point_query("world.arrivals",{"site":NEAR,"doorway":"rdb-wrong"}).ok)

func _contact_rules(h, loc: Node, rules: Dictionary, secrets: Array) -> void:
	const Index = preload("res://scripts/data/dungeon_index.gd")
	const Motions = preload("res://scripts/data/classic_dungeon_actions.gd")
	var block := "packs/classic#block-1018"
	var source := "placement-00006/record-00154"
	var selected := secrets.filter(func(s: Dictionary): return s.key == source)
	h.check("qualified rotation",true,selected.size() == 1 and selected[0].sweep_contacts.size() == 1)
	if not h.result().ok: return
	h.check("only fixed frame admitted","placement-00006/record-00171",selected[0].sweep_contacts[0].key)
	var changed: Dictionary = rules.rotation_contacts.duplicate(true)
	var group: Dictionary = changed[block][0]
	group.peers[0].key = group.source.key
	h.check("self exclusion refused",false,Index._rotation_reason(changed).is_empty())
	h.check("per-block clear",[],Index.patch(rules,{"rotation_contacts":{block:[]}}).rotation_contacts[block])
	changed = rules.rotation_contacts.duplicate(true)
	changed[block][0].peers[0].resource_sha256 = "0".repeat(64)
	var records: Dictionary = loc.layouts.decode_block(loc.registry,block)
	var placement := {"block":block,"id":"test","grid":[0,0]}
	if not records.ok:
		h.check("source block available",true,false)
		return
	var checked := Motions.new().declarations(loc.layouts,[placement],{block:records},NEAR,{},changed)
	var guarded: Array = checked.get("secrets",[]).filter(func(s: Dictionary): return s.key == "test/record-00154")
	h.check("changed mesh keeps collision",true,checked.ok and guarded.size() == 1 and guarded[0].sweep_contacts.is_empty())

func _action_contracts(h) -> void:
	const Program = preload("res://scripts/data/dungeon_program.gd")
	const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
	var id := "placement-00001/record-00001"
	for bad: Dictionary in [{"kind":50},{"kind":30,"answers":["one"]},{"kind":24,"damage":256},{"kind":31,"flag":64},{"kind":12,"answers":[""]},{"kind":14,"spell":3},{"kind":30,"when":{"flag":64,"set":false}},{"kind":1,"motion_axis":{"raw":11,"use":7}}]:
		h.check("invalid action patch "+str(bad),false,Program.patch_reason({id:bad}).is_empty())
	var pose := {"frame":Frame.FRAME,"position":[0,0,0],"rotation":[0,0,0]}
	var question := {"id":"record-00001","transform":pose,"type":"flat","flags":2,"magnitude":0,"sound_index":6,
		"action":{"kind":12,"target":"record-00002"}}
	var flag := {"id":"record-00002","transform":pose,"type":"flat","flags":0,"magnitude":7,"sound_index":0,
		"action":{"kind":31,"target":""}}
	var placements := [{"id":"placement-00001","block":"test","grid":[0,0]}]
	var source := {"test":{"definition":{"records":[question,flag]}}}
	var built := Program.compile_program(null,null,placements,source,{},{})
	h.check("riddle successor declared",true,built.ok and built.program.size() == 2)
	if not built.ok or built.program.size() != 2: return
	h.check("classic aliases",["one","1"],built.program[id].answers)
	h.check("global index",7,built.program[built.program[id].link].flag)
	h.check("mismatched original kind",false,Program.compile_program(null,null,placements,source,{},{id:{"kind":11}}).ok)
	flag.action.target = question.id
	h.check("cycle cannot run",{},Program.compile_program(null,null,placements,source,{},{}).program)
	flag.erase("action")
	flag.unused_action = {"non_executing":true,"raw":{"kind":50,"target_address":128}}
	h.check("unknown target remains inert",{},Program.compile_program(null,null,placements,source,{},{}).program)
	h.check("unknown envelope preserved",128,flag.unused_action.raw.target_address)
	question.action.target = "record-99999"
	h.check("missing required target",false,Program.compile_program(null,null,placements,source,{},{}).ok)
	var raw := {"kind":8,"axis":13,"magnitude":392,"target_address":0,"duration":24}
	var resolved := raw.merged({"target":"","link_required":false,"link_classification":"absent"})
	var trp := {"action":resolved,"model":{"description":"TRP"},"action_axis_metadata":{"raw":raw.duplicate()}}
	const Motion = preload("res://scripts/data/mechanism_actions.gd")
	h.check("DFU trapdoor axis",1,Motion.resolved_motion(trp,{}).axis)
	h.check("DFU trapdoor angle",400,Motion.resolved_motion(trp,{}).magnitude)
	h.check("unchanged classic amount",392,trp.action.magnitude)
	h.check("explicit axis substitution",4,Motion.resolved_motion(trp,{"raw":13,"use":4}).axis)
	h.check("changed axis guard",{},Motion.resolved_motion(trp,{"raw":12,"use":4}))
	trp.action.target_address = 22
	h.check("changed source target guard",{},Motion.resolved_motion(trp,{}))
	var maps := preload("res://scripts/loc/automap_memory.gd").new()
	var context := {"site":NEAR,"layout":NEAR,"visit":"visit-1"}
	var retention := {"discovery_carryover":true,"highlight_carryover":true,"unlimited":true}
	h.check("active route scope",true,maps.visit("player",context,retention).ok)
	var digest := "a".repeat(64)
	var endpoint := {"segment":"segment-"+digest,"compatibility":digest,"anchor":[0,0,0]}
	var contact := {"status":"committed","authored_route":"gate-1","visit":"visit-1","route_compatibility":digest,
		"source":endpoint,"destination":endpoint.merged({"segment":"segment-"+"b".repeat(64)},true)}
	h.check("portal learned",true,maps.learned_route(contact).ok)
	contact.destination.segment = "segment-"+"c".repeat(64)
	h.check("updated support learned",true,maps.learned_route(contact).ok)
	h.check("one connection per authored portal",1,maps.current().routes.size())
	maps.discover(endpoint.segment,digest)
	h.check("hidden destination",[],maps.routes({"gate-1":digest}))
	maps.discover(contact.destination.segment,digest)
	h.check("current support disclosed",1,maps.routes({"gate-1":digest}).size())

func _moving_contacts(h) -> void:
	const Program = preload("res://scripts/data/dungeon_program.gd")
	const Frame = preload("res://scripts/data/layout_geometry_frame.gd")
	const Placement = preload("res://scripts/move/placement_authority.gd")
	const Actions = preload("res://scripts/loc/dungeon_actions.gd")
	var record := {"id":"record-00001","type":"flat","flags":3,"magnitude":60,
		"transform":{"frame":Frame.FRAME,"position":[0,0,0],"rotation":[0,0,0]},
		"action":{"kind":3,"target":""}}
	var key := "placement-00001/record-00001"
	var placed := [{"id":"placement-00001","block":"test","grid":[0,0]}]
	var built := Program.compile_program(null,null,placed,{"test":{"definition":{"records":[record]}}},{},{})
	h.check("moving contact compiled",true,built.ok and built.program.has(key))
	if not h.result().ok: return
	var shifted := Node3D.new()
	h.host.add_child(shifted)
	shifted.position = Vector3(60,3,20)
	var owner := preload("res://scripts/loc/mechanisms.gd").new()
	shifted.add_child(owner)
	owner.program = built.program
	owner.ticket = {"request":{"layout":"test"}}
	var runtime := Actions.new(owner)
	var ready := runtime.prepare({key:{"record":record,"identity":{},"transform":Transform3D.IDENTITY}})
	h.check("moving contact prepared",true,ready.ok)
	if ready.ok:
		var flat: Dictionary = runtime._flats[key]
		var start := AABB(shifted.global_position,Vector3.ONE)
		var end := AABB(start.position+Vector3(12,0,0),Vector3.ONE)
		h.check("flat indexed at far end",[key],runtime._cells.get(Vector3i(3,0,0),[]))
		h.check("contact at shifted start",true,Placement.flat_contact(flat,start))
		h.check("empty path cannot trigger",false,Placement.flat_contact(flat,end))
		runtime.restore({"delay":{},"freeze":0.0,"facts":{key:1}})
		h.check("restored far end can trigger",true,Placement.flat_contact(flat,end))
		h.check("old position no longer triggers",false,Placement.flat_contact(flat,start))
	shifted.free()
	var box := AABB(Vector3(9,-1,-1),Vector3(2,2,2))
	var state := {"motion_definition":{"family":"rotation","axis":[0,1,0]}}
	var arc := Actions.model_extent(box,Transform3D.IDENTITY,state)
	h.check("swept rotation includes side contact",true,arc.has_point(Vector3(0,0,10)))
	state.motion_definition = {"family":"translation","axis":[1,0,0],"amount":12}
	state.base = Transform3D.IDENTITY
	var rotated := Transform3D(Basis(Vector3.UP,PI/2),Vector3.ZERO)
	var travel := Actions.model_extent(rotated*box,rotated,state)
	h.check("block rotates travel axis",true,travel.has_point(Vector3(0,0,-22)))

# Use the actual source sweep primitives to identify scenery intersecting
# a rotating panel. This never moves a body or changes its collisions.
func _rotation_contacts(worker, ticket: Dictionary, bindings: Dictionary, key: String) -> Dictionary:
	const Hash = preload("res://scripts/data/variant_resolution.gd")
	var m: Node = worker.mechanism_owner(ticket)
	var s: Dictionary = m._states[key]
	var space: PhysicsDirectSpaceState3D = worker.placement_space(ticket)
	var q := PhysicsShapeQueryParameters3D.new()
	q.collision_mask = 1
	q.exclude = [s.body.get_rid()]
	q.margin = 0.0001
	var touched := {}
	for step in 91:
		var pose: Transform3D = s.node.get_parent().global_transform*m._pose(s,float(step)/90)
		for primitive: Dictionary in m.motion_provider.query_shapes[key]:
			q.shape = primitive.shape
			q.transform = pose*primitive.transform
			for hit: Dictionary in space.intersect_shape(q,128):
				if hit.collider is StaticBody3D:
					var peer: String = worker._hit_record(hit.collider,hit.shape)
					if not touched.has(peer): touched[peer] = [step,step]
					touched[peer][1] = step
	var facts := {}
	for id: String in [key]+touched.keys():
		if not bindings.has(id): continue
		var b: Dictionary = bindings[id]
		facts[id] = {"model":b.record.get("model_id"),"name":b.record.get("model",{}).get("description"),
			"bounds":b.bounds,"pose":b.transform,"source":Hash.digest(b.record),"resource":b.geometry_provenance.sha256,
			"contact":touched.get(id,[]),"action":b.record.get("action",{})}
	return facts

func geometry(h) -> void:
	_moving_contacts(h)
	if not h.result().ok: return
	var loc: Node = h.core.world._assembly()
	var before: Dictionary = h.core.world.presence(h.core.gates.session)
	h.observations.scenes = {}
	for site in [CRYPT,NEAR,LARGE,ORSINIUM]:
		var routes: Dictionary = loc.registry.point_query("world.arrivals",{"layout":site,"side":"dungeon"})
		h.check("published "+site,true,routes.ok and not routes.routes.is_empty())
		if not h.result().ok: return
		if site == ORSINIUM:
			var corrected: Dictionary = loc.layouts.location_inputs(loc.registry,site)
			if not corrected.ok: h.observations.orsinium = corrected
			h.check("Orsinium grid prepared",true,corrected.ok)
			if not corrected.ok: return
			var cap: Dictionary = corrected.data.dungeon.placements[13]
			h.check("original Orsinium border",[-1,-1],cap.get("source_grid"))
			h.check("corrected Orsinium border",[-1,-2],cap.grid)
		var route: Dictionary = routes.routes.back()
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		loc.add_child(viewport)
		var worker := Loc.new()
		worker.core = h.core
		worker.layouts = loc.layouts
		worker.registry = loc.registry
		worker.geography = loc.geography
		worker.variants = loc.variants
		worker.presentation = loc.presentation
		viewport.add_child(worker)
		var request := {"id":"remote-dungeon","requester":"world-area","session":h.core.gates.session,
			"core_ticket":{},"content_ticket":loc.registry.content_ticket(),"preparation":"world-arrival-v1",
			"layout":site,"arrival":{"kind":"doorway","route":route.arrival,"doorway":route.doorway}}
		var read: Dictionary = worker.begin(request)
		var ticket: Dictionary = read.get("ticket",{})
		while read.get("kind") == "staging": read = worker.step(ticket)
		if read.get("kind") == "staged": read = await worker.finish(ticket)
		var live: bool = read.ok and worker.registered(ticket)
		var row := {"status":read.get("kind"),"reason":read.get("reason"),"cost":worker.measurements.duplicate(true)}
		h.observations.scenes[site] = row
		h.check("registered dungeon "+site,true,live and worker.traversal_binding(ticket,route.doorway).ok and worker.marker_candidate(ticket,route.arrival).get("binding_ready",false))
		if live:
			row.doors = read.operating_door_bindings.size()
			row.suppressed = read.suppressed
			h.check("all retained doors operate "+site,[],read.pending_door_bindings)
			row.actions = read.pending_action_bindings.size()
			row.reference = read.reference_actions
			h.check("known source actions classified "+site,0,row.actions)
			row.sealed = read.sealed_borders
			row.exits = read.traversal.doors.size()
			row.omitted = read.bindings.values().filter(func(b: Dictionary): return b.get("omitted") == "non-start-exit").size()
			if site == NEAR:
				h.check("no second 70300 exit in adjoining block",1,row.exits)
				h.check("omitted exit retained as source only",1,row.omitted)
				var key := "placement-00001/record-00001"
				var point := Vector3(-35.2,33.125,-1.525)
				var hit: Dictionary = worker.placement_space(ticket).intersect_ray(PhysicsRayQueryParameters3D.create(point,point+Vector3.BACK*2,1))
				h.check("unused border stays solid",true,row.sealed.has(key) and not hit.is_empty() and worker._hit_record(hit.collider,hit.shape) == key)
				h.check("usable internal door retained",true,read.operating_door_bindings.has("placement-00003/record-00019"))
				row.sweep = _rotation_contacts(worker,ticket,read.bindings,"placement-00006/record-00154")
				h.check("trapdoor in fixed frame",[0,90],row.sweep.get("placement-00006/record-00171",{}).get("contact",[]))
				h.check("only matching frame contact",["placement-00006/record-00171"],worker.mechanism_owner(ticket)._states["placement-00006/record-00154"].sweep_contacts)
			var index := preload("res://scripts/loc/automap_index.gd").new()
			row.map = index.prepare(worker.automap_sources(ticket))
			row.segments = index.segments.size()
			row.paths = worker.mechanism_owner(ticket).paths.duplicate(true)
			if site == ORSINIUM:
				var active: Node = worker.mechanism_owner(ticket)
				h.check("Orsinium reference defaults",10,row.reference.size())
				h.check("no dialogue delegate",4,row.reference.values().count("dialogue-without-handler"))
				h.check("no lock component",2,row.reference.values().count("missing-lock-component"))
				h.check("no invented axes",4,row.reference.values().count("zero-motion-vector"))
				h.check("linked lever retained","placement-00003/record-00110",active.program.get("placement-00003/record-00048",{}).get("link"))
				h.check("pressure control retained","placement-00003/record-00238",active.program.get("placement-00003/record-00154",{}).get("link"))
				h.check("lever duration",4.5,active.program.get("placement-00003/record-00110",{}).get("wait"))
				h.check("axis diagnostics retained",4,read.pending_action_axis_bindings.size())
				for id: String in ["placement-00003/record-00075","placement-00003/record-00163"]:
					h.check("hidden leaf "+id,true,active.program.get(id,{}).get("special",false) and not active._states[id].ordinary and not active._targetable(active._states[id]))
			if site == LARGE:
				h.check("direct linked door",["placement-00007/record-00170","placement-00007/record-00189"],row.paths.get("placement-00007/record-00170",[]))
				h.check("lever, trapdoor and linked lift",4,row.paths.get("placement-00008/record-00058",[]).size())
				var key := "placement-00009/record-00317"
				h.check("exceptional axis stays metadata",true,not read.action_axis_owner_ready and not worker.mechanism_owner(ticket).plan.nodes.get(key,{}).has("motion"))
				h.check("DFU zero vector","zero-motion-vector",read.reference_actions.get(key))
				var program: Dictionary = worker.mechanism_owner(ticket).program
				var duration: float = program[key].wait
				var saved := {"facts":{},"delay":{},"freeze":0.0}
				if duration > 0.0:
					saved.delay[key] = duration
					h.check("zero vector duration remains a current cooldown",true,preload("res://scripts/loc/dungeon_actions.gd").valid(program,saved))
				saved.delay[key] = duration+1.0
				h.check("longer cooldown rejected",false,preload("res://scripts/loc/dungeon_actions.gd").valid(program,saved))
			h.check("prepared map "+site,true,row.map.ok)
			row.enemies = read.population.size()
			row.treasure = read.treasure.size()
			h.check("bound generated exit "+site,true,read.traversal.doors.has(route.doorway))
			h.check("population markers "+site,true,row.enemies > 0)
		else: row.issue = read
		worker.dispose()
		viewport.free()
		if not h.result().ok: return
	h.check("no live visit mutation",before,h.core.world.presence(h.core.gates.session))

const Terrain = preload("res://tests/terrain_play_cases.gd")
const Interact = preload("res://tests/exterior_area_cases.gd")
const UNIT := NEAR+"/placement-00000"

func outside(h) -> void:
	var w: RefCounted = h.core.world
	var terrain := Terrain.new()
	h.observations.placements = []
	h.check("distant gate not resident",false,w.residency._jobs.has(UNIT))
	# Coordinate setup uses the production arrival, collision, rebase and
	# residency owners. Door interactions below use real input.
	if h.stage in ["rdb-gate","rdb-markers-mod"]:
		if not await terrain._settle(h): return
		if not await load("res://tests/automap_crossing.gd").new().near_gate(h): return
	for x in ([] if h.stage in ["rdb-gate","rdb-markers-mod"] else [450,850,1250,1650,2050,2450,2850,3150]):
		if not await terrain._settle(h): return
		if not await terrain._place(h,x,-40,0): return
	if not await terrain._settle(h): return
	var routes: Dictionary = w._assembly().registry.point_query("world.arrivals",{"layout":NEAR,"side":"dungeon"})
	if not routes.ok: h.check("gate lookup",true,routes.ok); return
	var gate: Dictionary = routes.routes.back().entrance
	for tick in 300:
		if w.residency.handle(UNIT).ok: break
		await h.frames(1)
	h.observations.residency = w.residency.handle(UNIT)
	h.check("generated gate loaded",true,w.residency.handle(UNIT).ok)
	if not h.result().ok: return
	var unit: RefCounted = w.residency._jobs[UNIT].unit
	var plane: Dictionary = unit.unavailable[gate.id]
	var box := AABB(plane.triangles[0],Vector3.ZERO)
	for p: Vector3 in plane.triangles: box = box.expand(p)
	var center: Vector3 = box.get_center()+unit.root.global_position-w.spatial.translation
	var approach: Vector3 = center+plane.normal*1.6
	h.observations.gate = {"box":str(box),"normal":plane.normal,"center":center,"approach":approach,"origin":w.spatial.translation}
	if not await terrain._place(h,approach.x,approach.z,0): return
	await Interact.new()._press(h,KEY_2)
	if not await _aim(h,center+w.spatial.translation,gate.doorway): return
	var links := preload("res://tests/quest_link_cases.gd").new()
	var quest := FileAccess.file_exists(h.sandbox.path_join("quest-sites"))
	var runner: RefCounted = h.core.quests
	if quest:
		var setup := preload("res://tests/quest_execution_cases.gd")
		var request := setup.request(h.core,1,setup.PACK+"gate","",0)
		var start: Dictionary = runner.start(h.core.provider,request)
		h.check("unloaded binding",true,start.get("instance")==1 and runner.acknowledge(h.core.provider,w._scope,1) and runner.sites.handle(1,"keep","guide").is_empty())
		if not h.result().ok: return
		if not links.start(h): return
	if h.rendered: await h.capture(h.host,"gate")
	if not await _trip(h,"dungeon"): return
	h.check("actual dungeon",NEAR,w._state.location)
	h.check("chosen gate",gate.doorway,w._state.traversal.doorway)
	h.check("actual enemy markers",68,w.population.state.sources.size())
	h.check("actual treasure markers",19,w.treasure.records.size())
	h.check("resident enemies",true,h.core.enemies._residents.size() > 0)
	h.observations.piles = w.treasure.records.values().filter(func(s: Dictionary): return s.status == "assigned").size()
	h.check("placed treasure",true,h.observations.piles > 0)
	h.observations.example = w.population.state.sources.values()[0]
	if h.case_mode == "rdb-mod-play":
		h.check("installed encounter active",true,w.population.state.sources.values().any(func(s: Dictionary):
			return s.get("profile") == "classic-dungeon-1" and not s.actor.is_empty()))
	h.observations.inside = h._facts()
	h.observations.map_ready = h.core.automap.ensure()
	h.check("usable map",true,h.observations.map_ready.ok)
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"start")
	if h.stage == "rdb-markers-mod": return
	if quest:
		var token: Dictionary = runner.sites.handle(1,"keep","guide")
		var binding: Dictionary = runner.view(1).sites.keep
		h.observations.site_link = [token,binding,w.spatial.context(w._scope),runner.view(1)]
		h.check("logical marker on live geometry",true,runner.sites.live(token) and runner.view(1).locals.arrived and runner.view(1).tasks.threshold.run==1)
		if not h.result().ok: return
		if not await links.inside(h): return
		if not await _leave(h) or not await terrain._settle(h): return
		h.check("unloaded handle obsolete",true,not runner.sites.live(token) and runner.view(1).sites.keep==binding)
		if not h.result().ok: return
		if not await terrain._place(h,approach.x,approach.z,0): return
		if not await _aim(h,center+w.spatial.translation,gate.doorway) or not await _trip(h,"dungeon"): return
		var current: Dictionary = runner.sites.handle(1,"keep","guide")
		h.check("new activation only, same site",true,current!=token and runner.sites.live(current) and not runner.sites.live(token) and runner.view(1).sites.keep==binding and runner.view(1).tasks.threshold.run==2)
		links.returned(h)
		h.check("release current incarnation",true,runner.release(h.core.provider,w._scope,1) and not runner.sites.live(current))
		return
	if not await h._save("rdb-read"):
		h.observations.failure_diagnostics = h.core.world.capture_records(h.core.provider,w._scope).get("reason","")
		return
	if h.stage == "rdb-gate": return
	if not await _leave(h): return
	if not await terrain._settle(h): return
	h.check("returned at selected gate",true,terrain._position(h).distance_to(approach) < 2.0)
	if h.case_mode == "rdb-mod-play":
		var distance: float = (terrain._position(h)-center).dot(plane.normal)
		h.observations.return_distance = distance
		h.check("loose landing in play",true,absf(distance-2.0) < 0.01)
	if h.rendered: await h.capture(h.host,"returned")
	if h.result().ok: await h._save("rdb-outside")

func _aim(h, point: Vector3, id: String) -> bool:
	h.aim(point)
	await h.frames(3)
	var t: Dictionary = h.core.interactions.target()
	h.observations["aim_"+h.core.world._state.area.kind] = {"point":point,"target":t,"player":h.shell.placement.snapshot().position}
	h.check("actual passage "+id,true,t.ok and t.target.category == "passage" and t.target.id == id and h.core.interactions.passage_current(t.target))
	if not h.result().ok: return false
	var forged: Dictionary = t.target.duplicate(true)
	forged.version = "different"
	h.check("stale assignment",false,h.core.interactions.passage_current(forged))
	return h.result().ok

func _trip(h, kind: String) -> bool:
	var w: RefCounted = h.core.world
	var before: int = h.outcomes.size()
	var clicked: Dictionary = await Interact.new()._click_entrance(h)
	for tick in 1600:
		if not w.crossing.busy() or w.crossing.phase() == "recovery": break
		await h.frames(1)
	h.observations[kind] = {"click":clicked,"phase":w.crossing.phase(),"outcome":h.outcomes.back()}
	h.check("one "+kind+" arrival",before+1,h.outcomes.size())
	if kind == "refused":
		h.check("late rejection returns control outside",true,not h.outcomes.back().ok and w.outdoors() and h.core.gates.simulation() and not w.crossing.busy())
	else:
		h.check("committed "+kind,true,h.outcomes.back().ok and w._state.area.kind == kind and h.core.gates.simulation())
	if h.result().ok: await h.frames(6)
	return h.result().ok

func _leave(h) -> bool:
	var w: RefCounted = h.core.world
	var id: String = w._state.traversal.doorway
	var exit: Dictionary = w._assembly().traversal_binding(w._ticket,id)
	h.check("live door back",true,exit.ok)
	if not exit.ok: return false
	h.aim(exit.position)
	await Interact.new()._press(h,KEY_2)
	h.key(KEY_W,true)
	for tick in 60:
		await h.frames(1)
		if not h.core.snapshot().ready or h.shell.placement.snapshot().position.distance_to(exit.position) < 1.5: break
	h.key(KEY_W,false)
	await h.frames(5)
	if FileAccess.file_exists(h.sandbox.path_join("quest-sites")):
		await h.frames(7)
		var seen: Dictionary = h.core.quests.view(2)
		h.check("walking left room before door",true,seen.locals.exit and seen.tasks.threshold.run==1 and w._state.area.kind=="dungeon")
		if not h.result().ok: return false
	if not await _aim(h,exit.position,id): return false
	return await _trip(h,"exterior")

func restored(h) -> void:
	var w: RefCounted = h.core.world
	h.check("original generated site",NEAR,w._state.traversal.site)
	if h.stage in ["rdb-actions","rdb-strike","rdb-continue"]:
		await load("res://tests/dungeon_action_cases.gd").new().run(h,self)
	elif h.stage == "rdb-read": await _leave(h)
	else:
		h.check("restored exterior gate",true,w.outdoors() and w.residency.handle(UNIT).ok)
		if not h.result().ok: return
		var visit: String = w._state.visit.id
		var route: Dictionary = w.routes().saved(w._state).route
		var unit: RefCounted = w.residency._jobs[UNIT].unit
		var t: PackedVector3Array = unit.unavailable[route.entrance.id].triangles
		var box := AABB(t[0],Vector3.ZERO)
		for p: Vector3 in t: box = box.expand(p)
		await Interact.new()._press(h,KEY_2)
		var point: Vector3 = box.get_center()+unit.root.global_position
		if not await _aim(h,point,route.doorway): return
		if not h.rendered:
			var before: Dictionary = w.visit.dormant.duplicate(true)
			w.visit.faults.after_assignment = true
			var restored_gate := await _trip(h,"refused")
			w.visit.faults.clear()
			if not restored_gate: return
			h.check("same dormant visit after rollback",true,w.visit.dormant == before and w._state.visit.id == visit)
			h.check("no half-published enemies",true,h.core.enemies._residents.is_empty())
			h.check("scoped assignment for exact retry",NEAR,w.visit._reserved.get("layout"))
			if not h.result().ok or not await _aim(h,point,route.doorway): return
		if not await _trip(h,"dungeon"): return
		h.check("retry choices released after entry",true,w.visit._reserved.is_empty())
		h.check("fresh visit after exterior load",true,w._state.visit.id != visit and w.visit.dormant.is_empty())
		h.check("restored site remains current",NEAR,w._state.location)
		if h.rendered:
			var eye: Vector3 = h.shell.placement.snapshot().position+Vector3.UP*0.65
			for side: Vector3 in [Vector3.LEFT,Vector3.RIGHT]:
				h.aim(eye+side*5.0)
				await h.frames(3)
				await h.capture(h.host,"west" if side.x < 0 else "east")
		await _controls(h)

# Short local recall setup only. The real ray, input and collision provider
# must qualify both the ordinary door and the lever controlling the slider.
func _controls(h) -> void:
	var w: RefCounted = h.core.world
	h.doorway = w._state.traversal.doorway
	var m: Node = w._assembly().mechanism_owner(w._ticket)
	var opened := false
	for key: String in m.ordinary_keys():
		if not key.begins_with("placement-00003/"): continue
		var door: Dictionary = m._states[key]
		if door.lock or not await _reach(h,door): continue
		var closed: Vector3 = door.node.global_transform*door.centre
		var direction: Vector3 = closed-h.shell.placement.snapshot().position
		direction.y = 0.0
		direction = direction.normalized()
		if h.rendered: await h.capture(h.host,"closed")
		var click := await Interact.new()._click_entrance(h)
		for tick in 240:
			if door.open: break
			await h.frames(1)
		h.observations.opened = {"door":key,"click":click,"physical":door.body.collision_layer,"motion":door.motion}
		if h.rendered: await h.capture(h.host,"opened")
		opened = door.open and door.body.collision_layer == 0
		if not opened: break
		h.key(KEY_W,true)
		var past := -1.0
		for tick in 120:
			await h.frames(1)
			past = direction.dot(h.shell.placement.snapshot().position-closed)
			if past > 0.6: break
		h.key(KEY_W,false)
		await h.frames(3)
		h.observations.opened.past = past
		h.check("walked through the original opening",true,past > 0.6)
		break
	h.check("player opened physical leaf",true,opened)
	if not h.result().ok: return
	var control: Dictionary = m._states["placement-00006/record-00242"]
	var slider: Dictionary = m._states[control.link]
	h.check("reachable generated control",true,await _reach(h,control))
	if not h.result().ok: return
	if h.rendered: await h.capture(h.host,"lever")
	var click := await Interact.new()._click_entrance(h)
	var before: Vector3 = slider.base.origin
	for tick in 360:
		if m.chains.is_empty(): break
		await h.frames(1)
	h.observations.device = {"click":click,"control":control.open,"slider":slider.open,
		"travel":slider.node.position-before,"slider_motion":slider.motion,"lever_motion":control.motion,"active":m.chains,"blocked":m.motion_provider.obstruction,
		"source":control.motion_definition,"actuator":slider.motion_definition}
	h.check("linked action completed",true,control.open and slider.open and m.chains.is_empty())
	h.check("slider travelled original distance",true,(slider.node.position-before).is_equal_approx(Vector3.FORWARD*3.2))

func _reach(h, s: Dictionary) -> bool:
	var target: Vector3 = s.node.global_transform*s.centre
	var space: PhysicsDirectSpaceState3D = s.node.get_world_3d().direct_space_state
	for d: Vector3 in [Vector3.FORWARD,Vector3.BACK,Vector3.LEFT,Vector3.RIGHT]:
		var p := target+d*1.45
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.5,p+Vector3.DOWN*2.0,1)
		var ground := space.intersect_ray(ray)
		if ground.is_empty() or ground.normal.y < 0.9: continue
		var point: Vector3 = ground.position+Vector3.UP*0.92-h.core.world.spatial.translation
		if not await h._approach(false,point): continue
		h.aim(target)
		await h.frames(3)
		var t: Dictionary = h.core.interactions.target()
		h.observations.reach = {"key":s.key,"target":target,"point":point,"ray":t}
		if t.ok and t.target.get("id") == s.id: return true
	return false
