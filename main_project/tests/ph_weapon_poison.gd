extends RefCounted
## Disposable PH fixtures. The stock roll oracle is independent of the
## published actor and loadout records.
const Enemy = preload("res://scripts/data/enemy_archetypes.gd")
const Constructor = preload("res://scripts/npc/enemy_construction.gd")
const Edits = preload("res://tests/ph_return_mods.gd")
const POLICY := "ordinary-weapon-poison"
const TYPES := ["archer","thief","warrior","rogue","nightblade","spellsword","knight","barbarian","orc","centaur"]
const SUFFIX := ["nux-vomica","arsenic","moonseed","drothweed","somnalius","pyrrhic-acid","magebane","thyrwort"]
const PACKAGE := "poison.review"
const MODES := ["poison-play","poison-immediate","high-poison","high-poison-loose"]
const BASE := "inflict-poison-nux-vomica"
const EXTRA := "inflict-poison-sursum"
const INSTANT := "inflict-poison-moonseed"
const FATIGUE := "inflict-poison-somnalius"
const EXPANDED := [EXTRA,FATIGUE,INSTANT,EXTRA,INSTANT,FATIGUE,EXTRA,EXTRA,EXTRA]
class Deadline:
	extends RefCounted
	var request := {}
	func calendar_activity_current(value: Dictionary) -> bool: return request == value
	func calendar_release_current(value: Dictionary) -> bool: return request == value
	func advance(c, duration: int) -> bool:
		request = {"session":c.gates.session,"owner":"weapon-tick","operation":"second-tick","reason":"weapon-tick","duration_ms":duration}
		c.calendar._activities[request.owner] = weakref(self)
		var outcome: Dictionary = c.calendar.activity(self,request)
		for i in 100:
			if not c.calendar.pending(): break
			outcome = c.calendar.activity(self,request)
		if outcome.ok and not c.calendar.pending(): outcome = c.calendar.release_activity(self,request)
		c.calendar._activities.erase(request.owner)
		request.clear()
		return outcome.ok and not c.calendar.pending()

class Fixed:
	extends RefCounted
	var values := []
	var raw_count := 0
	var logical_count := 0
	var maximize := false
	var bounds := []
	func bounded(bound: int) -> Dictionary:
		bounds.append(bound)
		raw_count += 1
		logical_count += 1
		if maximize: return {"ok":true,"value":bound-1,"raw_requests":1}
		if values.is_empty(): return {"ok":false}
		var value: int = values.pop_front()
		return {"ok":value >= 0 and value < bound,"value":value,"raw_requests":1}

static func inputs(h) -> void:
	var adapter := Enemy.new()
	adapter.include_m2 = true
	var records := {}
	for contribution: Dictionary in adapter.bundled_contributions():
		var data: Dictionary = JSON.parse_string(contribution.bytes.get_string_from_utf8())
		for entry in data.entries:
			if data.operation == "patch": records[entry.id] = adapter.patch_record(records[entry.id],entry.value).value
			else: records[entry.id] = entry.value
	var routes: Dictionary = records[Enemy.COATINGS].loadouts
	var policy: Dictionary = records[POLICY]
	h.check("valid published coating","",adapter.validate_record(POLICY,policy))
	h.check("default odds and trigger",[2,5,"positive-melee","attempt"],[int(policy.minimum_level),int(policy.chance),policy.trigger,policy.consume])
	h.check("ten eligible loadouts",10,routes.size())
	for key: String in records:
		if records[key].kind != "archetype" or not key.begins_with("dungeon-"): continue
		h.check("coating route "+key,POLICY if key.trim_prefix("dungeon-") in TYPES else "",routes.get(records[key].loadout,""))
	h.check("Orc and Shaman share a variant",records["dungeon-orc-loadout"].entries[0].variants,records["dungeon-orc-shaman-loadout"].entries[0].variants)
	var models := {}
	for entry in JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_models.json")).entries: models[entry.id] = entry.value.value
	for i in SUFFIX.size():
		var effect: String = "inflict-poison-"+SUFFIX[i]
		var dice := Fixed.new()
		dice.values = [4,i]
		var result := {}
		h.check("one chance one choice "+str(128+i),true,Constructor.choose_coating(policy,2,{"id":"right"},dice,result) and result.effect == effect and dice.bounds == [100,8])
		h.check("one exact exposure "+effect,true,Enemy.Contacts.weapon_model(models[effect]) and models[effect].candidates[0].profile == "poison-"+SUFFIX[i])
		h.check("settled choice retry",true,Constructor.choose_coating(policy,2,{"id":"right"},dice,result) and dice.bounds == [100,8])
	var source := Fixed.new()
	source.values = [5,4]
	var weapon := {"id":"two-handed"}
	h.check("no early, absent or disabled roll",true,Constructor.choose_coating(policy,1,weapon,source,{}) and Constructor.choose_coating(policy,2,{},source,{}) and Constructor.choose_coating(policy.merged({"chance":0},true),2,weapon,source,{}) and source.bounds.is_empty())
	var work := {}
	h.check("five misses without type",true,Constructor.choose_coating(policy,2,weapon,source,work) and Constructor.choose_coating(policy,2,weapon,source,work) and not work.has("effect") and source.bounds == [100])
	work = {}
	h.check("interrupted choice",false,Constructor.choose_coating(policy,2,weapon,source,work))
	source.values = [7]
	h.check("only unfinished choice retried",true,Constructor.choose_coating(policy,2,weapon,source,work) and work.effect == policy.pool[7] and source.bounds == [100,100,8,8])
	for patch: Dictionary in [{"chance":-1},{"chance":101},{"chance":2.5},{"chance":true},{"minimum_level":0},{"pool":[]},{"pool":[""]},{"pool":[12]},{"trigger":"arrow"},{"consume":"forever"},{"unknown":true}]:
		h.check("invalid policy "+str(patch),false,adapter.validate_record(POLICY,policy.merged(patch,true)).is_empty())
	for patch: Dictionary in [{"action":"disease"},{"save_type":"spell"},{"recipients":"living-self"},{"candidates":[]},{"candidates":[{},{}]}]:
		h.check("unsupported exposure "+str(patch),false,Enemy.Contacts.weapon_model(models[policy.pool[0]].merged(patch,true)))

static func verify(h, mode: String) -> void:
	var c: RefCounted = h.core
	var actual := {}
	var expected := 0
	for actor: String in c.enemies._actors:
		var resident: Dictionary = c.enemies._residents[c.enemies._actors[actor]]
		var kind: String = resident.request.archetype.trim_prefix("dungeon-")
		var state: Dictionary = c.items.equipment._actors.get(actor,{})
		var right := false
		for slot: Dictionary in state.get("items",{}).values():
			if slot.slot == "right-hand" and slot.hand_role in ["weapon","two-handed"]: right = true
		if kind in TYPES and right: expected += 1
		if not resident.has("inventory"): continue
		for item: Dictionary in c.items.collections._records(resident.inventory):
			if not item.state.has("coating"): continue
			var slot: Dictionary = state.get("items",{}).get(c.items._id_key(item.id),{})
			h.check("live right hand only "+actor,true,kind in TYPES and slot.get("slot") == "right-hand" and slot.hand_role in ["weapon","two-handed"] and c.items.coatings.compatible(item))
			actual[actor] = [kind,item.id,item.state.coating.effect]
	if mode.begins_with("high-"):
		var decisions: Dictionary = h.samples.back().coating_decisions
		h.check("all and only eligible rolls",[expected,actual.size()],[decisions.size(),decisions.values().filter(func(v): return not v[1].is_empty()).size()])
	if mode in MODES:
		h.check("all eligible equipped sources",expected,actual.size())
		h.check("specific winning poison",true,actual.size() > 1 and actual.values().all(func(row): return row[2] in pool(mode)))
	if mode == "high-classic": h.check("five fixed plus sixteen random eligible weapons",21,expected)
	h.observations.get_or_add("coatings",[]).append({"eligible":expected,"actors":actual,"streams":c.randomness.snapshot().sources})

static func pool(mode: String) -> Array:
	if mode == "poison-immediate": return [FATIGUE,INSTANT]
	return EXPANDED if mode == "high-poison-loose" else [BASE]

static func install(h) -> bool:
	if h.stage in ["returned","outside","reader"]: return true
	var mods: RefCounted = h.host.controller.mods
	var package: Dictionary = h.manifest(PACKAGE)
	package.capabilities = ["data.npc-archetypes-v1"]
	package.content = ["weapons.json"]
	h.write(mods.root.path_join("Mods/Coatings/mod.json"),JSON.stringify(package))
	var fields := {"chance":100,"pool":[BASE]}
	if h.case_mode in ["poison-play","poison-immediate"]:
		fields.minimum_level = 1
		fields.pool = pool(h.case_mode)
	Edits.patch(h,"Mods/Coatings/weapons.json",[{"id":POLICY,"value":fields}])
	if h.case_mode == "high-poison-loose":
		Edits.patch(h,"Overrides/weapons.json",[{"id":POLICY,"value":{"pool":EXPANDED,"trigger":"critical-melee","consume":"admission"}}])
	mods.rescan()
	mods.edit(PACKAGE,"toggle")
	h.check("coating package discovered and enabled",true,mods.pending().entries.any(func(e): return e.id == PACKAGE and e.enabled))
	return h.result().ok

static func published(h) -> bool:
	var reg: RefCounted = h.host.controller.providers.definitions
	var mods: RefCounted = h.host.controller.mods
	var row: Dictionary = reg.query(Enemy.DOMAIN,"catalog",POLICY).record
	var loose: bool = h.case_mode == "high-poison-loose"
	h.check("locked chance and pool",[PACKAGE,"@loose" if loose else PACKAGE,100,pool(h.case_mode)],[row.fields.chance.provider,row.fields.pool.provider,int(row.value.chance),row.value.pool])
	h.check("coating lock",true,mods.locked and not mods.rescan().ok)
	h.check("unrelated Shaman untouched",false,reg.query(Enemy.DOMAIN,"catalog",Enemy.COATINGS).record.value.loadouts.has("dungeon-orc-shaman-loadout"))
	return h.result().ok

static func source_for(c, actor: String, id: Dictionary) -> Dictionary:
	var scope: String = c.gates.session
	for slot: Dictionary in c.items.equipment.attack_sources(scope,actor).get("sources",[]):
		if slot.get("id") == id: return c.physical.capture_source(scope,actor,slot).get("source",{})
	return {}

static func hp(c, actor: String) -> int:
	return c.actors.vital_projection(c.gates.session,actor).current.health

## Controlled numeric boundary like enchanted_inventory_cases. Everything from
## the live weapon read through the real release runs in the normal owners.
static func contact(h, actor: String, target: String, source: Dictionary, label: String, amount := 1, critical := true, retry := false, kind := "positive") -> Dictionary:
	var c: RefCounted = h.core
	var p: RefCounted = c.physical
	var id := "coated-"+label
	var scope: String = c.gates.session
	var point: Vector3 = h.shell.placement.snapshot().position
	if target != c.player_actor: point = c.enemies.placement.sensory_pose(scope,target,c.world._ticket).position
	var player: bool = actor == c.player_actor
	var request := {"session":scope,"operation":id,"attack":id,"actor":actor,"target":target,"source":source,"direction":"left","elapsed_ms":500,"layout":c.world._ticket,"origin":"player" if player else "enemy","contact":{"point":point,"origin":point-Vector3.FORWARD},"aim":{"forward":Vector3.FORWARD,"origin":h.shell.placement.snapshot().position}}
	var slot := {"active":true,"id":"weapon"}
	var state := {"id":id,"request":request.duplicate(true),"attacker":p.model(actor),"defender":p.model(target),"slots":[slot],"next":0,"components":[],"shared_part":"","faults":{},"hold":0,"complete":false,"stop_attack":false,"termination":"","trace":[]}
	var before := hp(c,target)
	var started := Time.get_ticks_usec()
	var numeric: Dictionary = p._numeric_context(state,slot)
	if not numeric.ok:
		h.check("numeric context "+id,"ok",str(numeric))
		return {}
	var number := {"kind":kind,"D0":amount,"critical":critical,"part":"chest"}
	state.component = {"id":"weapon","numeric":{"input":numeric.value,"result":number},"draws":{},"hooks":{},"phase":"payload","outcomes":{},"requests":{},"Dp":amount,"source_broken":false,"trace":["numeric"]}
	p._targets[id] = state
	if retry:
		var provider: WeakRef = p._effects["magic.condition-contact-v1"]
		p._effects.erase("magic.condition-contact-v1")
		h.check("missing provider is technical","required_weapon_poison_provider",p.resolve(request).get("kind"))
		p._effects["magic.condition-contact-v1"] = provider
		h.check("missing provider spends nothing",true,c.items.inspect(scope,source.id).record.state.has("coating") and c.items.coatings.pending.is_empty())
		p.faults.after_payload_commit = true
		p.faults.after_coating_spend = true
		var lost: Dictionary = p.resolve(request)
		h.check("lost MAGIC result","physical_effect_ack_lost",lost.get("kind"))
		var held: Dictionary = c.conditions._states.duplicate(true)
		var draws: Dictionary = c.randomness.snapshot()
		h.check("locked through acknowledgement",true,not c.gates.simulation() and not c.conditions.capture_ready() and c.items.coatings.locked(source.id) and c.items.inspect(scope,source.id).record.state.has("coating") and hp(c,target) == before)
		h.check("save and transfer blocked during recovery",true,not c.begin_save_capture(c.saves,scope).ok and not c.items._begin({"actor":actor,"id":source.id}) and not c.items.visit_custody.settled())
		h.check("cannot replace request",false,p.resolve(request.merged({"target":actor},true)).ok)
		h.check("lost ITEM result","coating_ack_lost",p.resolve(request).get("kind"))
		h.check("no reroll or second admission",true,held == c.conditions._states and c.randomness.snapshot() == draws and c.items.coatings.locked(source.id) and not c.items.inspect(scope,source.id).record.state.has("coating") and hp(c,target) == before)
		p.faults.clear()
	var result: Dictionary = p.resolve(request)
	if not result.ok or result.receipt.components.is_empty():
		h.check("settled "+id,"ok",str(result))
		return {}
	var hit: Dictionary = result.receipt.components[0]
	var elapsed := Time.get_ticks_usec()-started
	var streams: Dictionary = c.randomness.snapshot()
	h.check("duplicate "+id,true,p.resolve(request) == result and streams == c.randomness.snapshot())
	var release: Dictionary = p.release_target(c.player_combat if player else c.combat,id)
	h.check("released "+id,true,release.ok and not p._targets.has(id) and c.items.coatings.pending.is_empty() and c.conditions.contacts.pending.is_empty() and c.conditions.contacts.work.is_empty())
	h.observations[id] = {"actor":actor,"target":target,"source":source.id,"before":before,"after":hp(c,target),"D0":hit.D0,"usec":elapsed,"payload":hit.outcomes.get("payload",{}),"trace":hit.trace}
	return hit

static func quick(h) -> void:
	verify(h,h.case_mode)
	if not h.result().ok: return
	var c: RefCounted = h.core
	var actors: Dictionary = h.observations.coatings.back().actors
	var dice := Fixed.new()
	dice.maximize = true
	var saved: RefCounted = c.randomness._active.sources["magic-conditions"]
	c.randomness._active.sources["magic-conditions"] = dice
	if h.case_mode == "poison-immediate": immediate(h,actors,dice)
	else:
		phases(h,actors,dice)
		if h.result().ok: defenses(h,actors,dice)
	c.randomness._active.sources["magic-conditions"] = saved

static func phases(h, actors: Dictionary, dice: Fixed) -> void:
	var c: RefCounted = h.core
	var actor: String = actors.keys()[0]
	var id: Dictionary = actors[actor][1]
	var target: String = c.player_actor
	var scope: String = c.gates.session
	var source := source_for(c,actor,id)
	h.check("real equipped melee weapon","weapon",source.get("kind"))
	if not h.result().ok: return
	var before: Dictionary = c.randomness.snapshot()
	for i in 20:
		c.items.equipment.combat_sources(scope,actor,source)
		c.items.inspect(scope,id)
	h.check("idle inspection",true,before == c.randomness.snapshot() and c.items.coatings.pending.is_empty())
	for miss: String in ["miss","ineffective","zero"]:
		contact(h,actor,target,source,miss,0,false,false,miss)
		h.check("retained "+miss,true,dice.bounds.is_empty() and c.items.inspect(scope,id).record.state.has("coating"))
		if not h.result().ok: return
	var health := hp(c,target)
	var hit := contact(h,actor,target,source,"retry",1,true,true)
	if hit.is_empty(): return
	h.check("admission before wear and intake",["numeric","payload","wear","strike","physical","reaction"],hit.trace)
	h.check("one full dose and one physical point",true,hp(c,target) == health-1 and hit.outcomes.payload.get("spent",false) and c.conditions._states.get(target,{}).size() == 1)
	h.check("only save and duration",[100,8],dice.bounds)
	if not h.result().ok: return
	h.check("plain native exposure keys",true,preload("res://scripts/save/bounded_json.gd").plain(c.conditions.persistence.capture_state()))
	var incumbent: Dictionary = c.conditions._states.duplicate(true)
	for other: String in actors:
		if other == actor: continue
		var second: Dictionary = actors[other][1]
		var selected := source_for(c,other,second)
		if selected.get("kind") != "weapon": continue
		var wear: int = c.items.inspect(scope,second).record.condition
		var proof: Dictionary = c.items._ordinary_proof
		var repeated := contact(h,other,target,selected,"coated",5)
		if repeated.is_empty(): return
		h.check("redundant exposure spent without refresh",true,incumbent == c.conditions._states and repeated.outcomes.payload.get("spent",false) and dice.bounds == [100,8,100])
		var after: int = c.items.inspect(scope,second).record.condition
		var uncoated := contact(h,other,target,source_for(c,other,second),"uncoated",5)
		h.check("next attack uncoated",true,not uncoated.is_empty() and dice.bounds == [100,8,100] and hp(c,target) == health-11)
		h.check("one wear each",true,wear-after == 1 and c.items.inspect(scope,second).record.condition == after-1)
		h.check("dose and ordinary wear keep current encounter proof",true,is_same(proof,c.items._ordinary_proof) and proof.get("revision") == c.items._serial)
		return
	h.check("second source",true,false)

static func facts(c) -> Dictionary:
	var weapons := {}
	for item: Dictionary in c.items._possessions.values():
		if item.kind == "weapon":
			weapons[item.id.number] = [item.profile,item.revision,item.condition,item.state.equipped,item.custody.duplicate(true),item.state.get("coating",{}).duplicate(true)]
	return {"weapons":weapons,"conditions":c.conditions.persistence.capture_state().states}

static func restored(h) -> void:
	var c: RefCounted = h.core
	var records: Dictionary = c.conditions._states.get(c.player_actor,{})
	h.check("no contact replay",0,c.randomness.snapshot().sources["magic-conditions"].logical_count)
	h.check("fresh process has no in-flight work",true,c.conditions.capture_ready() and c.items.coatings.pending.is_empty())
	h.check("native poison count",0 if h.stage == "returned" else 1,records.size())
	if h.stage == "reader" and records.size() == 1:
		var record: Dictionary = records.values()[0]
		var id := {"category":"item","number":record.source.item}
		var item: Dictionary = c.items.inspect(c.gates.session,id).record
		h.check("spent original stays spent in dead caster's custody",true,c.corpses.current(c.gates.session,record.source.caster) and not item.state.has("coating") and record.state == "waiting" and record.sequence == 0)
		h.check("caster attribution survives death",record.source.caster,c.conditions.source_attribution(c.gates.session,c.player_actor,record.id).value.source)
	else:
		h.check("restored unused doses",20 if h.stage == "outside" else 21,c.items._possessions.values().filter(func(r): return r.state.has("coating") and c.items.coatings.compatible(r)).size())

static func invalid(h, id: Dictionary) -> void:
	var c: RefCounted = h.core
	var a: RefCounted = c.items
	var scope: String = c.gates.session
	var token: int = c.gates.acquire("dose-check",scope,["simulation","input"])
	var saved: Dictionary = a.persistence.capture_native_checkpoint(c.provider,scope)
	c.gates.release(token,"dose-check")
	h.check("real ITEM payload available",true,saved.ok)
	if not saved.ok:
		h.observations.capture_error = saved
		return
	var row: Dictionary = saved.payload.possessions.filter(func(r): return r.id == id)[0]
	var original: Dictionary = row.state.coating.duplicate(true)
	h.check("individual weapon cannot stack",false,a.collections._policy(row).eligible)
	h.check("valid ITEM checkpoint",true,a.persistence.validate_payload(saved.payload).ok)
	for change: Dictionary in [{"effect":"inflict-disease-plague"},{"policy":"missing-dose"},{"signature":"0".repeat(64)},{"consume":"infinite"},{"extra":true}]:
		row.state.coating = original.merged(change,true)
		h.check("corrupt dose refused "+str(change.keys()),false,a.persistence.validate_payload(saved.payload).ok)
	var other: Dictionary = saved.payload.possessions.filter(func(r): return r.id != id and r.state.has("coating"))[0]
	row.state.coating = other.state.coating
	h.check("transplanted signature refused",false,a.persistence.validate_payload(saved.payload).ok)
	h.check("failed candidates never mutate live dose",original,a.inspect(scope,id).record.state.coating)

static func kill(h, actor: String) -> Dictionary:
	var c: RefCounted = h.core
	var t := preload("res://tests/ph_rest_cases.gd").new()
	t.core = c
	t.controlled_damage(actor,100000)
	h.checks.append_array(t.checks)
	await h.frames(6)
	h.shell.interaction_targets.synchronize()
	await h.frames(2)
	var corpse: Dictionary = c.corpses.projection(c.gates.session,actor)
	h.check("actual corpse "+actor,true,corpse.get("ready",false))
	return corpse if corpse.get("ready",false) else {}

static func play(h) -> void:
	var c: RefCounted = h.core
	var scope: String = c.gates.session
	var actors: Dictionary = h.observations.coatings.back().actors
	var loose: bool = h.case_mode == "high-poison-loose"
	var effect := EXTRA if loose else BASE
	var candidates: Array = actors.keys().filter(func(a): return actors[a][2] == effect and source_for(c,a,actors[a][1]).get("kind") == "weapon")
	h.check("two live winners",true,candidates.size() >= 2)
	if not h.result().ok: return
	var actor: String = candidates[0]
	var id: Dictionary = actors[actor][1]
	invalid(h,id)
	if not h.result().ok or not await h._save("returned"): return
	var source := source_for(c,actor,id)
	var saved: RefCounted = c.randomness._active.sources["magic-conditions"]
	var dice := Fixed.new()
	dice.maximize = true
	c.randomness._active.sources["magic-conditions"] = dice
	if loose:
		# Only an eligible critical may need the condition provider.
		var provider: WeakRef = c.physical._effects["magic.condition-contact-v1"]
		c.physical._effects.erase("magic.condition-contact-v1")
		var plain := contact(h,actor,c.player_actor,source,"noncritical",1,false)
		c.physical._effects["magic.condition-contact-v1"] = provider
		if plain.is_empty():
			c.randomness._active.sources["magic-conditions"] = saved
			return
		h.check("critical gate excludes ordinary hit",true,dice.bounds.is_empty() and c.items.inspect(scope,id).record.state.has("coating"))
		source = source_for(c,actor,id)
		dice.maximize = false
		dice.values = [0]
		var saved_hit := contact(h,actor,c.player_actor,source,"saved")
		h.check("admission policy keeps resisted dose",true,saved_hit.get("outcomes",{}).get("payload",{}).get("spent",true) == false and c.items.inspect(scope,id).record.state.has("coating") and c.conditions._states.is_empty())
		source = source_for(c,actor,id)
		dice.maximize = true
	var pre: Dictionary = c.items.inspect(scope,id).record
	var hit := contact(h,actor,c.player_actor,source,"dead-source",5)
	c.randomness._active.sources["magic-conditions"] = saved
	if hit.is_empty() or not h.result().ok: return
	var records: Dictionary = c.conditions._states.get(c.player_actor,{})
	h.check("spent before wear",true,hit.outcomes.payload.get("spent",false) and hit.actual_loss == 5 and records.size() == 1)
	h.check("one point of wear",pre.condition-1,c.items.inspect(scope,id).record.condition)
	if not h.result().ok: return
	var condition: Dictionary = records.values()[0]
	h.check("exact hidden attribution",["waiting","hidden",actor,effect,id.number],[condition.state,condition.knowledge,condition.source.caster,condition.source.effect,condition.source.item])
	var bad: Dictionary = c.conditions.persistence.capture_state()
	h.check("plain native condition candidate",true,preload("res://scripts/save/bounded_json.gd").plain(bad) and c.conditions.persistence.save_validate(bad).ok)
	bad.states[c.player_actor][condition.id].source.item = actors[candidates[1]][1].number
	h.check("forged source rejected",false,c.conditions.persistence.save_validate(bad).ok)
	var corpse: Dictionary = await kill(h,actor)
	if corpse.is_empty() or not h.result().ok: return
	h.check("spent weapon reaches remains",true,c.items.collections._records(corpse.container).any(func(i): return i.id == id and not i.state.has("coating")))
	if not h.result().ok or not await h._save("reader"): return
	await loot(h,candidates,actors)
	if not h.result().ok: return
	if loose: extra_contacts(h,actors)
	else: await depart(h)

static func loot(h, candidates: Array, actors: Dictionary) -> void:
	var c: RefCounted = h.core
	var actor: String = candidates[1]
	var id: Dictionary = actors[actor][1]
	var scope: String = c.gates.session
	var before: Dictionary = c.items.inspect(scope,id).record
	var corpse: Dictionary = await kill(h,actor)
	if corpse.is_empty(): return
	var item: Dictionary = c.items.inspect(scope,id).record
	h.check("defeated before use",true,item.custody.container == corpse.container and item.state.coating == before.state.coating and not item.state.equipped)
	if not h.result().ok: return
	var visit := preload("res://tests/ph_visit_checks.gd").new()
	if h.case_mode == "high-poison-loose":
		if not await refused_equip(h,visit,corpse.corpse,item): return
	if not await visit._take(h,corpse.corpse,item,"equip"): return
	var recovered: Dictionary = c.items.inspect(scope,id).record
	h.check("same coated possession directly equipped",true,recovered.custody.container == c.interactions._context.inventory and recovered.state.equipped and recovered.state.coating == before.state.coating)
	h.observations.recovered = [actor,id,recovered.profile,recovered.condition,recovered.state.coating]

static func refused_equip(h, visit: RefCounted, corpse: String, item: Dictionary) -> bool:
	var c: RefCounted = h.core
	var view: RefCounted = h.shell.view
	var eye: Vector3 = view.committed_eye
	var pose: Dictionary = view.capture_facing(c.gates.session)
	var point: Vector3 = h.shell.interaction_targets.instances[corpse].global_position
	var ui: RefCounted = h.shell.inventory_view
	var opened: bool = visit._activate(h,corpse,point,{},"",true)
	h.check("loot available for refusal",true,opened and ui.active())
	if opened and ui.active():
		var before: Dictionary = c.randomness.snapshot()
		var cues: int = h.host.controller.providers.inventory_art.equip_submissions
		var access_eye: Vector3 = view.committed_eye
		h.shell.render()
		view.place_origin(access_eye)
		ui.set_mode("equip")
		var refused: Dictionary = ui.activate(ui._capture(item,ui.context.remote,"head"))
		h.check("incompatible weapon slot","incompatible_slot",refused.kind)
		h.check("refusal preserves dose and custody",true,c.items.inspect(c.gates.session,item.id).record == item and c.randomness.snapshot() == before and h.host.controller.providers.inventory_art.equip_submissions == cues)
		if not ui.feedback.is_empty(): ui.dismiss_feedback()
		ui.close()
	view.place_origin(eye)
	view.place_facing(c.gates.session,pose)
	h.shell.render()
	await h.frames(3)
	return h.result().ok

static func defenses(h, actors: Dictionary, dice: Fixed) -> void:
	var c: RefCounted = h.core
	var target: String = c.player_actor
	var scope: String = c.gates.session
	var remaining: Array = actors.keys().filter(func(a): return c.items.inspect(scope,actors[a][1]).record.state.has("coating") and source_for(c,a,actors[a][1]).get("kind") == "weapon")
	h.check("four fresh weapons",true,remaining.size() >= 4)
	if not h.result().ok: return
	var race: String = c.actors._actors[target].record.identity.race
	var defense: Dictionary = c.health_effects._policy.races[race]
	var original: int = defense.immunity
	var health := hp(c,target)
	for mode in ["immune","ward","save","break"]:
		var actor: String = remaining.pop_front()
		var id: Dictionary = actors[actor][1]
		var item: Dictionary = c.items._possessions[c.items._id_key(id)]
		if mode == "break":
			item.condition = 1
			item.revision += 1
		var source := source_for(c,actor,id)
		h.check("stale hand refused "+mode,false,c.physical.source_valid(actor,source.merged({"equipment_revision":source.equipment_revision-1},true)).valid)
		# Temporary owner inputs. Keep the physical, MAGIC and ITEM adapters.
		if mode in ["immune","ward"]:
			c.timed_effects._states[target] = {"ward":{"order":1,"model":{"action":"elemental-resistance","element":"poison","stacking":"independent"},"power":100}}
		if mode == "immune": defense.immunity = original | 4
		if mode == "save":
			dice.maximize = false
			dice.values = [0]
		dice.bounds.clear()
		var hit := contact(h,actor,target,source,mode,5)
		dice.maximize = true
		defense.immunity = original
		if mode in ["immune","ward"]: c.timed_effects._states.erase(target)
		if hit.is_empty(): return
		h.check("ordered save "+mode,[] if mode == "immune" else [100],dice.bounds)
		var current: Dictionary = c.items.inspect(scope,id).record
		h.check("settled refusal spends "+mode,true,hit.outcomes.payload.get("spent",false) and hit.outcomes.payload.kind == "resisted" and not current.state.has("coating"))
		if mode == "break": h.check("wear breaks after spending",true,current.condition == 0 and not current.state.equipped)
		if not h.result().ok: return
	h.check("no cancelled physical health",health-20,hp(c,target))

static func extra_contacts(h, actors: Dictionary) -> void:
	var c: RefCounted = h.core
	var saved: RefCounted = c.randomness._active.sources["magic-conditions"]
	var dice := Fixed.new()
	dice.maximize = true
	c.randomness._active.sources["magic-conditions"] = dice
	extras(h,actors,dice)
	c.randomness._active.sources["magic-conditions"] = saved

static func extras(h, actors: Dictionary, dice: Fixed) -> void:
	var c: RefCounted = h.core
	var scope: String = c.gates.session
	var quick: Array = actors.keys().filter(func(a): return actors[a][2] == INSTANT and source_for(c,a,actors[a][1]).get("kind") == "weapon")
	var sleepy: Array = actors.keys().filter(func(a): return actors[a][2] == FATIGUE and source_for(c,a,actors[a][1]).get("kind") == "weapon")
	h.check("expanded pool reached three distinct poisons",true,not quick.is_empty() and not sleepy.is_empty())
	if not h.result().ok: return
	var culprit: String = quick[0]
	var player: String = c.player_actor
	var before := hp(c,player)
	var hit := contact(h,culprit,player,source_for(c,culprit,actors[culprit][1]),"instant",1)
	if hit.is_empty(): return
	h.check("immediate full nine plus physical intake",true,hit.actual_loss == 1 and hp(c,player) == before-10 and hit.outcomes.payload.spent and dice.bounds == [100,4,9])
	h.check("independent ongoing types",true,c.conditions._states[player].size() == 2)
	if not h.result().ok: return
	var attacker: String = sleepy[0]
	var target: String = quick[0]
	var prior: int = c.actors.vital_projection(scope,target).current.fatigue
	dice.maximize = false
	dice.values = [99,0,0]
	var fatigue := contact(h,attacker,target,source_for(c,attacker,actors[attacker][1]),"infighting",1)
	if fatigue.is_empty(): return
	h.check("nondepleting Somnalius retains NPC fatigue owner",true,fatigue.outcomes.payload.spent and c.actors.vital_projection(scope,target).current.fatigue == prior-640 and c.conditions._states[target].values()[0].source.caster == attacker)


## Save after looting. A distinct reader loads dormant ITEM custody and
## a retired caster, then cancels a return with real coated candidates.
static func depart(h) -> void:
	if not await h._approach():
		h.check("return to arch with recovered dose",true,false)
		return
	if not await h._cross("exit") or not await h._walk_outside(): return
	if not h.result().ok: return
	h.check("dormant visit and one carried dose",true,not h.core.world.visit.dormant.is_empty() and carried(h.core).size() == 1)
	if h.result().ok: await h._save("outside")

static func carried(c) -> Array:
	return c.items.collections._records(c.interactions._context.inventory).filter(func(i): return i.state.has("coating"))

static func reenter(h) -> bool:
	var c: RefCounted = h.core
	var course: RefCounted = h.elevated
	var before := carried(c)
	var record: Dictionary = c.conditions._states[c.player_actor].values()[0]
	var source: Dictionary = record.source.duplicate(true)
	var prior: Array = c.items._possessions.values().filter(func(i): return i.state.has("coating") and i.custody.container != c.interactions._context.inventory).map(func(i): return i.id)
	h.check("nineteen dormant plus one carried dose",[19,1],[prior.size(),before.size()])
	if not h.result().ok: return false
	course.pause_action = "escape"
	if not await course.refusal(h,"escape"): return false
	var reserved: Dictionary = c.world.visit._reserved.coatings.duplicate(true)
	h.check("one decision per private item",true,not reserved.is_empty() and reserved.size() == h.observations.parked.size())
	if not h.result().ok or not await course.enter(h): return false
	var decisions: Dictionary = h.samples.back().coating_decisions
	for key in reserved: h.check("same dose after cancellation "+key,reserved[key],decisions.get(key))
	for id in h.observations.parked + prior + [{"category":"item","number":source.item}]:
		h.check("retired item "+id.number,false,c.items.inspect(c.gates.session,id).ok)
	h.check("carried possession and dose unchanged",before,carried(c))
	var origin: Dictionary = c.conditions.source_attribution(c.gates.session,c.player_actor,record.id)
	h.check("attribution outlives spent weapon and departed caster",true,not c.enemies._actors.has(source.caster) and origin.ok and origin.value.source == source.caster)
	return h.result().ok


## Exercise the distinction between a rejected NPC fatigue change, a
## technical failure and a lethal first tick, after actual equipment setup.
static func immediate(h, actors: Dictionary, dice: Fixed) -> void:
	var c: RefCounted = h.core
	var scope: String = c.gates.session
	var eligible: Array = actors.keys().filter(func(a): return source_for(c,a,actors[a][1]).get("kind") == "weapon")
	var tired: Array = eligible.filter(func(a): return actors[a][2] == FATIGUE)
	var lethal: Array = eligible.filter(func(a): return actors[a][2] == INSTANT)
	h.check("fatigue and instant weapons",true,not tired.is_empty() and not lethal.is_empty() and eligible.size() >= 4)
	if not h.result().ok: return
	var exhausted: String = eligible.filter(func(a): return a not in [tired[0],lethal[0]])[0]
	var fragile: String = eligible.filter(func(a): return a not in [tired[0],lethal[0],exhausted])[0]
	var lab := preload("res://tests/magic_casting_cases.gd").Laboratory.new()
	lab.core = weakref(c)
	var bound: Dictionary = c._validate_vital_bindings([{"role":"weapon-targets","owner":"CHAR","lifetime":"session","ready":true,"provider":lab,"vital_intake":"casting-laboratory"}])
	c._vital_bindings.merge(bound.bindings,true)
	h.check("low NPC fatigue",true,lab.set_pool(exhausted,"fatigue",64).ok)
	h.check("low NPC health",true,lab.set_pool(fragile,"health",2).ok)
	for key in bound.bindings: c._vital_bindings.erase(key)
	if not h.result().ok: return
	var before := hp(c,exhausted)
	var id: Dictionary = actors[tired[0]][1]
	var hit := contact(h,tired[0],exhausted,source_for(c,tired[0],id),"depletion")
	if hit.is_empty(): return
	h.check("explicit pre-mutation refusal",true,h.diagnostics.has("unsupported-npc-fatigue-depletion") and c.actors.vital_projection(scope,exhausted).current.fatigue == 64)
	h.check("admitted illness and physical impact complete",true,hit.outcomes.payload.kind == "applied" and hit.outcomes.payload.spent and hp(c,exhausted) == before-1 and not c.resource_consequences.active() and c.gates.simulation() and c.conditions.capture_ready())
	if not h.result().ok: return
	var row: Dictionary = c.conditions._states[exhausted].values()[0]
	var clock := Deadline.new()
	var ticked := clock.advance(c,int(row.next_ms)-int(c.calendar.query().timestamp)+1)
	h.check("later refusal completes calendar tick",true,ticked and h.diagnostics.count("unsupported-npc-fatigue-depletion") == 2 and c.actors.vital_projection(scope,exhausted).current.fatigue == 64 and c.conditions._states[exhausted][row.id].sequence == 2 and c.conditions.capture_ready())
	if not h.result().ok: return
	id = actors[lethal[0]][1]
	var blade: Dictionary = c.items.inspect(scope,id).record
	hit = contact(h,lethal[0],fragile,source_for(c,lethal[0],id),"lethal")
	if hit.is_empty(): return
	h.check("lethal payload stops before wear and physical intake",true,hp(c,fragile) == 0 and hit.trace == ["numeric","payload"] and hit.actual_loss == 0 and hit.outcomes.payload.spent and c.items.inspect(scope,id).record.condition == blade.condition)
	h.check("terminal effect released",true,c.conditions.capture_ready() and not c.conditions._states.has(fragile))
