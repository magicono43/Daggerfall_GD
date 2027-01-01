extends RefCounted
## Durable death association and performed work. ITEM owns contents; MOVE/LOC
## own physical support. Loading never confirms death or performs cleanup again.
const VERSION := "corpse-native-v2"
const Context = preload("res://scripts/save/native_context.gd")
const Plain = preload("res://scripts/save/bounded_json.gd")
const N = preload("res://scripts/data/actor_input_formats.gd")
const Lift = preload("res://scripts/move/moving_remains.gd")
const E = preload("res://scripts/data/enemy_archetypes.gd")
const FIELDS := ["session","actor","event","corpse","source","state","reason","container","placement","ready","empty","revision","presentation","policy","policy_identity"]
var _owner: WeakRef
var _published := {}

func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_corpse_native","reason":reason}
func save_revision(_scope: String) -> String: return str(hash(_owner.get_ref()._deaths))

func save_capture(request: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	if not core._save_capture or request.get("session") != core.snapshot().session: return fail("Actual SAVE capture fence required.")
	return capture_records(core.provider,request.session)

func capture_records(owner: Object, scope: String) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if owner != core.provider or scope != core.snapshot().session or not core.snapshot().ready or core.gates.simulation() or a._busy or not a._permit.is_empty(): return fail("Current gated settled corpse boundary required.")
	if not a.parked.is_empty(): return fail("Detached quest remains require quest binding support before saving.")
	var deaths := {}
	for actor in a._deaths:
		var state: Dictionary = a._deaths[actor]
		if not a.support_current(state): return fail("The current corpse support is unavailable.")
		if not state.ready or not state.requests.is_empty() or not state.work.is_empty() or not state.cleanup.is_empty() or not state.transfers.is_empty() or not state.late.is_empty(): return fail("Unfinished corpse owner work requires recovery before capture.")
		deaths[actor] = {}
		for field in FIELDS: deaths[actor][field] = state[field]
	var payload := {"schema":VERSION,"deaths":Context.geometry_records(deaths,scope,core.items.definitions.content_ticket()),"contexts":a._contexts.duplicate(true)}
	var checked := save_validate(payload)
	return {"ok":true,"payload":payload,"labels":{}} if checked.ok else checked

func save_validate(payload: Dictionary) -> Dictionary:
	if not Plain.plain(payload) or payload.size() != 3 or payload.get("schema") != VERSION or not payload.get("deaths") is Dictionary or not payload.get("contexts") is Dictionary: return fail("Complete bounded native corpse schema required.")
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	var ids := {}
	var contexts := {}
	for actor in payload.deaths:
		var state: Variant = payload.deaths[actor]
		if not state is Dictionary or state.size() != FIELDS.size(): return fail("Complete death association required.")
		for field in FIELDS:
			if not state.has(field): return fail("Missing corpse fact: "+field)
		if state.actor != actor or state.session != Context.SCOPE or not state.corpse is String or not state.corpse.begins_with("corpse-") or state.corpse.length() != 71 or ids.has(state.corpse): return fail("Invalid or duplicate corpse identity.")
		ids[state.corpse] = true
		contexts[actor] = actor
		contexts[state.corpse] = actor
		for field in ["event","source","container","placement","presentation","policy","policy_identity"]:
			if not state[field] is Dictionary: return fail("Malformed corpse record: "+field)
		if state.ready != true or typeof(state.empty) != TYPE_BOOL or state.state != "ready" or state.reason != "" or not N.integer(state.revision,1,9007199254740991): return fail("Unfinished corpse preparation requires recovery before capture.")
		if state.presentation.has("empty_dismissed") and (not state.empty or not is_same(state.presentation.empty_dismissed,true)): return fail("Only an empty corpse can have dismissed feedback.")
		if not state.policy.get("work",[]).is_empty(): return fail("Required QUEST/grant work needs its real native provider.")
		var source: Dictionary = state.source
		if source.size() != 10 or not source.get("policy") is String or not source.get("pose") is Dictionary or not source.get("body") is Dictionary or not source.get("inventory") is Dictionary or not source.get("layout_ticket") is Dictionary or source.layout_ticket.size() != 1 or not source.layout_ticket.get("layout") is String or source.get("content") != 0: return fail("Complete retained death source required.")
		if source.pose.get("ok") != true or not Context.finite_vector(source.pose.get("sole")) or not Context.finite_vector(source.pose.get("forward")) or absf(Context.unpack(source.pose.forward).length()-1.0) > 0.000001: return fail("Invalid saved death pose.")
		var read: Dictionary = core.items.definitions.query("combat.corpses","profiles",source.policy)
		if not read.ok or not N.equal_input(state.policy,read.record.value) or state.policy_identity != read.record.identity: return fail("Selected corpse policy differs.")
		var placement: Dictionary = state.placement
		if placement.get("ok") != true or placement.get("blocking") != false or not Context.finite_vector(placement.get("position")) or not Context.finite_vector(placement.get("sole")) or placement.get("layout_ticket") != source.layout_ticket or placement.get("content") != 0 or not placement.get("support") is Dictionary or placement.support.get("ok") != true: return fail("Invalid retained corpse placement/support.")
		var point: Vector3 = Context.unpack(placement.position)
		var corpse_data = preload("res://scripts/data/corpses.gd")
		var attached := Lift.attached(placement)
		if attached or corpse_data.uses_actor_centre(state.policy,source.body):
			var shape: Variant = source.pose.get("shape")
			var e = preload("res://scripts/data/enemy_archetypes.gd")
			if not e.keys(shape,["height","radius"]) or not e.number(shape.radius,0.05,1.0) or absf(float(shape.radius)-float(source.body.get("radius",0))) > 0.000001 or not e.number(shape.height,float(shape.radius)*2-0.000001,float(source.body.get("height",0))+0.000001): return fail("Invalid captured actor-centre death shape.")
		var origin: Vector3 = Context.unpack(source.pose.sole)+Vector3.UP*corpse_data.origin_height(state.policy,source.body,source.pose)
		var drop: float = origin.y-point.y
		var support: Dictionary = placement.support
		if support.get("ticket") != source.layout_ticket or not support.get("record") is Dictionary: return fail("Corpse support ticket or identity differs.")
		if attached:
			if not E.keys(support,["ok","ticket","policy","record","visit","member","definition","local_point"]) or not support.member is String or not support.visit is String or not support.definition is String or not Context.finite_vector(support.local_point,64): return fail("Invalid corpse attachment.")
			# A negative correction is separation from a deck intersecting
			# the captured body, bounded by that capsule's actual crown.
			var minimum: float = corpse_data.origin_height(state.policy,source.body,source.pose)-float(source.pose.shape.height)-float(state.policy.height)*0.5-Lift.GAP
			if not E.number(placement.get("correction_metres"),minimum-0.00001,float(state.policy.drop)+0.00001): return fail("Invalid initial corpse correction.")
		elif support.get("policy") != "original-static-geometry-v1" or support.size() != 4 or drop < -0.000001 or drop > float(state.policy.drop)+0.000001:
			return fail("Invalid bounded static corpse drop.")
		var tolerance := 0.0001 if attached else 0.000001
		if absf(point.x-origin.x) > tolerance or absf(point.z-origin.z) > tolerance or not N.equal_input(placement.get("shape"),{"radius":state.policy.radius,"height":state.policy.height}) or (Context.unpack(placement.sole)-(point-Vector3.UP*float(state.policy.height)*0.5)).length() > 0.000001: return fail("Corpse pose differs from its captured horizontal death position or bounded support policy.")
	if contexts != payload.contexts: return fail("Corpse context index differs from retained associations.")
	return {"ok":true}

func _support_link(state: Dictionary, loc: Dictionary, geometry: Dictionary) -> bool:
	var p: Dictionary = state.placement
	var s: Dictionary = p.support
	var g: Dictionary = geometry.get(s.member,{})
	if g.is_empty() or g.motion.family != "translation" or g.definition != s.definition or g.record != s.record or loc.visit != s.visit or loc.layout != s.ticket.layout: return false
	var point := Context.unpack(p.position)
	if point.distance_to(Lift.position(p,g.pose)) > 0.0001: return false
	var origin_y: float = float(state.source.pose.sole[1])+preload("res://scripts/data/corpses.gd").origin_height(state.policy,state.source.body,state.source.pose)
	var start := Lift.position(p,g.initial)
	var travel: float = (origin_y-float(p.correction_metres)-start.y)/float(g.motion.amount)
	if travel < -0.0001 or travel > 1.0001: return false
	# Preflight the exact member's upward triangle at the saved relative
	# point. MOVE still certifies the whole volume in hydrated physics.
	var foot := point-Vector3.UP*(float(p.shape.height)*0.5+Lift.GAP)
	var points: PackedVector3Array = g.points
	for i in range(0,points.size(),3):
		var a: Vector3 = g.pose*points[i]
		var b: Vector3 = g.pose*points[i+1]
		var c: Vector3 = g.pose*points[i+2]
		if (c-a).cross(b-a).normalized().y < cos(deg_to_rad(float(state.policy.slope))): continue
		if preload("res://scripts/loc/climb_mesh.gd").closest(foot,a,b,c).distance_to(foot) <= 0.001: return true
	return false

func save_validate_links(payloads: Dictionary) -> Dictionary:
	const Item = preload("res://scripts/item/native_state.gd")
	var payload: Dictionary = payloads.get("base/corpse",{})
	if payload.get("schema") != VERSION: return fail("Native corpse payload required.")
	var characters: Dictionary = payloads.get("base/character",{}).get("records",{})
	var npc: Dictionary = payloads.get("base/npc",{}).get("defeated",{})
	var items: Dictionary = payloads.get("base/item",{})
	var world: Dictionary = payloads.get("base/world",{})
	var loc: Dictionary = payloads.get("base/mechanisms",{})
	var geometry := {}
	# A departed visit retains the inventory/remains claim, with no live
	# death or NPC record. Require the entire owner association before
	# accepting an otherwise orphaned no-grant context.
	if world.has("dormant"):
		if not payload.deaths.is_empty() or not payload.contexts.is_empty() or not npc.is_empty(): return fail("Dormant remains cannot claim live deaths.")
		var visit: RefCounted = _owner.get_ref()._core.get_ref().world.visit
		var custody: Dictionary = visit.validate_custody(world,items)
		if not custody.ok: return custody
	var inventory_sources := {}
	for record: Dictionary in payloads.get("base/npc",{}).get("records",{}).values():
		if record.get("inventory",{}) != {}: inventory_sources[record.actor] = true
	for key in items.get("contexts",{}):
		var context: Dictionary = items.contexts[key]
		if world.has("dormant") and items.native.requesters.get(key) == "npc": continue
		var empty_inventory: bool = payloads.get("base/world",{}).has("scenario") and items.get("native",{}).get("requesters",{}).get(key) == "entry" and _owner.get_ref()._core.get_ref().items.empty_inventory_context(context)
		var world_custody: bool = items.get("native",{}).get("requesters",{}).get(key) == "world" and (world.get("fixtures",{}).has(context.id) or world.get("piles",{}).get("records",{}).has(context.id) or payloads.get("base/world",{}).get("treasure",{}).get(context.id,{}).get("status") == "assigned")
		var source: bool = items.get("native",{}).get("requesters",{}).get(key) == "npc" and inventory_sources.has(context.id)
		if context.pool.is_empty() and not empty_inventory and not world_custody and not source and not payload.contexts.has(context.id): return fail("No-grant ITEM context requires its qualified inventory, source, corpse or WORLD custody association.")
	# Group the already checked ITEM rows once, retaining no index after
	# this join. A corpse may only own cleaned contents, never source items.
	var containers := {}
	var members := {}
	if not payload.deaths.is_empty():
		containers = Item.link_containers(items)
		for item: Dictionary in items.get("possessions",[]):
			if not item.custody.has("container"): continue
			var number: String = item.custody.container.number
			if not members.has(number): members[number] = []
			members[number].append(item)
	for actor in payload.deaths:
		var state: Dictionary = payload.deaths[actor]
		if Lift.attached(state.placement):
			if geometry.is_empty():
				var native: RefCounted = _owner.get_ref()._core.get_ref().enemies.placement.assembly.mechanism_native_owner()
				var prepared: Dictionary = native.source_geometry(loc)
				if not prepared.ok: return prepared
				geometry = prepared.geometry
			if not _support_link(state,loc,geometry): return fail("Corpse attachment differs from the saved source geometry or visit.")
		var npc_payload: Dictionary = payloads.get("base/npc",{})
		var construction: Dictionary = npc_payload.get("records",{}).get(npc_payload.get("actors",{}).get(actor,""),{})
		if construction.is_empty() or not N.equal_input(state.source.body,construction.body) or state.source.archetype != construction.definition or state.source.inventory != construction.get("inventory",{}) or state.source.layout != construction.loadout.equipment_layout or state.source.layout_ticket != construction.request.layout_ticket or state.source.policy != construction.archetype.get("corpse",""): return fail("Corpse source differs from its retained NPC construction.")
		# The dead actor has released its live movement clock. Only the
		# selected form is needed by the surviving corpse and its presentation.
		var form: Dictionary = construction.archetype.get("corpse_form",{})
		var base: String = form.get("variant","default")
		if state.source.get("variant") not in [base,form.get("winged_variant",base)]:
			return fail("Corpse form differs from the declared actor variants.")
		var record: Dictionary = characters.get(actor,{}).get("record",{})
		if record.get("lethal",{}).get("dead") != state.event or record.get("current",{}).get("health") != 0 or npc.get(actor,{}).get("event") != state.event: return fail("Corpse lacks the exact CHAR/NPC death association.")
		if not Item.owns_container(containers,state.container,state.corpse): return fail("Corpse lacks its exact ITEM contents container.")
		if not state.source.inventory.is_empty():
			if not Item.owns_container(containers,state.source.inventory,actor): return fail("Original dead-actor inventory is missing.")
			if members.has(state.source.inventory.number): return fail("Ready corpse still has outstanding source inventory custody.")
		var contents: Array = members.get(state.container.number,[])
		for item: Dictionary in contents:
			if item.custody.container != state.container or item.custody.owner != state.corpse or item.custody.context != state.corpse or item.state.get("equipped",false): return fail("Corpse contents custody or cleanup differs.")
		if contents.is_empty() != state.empty: return fail("Corpse empty state differs from ITEM contents.")
	for actor in npc:
		if not payload.deaths.has(actor): return fail("NPC defeat has no retained corpse association.")
	return {"ok":true}

func save_restore_dependencies(payload: Dictionary) -> Dictionary:
	var identities := []
	var references := []
	for actor in payload.deaths:
		identities.append({"scope":"corpse","kind":"remains","id":payload.deaths[actor].corpse})
		references.append({"participant":"base/npc","scope":"npc","kind":"actor","id":actor})
	return {"ok":true,"identities":identities,"references":references,"later":[]}

func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var core: RefCounted = _owner.get_ref()._core.get_ref()
	return {"ok":save_validate(packet.payload).ok and core.provider.has_method("native_layout_ticket"),"request":packet,"phases":["hydrate","link"]}

func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref()
	var core: RefCounted = a._core.get_ref()
	if not core.reconstruction.participant_current(self,packet): return fail("Exact active corpse reconstruction phase required.")
	if packet.phase == "hydrate":
		if not a._deaths.is_empty() or not a._contexts.is_empty(): return fail("Corpse hydration requires a clean owner scope.")
		var checked := save_validate(packet.payload)
		if not checked.ok: return checked
		var layouts := {}
		for state: Dictionary in packet.payload.deaths.values():
			var layout: String = state.source.layout_ticket.layout
			if not layouts.has(layout): layouts[layout] = core.provider.native_layout_ticket(layout)
			if layouts[layout].get("request",{}).get("layout") != layout or layouts[layout].request.get("session") != packet.ticket.scope: return fail("Required corpse LOC binding unavailable.")
		if not core.reconstruction.participant_current(self,packet): return fail("Corpse geometry query retired its request.")
		# Hydrate associations before ITEM links. Never resume death work/cleanup.
		a._deaths = Context.bind_geometry(packet.payload.deaths,packet.ticket.scope,packet.content,layouts)
		for state: Dictionary in a._deaths.values():
			for field in ["work","cleanup","transfers","requests","late"]: state[field] = {}
		a._contexts = packet.payload.contexts.duplicate(true)
		_published = packet.ticket.duplicate(true)
		return {"ok":true,"request":packet,"identities":save_restore_dependencies({"deaths":a._deaths}).identities}
	if packet.phase == "link" and _published == packet.ticket:
		for actor in a._deaths:
			if not a.current(packet.ticket.scope,actor): return fail("Actual corpse/CHAR death link failed.")
			var state: Dictionary = a._deaths[actor]
			var contents: Dictionary = core.items.persistence.native_container_status(self,packet,state.container)
			if not contents.ok or contents.owner != state.corpse or contents.context != state.corpse or (contents.count == 0) != state.empty: return fail("Actual corpse ITEM custody link failed.")
		return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported or unhydrated corpse phase.")
