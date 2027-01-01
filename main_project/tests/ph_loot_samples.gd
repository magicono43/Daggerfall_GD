extends "res://tests/m2_persistence_cases.gd"
## Meter real assignment at fresh entry, before equipment is added. Run the
## isolated diagnostic separately from the controlled constructor checks.
const Rule = preload("res://scripts/rule/loot_formulas.gd")
const IconDisplay = preload("res://scripts/data/weapon_display.gd")
const DollPolicy = preload("res://scripts/data/item_paperdoll.gd")
const INVALID_ICON_FIELDS := [{"archives":[]},{"archives":[233,233]},{"archives":[512]},
	{"record":128},{"expected":-1},{"expected":9.5},{"unknown":1},
	{"dye_target":"unknown"},{"dye_target":1},{"dye_target":null}]
const SAMPLES := 1000
const MATRICES := {"archer":"c","thief":"o","rogue":"o","warrior":"t","nightblade":"u",
	"orc":"a","skeleton":"h","orc-shaman":"u","imp":"d","bat":"","rat":"","grizzly-bear":""}
## Independent stock expectations from ItemBuilder.GetBodyMorphology and
## the clothing and armor texture bases in CreateRandomClothing and ApplyArmorSettings.
const SHAPES := {"breton":"human","nord":"human","redguard":"human",
	"high-elf":"elf","wood-elf":"elf","dark-elf":"elf","argonian":"argonian","khajiit":"khajiit"}
const TEXTURES := {"female":{"human":237,"elf":236,"argonian":235,"khajiit":238},
	"male":{"human":241,"elf":240,"argonian":239,"khajiit":242}}
const ARMOR_ARCHIVES := {"female-argonian":245,"female-elf":246,"female-human":247,"female-khajiit":248,
	"male-argonian":249,"male-elf":250,"male-human":251,"male-khajiit":252}
## Template 102 through Tower Shield 112, before the material-dependent variant.
const ARMOR_BASE := [3,8,10,17,22,27,0,33,34,35,36]
const ARMOR_SLOTS := ["chest","gloves","legs","left-pauldron","right-pauldron","head","feet",
	"left-hand","left-hand","left-hand","left-hand"]
## DFU player texture records, Dagger 113 through Long Bow 130.
## Arrows use the separate world texture 207:16.
const WEAPON_RECORDS := [5,22,21,19,26,2,17,12,9,4,7,14,8,25,0,24,16,11]
const CLOTHES := {"female":"ph-ordinary-clothing-female","male":"ph-ordinary-clothing"}
## Two real clothing records contain both dye ranges. Counts are from the
## classic indexed source, before mask removal or any palette substitution.
const MIXED_CLOTH := {
	"dfu-item-196":{"style":"0","archive":237,"record":39,"offset":Vector2i(225,53),"cloth":1588,"metal":2099},
	"dfu-item-166":{"style":"3","archive":241,"record":58,"offset":Vector2i(232,42),"cloth":1321,"metal":2},
}
const CLOTH_RAMP := {"blue":96,"grey":80,"red":239,"dark-brown":32,"purple":48,
	"light-brown":64,"white":112,"aquamarine":128,"yellow":144,"green":160}
const EXPLORER := {"race":"breton","gender":"female"}

class Meter extends "res://scripts/item/loot_assignment.gd":
	var samples := {}
	var enemy_template_reads := 0
	func required_templates(profile_id: String, scope := "") -> Dictionary:
		# Exclude layout preflight and the stock WORLD pile profile.
		if not scope.is_empty() and profile_id != "ph-ordinary-treasure":
			enemy_template_reads += 1
		return super.required_templates(profile_id,scope)
	func assign(owner: Object, request: Dictionary) -> Dictionary:
		# Read only the initial raw offset outside the timed region. The
		# independent Python oracle replays the fixed zero seed from here.
		var rng: RefCounted = _authority.get_ref()._core.get_ref().randomness
		var offset: int = rng._candidate.sources.loot.raw_count
		var start := Time.get_ticks_usec()
		var assigned := super.assign(owner,request)
		var elapsed := Time.get_ticks_usec()-start
		if assigned.ok:
			var records: Array = _authority.get_ref().collections._records(request.destination)
			samples[request.context] = {"offset":offset,"usec":elapsed,"profile":request.profile,"level":request.level,
				"ids":records.map(func(r): return r.id)}
		return assigned

class Probe extends "res://tests/loot_assignment_cases.gd".Requester:
	var profiles := []
	var candidates := []
	func bindings() -> Array:
		var services := super.bindings()
		var context: Dictionary = services[1].item_contexts[0]
		context.erase("money")
		if not profiles.is_empty():
			context.loot = profiles
			if not candidates.is_empty(): context.pool = candidates
		else:
			# A separate singleton grant for each real generator invocation.
			# Explicit template selection outside NPC is intentionally forbidden.
			context.erase("loot")
			services[1].item_contexts = candidates.map(func(id):
				return context.merged({"id":id,"pool":[id]},true))
		return services

func result() -> Dictionary:
	var r := super.result()
	r.fixture = "loot-assignment-v1"
	return r

func run(h: Control, fixture: Dictionary) -> Dictionary:
	host = h; shell = h.session_shell; core = shell.core; sandbox = fixture.sandbox; stage = fixture.stage
	var meter := Meter.new(core.items)
	var recovery: RefCounted
	if stage == "ph-special":
		recovery = load("res://tests/special_loot_recovery.gd").new()
		var installed: bool = recovery.install(host.controller.mods)
		check("controlled additions installed",true,installed)
		if not installed: return result()
	else:
		core.items.loot = meter
	var selected: Dictionary = host.controller.select_folder(fixture.classic_source)
	check("stock DATA composition",true,host.controller.prepared_content.get("ok",false))
	if not host.controller.prepared_content.get("ok",false):
		observations.failure = host.controller.prepared_content.get("issues",selected)
		return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	host.set_physics_process(false)
	if stage == "ph-special":
		recovery.run(self,Probe.new(),fixture.classic_source)
		return result()
	if stage == "ph-clothing":
		clothing()
		return result()
	if stage == "ph-armor":
		armor()
		return result()
	if stage == "ph-weapons":
		weapons()
		return result()
	var profiles := []
	for id: String in MATRICES:
		var actor: Dictionary = core.actors.definitions.query("npc.archetypes","catalog","dungeon-"+id)
		if not actor.ok: check("actual "+id,true,false); return result()
		var kit: Dictionary = core.actors.definitions.query("npc.archetypes","catalog",actor.record.value.loadout)
		if not kit.ok: check("actual loadout "+id,true,false); return result()
		var profile: String = kit.record.value.get("loot",{}).get("profile","")
		observations[id] = {"loadout":actor.record.value.loadout,"profile":profile}
		if not matrix(id,profile,MATRICES[id]): return result()
		if not profile.is_empty() and profile not in profiles: profiles.append(profile)
	if not matrix("pile","ph-ordinary-treasure","n"): return result()
	var bottles: Dictionary = meter.definition("special-potion","pool").record.value
	check("one uniform stock bottle pool",["item.generated-v1",20],[bottles.provider,bottles.candidates.size()])
	var recipes := {}
	for id: String in bottles.candidates:
		var template: Dictionary = core.items.definition(id).record.value
		if template.type != "potion": check("drinkable "+id,"potion",template.type); return result()
		var recipe: String = template.special.recipe
		check("matching recipe "+id,id,core.items.definition(recipe).record.value.special.output)
		recipes[recipe] = true
	check("distinct bottle recipes",20,recipes.size())
	if not result().ok: return result()
	for pair in [["weapons",113,132],["armor",102,113]]:
		var pool: Dictionary = meter.definition("ph-ordinary-"+pair[0],"pool")
		check("uniform pool "+pair[0],range(pair[1],pair[2]).map(func(i): return "dfu-item-"+str(i)),pool.record.value.candidates)
	for mode: String in ["stock","alternate"]:
		if mode == "alternate" and not await preload("res://tests/ph_population_setting_cases.gd").configure(self,true): return result()
		meter.samples.clear()
		meter.enemy_template_reads = 0
		if not start_scenario(): return result()
		await wait_entry()
		check(mode+" ready",true,core.snapshot().ready)
		if not core.snapshot().ready:
			observations.failure = core.provider.timings
			return result()
		var piles: Dictionary = core.world.treasure.records
		check(mode+" sources",[42,8],[core.enemies._residents.size(),piles.size()])
		var player: Dictionary = core.actors.appearance_projection(core.snapshot().session,core.player_actor)
		check(mode+" actual Explorer",[EXPLORER.race,EXPLORER.gender],[player.get("race"),player.get("gender")])
		if not result().ok: return result()
		var rows := []
		for pile: Dictionary in piles.values():
			if pile.profile not in profiles: profiles.append(pile.profile)
			rows.append(inventory("pile",pile.id,pile.container,meter))
		for actor: Dictionary in core.enemies._residents.values():
			rows.append(inventory(actor.request.archetype.trim_prefix("dungeon-"),actor.actor,actor.get("inventory",{}),meter))
		observations[mode] = {"entry":core.provider.timings.duplicate(true),"sources":rows,"enemy_template_reads":meter.enemy_template_reads}
		check(mode+" one live template read per enemy assignment",meter.samples.size()-piles.size(),meter.enemy_template_reads)
		check(mode+" every assignment settled",true,meter.samples.size() == core.items.loot._assigned.size() and core.items.loot._states.is_empty())
		await return_title()
		check(mode+" released",true,core.items.loot._assigned.is_empty())
		if not result().ok: return result()
	for mode: String in ["stock","alternate"]:
		var rows: Array = observations[mode].sources
		check(mode+" real clothing drop",true,rows.any(func(row): return row.kind == "pile" and row.random.has("clothing")))
		var armor_counts := {}
		var weapon_counts := {}
		for row: Dictionary in rows:
			if row.random.has("armor"):
				armor_counts[row.kind] = armor_counts.get(row.kind,0)+row.random.armor
			if row.random.has("weapon"):
				weapon_counts[row.kind] = weapon_counts.get(row.kind,0)+row.random.weapon
		check(mode+" random armor by source",{"archer":1,"pile":1,"thief":1} if mode == "stock" else {"warrior":6,"archer":1,"nightblade":2,"thief":1},armor_counts)
		var expected_weapons := {"skeleton":6,"archer":2} if mode == "stock" else {"skeleton":6,"archer":2,"warrior":6,"pile":2,"nightblade":1}
		check(mode+" random weapons by source",expected_weapons,weapon_counts)
	var probe := Probe.new()
	probe.profiles = profiles
	if not admit(probe): return result()
	var before: Dictionary = core.randomness.snapshot()
	var counts: Dictionary = core.items.counters()
	var custody: Dictionary = core.items._possessions.duplicate(true)
	var members: Dictionary = core.items.collections._members.duplicate(true)
	check("three percent accepts only 0 to 2",[0,1,2],range(100).filter(func(d): return Rule.success(3,d)))
	check("diagnostic appearance routing",true,appearance_checks(probe))
	if not result().ok: return result()
	observations.distributions = {}
	# Independent Python PCG and source tables, never generated from live DATA.
	var oracle: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/special_loot_expectations.json"))
	for id: String in profiles:
		var samples := {}
		for level: int in [1,10]:
			var batch := diagnostic(probe,id,level)
			check("complete isolated batch "+id+" "+str(level),SAMPLES,batch.get("count"))
			if not batch.has("count"): observations.failure = batch; return result()
			samples[str(level)] = batch
		check("independent stock sequence "+id,true,preload("res://scripts/data/actor_input_formats.gd").equal_input(oracle.get(id),samples))
		check("gold scales "+id,10*samples["1"].total_gold,samples["10"].total_gold)
		observations.distributions[id] = samples
	check("no live randomness consumed",true,before == core.randomness.snapshot())
	check("isolated samples preserve custody",true,custody == core.items._possessions and members == core.items.collections._members)
	check("no IDs, stock, assignment or delivery created",true,counts == core.items.counters() and meter._states.is_empty() and meter._assigned.is_empty())
	check("truncated halving",[100,100,50,25,12,6,3,1,0],[200,100,50,25,12.5,6.25,3.125,1.5625,0.78125].map(func(v): return Rule.tested(v)))
	check("exact cutoff",true,not Rule.success(0,0) and Rule.success(100,99) and Rule.success(2.5,1) and not Rule.success(2.5,2))
	observations.samples_complete = true
	return result()

func matrix(source: String, profile: String, letter: String) -> bool:
	var matches := profile.is_empty() and letter.is_empty()
	if not profile.is_empty() and not letter.is_empty():
		var rule: Dictionary = core.items.loot.definition(profile,"profile").record.value
		var table: Dictionary = core.items.loot.definition(rule.table,"table").record.value
		var expected: Dictionary = core.items.loot.definition("dfu-"+letter,"table").record.value
		var pools := {"WP":"ph-player-weapons","AM":"ph-player-armor","CL":"ph-player-clothing"}
		matches = table.gold == expected.gold and rule.level_mode == "player" and rule.scaling == "baseline-level" and rule.probability == "repeat-truncate-v1" and rule.stages.size() == 3
		var maps := {"pile":2,"thief":2,"rogue":1,"nightblade":1,"orc-shaman":3,"imp":1,"skeleton":1}
		var odds := {"map":maps.get(source,0),"potion":4 if source == "pile" else 3,"recipe":2}
		for index in rule.stages.size():
			var supplement: Dictionary = rule.stages[index]
			matches = matches and index < 3 and supplement.id == odds.keys()[index] and supplement.chance == odds[supplement.id] and supplement.count == 1 and supplement.mode == "chance" and supplement.pool == "special-"+supplement.id
		# H and D keep their AM binding and D its WP binding even at zero chance.
		if rule.pools.get("AM") != pools.AM or rule.pools.get("WP") != pools.WP: matches = false
		for category: String in table.chances:
			var target: int = int(expected.chances[category])
			if not pools.has(category): pools[category] = "special-"+category.to_lower()
			if table.chances[category] != target or (target > 0 and rule.pools.get(category) != pools[category]): matches = false
	check("complete DFU binding "+source,true,matches)
	return matches

func admit(probe: Probe) -> bool:
	probe.items = core.items
	core.provider = probe
	core.startup_route_changed("main_menu")
	var started: Dictionary = core.request({"id":"sample-profiles","mode":"new","origin":""})
	check("controlled context","Succeeded",started.kind)
	return core.snapshot().ready

func clothing() -> void:
	check_equipped_record_policy()
	check_stock_clothing_placements()
	if not result().ok: return
	var probe := Probe.new()
	var candidates := {}
	for gender: String in CLOTHES:
		var pool: Dictionary = core.items.loot.definition(CLOTHES[gender],"pool")
		var list: Array = pool.get("record",{}).get("value",{}).get("candidates",[])
		var indices := range(141,182) if gender == "male" else range(182,217)
		check("finite "+gender+" clothing pool",indices.map(func(i): return "dfu-item-"+str(i)),list)
		candidates[gender] = list
		probe.candidates.append_array(list)
	if not result().ok: return
	if not admit(probe): return
	for gender: String in candidates:
		if not check_templates(probe,gender,candidates[gender]): return
	observations.samples_complete = true

func check_stock_clothing_placements() -> void:
	var cloaks := [{"slot":"cloak-second","reserves":["cloak-second"],"conflicts":[]},
		{"slot":"cloak-first","reserves":["cloak-first"],"conflicts":[]}]
	var shoes := [{"slot":"shoes","reserves":["shoes"],"conflicts":["feet"]}]
	var boots := [{"slot":"feet","reserves":["feet"],"conflicts":[]}]
	var groups := [
		{"items":[154,155,191,192],"placements":cloaks},
		{"items":[147,148,149,150,186,187,188,189],"placements":shoes},
		{"items":[108],"placements":boots},
	]
	for group: Dictionary in groups:
		for number: int in group.items:
			var id := "stock-dfu-item-"+str(number)
			var read: Dictionary = core.items.definitions.query("item.equipment","profiles",id)
			var actual: Array = read.get("record",{}).get("value",{}).get("placements",[])
			check(id+" ordered placements",group.placements,actual)
			if actual != group.placements: return
			if number != 154: continue
			var validator := preload("res://scripts/data/item_equipment.gd").new()
			var mapping: Dictionary = read.record.value.duplicate(true)
			check("Stock cloak mapping validates","",validator.validate_record(id,mapping))
			mapping.placements.append(mapping.placements[0].duplicate(true))
			check("Repeated cloak anchor rejected",false,validator.validate_record(id,mapping).is_empty())
			mapping.placements.pop_back()
			mapping.placements[0].reserves = ["cloak-first"]
			check("Unreserved cloak anchor rejected",false,validator.validate_record(id,mapping).is_empty())

func check_templates(probe: Probe, gender: String, candidates: Array) -> bool:
	var policy: Dictionary = core.items.definition("policy").record.value
	var art: RefCounted = host.controller.providers.inventory_art
	var body := gender+"-human"
	var shirt := "dfu-item-165" if gender == "male" else "dfu-item-202"
	var styles := 0
	var sources := {}
	var dyes := {}
	for id: String in candidates:
		var template: Dictionary = core.items.definition(id).record.value
		check(id+" archive mapping",true,template.bodies.size() == 4 and TEXTURES[gender].keys().all(func(shape):
			return template.visual.archives.get(gender+"-"+shape) == TEXTURES[gender][shape]))
		var params := {"session":core.snapshot().session,"context":id}
		var create := params.merged({"action":"create","name":"clothing","request":"container"})
		var container: Dictionary = core.items.collections.execute(probe,create)
		check(id+" container",true,container.ok)
		if not container.ok: return false
		core.items.collections.release_delivery(probe,create)
		var made: Dictionary = core.items.generate(probe,params.merged({"request":"generated","level":1,"body":body}))
		check(id+" generated",true,made.ok)
		if not made.ok: observations.failure = made; return false
		var r: Dictionary = made.record
		check(id+" declared clothing",true,r.profile == id and r.kind == "clothing" and r.quantity == 1 and r.condition > 0 and r.condition == r.maximum_condition and r.style in template.styles.neutral and r.dye in policy.clothing_dyes and r.body == body)
		if id in MIXED_CLOTH and not check_clothing_dyes(probe,art,params,r): return false
		var mapping: Dictionary = core.items.equipment.definition("stock-"+id)
		check(id+" equipment binding",true,mapping.ok and mapping.value.profile == id and not mapping.value.placements.is_empty())
		var insert := params.merged({"action":"insert","request":"admit","id":r.id,"quantity":1,"destination":container.collection.id,"mode":"no_stack"})
		var inserted: Dictionary = core.items.collections.execute(probe,insert)
		check(id+" admitted",true,inserted.ok)
		if not inserted.ok: observations.failure = inserted; return false
		core.items.collections.release_delivery(probe,insert)
		var inventory_view: Dictionary = core.items.collections.projection(probe,params,container.collection.id)
		check(id+" inventory and icon",true,inventory_view.ok and inventory_view.entries.size() == 1 and inventory_view.entries[0].id == r.id and art.item_icon(inventory_view.entries[0]).ok)
		for style: String in template.styles.neutral:
			styles += 1
			# Exercise each human style and the base style in each other shape.
			for shape: String in TEXTURES[gender]:
				if shape != "human" and style != "0": continue
				var all_dyes := id == shirt and style == "0" and shape == "human"
				var colors: Array = policy.clothing_dyes if all_dyes else [r.dye]
				for color: String in colors:
					var request := params.merged({"profile":id,"body":gender+"-"+shape,"style":style,"category":"neutral","dye":color,"quantity":1})
					var preview: Dictionary = core.items.preview(probe,request)
					if not preview.ok: observations.failure = preview; return false
					var icon: Dictionary = art.item_icon(preview.record)
					check(id+" icon "+shape+" "+style+" "+color,true,icon.ok and icon.image.get_used_rect().has_area() and preview.record.visual.archive == TEXTURES[gender][shape])
					if not icon.ok: return false
					if shape == "human": sources[preview.record.visual.record] = true
					if all_dyes: dyes[icon.image.get_data().hex_encode().sha256_text()] = true
	check("all styles and distinct "+body+" records",[99,97 if gender == "male" else 99],[styles,sources.size()])
	check(gender+" ten shirt dye outputs",10,dyes.size())
	return true

func check_equipped_record_policy() -> void:
	var read: Dictionary = core.items.definitions.query("item.equipment","profiles","paperdoll-stock")
	check("Stock paper doll available",true,read.ok)
	if not read.ok: return
	var policy: Dictionary = read.record.value
	policy.erase("equipped_records")
	check("Legacy paper doll without image mappings","",DollPolicy.validate("paperdoll-stock",policy))
	policy.equipped_records = {}
	check("Empty equipped image mappings","",DollPolicy.validate("paperdoll-stock",policy))
	var selection := {"archives":[237],"expected":39,"record":40}
	policy.equipped_records = {"dfu-item-196":selection}
	check("Equipped image without dye target","",DollPolicy.validate("paperdoll-stock",policy))
	for target: String in ["metal","clothing"]:
		policy.equipped_records["dfu-item-196"] = selection.merged({"dye_target":target})
		check("Equipped dye target "+target,"",DollPolicy.validate("paperdoll-stock",policy))
	for invalid: Dictionary in INVALID_ICON_FIELDS:
		policy.equipped_records["dfu-item-196"] = selection.merged(invalid,true)
		check("Reject invalid equipped image "+str(invalid),false,DollPolicy.validate("paperdoll-stock",policy).is_empty())
	for malformed in [null,[],{"dfu-item-196":null},{"invalid id":selection}]:
		policy.equipped_records = malformed
		check("Reject malformed equipped mappings "+str(malformed),false,DollPolicy.validate("paperdoll-stock",policy).is_empty())

func check_clothing_dyes(probe: Probe, art: RefCounted, params: Dictionary, generated: Dictionary) -> bool:
	var sample: Dictionary = MIXED_CLOTH[params.context]
	var label: String = params.context+" mixed palette "
	check(label+"ordinary random dye",true,generated.dye in CLOTH_RAMP)
	if not checks.back().actual: return false
	# DFU ImageProcessing.GetDyeColorTable uses the identity clothing ramp
	# for a metal code, leaving the separate metal-colored trim untouched.
	for dye: String in ["unchanged","daedric",generated.dye]:
		var request := params.merged({"profile":params.context,"body":generated.body,"style":sample.style,"category":"neutral","dye":dye,"quantity":1})
		var preview: Dictionary = core.items.preview(probe,request)
		check(label+dye+" preview",true,preview.ok)
		if not preview.ok: observations.failure = preview; return false
		var start: int = CLOTH_RAMP.get(dye,96)
		var expected := expected_inventory_icon(sample.archive,sample.record,range(start,start+16),96)
		check(label+dye+" source",true,not expected.is_empty() and expected.offset == sample.offset and expected.cloth == sample.cloth and expected.metal == sample.metal)
		if not checks.back().actual: return false
		var r: Dictionary = preview.record
		check(label+dye+" selection",true,r.visual.archive == sample.archive and r.visual.record == sample.record and r.dye == dye)
		if not checks.back().actual: return false
		var icon: Dictionary = art.item_icon(r)
		check(label+dye+" exact icon",true,exact_inventory_icon(icon,expected))
		if not checks.back().actual: return false
		check(label+dye+" exact paper doll",true,exact_inventory_icon(art.paperdoll_icon(r),expected))
		if not checks.back().actual: return false
		if dye not in CLOTH_RAMP and not check_equipped_trim(art,r,expected,label+dye): return false
		var cached: Dictionary = art.item_icon(r)
		check(label+dye+" cached inventory after paper doll",true,exact_inventory_icon(cached,expected) and cached.texture == icon.texture)
	return true

func check_equipped_trim(art: RefCounted, item: Dictionary, expected: Dictionary, label: String) -> bool:
	# Explicit metal trim is opt-in. Codes 18 (Unchanged aliases Silver) and
	# 25 each differ from the original trim in these two classic sources.
	var ramp: Array = [224,112,80,113,81,114,115,82,116,83,117,84,85,86,87,88] if item.dye == "unchanged" else range(239,255)
	var visual: Dictionary = item.visual.duplicate(true)
	var metal := expected_inventory_icon(visual.archive,visual.record,ramp)
	check(label+" distinct trim",true,not metal.is_empty() and metal.rgba != expected.rgba)
	if not checks.back().actual: return false
	var selection := {"archives":[visual.archive],"expected":visual.record,"record":visual.record,"dye_target":"metal"}
	var overrides := {}
	overrides[item.profile] = selection
	var custom: Dictionary = art.paperdoll_icon(item,overrides)
	check(label+" metal after stock",true,exact_inventory_icon(custom,metal))
	if not checks.back().actual: return false
	for mismatch: Dictionary in [{"archives":[236]},{"expected":0}]:
		overrides[item.profile] = selection.merged(mismatch,true)
		check(label+" unmatched "+str(mismatch),true,exact_inventory_icon(art.paperdoll_icon(item,overrides),expected))
	overrides[item.profile] = selection
	var fresh := preload("res://scripts/av/inventory_art.gd").new()
	fresh.classic = art.classic
	fresh.definitions = art.definitions
	var first: Dictionary = fresh.paperdoll_icon(item,overrides)
	check(label+" metal before stock",true,exact_inventory_icon(first,metal))
	var stock: Dictionary = fresh.paperdoll_icon(item)
	check(label+" stock after metal",true,exact_inventory_icon(stock,expected) and first.ok and stock.texture != first.texture)
	check(label+" inventory after metal",true,exact_inventory_icon(fresh.item_icon(item),expected))
	var repeated: Dictionary = fresh.paperdoll_icon(item,overrides)
	check(label+" cached metal unchanged",true,exact_inventory_icon(repeated,metal) and first.ok and first.texture == repeated.texture)
	fresh.dispose()
	check(label+" appearance remains owner-defined",visual,item.visual)
	return true

func armor_matches(r: Dictionary, body: String) -> bool:
	var index := int(r.profile.trim_prefix("dfu-item-"))-102
	if index < 0 or index >= ARMOR_BASE.size() or r.kind != "armor" or r.body != body: return false
	if r.category not in ["leather","chain","plate"] or (r.category == "plate") != (not r.material.is_empty()): return false
	var dye: String = r.material if r.category == "plate" else r.category
	return r.dye == dye and r.visual.archive == ARMOR_ARCHIVES[body] and r.visual.variant == int(r.style) and r.visual.record == ARMOR_BASE[index]+int(r.style)

func armor() -> void:
	var probe := Probe.new()
	var pool: Dictionary = core.items.loot.definition("ph-ordinary-armor","pool")
	probe.candidates = pool.get("record",{}).get("value",{}).get("candidates",[])
	check("finite armor pool",range(102,113).map(func(i): return "dfu-item-"+str(i)),probe.candidates)
	if not result().ok or not admit(probe): return
	var art: RefCounted = host.controller.providers.inventory_art
	var sources := {}
	for body: String in ARMOR_ARCHIVES: sources[body] = {}
	for index in probe.candidates.size():
		var id: String = probe.candidates[index]
		var template: Dictionary = core.items.definition(id).record.value
		check(id+" archive mapping",true,template.bodies.size() == ARMOR_ARCHIVES.size() and ARMOR_ARCHIVES.keys().all(func(body):
			return template.visual.archives.get(body) == ARMOR_ARCHIVES[body]))
		var mapping: Dictionary = core.items.equipment.definition("stock-"+id)
		check(id+" equipment slot",true,mapping.ok and mapping.value.profile == id and mapping.value.placements.size() == 1 and mapping.value.placements[0].slot == ARMOR_SLOTS[index])
		var params := {"session":core.snapshot().session,"context":id}
		var create := params.merged({"action":"create","name":"armor","request":"container"})
		var container: Dictionary = core.items.collections.execute(probe,create)
		check(id+" container",true,container.ok)
		if not container.ok: return
		core.items.collections.release_delivery(probe,create)
		for body: String in ARMOR_ARCHIVES:
			var made: Dictionary = core.items.generate(probe,params.merged({"request":"generated-"+body,"level":1,"body":body}))
			check(id+" generated "+body,true,made.ok)
			if not made.ok: observations.failure = made; return
			var r: Dictionary = made.record
			check(id+" full armor "+body,true,r.profile == id and armor_matches(r,body) and r.quantity == 1 and r.condition > 0 and r.condition == r.maximum_condition and r.style in template.styles[r.category])
			var insert := params.merged({"action":"insert","request":"admit-"+body,"id":r.id,"quantity":1,"destination":container.collection.id,"mode":"no_stack"})
			var inserted: Dictionary = core.items.collections.execute(probe,insert)
			check(id+" admitted "+body,true,inserted.ok)
			if not inserted.ok: observations.failure = inserted; return
			core.items.collections.release_delivery(probe,insert)
			if not preview_armor(probe,art,params,body,template,sources[body]): return
		var view: Dictionary = core.items.collections.projection(probe,params,container.collection.id)
		check(id+" inventory",true,view.ok and view.entries.size() == ARMOR_ARCHIVES.size())
		if not view.ok: return
		for entry: Dictionary in view.entries:
			var icon: Dictionary = art.item_icon(entry)
			check(id+" inventory icon "+entry.body,true,icon.ok and icon.image.get_used_rect().has_area())
	for body: String in sources:
		var records: Array = sources[body].keys()
		records.sort()
		check(body+" distinct inventory records",range(37),records)
	observations.samples_complete = true

func preview_armor(probe: Probe, art: RefCounted, params: Dictionary, body: String, template: Dictionary, sources: Dictionary) -> bool:
	# Check each legal material family and style. Plate needs an explicit metal.
	for category: String in ["leather","chain","plate"]:
		for style: String in template.styles[category]:
			var request := params.merged({"profile":params.context,"body":body,"style":style,"category":category,"quantity":1})
			if category == "plate": request.material = "iron"
			var preview: Dictionary = core.items.preview(probe,request)
			if not preview.ok: observations.failure = preview; return false
			var icon: Dictionary = art.item_icon(preview.record)
			check(params.context+" "+body+" "+category+" "+style,true,armor_matches(preview.record,body) and icon.ok and icon.image.get_used_rect().has_area())
			if not icon.ok: return false
			sources[preview.record.visual.record] = true
	return true

func weapon_matches(r: Dictionary, body: String) -> bool:
	if r.body != body or r.style != "0" or r.condition <= 0 or r.condition != r.maximum_condition: return false
	if r.profile == "dfu-item-131":
		return r.kind == "ammo" and r.category == "neutral" and r.material == "" and r.dye == "unchanged" and r.quantity >= 1 and r.quantity <= 20 and r.condition == 1 and r.visual.archive == 207 and r.visual.record == 16
	var index := int(r.profile.trim_prefix("dfu-item-"))-113
	if index < 0 or index >= WEAPON_RECORDS.size() or r.kind != "weapon" or r.category != "weapon": return false
	var archive := 233 if body.begins_with("female-") else 234
	return r.quantity == 1 and not r.material.is_empty() and r.dye == r.material and r.visual.archive == archive and r.visual.record == WEAPON_RECORDS[index]

func weapons() -> void:
	check_inventory_record_policy()
	var probe := Probe.new()
	var pool: Dictionary = core.items.loot.definition("ph-ordinary-weapons","pool")
	probe.candidates = pool.get("record",{}).get("value",{}).get("candidates",[])
	check("finite weapon and arrow pool",range(113,132).map(func(i): return "dfu-item-"+str(i)),probe.candidates)
	if not result().ok or not admit(probe): return
	var art: RefCounted = host.controller.providers.inventory_art
	for id: String in probe.candidates:
		var ammo := id == "dfu-item-131"
		var template: Dictionary = core.items.definition(id).record.value
		# ApplyWeaponMaterial switches archive by gender only. Arrow skips it.
		for gender: String in ["female","male"]:
			var archive := 207 if ammo else (233 if gender == "female" else 234)
			check(id+" "+gender+" archive across races",true,SHAPES.values().all(func(shape):
				var body: String = gender+"-"+shape
				return body in template.bodies and template.visual.archives.get(body) == archive))
		if not ammo:
			var mapping: Dictionary = core.items.equipment.definition("stock-"+id)
			var bow := id in ["dfu-item-129","dfu-item-130"]
			check(id+" weapon equipment",true,mapping.ok and mapping.value.profile == id and not mapping.value.placements.is_empty() and (mapping.value.hand_role == "bow") == bow)
		var params := {"session":core.snapshot().session,"context":id}
		var create := params.merged({"action":"create","name":"weapons","request":"container"})
		var container: Dictionary = core.items.collections.execute(probe,create)
		check(id+" container",true,container.ok)
		if not container.ok: return
		core.items.collections.release_delivery(probe,create)
		# One real item per distinct archive, including the canonical ammo stack.
		var bodies := ["male-human"] if ammo else ["female-human","male-human"]
		for body: String in bodies:
			var made: Dictionary = core.items.generate(probe,params.merged({"request":"generated-"+body,"level":1,"body":body}))
			check(id+" generated "+body,true,made.ok)
			if not made.ok: observations.failure = made; return
			var r: Dictionary = made.record
			check(id+" appearance "+body,true,r.profile == id and weapon_matches(r,body))
			if ammo: observations.arrows = [r.quantity,r.body,r.visual.archive,r.visual.record,r.condition]
			var insert := params.merged({"action":"insert","request":"admit-"+body,"id":r.id,"quantity":r.quantity,"destination":container.collection.id,"mode":"no_stack"})
			var inserted: Dictionary = core.items.collections.execute(probe,insert)
			check(id+" admitted "+body,true,inserted.ok)
			if not inserted.ok: observations.failure = inserted; return
			core.items.collections.release_delivery(probe,insert)
		var view: Dictionary = core.items.collections.projection(probe,params,container.collection.id)
		check(id+" inventory",true,view.ok and view.entries.size() == bodies.size())
		if not view.ok: return
		for entry: Dictionary in view.entries:
			var started := Time.get_ticks_usec()
			var icon: Dictionary = art.item_icon(entry)
			var elapsed := Time.get_ticks_usec()-started
			check(id+" inventory icon "+entry.body,true,icon.ok and icon.image.get_used_rect().has_area())
			if id == "dfu-item-121" and (not icon.ok or not katana_icons(art,entry,icon,elapsed)): return
	observations.samples_complete = true

func check_inventory_record_policy() -> void:
	var policy: Dictionary = core.items.definitions.query("item.equipment","profiles","weapon-display").record.value
	var validator := preload("res://scripts/data/item_equipment.gd").new()
	policy.erase("inventory_records")
	check("Legacy display replacement", "",validator.validate_record("weapon-display",policy))
	for invalid: Dictionary in INVALID_ICON_FIELDS:
		var selection := {"archives":[233,234],"expected":9,"record":10}
		selection.merge(invalid,true)
		policy.inventory_records = {"dfu-item-121":selection}
		check("Reject invalid inventory record "+str(invalid),false,validator.validate_record("weapon-display",policy).is_empty())
	# Isolate the image mapping from unrelated material-name references.
	policy.profiles = {}; policy.materials = {}; policy.armor.profiles = {}; policy.armor.categories = {}
	policy.inventory_records = {"custom-icon":{"archives":[233],"expected":9,"record":10}}
	check("Optional icon dye target","",validator.validate_record("weapon-display",policy))
	for target: String in ["metal","clothing"]:
		policy.inventory_records["custom-icon"].dye_target = target
		check("Inventory dye target "+target,"",validator.validate_record("weapon-display",policy))
	var template := {"kind":"template","type":"weapon"}
	var resources := {"item.construction:profiles":{"records":{"custom-icon":{"value":template}}}}
	for kind: String in ["weapon","armor","clothing","ammo"]:
		template.type = kind
		check("Inventory image on "+kind,[],IconDisplay.references(resources,policy))
	for other: Dictionary in [{"kind":"template","type":"misc"},{"kind":"spellbook"},{"kind":"material","type":"weapon"}]:
		resources["item.construction:profiles"].records["custom-icon"].value = other
		check("Reject inventory image on "+str(other),true,IconDisplay.references(resources,policy).any(func(issue): return issue.get("target") == "custom-icon"))
	var view: Dictionary = core.items.definitions.query("item.equipment","profiles","stock-view").record.value
	view.erase("equipment_icon_margin")
	check("Legacy view without icon margin","",validator.validate_record("stock-view",view))
	for value in [0,1.5,9]:
		view.equipment_icon_margin = value
		check("Allow icon margin "+str(value),"",validator.validate_record("stock-view",view))
	for value in [-0.01,9.01,"1",true,null,NAN,INF]:
		view.equipment_icon_margin = value
		check("Reject icon margin "+str(value),false,validator.validate_record("stock-view",view).is_empty())

## Read the explicit classic source independently of AV's selector and cache.
## Apply only the intended palette ramp, preserving the 0xff erasure mask.
func expected_inventory_icon(archive: int, index: int, ramp: Array, start := 112) -> Dictionary:
	var source: Dictionary = host.controller.providers.classic.inventory_icon_source(archive,index)
	if not source.ok: observations.failure = source; return {}
	var pixels: Dictionary = source.pixels.duplicate(true)
	var mask := PackedByteArray()
	var cloth := 0
	var metal := 0
	for i in pixels.indices.size():
		var color: int = pixels.indices[i]
		if color >= 96 and color < 112: cloth += 1
		if color >= 112 and color < 128: metal += 1
		mask.append(int(color == 255))
		if color == 255: pixels.indices[i] = 0
		elif color >= start and color < start+16: pixels.indices[i] = ramp[color-start]
	pixels.ok = true
	var rgba: Dictionary = preload("res://scripts/data/classic_image.gd").new().rgba(pixels,source.colors,0)
	if not rgba.ok: return {}
	return {"rgba":rgba.rgba,"dimensions":Vector2i(pixels.width,pixels.height),
		"offset":Vector2i(pixels.offset_x,pixels.offset_y),"mask":mask,"cloth":cloth,"metal":metal}

func exact_inventory_icon(icon: Dictionary, expected: Dictionary) -> bool:
	return icon.ok and not expected.is_empty() and icon.image.get_size() == expected.dimensions and \
		icon.offset == expected.offset and icon.mask == expected.mask and icon.image.get_data() == expected.rgba

func katana_icons(art: RefCounted, entry: Dictionary, icon: Dictionary, first_usec: int) -> bool:
	var archive := 233 if entry.body == "female-human" else 234
	var label := "Katana "+str(archive)+" "
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/weapon_material_observation.json"))
	var ramp: Array = fixture.materials[entry.dye]
	var left := expected_inventory_icon(archive,9,ramp)
	var right := expected_inventory_icon(archive,10,ramp)
	check(label+"two distinct source images",true,not left.is_empty() and not right.is_empty() and left.rgba != right.rgba)
	if left.is_empty() or right.is_empty(): return false
	check(label+"inventory uses exact record 10",true,exact_inventory_icon(icon,right))

	# Identical base visuals on another profile must not alias Katana's
	# corrected inventory image, regardless of which populates the cache.
	var other := entry.duplicate(true)
	other.profile = "custom-weapon"
	check(label+"other profile after Katana",true,exact_inventory_icon(art.item_icon(other),left))
	var fresh := preload("res://scripts/av/inventory_art.gd").new()
	fresh.classic = art.classic
	fresh.definitions = art.definitions
	check(label+"other profile first",true,exact_inventory_icon(fresh.item_icon(other),left))
	check(label+"Katana after other profile",true,exact_inventory_icon(fresh.item_icon(entry),right))
	fresh.dispose()
	check(label+"unshifted doll uses record 9",true,exact_inventory_icon(art.paperdoll_icon(entry),left))
	var custom := entry.duplicate(true)
	custom.visual.record = 5
	check(label+"authored record unchanged",true,exact_inventory_icon(art.item_icon(custom),expected_inventory_icon(archive,5,ramp)))
	custom.visual.archive = 247
	custom.visual.record = 9
	check(label+"unrelated archive unchanged",true,exact_inventory_icon(art.item_icon(custom),expected_inventory_icon(247,9,ramp)))

	# Give the production compositor controlled hand projections for the
	# real ITEM instance. A duplicate shift would fetch record 11 on the right.
	var context := {"session":core.snapshot().session,"layout":"stock"}
	var actor := {"race":"breton","gender":entry.body.get_slice("-",0),"portrait":"classic-00"}
	var slots: Dictionary = core.items.equipment.definition("stock").value.slots
	var mapping: Dictionary = core.items.equipment.definition("stock-dfu-item-121").value
	check(label+"both placements",["right-hand","left-hand"],mapping.placements.map(func(p): return p.slot))
	var doll := preload("res://scripts/av/paperdoll_compositor.gd").new(art)
	for placement: Dictionary in mapping.placements:
		var binding := {"id":entry.id,"slot":placement.slot,"reserves":placement.reserves,"hand_role":mapping.hand_role}
		var pose: Dictionary = doll.build(core,context,{"slots":slots,"items":{"katana":binding}},actor)
		var is_right: bool = placement.slot == "right-hand"
		check(label+placement.slot,true,pose.ok and pose.entries.size() == 1 and pose.entries[0].record == (10 if is_right else 9) and exact_inventory_icon(doll._layers[0].image,right if is_right else left))
	doll.dispose()
	var current: Dictionary = core.items.inspect(context.session,entry.id)
	check(label+"presentation keeps base record 9",true,current.ok and current.record.visual == entry.visual and entry.visual.record == 9)
	var cached := {}
	var started := Time.get_ticks_usec()
	for i in 32: cached = art.item_icon(entry)
	var elapsed := Time.get_ticks_usec()-started
	check(label+"cached texture retained",true,exact_inventory_icon(cached,right) and cached.texture == icon.texture)
	observations[entry.body] = {"archive":archive,"dye":entry.dye,"first_usec":first_usec,"cached_32_usec":elapsed,
		"dimensions":[icon.image.get_width(),icon.image.get_height()],"offset":[icon.offset.x,icon.offset.y]}
	return true

func inventory(kind: String, context: String, container: Dictionary, meter: Meter) -> Dictionary:
	var sample: Dictionary = meter.samples.get(context,{})
	var row := {"kind":kind,"offset":sample.get("offset",-1),"coins":0,"random":{},"gear":{},"equipped":0,"items":0,"arrows":0,"usec":sample.get("usec",0)}
	var expected: String = "ph-ordinary-treasure" if kind == "pile" else observations[kind].profile
	check("assigned source "+context,not expected.is_empty(),not container.is_empty())
	if container.is_empty(): return row
	var records: Array = core.items.collections._records(container)
	var matching := true
	var fixed_bow := false
	var fixed_arrows := false
	for record: Dictionary in records:
		var rolled: bool = record.id in sample.get("ids",[])
		var group: Dictionary = row.random if rolled else row.gear
		group[record.kind] = group.get(record.kind,0)+1
		row.items += 1
		if record.kind == "money": row.coins += record.quantity
		if record.kind == "ammo": row.arrows += record.quantity
		if record.state.equipped: row.equipped += 1
		if record.kind == "clothing":
			if not row.has("clothes"): row.clothes = []
			row.clothes.append([record.profile,record.body,record.visual.archive,record.style,record.dye])
			var number := int(record.profile.trim_prefix("dfu-item-"))
			matching = matching and rolled and number >= 182 and number <= 216 and record.body == "female-human" and record.visual.archive == 237
		elif record.kind == "armor":
			# Both the existing outfit and the new random pool follow CHAR.
			matching = matching and armor_matches(record,"female-human")
			if rolled:
				if not row.has("armor"): row.armor = []
				row.armor.append([record.profile,record.body,record.visual.archive,record.visual.record,record.category,record.style,record.dye])
		elif record.kind in ["weapon","ammo"]:
			# Random bows follow CHAR. Authored bow supplies keep their fixed body.
			var bow: bool = record.profile in ["dfu-item-129","dfu-item-130"]
			var fixed: bool = not rolled and bow
			matching = matching and weapon_matches(record,"male-human" if fixed or record.kind == "ammo" else "female-human")
			if fixed:
				fixed_bow = record.material == "iron" and record.profile == ("dfu-item-130" if kind == "archer" else "dfu-item-129")
			if not rolled and record.kind == "ammo":
				fixed_arrows = record.quantity == (12 if kind == "archer" else 8)
			if rolled:
				if not row.has("weapons"): row.weapons = []
				row.weapons.append([record.profile,record.body,record.visual.archive,record.visual.record,record.material,record.quantity])
		elif record.kind != "money":
			matching = matching and rolled and core.items.special_record(record)
		if record.state.enchanted or record.kind in core.items.Data.SPECIAL_TYPES:
			if not row.has("special"): row.special = []
			row.special.append([record.kind,record.profile,record.state.provenance.get("enchantment","")])
	check("appearance by source "+context,true,matching)
	check("assignment "+context,true,sample.get("level") == 1 and sample.get("profile") == expected and row.coins > 0)
	if kind in ["archer","rogue","thief","warrior","nightblade"]:
		check("human equipment "+context,true,row.equipped > 0 and row.gear.has("weapon") and row.gear.has("ammo"))
		check("fixed bow supplies "+context,true,fixed_bow and fixed_arrows)
	return row

func appearance_checks(probe: Probe) -> bool:
	# PCG32 stream 54. Seed 78 selects a claymore on every positive WP
	# profile, including H and T. Seed 15 rolls WP 26 then AM 3 on N/A/C/O/U.
	for profile: String in ["ph-ordinary-treasure","dungeon-orc-loot","dungeon-archer-loot","dungeon-thief-loot","dungeon-orc-shaman-loot"]:
		if not check_draw(probe,profile,78,[122]): return false
		if not check_draw(probe,profile,15,[],[105]): return false
	if not check_draw(probe,"dungeon-skeleton-loot",78,[122]): return false
	if not check_draw(probe,"dungeon-warrior-loot",78,[122],[103]): return false
	if not check_draw(probe,"dungeon-warrior-loot",15,[120],[110,107]): return false
	# Standalone bow, standalone arrows, then arrows and a weapon in one roll.
	if not check_draw(probe,"dungeon-archer-loot",233,[129]): return false
	if not check_draw(probe,"ph-ordinary-treasure",313,[131]): return false
	if not check_draw(probe,"dungeon-skeleton-loot",313,[131,128]): return false
	# Earlier ingredient and MI rolls advance the stream before CL.
	# tools/special_loot_expectations.py roll() yields both reference forms.
	if not check_draw(probe,"ph-ordinary-treasure",4,[],[],{"male":149,"female":183}): return false
	if not check_draw(probe,"dungeon-orc-loot",37,[],[],{"male":155,"female":201}): return false
	if not check_draw(probe,"dungeon-skeleton-loot",25,[124,119],[],{"male":178,"female":183}): return false
	if not check_draw(probe,"ph-ordinary-treasure",28,[],[107],{"male":145,"female":186}): return false
	return check_draw(probe,"ph-ordinary-treasure",444,[118],[102],{"male":154,"female":204})

func check_draw(probe: Probe, profile: String, seed_value: int, weapon_ids: Array, armor_ids: Array = [], clothing_ids: Dictionary = {}) -> bool:
	var request := {"session":core.snapshot().session,"context":"source","level_mode":"player","level":1,"profile":profile}
	var label := profile+" seed "+str(seed_value)
	for gender: String in CLOTHES:
		for race: String in SHAPES:
			var appearance := {"race":race,"gender":gender}
			var draw: Dictionary = core.items.loot.diagnose(probe,request.merged({"appearance":appearance}),seed_value)
			if not draw.ok: observations.failure = draw; return false
			var selected := []
			for pick: Dictionary in draw.selected:
				if pick.stage in ["WP","AM","CL"]:
					selected.append([pick.stage,pick.get("body"),pick.pool,pick.pool_identity.record,pick.profile])
			var expected := []
			var body: String = gender+"-"+SHAPES[race]
			for number: int in weapon_ids:
				var selected_body := "male-human" if number == 131 else body
				expected.append(["WP",selected_body,"ph-ordinary-weapons","ph-ordinary-weapons","dfu-item-"+str(number)])
			for number: int in armor_ids:
				expected.append(["AM",body,"ph-ordinary-armor","ph-ordinary-armor","dfu-item-"+str(number)])
			if not clothing_ids.is_empty():
				expected.append(["CL",body,CLOTHES[gender],CLOTHES[gender],"dfu-item-"+str(clothing_ids[gender])])
			check(label+" "+gender+" "+race,expected,selected)
			if selected != expected: return false
	for patch: Dictionary in [{},{"appearance":{"race":"unknown","gender":"female"}},{"appearance":{"race":"breton","gender":"unknown"}}]:
		var rejected: Dictionary = core.items.loot.diagnose(probe,request.merged(patch),seed_value)
		check(label+" invalid "+str(patch),true,not rejected.ok and rejected.get("result",rejected).get("kind") == "invalid_loot_appearance")
	return true

func diagnostic(probe: Probe, id: String, level: int) -> Dictionary:
	var request := {"session":core.snapshot().session,"context":"source","profile":id,"level_mode":"player","level":level,"appearance":EXPLORER}
	var a: Dictionary = core.items.loot.diagnose(probe,request,0)
	if not a.ok or a != core.items.loot.diagnose(probe,request,0): return a
	var batch := {"count":0,"empty":0,"coins_only":0,"non_gold":0,"total_gold":0,"min_gold":2147483647,"max_gold":0,"categories":{},"ammo_selections":0}
	var candidates: Array = core.items.loot.definition("special-potion","pool").record.value.candidates
	var cutoff := 4 if id == "ph-ordinary-treasure" else 3
	var hits := 0
	for seed_value in SAMPLES:
		var draw: Dictionary = core.items.loot.diagnose(probe,request,seed_value)
		if not draw.ok: return draw
		var roll: int = draw.draws.get("stage-roll-potion",-1)
		var index: int = draw.draws.get("pool-stage-potion-0",-1)
		var bottles: Array = draw.selected.filter(func(p): return p.stage == "potion" or p.profile in candidates)
		var hit := roll < cutoff
		if roll < 0 or roll > 99 or bottles.size() != int(hit) or (not hit and index != -1) or (hit and (
				index < 0 or index >= candidates.size() or bottles[0].stage != "potion" or bottles[0].profile != candidates[index])):
			return {"profile":id,"level":level,"seed":seed_value,"unexpected":draw}
		hits += int(hit)
		var gold := 0
		var items := 0
		for pick: Dictionary in draw.selected:
			if pick.stage == "gold": gold = pick.quantity
			else:
				batch.categories[pick.stage] = batch.categories.get(pick.stage,0)+1
				if pick.profile == "dfu-item-131": batch.ammo_selections += 1
				items += 1
		if items > 0: batch.non_gold += 1
		elif gold > 0: batch.coins_only += 1
		else: batch.empty += 1
		batch.min_gold = mini(gold,batch.min_gold)
		batch.max_gold = maxi(gold,batch.max_gold)
		batch.total_gold += gold
		batch.count += 1
	check("single bottle selections "+id+" L"+str(level),hits,batch.categories.get("potion",0))
	return batch
