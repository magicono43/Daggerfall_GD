extends RefCounted
## Controlled assignments at survey-lock use normal PH fixture grants and
## player controls. No enemy, receiver, collection or save provider doubles.
const Alchemy = preload("res://scripts/data/alchemy.gd")
const Bundle = preload("res://scripts/save/generation_bundle.gd")
const Equal = preload("res://scripts/data/actor_input_formats.gd")
const KEYS := [221871,239524,4975678,5017404,5188896,111516185,4826108,216843,224588,220192,240081,4937012,228890,221117,4870452,5361377,112080144,4842851,4815872,2031019196]
const GROUPS := {
	"c1":[33,35,38,39,40,41,42,43,44,45,50,51,53,54,61],"c2":[46,47,48,49,52],"c3":[34,36,37],
	"p1":[8,9,10,11,12,13,14,15,16,17,18,19,20,23,25],
	"p2":[8,9,10,11,12,13,15,16,17,21,22,24,26,27,28,29,30,31,32],
	"m1":[55,56,57,58,59,60,62,63,64],"m2":[76,77]
}
const HEAL := "potion-4975678"
const PAPER := "recipe-4975678"
const WARD := "potion-221117"
const PURIFY := "potion-2031019196"
const TWIGS := "dfu-item-008"
const DIAMOND := "dfu-item-003"
const STAMINA := "potion-221871"
const FREE := "potion-4870452"

static func install(t: RefCounted) -> void:
	var mods: RefCounted = t.host.controller.mods
	var root: String = mods.root.path_join("Mods/Alchemy")
	var package: Dictionary = t.manifest("alchemy.review")
	package.capabilities = ["data.loot-v1","data.item-construction-v1"]
	package.content = ["pools.json","loot.json"]
	var stages := []
	var pools := []
	var counts := {HEAL:3,WARD:1,PURIFY:1,TWIGS:2,PAPER:1,DIAMOND:1}
	if t.stage == "alchemy-writer":
		counts[STAMINA] = 1
		counts[FREE] = 1
	for key: String in counts:
		var id := "test-"+key
		pools.append({"id":id,"value":{"schema":"loot-v1","kind":"pool","provider":"item.generated-v1","candidates":[key],"provenance":{"source":"Explicit alchemy qualification"}}})
		stages.append({"id":id,"mode":"guaranteed","chance":100,"count":counts[key],"pool":id,"provenance":{"source":"Controlled assignment"}})
	t.patch_file(root.path_join("pools.json"),"item.loot",pools,"add","catalog")
	var table: Dictionary = t.stock("items/loot.json","ph-ordinary-table")
	for key: String in table.chances: table.chances[key] = 0
	t.patch_file(root.path_join("loot.json"),"item.loot",[
		{"id":"ph-ordinary-table","value":{"chances":table.chances,"gold":[0,0]}},
		{"id":"ph-ordinary-treasure","value":{"table":"ph-ordinary-table","stages":stages,"pools":{}}}],"patch","catalog")
	if t.stage == "alchemy-writer":
		var ward: Dictionary = t.stock("items/alchemy.json",WARD).special
		var paper: Dictionary = t.stock("items/alchemy.json",PAPER).special
		ward.identified = false
		ward.potency = 2
		paper.ingredients["dfu-item-016"] = 2
		# Real self-delivery under two active restrictions. Only these two
		# explicit package overrides add harmful secondary effects.
		var stamina: Dictionary = t.stock("items/alchemy.json",STAMINA).special
		var freedom: Dictionary = t.stock("items/alchemy.json",FREE).special
		stamina.identified = true
		stamina.label = {"en":"Trial Stamina","fr":"Endurance"}
		freedom.identified = true
		freedom.label = {"en":"Trial Freedom","fr":"Liberté"}
		var services := []
		for effect in ["paralysis","silence"]:
			var template: Dictionary = t.stock("magic/timed_spells.json",effect)
			template.services.potions = true
			services.append({"id":effect,"value":{"services":template.services}})
			var settings := {"duration":{"base":10,"plus":0,"per_level":1},"chance":{"base":0,"plus":0,"per_level":1}}
			stamina.effects.append({"effect":effect,"provider":template.provider,"version":template.provider_version,"variant":template.variants[0],"settings":settings})
		freedom.effects.append(stamina.effects[1])
		package.capabilities.append("data.magic-definitions-v1")
		package.content.append_array(["settings.json","services.json"])
		t.patch_file(root.path_join("services.json"),"magic.definitions",services,"patch","catalog")
		t.patch_file(root.path_join("settings.json"),"item.construction",[
			{"id":WARD,"value":{"special":ward}},{"id":PAPER,"value":{"special":paper}},
			{"id":STAMINA,"value":{"special":stamina}},{"id":FREE,"value":{"special":freedom}}])
		ward.potency = 3
		freedom.label = {"en":"Loose Freedom","fr":"Libre"}
		t.patch_file(mods.root.path_join("Overrides/alchemy.json"),"item.construction",[{"id":WARD,"value":{"special":ward}},{"id":FREE,"value":{"special":freedom}}])
	else:
		var invalid: Dictionary = t.stock("items/alchemy.json",HEAL).special
		invalid.effects[0].settings.magnitude.plus_max = 2147483647
		package.content.append("overflow.json")
		t.patch_file(root.path_join("overflow.json"),"item.construction",[{"id":HEAL,"value":{"special":invalid}}])
		t.patch_file(mods.root.path_join("Overrides/notes.json"),"item.construction",[{"id":HEAL,"value":{"provenance":{"source":"Later valid note"}}}])
	t.write(root.path_join("mod.json"),JSON.stringify(package))
	mods.rescan()
	if not mods.rows().any(func(row): return row.id == package.id and row.enabled): mods.edit(package.id,"toggle")

static func recover(t: RefCounted) -> bool:
	var controller: RefCounted = t.host.controller
	var definitions: RefCounted = controller.providers.definitions
	var failed: Dictionary = controller.prepared_content
	var broken: Array = failed.get("issues",[]).filter(func(issue): return issue.get("source") == HEAL and issue.reason.contains("magnitude"))
	t.check("Impossible magnitude blocks publication",true,not failed.ok and definitions._active.is_empty())
	t.check("Installed dose blamed despite later provenance",true,broken.size() == 1 and broken[0].omittable and broken[0].provider.provider == "alchemy.review")
	if not t.result().ok:
		t.observations.failure = failed
		return false
	t.check("Only invalid file omitted",true,definitions.omit(broken[0].token,failed.ticket,controller.mods).ok)
	controller.check_content()
	t.check("Clean composition prepared",true,controller.prepared_content.ok)
	if not controller.prepared_content.ok: return false
	var candidate: Dictionary = definitions.candidate_domains(controller.prepared_content.ticket,["item.construction"])
	var row: Dictionary = candidate.resources["item.construction:profiles"].records[HEAL]
	t.check("Later provenance and correct dose retained",["@loose",9],[row.fields.provenance.provider,int(row.value.special.effects[0].settings.magnitude.plus_max)])
	return t.result().ok

static func verify_sources(t: RefCounted) -> bool:
	var registry: RefCounted = t.core.items.definitions
	var start: Dictionary = t.core.randomness.snapshot()
	for id: String in GROUPS:
		var pool: Dictionary = registry.query("item.loot","catalog","special-"+id)
		t.check("Distinct eligible identities "+id,GROUPS[id].map(func(n): return "dfu-item-%03d" % n),pool.get("record",{}).get("value",{}).get("candidates"))
	for kind in ["recipe","potion"]:
		var pool: Dictionary = registry.query("item.loot","catalog","special-"+kind)
		t.check("Explicit "+kind+" pool",KEYS.map(func(n): return kind+"-"+str(n)),pool.get("record",{}).get("value",{}).get("candidates"))
	var modded: bool = t.stage == "alchemy-writer"
	for key in KEYS:
		var id := "recipe-"+str(key)
		var recipe: Dictionary = t.core.items.definition(id)
		var potion: Dictionary = t.core.items.definition("potion-"+str(key))
		var index: Dictionary = registry.query("magic.definitions","catalog",id)
		t.check("Resolved paper, bottle and primary effect "+id,true,recipe.ok and potion.ok and index.ok)
		if not t.result().ok: return false
		var spec: Dictionary = potion.record.value.special
		var instructions: Dictionary = recipe.record.value.special
		var ids: Array = instructions.ingredients.keys()
		ids.sort()
		var legacy := 17
		for ingredient: String in ids:
			for n in int(instructions.ingredients[ingredient]):
				legacy = (legacy*23+int(ingredient.get_slice("-",2)))&0xffffffff
		if modded and id == PAPER:
			t.check("Package multiset and quantity-aware paper",true,recipe.record.fields.special.provider == "alchemy.review" and Alchemy.recipe_text({"recipe":id},registry).contains("Red Berries x2"))
		else: t.check("Independent classic key from all sorted ingredient IDs "+id,key,legacy)
		var effects := []
		for e: Dictionary in spec.effects:
			effects.append({"effect":e.effect,"variant":e.variant,"settings":e.settings})
			t.check("MAGIC effect admission "+id+" "+e.effect,true,t.core.health_effects.validate_component(effects[-1],1).ok)
		t.check("Published potion and supported receiver "+id,true,index.record.value.effect == effects[0].effect and t.core.health_effects.compatibility({"effects":effects,"element":"magic","target":"self"}).ok)
	t.check("Diagnostics leave live randomness untouched",start,t.core.randomness.snapshot())
	var ward: Dictionary = t.core.items.definition(WARD).record
	if modded: t.check("Later loose potency",["@loose",3],[ward.fields.special.provider,int(ward.value.special.potency)])
	var malformed: Dictionary = ward.value.duplicate(true)
	malformed.special.effects[0].version = "2.0.0"
	t.check("Unsupported component version fails before publication",false,Alchemy.reason(malformed).is_empty())
	var sources := {"item.construction:profiles":{"records":{WARD:ward}}}
	t.check("Absent paper reference fails validation",true,not Alchemy.issues(sources).is_empty())
	var broken: Dictionary = registry.query("magic.definitions","catalog","resist-poison").record.duplicate(true)
	broken.value.services.potions = false
	broken.fields.services = {"token":"test-services","provider":"bad-services"}
	broken.fields.provenance = {"token":"later-provenance","provider":"good-provenance"}
	sources["magic.definitions:catalog"] = {"records":{"resist-poison":broken}}
	t.check("Bad service patch blamed despite later documentation edit",true,Alchemy.issues(sources).any(func(issue): return issue.token == "test-services" and issue.omittable))
	broken.value.services.potions = true
	sources["magic.timed:profiles"] = {"records":{"resist-poison":registry.query("magic.timed","profiles","resist-poison").record}}
	var impossible := ward.duplicate(true)
	impossible.value.special.potency = 1000000
	impossible.value.special.effects[0].settings.duration.plus = 2147483647
	impossible.fields.special = {"token":"test-dose","provider":"bad-potency"}
	sources["item.construction:profiles"].records[WARD] = impossible
	t.check("Impossible dose rejected at publication validation",true,Alchemy.issues(sources).any(func(issue): return issue.token == "test-dose" and issue.reason.contains("duration")))
	var excessive: Dictionary = t.core.items.definition(HEAL).record.duplicate(true)
	excessive.value.special.potency = 1000000
	excessive.value.special.effects[0].settings.magnitude.plus_max = 2147483647
	t.check("Fixed magnitude bound enforced",false,Alchemy._power_issue(excessive,excessive.value.special.effects[0],{}).is_empty())
	return t.result().ok

static func _matches(t: RefCounted, box: Dictionary, profile: String) -> Array:
	return t.core.items.collections._records(box).filter(func(item): return item.profile == profile)

static func _key(item: Dictionary) -> String:
	return "item-carried-"+item.id.category+"-"+item.id.number

static func _paint(t: RefCounted) -> void:
	t.shell.render()
	await t.frames(3)

static func _take(t: RefCounted, box: Dictionary) -> bool:
	var ui: RefCounted = t.shell.inventory_view
	var items: RefCounted = t.core.items
	var bottles := _matches(t,box,HEAL)
	t.check("Three physical doses before retrieval",3,bottles.size())
	if not t.result().ok: return false
	var remote: Dictionary = ui._capture(bottles[0],ui.context.remote)
	var owner: Object = ui.requester.get_ref()
	t.check("Ordinary treasure permits a direct drink",true,items.resolve_use(owner,remote).ok)
	for forged: Dictionary in [{"quantity":2},{"world_access":"replaced"},{"content":-1},{"binding":-1},{"actor":"other"},{"remote":false},{"item_revision":-1},{"inventory":ui.context.inventory}]:
		t.check("Reject forged "+str(forged.keys()[0]),false,items.use_item(owner,remote.merged(forged,true)).ok)
	t.core.health_effects.faults.before_drink = true
	var failed: Dictionary = items.use_item(owner,remote)
	t.check("Failed preparation preserves the exact unit and releases its ticket",true,not failed.ok and t.core.health_effects.capture_ready() and items.inspect(remote.session,remote.id).record == bottles[0])
	var paper: Dictionary = _matches(t,box,PAPER)[0]
	var remote_paper: Dictionary = ui._capture(paper,ui.context.remote)
	t.check("Accessible paper can be selected without taking it",true,Alchemy.possessed_recipe(t.core,owner,remote_paper).ok)
	for entry: Dictionary in items.collections._records(box):
		if entry.profile == PURIFY: continue
		var result: Dictionary = ui.activate(ui._capture(entry,ui.context.remote))
		t.check("Grab "+entry.profile+" "+entry.id.number,true,result.ok)
		if not result.ok:
			t.observations.grab_failure = result
			return false
	t.check("Former paper selection is stale",false,Alchemy.possessed_recipe(t.core,owner,remote_paper).ok)
	t.check("Only the remote drink remains",[PURIFY],items.collections._records(box).map(func(r): return r.profile))
	await _paint(t)
	await t.pointer_button("filter-ingredients")
	var twigs := _matches(t,ui.context.inventory,TWIGS)
	t.check("Two compatible units, real ingredient filter",true,twigs.size() == 1 and twigs[0].quantity == 2 and twigs[0].weight_kg == 0.5 and ui.buttons.has(_key(twigs[0])))
	var diamonds := _matches(t,ui.context.inventory,DIAMOND)
	t.check("Plain gem is an ingredient",true,diamonds.size() == 1 and ui.buttons.has(_key(diamonds[0])))
	if not t.result().ok: return false
	# A detached disclosure check. Enchantment grant and actual Identify
	# exercise the full state machinery in their own course.
	var hidden: Dictionary = diamonds[0].duplicate(true)
	hidden.state.enchanted = true
	hidden.state.knowledge = {"identity":false}
	t.check("Filter does not expose an unknown gem enchantment",true,ui._matches_category(hidden))
	hidden.state.knowledge.identity = true
	t.check("Identified magical gem leaves the ingredients list",false,ui._matches_category(hidden))
	t.check("No invented edible action","unsupported_use",items.resolve_use(owner,ui._capture(twigs[0],ui.context)).kind)
	await t.stock_capture("alchemy-ingredient")
	await t.pointer_button("filter-misc")
	await t.pointer_button("mode-use")
	var stack := _matches(t,ui.context.inventory,HEAL)
	t.check("Three homogeneous doses in one carried stack",true,stack.size() == 1 and stack[0].quantity == 3 and ui.buttons.has(_key(stack[0])))
	if not t.result().ok: return false
	t.check("Retrieved stock label","Potion of Healing",items.utility.disclosure(stack[0]).name)
	var visible: Dictionary = stack[0]
	var hidden_copy := visible.duplicate(true)
	hidden_copy.state.knowledge.identity = false
	t.check("Identified Info resolves stack price and weight","Potion of Healing\nWorth: 150 gold\nWeight: 0.75 kilograms",preload("res://scripts/ui/inventory_info.gd").describe(ui,visible))
	var art: RefCounted = t.host.controller.providers.inventory_art
	var unknown_icon: Dictionary = art.item_icon(hidden_copy)
	var ward_icon: Dictionary = art.item_icon(_matches(t,ui.context.inventory,WARD)[0])
	var known_icon: Dictionary = art.item_icon(visible)
	if t.stage == "alchemy-writer":
		var ward: Dictionary = _matches(t,ui.context.inventory,WARD)[0]
		t.check("Explicitly hidden ward masks price and identity","Potion of Unknown Powers\nWeight: 0.25 kilograms",preload("res://scripts/ui/inventory_info.gd").describe(ui,ward))
		t.check("Unknown bottles share neutral art",true,unknown_icon.ok and ward_icon.ok and unknown_icon.record == 11 and unknown_icon.texture == ward_icon.texture)
	t.check("Known Healing bottle uses its own appearance",true,known_icon.ok and known_icon.record == 15 and known_icon.texture != unknown_icon.texture)
	var changed: Dictionary = stack[0].duplicate(true)
	var contents: Dictionary = JSON.parse_string(changed.state.contents.payload)
	contents.potency = 3
	changed.state.contents.payload = Alchemy._payload(contents)
	var key: Dictionary = items.collections.compatibility_key(stack[0])
	t.check("Same profile, different contents or knowledge cannot collapse",true,key != items.collections.compatibility_key(changed) and key != items.collections.compatibility_key(hidden_copy))
	await t.pointer_button("mode-info")
	await t.pointer_button(_key(stack[0]))
	await t.stock_capture("alchemy-known")
	await t.pointer_button("notice/dismiss")
	await t.pointer_button("mode-use")
	var stale: Dictionary = ui._capture(stack[0],ui.context)
	ui.open_quantity(stale)
	await _paint(t)
	var split: Dictionary = ui.submit_quantity(1)
	t.check("Actual split before drinking",true,split.ok)
	if not split.ok: return false
	await _paint(t)
	t.check("Pre-split reference cannot drink","stale_item",items.use_item(owner,stale).kind)
	var units := _matches(t,ui.context.inventory,HEAL)
	t.check("Payload preserved by split",true,units.size() == 2 and units[0].state == units[1].state and units[0].id != units[1].id)
	await t.stock_capture("alchemy-bottles")
	return t.result().ok

static func _drink(t: RefCounted) -> bool:
	var c: RefCounted = t.core
	var ui: RefCounted = t.shell.inventory_view
	var owner: Object = ui.requester.get_ref()
	var inventory: Dictionary = ui.context.inventory
	var actor: String = c.player_actor
	var scope: String = c.snapshot().session
	var level: int = c.actors.magic_context(scope,actor,[]).level
	var casting: Dictionary = c.casting.native_state().duplicate(true)
	var mana: int = c.actors.vital_projection(scope,actor).current.magicka
	var events := []
	var nested := []
	var stack: Dictionary = _matches(t,inventory,HEAL).filter(func(item): return item.quantity == 2)[0]
	var target: Dictionary = ui._capture(stack,ui.context)
	var cue: String = "inventory-use-"+target.request
	var on_effect := func(event: Dictionary):
		events.append(event.duplicate(true))
		if nested.is_empty():
			t.check("No cue before successful drink commitment",false,t.shell.local_audio.voices.has(cue))
			nested.append(c.items.use_item(owner,target))
	c.health_effects.applied.connect(on_effect)
	var attempted: Dictionary = ui.activate(target)
	t.check("Actual use at full health",true,attempted.ok and attempted.get("kind") == "drank" and attempted.get("cue") == 349)
	t.check("Classic sound 349 starts during inventory pause",true,t.shell.local_audio.voices.get(cue,{}).get("started",false) and t.shell.local_audio._clips.has(JSON.stringify({"classic_id":349})))
	if not attempted.ok:
		t.observations.failure = attempted
		c.health_effects.applied.disconnect(on_effect)
		return false
	t.check("Captured level and no-benefit dose",true,events.size() == 1 and int(events[0].requested) == 5+9*level and events[0].actual == 0)
	t.check("Only selected unit spent despite reentry",true,nested.size() == 1 and not nested[0].ok and c.items.inspect(scope,stack.id).record.quantity == 1)
	t.check("Stale callback cannot consume more","stale_item",c.items.use_item(owner,target).kind)
	await _paint(t)
	var ward: Dictionary = _matches(t,inventory,WARD)[0]
	var broken := ward.duplicate(true)
	broken.state.contents.payload = "{}"
	t.check("Incompatible actual payload rejected",false,c.items.special_record(broken))
	var identify: Dictionary = c.object_spells.model("identify")
	t.check("Identify omits known Healing",true,identify.ok and not c.items.utility._eligible(stack,identify.value.options))
	t.check("Only a deliberately masked ward is billable",t.stage=="alchemy-writer",c.items.utility._eligible(ward,identify.value.options))
	# Isolate the outstanding paid-batch boundary. No simulated charge or
	# random Identify result is applied to the player.
	var prior: Dictionary = c.object_spells._choice
	var reserved := {"id":c.items._id_key(ward.id),"item":ward.id,"revision":ward.revision}
	c.object_spells._choice = {"kind":"identify","batch":{"phase":"items","items":[reserved],"cursor":0}}
	var blocked: Dictionary = c.items.use_item(owner,ui._capture(ward,ui.context))
	c.object_spells._choice = prior
	t.check("Unfinished Identify item cannot be drunk",true,blocked.get("kind") == "required_followup_pending" and c.items.inspect(scope,ward.id).record == ward)
	c.health_effects.faults.after_timed_intake = true
	var first: Dictionary = c.items.use_item(owner,ui._capture(ward,ui.context))
	t.check("Interrupted receiver blocks capture",true,first.kind == "drink_pending" and not c.health_effects.capture_ready() and c.items.inspect(scope,ward.id).ok)
	t.check("Interrupted drink cannot enter an Identify batch",false,c.items.utility._eligible(ward,identify.value.options))
	var rows: Dictionary = c.timed_effects._states.get(actor,{})
	var captured: int = 3 if t.stage == "alchemy-writer" else level
	t.check("Committed ward uses declared potency",true,rows.size() == 1 and rows.values()[0].origin.kind == "potion" and rows.values()[0].origin.level == captured and c.timed_effects.elemental_chance(actor,"poison") == mini(100,5+19*captured))
	var once := rows.duplicate(true)
	t.check("Another bottle cannot replace pending unit","drink_pending",c.items.use_item(owner,target).kind)
	var retry: Dictionary = ui.activate(ui._capture(ward,ui.context))
	t.check("Resume only unfinished delivery",true,retry.ok and not c.items.inspect(scope,ward.id).ok and c.health_effects.capture_ready() and once == c.timed_effects._states.get(actor,{}))
	if not t.result().ok:
		t.observations.recovery = {"first":first,"once":once,"retry":retry,"events":events}
		c.health_effects.applied.disconnect(on_effect)
		return false
	await _paint(t)
	if t.stage == "alchemy-writer":
		var stamina: Dictionary = _matches(t,inventory,STAMINA)[0]
		t.check("Installed dose reaches UI and locale fallback",["Trial Stamina","Endurance"],[ui._name(stamina),c.items.utility.disclosure(stamina,"fr-CA").name])
		var consumed: Dictionary = ui.activate(ui._capture(stamina,ui.context))
		var restrictions: Dictionary = c.timed_effects.statuses(actor)
		t.check("Potion chance bypass applies both zero-chance secondaries",true,consumed.ok and not c.items.inspect(scope,stamina.id).ok and restrictions.silenced and restrictions.paralyzed)
		if not t.result().ok:
			t.observations.restrictions = {"status":restrictions,"result":consumed}
			c.health_effects.applied.disconnect(on_effect)
			return false
		await _paint(t)
	var purification: Dictionary = _matches(t,ui.context.remote.inventory,PURIFY)[0]
	var resolved := []
	var observe := func(event: Dictionary): resolved.append(event.effect)
	c.health_effects.resolved.connect(observe)
	var selected: Dictionary = ui._capture(purification,ui.context.remote)
	var calls: int = t.shell.local_audio.submissions
	c.health_effects.faults.after_intake = true
	var interrupted: Dictionary = ui.activate(selected)
	t.check("Remote interruption after cure before healing acknowledgement",true,interrupted.kind=="remote_pending" and resolved==["cure-disease"] and c.items.inspect(scope,purification.id).ok and not c.health_effects.capture_ready())
	t.check("Another click cannot displace it",true,not c.items.use_item(owner,target).ok and t.shell.local_audio.submissions==calls)
	await t.close_inventory_gold()
	t.check("No UI lease, capture or simulation",true,c.interactions._lease.is_empty() and not c.gates.simulation() and c.gates.blocked("save"))
	t.check("Old click after Back rejected",false,ui.activate(selected).ok)
	t.shell.pause()
	await _paint(t)
	c.health_effects.faults.before_retirement = true
	if not t.select_control("Finish drinking"): return false
	await _paint(t)
	t.check("Interrupted at retirement, no replay or cue",true,c.items.inspect(scope,purification.id).ok and not c.health_effects.capture_ready() and resolved.size()==3 and t.shell.local_audio.submissions==calls)
	if not t.select_control("Finish drinking"): return false
	await _paint(t)
	t.check("Pause retry releases the cursor and plays once",true,c.health_effects.capture_ready() and not c.health_effects.potions.resume_remote(c,scope).ok and t.shell.local_audio.submissions==calls+1)
	t.select_control("Resume")
	await _paint(t)
	t.check("Simulation resumes",true,c.gates.simulation() and not c.gates.blocked("save"))
	c.health_effects.resolved.disconnect(observe)
	c.health_effects.applied.disconnect(on_effect)
	t.check("Purification consumed once",true,not c.items.inspect(scope,purification.id).ok and _matches(t,purification.custody.container,PURIFY).is_empty())
	t.check("Ordered cure, healing and active concealment",["cure-disease","heal-health","invisibility-normal"],resolved)
	t.check("Invisibility actually active",true,c.timed_effects.utility.concealment(actor).get("invisibility",false))
	if t.stage == "alchemy-writer":
		await _paint(t)
		if not t.shell.open_inventory().ok: return false
		await _paint(t)
		var freedom: Dictionary = _matches(t,inventory,FREE)[0]
		t.check("Loose winner reaches UI and locale fallback",["Loose Freedom","Libre","@loose"],[ui._name(freedom),c.items.utility.disclosure(freedom,"fr-CA").name,c.items.definition(FREE).record.fields.special.provider])
		var protection := []
		var observe_protection := func(event: Dictionary):
			if event.effect == "paralysis": protection.append(event.kind)
		c.health_effects.resolved.connect(observe_protection)
		var consumed: Dictionary = c.items.use_item(owner,ui._capture(freedom,ui.context))
		c.health_effects.resolved.disconnect(observe_protection)
		var flags: Dictionary = c.timed_effects.statuses(actor)
		t.check("Paralyzed and silenced player can drink Free Action",true,consumed.ok and flags.free_action and flags.silenced and not flags.paralyzed)
		t.check("Protected secondary consumes once",true,protection == ["protected"] and not c.items.inspect(scope,freedom.id).ok)
	t.check("No spell payment or recast changes",true,mana == c.actors.vital_projection(scope,actor).current.magicka and casting == c.casting.native_state())
	t.check("No retained application after success",true,c.health_effects.capture_ready() and c.timed_effects.capture_ready())
	var state: Dictionary = c.timed_effects.persistence.capture_state()
	var check: Dictionary = c.timed_effects.persistence.save_validate(state)
	t.check("Current potion effects pass native preflight",true,check.ok)
	if not check.ok: t.observations.preflight = check
	if not state.states.has(actor) or state.states[actor].is_empty(): return false
	var forged: Dictionary = state.states[actor].values()[0]
	forged.origin.kind = "spell"
	t.check("A dose cannot masquerade as a spell",false,c.timed_effects.persistence.save_validate(state).ok)
	forged.origin.kind = "potion"
	forged.power += 1
	t.check("Changed resolved power rejected",false,c.timed_effects.persistence.save_validate(state).ok)
	t.observations.effects = events
	return t.result().ok

static func _ground(t: RefCounted) -> void:
	var c: RefCounted = t.core
	var ui: RefCounted = t.shell.inventory_view
	t.check("Open pack for disposable pile",true,t.shell.open_inventory().ok)
	if not t.result().ok: return
	ui.set_mode("remove")
	await _paint(t)
	var unit: Dictionary = _matches(t,ui.context.inventory,HEAL)[0]
	var dropped: Dictionary = ui.activate(ui._capture(unit,ui.context),1)
	t.check("Single bottle on ground",true,dropped.ok and dropped.has("pile"))
	if not t.result().ok: return
	ui.set_mode("use")
	await _paint(t)
	var bottle: Dictionary = _matches(t,dropped.pile.container,HEAL)[0]
	var old: Dictionary = ui._capture(bottle,ui.context.remote)
	var owner: Object = ui.requester.get_ref()
	var calls: int = t.shell.local_audio.submissions
	# First gate notification after receiver preparation revokes the lease.
	c.gates.changed.connect(func(): c.interactions.close_world(owner,old.world_access),CONNECT_ONE_SHOT)
	var stale: Dictionary = c.items.use_item(owner,old)
	t.check("Revoked during preparation",true,not stale.ok and c.interactions._lease.is_empty() and c.health_effects.capture_ready() and c.items.inspect(old.session,old.id).record==bottle)
	var next: Dictionary = c.interactions.dropped_inventory(owner,dropped.pile.id)
	t.check("Replacement cannot validate old row",true,next.ok and next.world_access!=old.world_access and not c.items.use_item(owner,old).ok and t.shell.local_audio.submissions==calls)
	if not t.result().ok: return
	ui.context.remote = next.remote
	ui.context.world_access = next.world_access
	await _paint(t)
	var drank: Dictionary = ui.activate(ui._capture(bottle,ui.context.remote))
	t.check("Empty leased pile held until close",true,drank.ok and c.world.piles.records.has(dropped.pile.id) and not c.items.inspect(old.session,old.id).ok and t.shell.local_audio.submissions==calls+1)
	await t.close_inventory_gold()
	t.check("Closing collects disposable pile and releases pause",true,not c.world.piles.records.has(dropped.pile.id) and c.gates.simulation() and not c.gates.blocked("save"))

static func run(t: RefCounted) -> void:
	if not verify_sources(t): return
	var source: Dictionary = t.focus_record()
	t.check("Controlled pile 218 exists",false,source.is_empty())
	if source.is_empty(): return
	t.key(KEY_S,true)
	await t.frames(16)
	t.key(KEY_S,false)
	await t.frames(3)
	if not await t.open_target(Vector3(source.placement[0],source.placement[1]+0.12,source.placement[2])): return
	if not await _take(t,source.container) or not await _drink(t): return
	await t.close_inventory_gold()
	if t.stage == "alchemy": await _ground(t)
	if t.stage == "alchemy-writer":
		var branch: Dictionary = await t.treasure_branch("alchemy")
		if branch.is_empty(): return
		branch.drink_source = source.container
		branch.effects = t.core.timed_effects.persistence.capture_state()
		branch.status_fixture = true
		t.write(t.sandbox.path_join("treasure-expected.json"),Bundle.json_bytes({"branches":{"alchemy":branch}}).get_string_from_utf8())

static func restored(t: RefCounted, saved: Dictionary) -> void:
	var c: RefCounted = t.core
	var inventory: Dictionary = t.shell.inventory_view.context.inventory
	var bottles := _matches(t,inventory,HEAL)
	t.check("Stock labels survive cold load",true,not bottles.is_empty() and bottles.all(func(row): return row.state.knowledge.identity and c.items.utility.disclosure(row).name=="Potion of Healing"))
	t.check("Two unspent units remain separated",[1,1],_matches(t,inventory,HEAL).map(func(item): return item.quantity))
	t.check("No restored spent bottles",true,_matches(t,inventory,WARD).is_empty() and _matches(t,inventory,PURIFY).is_empty())
	if saved.has("drink_source"):
		t.check("Depleted persistent treasure survives",true,c.world.treasure.records.values().any(func(r): return r.container==saved.drink_source) and c.items.collections._records(saved.drink_source).is_empty())
		for pair in [[STAMINA,"Trial Stamina"],[FREE,"Loose Freedom"],[WARD,"Potion of Unknown Powers"]]:
			var copy: Dictionary = c.items._possessions.values().filter(func(r): return r.profile==pair[0])[0]
			t.check("Restored exact winner "+pair[0],pair[1],t.shell.inventory_view._name(copy))
	var flags: Dictionary = c.timed_effects.statuses(c.player_actor)
	if saved.get("status_fixture",false):
		t.check("Restored silence and Free Action without duplicate drinking",true,flags.silenced and flags.free_action and not flags.paralyzed and _matches(t,inventory,STAMINA).is_empty() and _matches(t,inventory,FREE).is_empty())
	t.check("Exact active timed sources after cold load",true,Equal.equal_input(saved.effects,c.timed_effects.persistence.capture_state()))
	t.check("No replay or pending spending after restore",true,c.health_effects.capture_ready() and c.health_effects.potions.capture_ready())

static func expire(t: RefCounted) -> void:
	if t.shell.windows.top().get("window")=="pause":
		t.select_control("Resume")
		await t.frames(2)
	var c: RefCounted = t.core
	var doses: Array = _matches(t,t.shell.inventory_view.context.inventory,HEAL)
	for step in 240:
		if c.timed_effects._states.is_empty(): break
		if not t.shell.ground.retry_activity().ok or not t.shell.advance_calendar(1.0):
			t.observations.expiry_failure = [step,t.shell.message,c.calendar.query()]
			break
	t.check("Restored effects reach normal expiry",{},c.timed_effects._states)
	t.check("No replay on expiry",doses,_matches(t,t.shell.inventory_view.context.inventory,HEAL))
