extends RefCounted
## Observations stay in the disposable course, never in ITEM facts or SAVE.
const Files = preload("res://tests/ph_crossing_mods.gd")
const IMP := "dungeon-imp-loot"
const PACKAGE := "imp.drops"
const BOTTLE := "potion-4975678"
var baseline := {}
var stream := {}
var bottle := {}

class Meter extends "res://scripts/item/loot_assignment.gd":
	var awards := {}
	var calls := 0
	func _acknowledge(owner: Object, request: Dictionary, s: Dictionary) -> Dictionary:
		calls += 1
		var records: Array = _authority.get_ref().collections._records(request.destination)
		var units := []
		for r: Dictionary in records:
			if r.kind == "potion": units.append([r.id,r.profile,r.quantity])
		awards[request.context] = {"profile":request.profile,"generation":request.generation,
			"ids":records.map(func(r): return [r.id,r.profile,r.quantity]),"units":units,
			"roll":s.draws.get("stage-roll-potion",-1),"choice":s.draws.get("pool-stage-potion-0",-1),
			"plants":s.selected.filter(func(p): return p.stage == "P1").map(func(p): return p.profile)}
		return super._acknowledge(owner,request,s)

func enter(t, fixture: Dictionary) -> bool:
	var c: RefCounted = t.host.controller
	var reader: bool = t.stage.ends_with("-reader")
	t.core.saves.terminal.connect(func(r): t.terminals.append(r.duplicate(true)))
	t.core.items.loot = Meter.new(t.core.items)
	var material := fixture.inputs.seed.hex_decode() as PackedByteArray
	t.core.randomness._material_provider = func(_ticket, _mode):
		return preload("res://scripts/rule/seed_derivation.gd").validate_material(material)
	if not publish(t,fixture,reader): return false
	var entered: Dictionary = c.continue_to_menu("run")
	t.check("locked loot publication",true,entered.ok and c.mods.locked and c.providers.definitions.prepare(c.mods).kind == "locked")
	if not t.result().ok: return false
	t.host.render()
	t.shell.synchronize_startup()
	t.host.set_physics_process(false)
	if reader:
		if not baseline.is_empty(): verify_winners(t)
		await restore(t)
		return false
	return await preload("res://tests/ph_potion_cases.gd").created_player(t)

func publish(t,fixture: Dictionary,reader: bool) -> bool:
	var c: RefCounted = t.host.controller
	var mods: RefCounted = c.mods
	var installed: bool = t.stage == "loot-odds-installed"
	var loose: bool = t.stage.begins_with("loot-odds-loose")
	var plants: bool = t.stage == "loot-odds-plants"
	if not (installed or loose or plants):
		c.select_folder(fixture.classic_source)
		t.check("stock publication",true,c.prepared_content.ok)
		return c.prepared_content.ok
	var registry: RefCounted = c.providers.definitions
	var root: String = mods.root.path_join("Mods/ImpDrops")
	var table := "dungeon-imp-table"
	var stock := {}
	for original: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://content/items/loot.json")).entries:
		stock[original.id] = original.value
	baseline = stock
	var changes: Dictionary = stock[table].chances.duplicate(true)
	changes.P1 = 100
	var stages: Array = stock[IMP].stages.duplicate(true)
	stages[1].chance = 0
	var row := {"id":table,"value":{"chances":changes}} if plants else {"id":IMP,"value":{"stages":stages}}
	var patch := Files.envelope("item.loot","catalog","patch",[row])
	var overlay: String = mods.root.path_join("Overrides/imp.json")
	var path := root.path_join("loot.json")
	if not reader:
		var package: Dictionary = t.manifest(PACKAGE)
		package.capabilities = ["data.loot-v1"]
		package.content = ["loot.json"]
		if loose:
			var pool := {"id":"imp-healing","value":{"schema":"loot-v1","kind":"pool","provider":"item.generated-v1","candidates":[BOTTLE],"provenance":{"source":"Imp test"}}}
			package.content.append("pool.json")
			if not Files._put(root.path_join("pool.json"),Files.envelope("item.loot","catalog","add",[pool])): return false
			var winner := stages.duplicate(true)
			winner[1].chance = 100
			winner[1].pool = pool.id
			if not Files._put(overlay,Files.envelope("item.loot","catalog","patch",[{"id":IMP,"value":{"stages":winner}}])): return false
		if installed:
			# A later provenance edit must not take blame for A's broken reference.
			stages[1].pool = "missing-bottle"
			if not Files._put(overlay,Files.envelope("item.loot","catalog","patch",[{"id":IMP,"value":{"provenance":{"source":"later note"}}}])): return false
		if not Files._put(root.path_join("mod.json"),package) or not Files._put(path,patch): return false
	if not Files._enable(mods,PACKAGE): return false
	c.select_folder(fixture.classic_source)
	if installed:
		var rejected: Dictionary = c.prepared_content
		t.observations.rejection = rejected.get("issues",[])
		t.check("missing pool rejects entire candidate",[false,-1,false],[rejected.ok,registry.content_ticket(),mods.locked])
		t.check("broken stages provider",true,t.observations.rejection.any(func(issue):
			return issue.get("target") == "missing-bottle" and issue.get("provider",{}).get("provider") == PACKAGE))
		if not t.result().ok: return false
		stages[1].pool = "special-potion"
		if not Files._put(path,patch): return false
		mods.rescan()
		c.check_content()
	t.check("valid installed data",true,c.prepared_content.ok)
	if not c.prepared_content.ok: t.observations.failure = c.prepared_content
	return c.prepared_content.ok

func verify_winners(t) -> void:
	var registry: RefCounted = t.host.controller.providers.definitions
	var profile: Dictionary = registry.query("item.loot","catalog",IMP).record
	var table: Dictionary = registry.query("item.loot","catalog",profile.value.table).record
	var expected: Array = baseline[IMP].stages.duplicate(true)
	var chances: Dictionary = baseline["dungeon-imp-table"].chances.duplicate(true)
	if t.stage == "loot-odds-plants":
		chances.P1 = 100
		t.check("installed matrix",PACKAGE,table.fields.chances.provider)
	elif t.stage == "loot-odds-installed":
		expected[1].chance = 0
		t.check("corrected installed stages, later field preserved",[PACKAGE,"@loose"],[profile.fields.stages.provider,profile.fields.provenance.provider])
	else:
		expected[1].chance = 100
		expected[1].pool = "imp-healing"
		var pool: Dictionary = registry.query("item.loot","catalog","imp-healing").record
		t.check("loose stages, installed singleton",["@loose",PACKAGE,[BOTTLE]],[profile.fields.stages.provider,pool.fields.candidates.provider,pool.value.candidates])
	t.check("complete matrix and ordered supplements",true,t.Equal.equal_input([chances,expected],[table.value.chances,profile.value.stages]))
	for id: String in ["dungeon-archer-loot","dungeon-thief-loot","dungeon-rogue-loot","ph-ordinary-treasure"]:
		t.check("unchanged "+id,baseline[id],registry.query("item.loot","catalog",id).record.value)

func doses(rows: Array) -> Array:
	return rows.filter(func(r): return r.kind == "potion").map(func(r): return [r.id,r.profile,r.quantity])

func inspect_spawn(t,resident: Dictionary,living: Array) -> void:
	var c: RefCounted = t.core
	var meter: Meter = c.items.loot
	var population: Dictionary = c.world.population.state
	var roster := {}
	var actors := {}
	var hits := 0
	var eligible := 0
	var fixed := 0
	var valid := true
	for s: Dictionary in population.sources.values():
		var id: String = s.actor
		var kind: String = s.archetype.trim_prefix("dungeon-")
		valid = valid and s.status == "assigned" and not actors.has(id)
		actors[id] = true
		roster[kind] = roster.get(kind,0)+1
		if s.identity.role == "fixed-enemy": fixed += 1
		if kind in ["rat","bat","grizzly-bear"]:
			valid = valid and not meter.awards.has(id)
			continue
		eligible += 1
		var award: Dictionary = meter.awards.get(id,{})
		if award.is_empty(): valid = false; continue
		var actor: Dictionary = c.enemies._residents[c.enemies._actors[id]]
		var carried: Array = c.items.collections._records(actor.inventory)
		valid = valid and award.generation == "spawn" and award.profile == "dungeon-"+kind+"-loot"
		valid = valid and award.units == doses(carried) and award.units.size() <= 1
		valid = valid and award.units.all(func(unit): return unit[2] == 1)
		if kind == "imp":
			match t.stage:
				"loot-odds-plants": valid = valid and not award.plants.is_empty()
				"loot-odds-installed": valid = valid and award.roll == -1 and award.units.is_empty()
				"loot-odds-loose": valid = valid and award.roll >= 0 and award.units.size() == 1 and award.units[0][1] == BOTTLE
		if not award.units.is_empty(): hits += 1
	t.observations.roster = {"counts":roster,"eligible":eligible,"hits":hits,"misses":eligible-hits,"awards":meter.awards}
	t.check("classic openings",[1,false,42,25,20,8],[population.context.level,c.world.population.alternate_random_enemy_selection,actors.size(),fixed,eligible,c.world.treasure.records.size()])
	t.check("actual human and imp opportunities",[6,3,4,3,3,1],[roster.archer,roster.thief,roster.rogue,roster.imp,roster.skeleton,roster.orc])
	t.check("unique actor assignments and no gear bottles",true,valid)
	t.check("one award per source, all acknowledged",[28,28,28,{},{}],[meter.calls,meter.awards.size(),meter._assigned.size(),meter._states,meter._source_keys])
	var row: Dictionary = meter.awards[t.subject]
	t.observations.target_award = row
	t.check("same assignment reaches actor",true,row.ids.all(func(unit): return living.any(func(r): return [r.id,r.profile,r.quantity] == unit)))
	if t.kind == "imp": t.check("unarmed imp still receives D",[[],IMP],[resident.loadout.entries,resident.loot_result.profile])
	if not baseline.is_empty(): verify_winners(t)
	if t.stage == "loot-odds-plants":
		t.check("P1 adds real ingredients",true,not row.plants.is_empty() and row.plants.all(func(id): return living.any(func(r): return r.kind == "ingredient" and r.profile == id)))
	var rules: Dictionary = meter.definition(row.profile,"profile").record.value
	var stage: Dictionary = rules.stages[1]
	t.check("chance roll matches units",true,(row.roll == -1 if stage.chance == 0 else row.roll >= 0 and row.roll < 100) and row.units.size() == int(row.roll >= 0 and row.roll < stage.chance))
	if not row.units.is_empty():
		var pool: Array = meter.definition(stage.pool,"pool").record.value.candidates
		t.check("chosen bottle matches actual dose",true,row.choice >= 0 and row.choice < pool.size() and pool[row.choice] == row.units[0][1])
	else:
		t.check("miss skips pool",-1,row.choice)
	if t.stage in ["loot-odds-imp","loot-odds-archer","loot-odds-loose"]: t.check("selected demonstration hit",1,row.units.size())
	if t.stage in ["loot-odds-miss","loot-odds-installed"]: t.check("selected demonstration miss",[],row.units)
	stream = c.randomness.snapshot().sources.loot

func retrieve(t,ui: RefCounted,entries: Array) -> void:
	var units: Array = t.observations.target_award.units
	t.check("same doses at death and on remote",units,doses(entries))
	t.check("all remote item controls",t.expected,t.possessions(t.visible_remote(ui,entries)))
	if not t.result().ok: return
	if not units.is_empty():
		bottle = entries.filter(func(r): return r.kind == "potion")[0]
		var key: String = "item-remote-"+bottle.id.category+"-"+bottle.id.number
		if not await t.click_loot_control(ui,"mode-info") or not await t.click_loot_control(ui,key): return
		t.observations.info = ui.feedback
		t.check("Info describes actual recipe",true,ui.feedback.begins_with(ui._name(bottle)+"\nWorth: ") and ui.feedback.ends_with("Weight: 0.25 kilograms"))
		if DisplayServer.get_name() != "headless": await t.capture(t.host,t.kind+"-bottle-info")
		if not await t.click_loot_control(ui,"notice/dismiss"): return
		if not await t.click_loot_control(ui,"mode-remove"): return
		t.check("Info leaves all contents",t.expected,t.possessions(t.corpse_contents(t.subject).entries))
		var stale: Dictionary = ui._capture(bottle,ui.context.remote)
		if not await t.click_loot_control(ui,key): return
		var read: Dictionary = t.core.items.inspect(ui.context.session,bottle.id)
		t.check("one actual dose taken",true,read.ok and read.record.custody.container == ui.context.inventory and doses([read.record]) == units)
		t.check("no second pickup","stale_ui",ui.activate(stale).kind)
		t.expected.erase(bottle.id.category+"/"+bottle.id.number)
		if DisplayServer.get_name() != "headless": await t.capture(t.host,t.kind+"-bottle-taken")
	await t.close_inventory()
	if not t.result().ok or not await t.open_remains(t.subject): return
	t.check("reopen with no refill",t.expected,t.possessions(t.visible_remote(ui,t.corpse_contents(t.subject).entries)))
	await t.close_inventory()
	if t.stage in ["loot-odds-imp","loot-odds-loose"] and t.result().ok:
		await t.save_branch("taken")
		if not t.result().ok: return
		var saved := {"branch":t.branches[0],"subject":t.subject,"units":units,"remaining":t.expected}
		t.write(t.sandbox.path_join("population-expected.json"),t.Bundle.json_bytes(saved).get_string_from_utf8())
	t.observations.odds_complete = true

func restore(t) -> void:
	var decoded: Dictionary = t.Plain.new().decode(FileAccess.get_file_as_bytes(t.sandbox.path_join("population-expected.json")))
	t.check("saved comparison available",true,decoded.ok)
	if not decoded.ok: return
	var saved: Dictionary = decoded.value
	await t.load_slot(saved.branch.identity)
	t.check("cold Load Game ready",true,t.core.snapshot().ready)
	if not t.core.snapshot().ready: return
	var hold: int = t.core.gates.acquire("loot-restore",t.core.snapshot().session,["simulation","input"])
	t.compare_branch(saved.branch.state,"taken")
	t.core.gates.release(hold,"loot-restore")
	if not await t.open_remains(saved.subject): return
	var ui: RefCounted = t.shell.inventory_view
	var entries: Array = t.corpse_contents(saved.subject).entries
	t.check("restored remote without refill",saved.remaining,t.possessions(t.visible_remote(ui,entries)))
	var carried: Array = t.core.items.collections._records(ui.context.inventory)
	t.check("same dose in pack",true,doses(carried).has(saved.units[0]))
	await t.close_inventory()
	t.check("no restore grant or roll",[0,0],[t.core.items.loot.calls,t.core.randomness.snapshot().sources.loot.logical_count])
	t.observations.odds_complete = true
	await t.return_title()

func finish(t) -> void:
	t.check("no new awards or draws during combat, Grab, Info, Take, reopen or save",[28,stream],[t.core.items.loot.calls,t.core.randomness.snapshot().sources.loot])
