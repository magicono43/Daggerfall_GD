extends RefCounted
## Only current airborne facts; unfinished technical release/impact fences SAVE.
const VERSION := "physical-arrows-native-v1"
const E = preload("res://scripts/data/enemy_archetypes.gd")
const V = preload("res://scripts/save/native_vectors.gd")
const Math = preload("res://scripts/magic/casting.gd")
var _owner: WeakRef
func _init(owner: RefCounted) -> void: _owner = weakref(owner)
func fail(reason: String) -> Dictionary: return {"ok":false,"kind":"invalid_native_arrows","reason":reason}
func save_revision(_scope: String) -> String:
	var a: RefCounted = _owner.get_ref()
	return str(hash([a._serial,a._flights,a._release,a._step,a._account]))
func save_capture(request: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a.core()
	if not c._save_capture or request.get("session") != c.snapshot().session or not a._release.is_empty() or not a._step.is_empty() or not a._item_request.is_empty() or not a._account.is_empty() or not c.items.ammunition._deliveries.is_empty(): return fail("Finish exact technical arrow work before saving.")
	var flights: Dictionary = a._flights.duplicate(true)
	for f: Dictionary in flights.values():
		if not f.impact.is_empty(): return fail("Complete the frozen impact before saving.")
		f.born = -1
	var p := V.portable({"schema":VERSION,"serial":a._serial,"flights":flights},c.snapshot().session,c.actors.definitions.content_ticket())
	var checked := save_validate(p)
	return {"ok":true,"payload":p} if checked.ok else checked
func save_validate(p: Dictionary) -> Dictionary:
	if not E.keys(p,["schema","serial","flights"]) or p.schema != VERSION or not E.N.integer(p.serial,0,9007199254740991) or not p.flights is Dictionary or p.flights.size() > 65536: return fail("Complete bounded current flights/cursor required.")
	for id: String in p.flights:
		var f: Variant = p.flights[id]
		if not E.keys(f,["id","actor","attack","source","captured","payload","position","direction","remaining_ns","policy","layout","born","impact"]) or f.id != id or not E.IDs.valid_id(id) or not E.IDs.valid_id(f.actor) or not E.IDs.valid_id(f.attack) or not f.impact is Dictionary or not f.impact.is_empty() or f.born != -1: return fail("Invalid current physical flight identity/state.")
		if not f.policy is Dictionary: return fail("Captured physical flight policy required.")
		var parts := id.split("-")
		if parts.size() != 4 or parts[0] != "physical" or parts[1] != "arrow" or not parts[2].is_valid_int() or str(int(parts[2])) != parts[2] or int(parts[2]) < 1 or int(parts[2]) > int(p.serial) or not parts[3].is_valid_int() or str(int(parts[3])) != parts[3] or int(parts[3]) < 0 or int(parts[3]) >= int(f.policy.get("volley",0)) or f.attack != "physical-release-"+parts[2]: return fail("Current arrow identity exceeds its saved release cursor.")
		if not Math.numeric_vector(f.position) or not Math.numeric_vector(f.direction) or absf(Vector3(f.direction[0],f.direction[1],f.direction[2]).length()-1) > 0.0001 or not E.N.integer(f.remaining_ns,1,60000000000): return fail("Invalid current arrow pose/lifetime.")
		if not preload("res://scripts/data/archery.gd").new().validate_record("saved",f.policy).is_empty() or f.remaining_ns > f.policy.lifetime_ns: return fail("Invalid captured arrow policy.")
		if not E.keys(f.captured,["actor","model","weapon","definition","player"]) or not f.captured.player is bool or not f.source is Dictionary or f.source.get("profile") not in f.policy.bows: return fail("Required captured offense/source missing.")
		if not E.keys(f.layout,[V.LAYOUT]) or not f.layout[V.LAYOUT] is String or f.layout[V.LAYOUT].is_empty() or not _offense(f): return fail("Invalid captured offense or location.")
		if not f.payload is Dictionary or f.payload.get("quantity") != 1 or f.payload.get("kind") != "ammo" or f.payload.get("profile","") not in f.policy.ammo or f.payload.get("custody") != {} or not f.payload.get("state") is Dictionary: return fail("Required spent one-unit ITEM payload missing.")
		if f.payload.state.get("quest") != false or f.payload.state.get("enchanted") != false or not f.payload.state.get("resources",{"unsupported":true}).is_empty() or not f.payload.state.get("bindings",{"unsupported":true}).is_empty(): return fail("Unsupported required ammunition payload owner.")
		var unit: Dictionary = f.payload.duplicate(true)
		unit.custody = {"owner":"arrow-validation","context":"spent"}
		var counters := {"item":"0","stack":"0","container":"0"}
		if not unit.get("id") is Dictionary or unit.id.get("category") not in ["item","stack"] or not preload("res://scripts/item/identity_allocator.gd").valid(unit.id.get("number")): return fail("Invalid spent unit identity.")
		counters[unit.id.category] = unit.id.number
		var checked: Dictionary = _owner.get_ref().core().items.persistence._record(unit,{"counters":counters,"contexts":{"arrow-validation:spent":{}},"native":{}})
		if not checked.ok: return fail("Invalid spent ITEM payload: "+checked.get("reason",""))
	return {"ok":true}
func _offense(f: Dictionary) -> bool:
	var c: RefCounted = _owner.get_ref().core(); var shot: Dictionary = f.captured
	var a: Variant = shot.actor
	if not E.keys(a,["ok","session","actor","content","revision","current","maximum","attributes","skills","strength_damage","expertise","group_modifiers","adrenaline","race","level"]) or a.ok != true or a.session != "native-session" or a.actor != f.actor or a.content != 0 or not E.N.integer(a.revision,0,9007199254740991) or not E.N.integer(a.level,1,1000000) or not E.N.integer(a.strength_damage,-1000000,1000000) or not a.adrenaline is bool or not a.race is String or not E.ids(a.expertise): return false
	for key: String in ["current","maximum","attributes","skills","group_modifiers"]:
		if not a[key] is Dictionary: return false
		for value in a[key].values():
			if not E.N.integer(value,-1000000 if key == "group_modifiers" else 0,1000000000): return false
	for key: String in ["health","fatigue","magicka"]:
		if not a.current.has(key) or not a.maximum.has(key): return false
	for key: String in preload("res://scripts/data/actor_baseline.gd").SKILLS:
		if not a.skills.has(key): return false
	for key: String in ["agility","luck"]:
		if not a.attributes.has(key): return false
	for field: String in ["model","definition"]:
		var d: Variant = shot[field]
		if not d is Dictionary or not d.get("identity") is Dictionary or not d.identity.get("record") is String: return false
		var actual: Dictionary = c.physical.definition(d.identity.record,"model" if field == "model" else "weapon")
		if not actual.ok or V.portable(actual,c.snapshot().session,c.actors.definitions.content_ticket()) != d: return false
	var w: Variant = shot.weapon
	if not E.keys(w,["id","revision","actor","condition","profile","material","enchanted","equipment_revision"]) or not w.id is Dictionary or w.id != f.source.get("id") or w.actor != f.actor or w.profile != f.source.profile or w.profile != shot.definition.value.template or not w.enchanted is bool: return false
	for key: String in ["revision","condition","equipment_revision"]:
		if not E.N.integer(w[key],0,9007199254740991): return false
	return w.condition > 0 and shot.definition.value.material_damage.has(w.material) and shot.definition.value.material_accuracy.has(w.material) and f.source.get("kind") == "weapon" and f.source.get("role") == "bow" and f.source.get("actor") == f.actor and f.source.get("material") == w.material and f.source.get("condition") == w.condition and f.source.get("item_revision") == w.revision and f.source.get("equipment_revision") == w.equipment_revision
func save_restore_dependencies(_p: Dictionary) -> Dictionary:
	return {"ok":true,"identities":[],"references":[],"later":[]}
func save_validate_links(payloads: Dictionary) -> Dictionary:
	var p: Dictionary = payloads.get("base/arrows",{})
	var possessions: Array = payloads.get("base/item",{}).get("possessions",[])
	var seen := {}
	for f: Dictionary in p.get("flights",{}).values():
		var key := JSON.stringify(f.payload.id)
		if seen.has(key) or possessions.any(func(r): return r.id == f.payload.id): return fail("Spent arrow identity duplicates a flight or carried unit.")
		seen[key] = true
		for possession: Dictionary in possessions:
			if possession.id == f.source.id and (possession.state.enchanted != f.captured.weapon.enchanted or possession.profile != f.captured.weapon.profile):
				return fail("Arrow source and original bow disagree.")
		if f.captured.player != (f.actor == payloads.get("base/rules",{}).get("owners",{}).get("player",{}).get("configuration",{}).get("actor")): return fail("Captured arrow attribution disagrees with the saved player identity.")
		var item: Dictionary = payloads.get("base/item",{})
		if not _owner.get_ref().core().items.persistence._claims({"source":f.source,"unit":f.payload.id},item.get("counters",{})): return fail("Arrow identities exceed ITEM high-water counters.")
		if f.layout.get(V.LAYOUT) != payloads.get("base/world",{}).get("layout"): return fail("Arrow belongs to a different saved location.")
	return {"ok":true}
func save_reconstruction_validate(packet: Dictionary) -> Dictionary:
	var checked := save_validate(packet.payload)
	return {"ok":true,"request":packet,"phases":["hydrate","link"]} if checked.ok else checked
func save_reconstruct(packet: Dictionary) -> Dictionary:
	var a: RefCounted = _owner.get_ref(); var c: RefCounted = a.core()
	if not c.reconstruction.participant_current(self,packet): return fail("Exact arrow reconstruction required.")
	if packet.phase == "hydrate":
		if not a._flights.is_empty() or not a._release.is_empty(): return fail("Clean arrow owner required.")
		var world: Dictionary = c.world.projection(packet.ticket.scope)
		var layouts := {world.state.layout:c.world.native_layout_ticket(world.state.layout)}
		var state: Dictionary = V.runtime(packet.payload,packet.ticket.scope,packet.content,layouts)
		a._scope = packet.ticket.scope; a._serial = int(state.serial); a._flights = state.flights
		return {"ok":true,"request":packet,"identities":[]}
	if packet.phase == "link": return {"ok":true,"request":packet,"linked":true}
	return fail("Unsupported arrow reconstruction phase.")
