extends SceneTree
## Real CORE/MOD/DATA transaction; bounded schema and one controlled source reader.
const Controller = preload("res://scripts/startup/startup_controller.gd")
const Registry = preload("res://scripts/data/definition_registry.gd")
const Fixture = preload("res://tests/publication_fixture.gd")
var t := preload("res://tests/mod_cases.gd").new()
var c: RefCounted
var source := ""
class Schema:
	extends "res://tests/fixture_definition_adapter.gd"
	var validations := 0
	var mutate_path := ""
	var mutate_payload := {}
	func validate_references(resources: Dictionary) -> Array:
		if not mutate_path.is_empty():
			preload("res://tests/publication_fixture.gd").write(mutate_path,mutate_payload)
			mutate_path = ""
		validations += 1; return super.validate_references(resources)
class Reader:
	extends RefCounted
	var path := ""
	func inventory() -> Dictionary: return {"source":path}
	func close() -> void: pass
class Presentation:
	extends RefCounted
	var ok := true
	var calls := 0
	func prepare(_resources: Dictionary, _ticket: int) -> Dictionary:
		calls += 1; return {"ok":ok,"reason":"Controlled font staging"}
	func dispose() -> void: pass
class Factory:
	extends RefCounted
	var path := ""
	var change := false
	func create() -> Control:
		if change:
			preload("res://tests/publication_fixture.gd").write(path,{"domain":"fixture.records","path":"items/main.json","operation":"patch","entries":[{"id":"sword","value":{"label":"During factory"}}]})
			change = false
		return preload("res://scripts/ui/minimal_hud_canvas.gd").new()
func _initialize() -> void: call_deferred("run")
func ticket() -> int: return int(c.providers.definitions.timings.get("prepare_serial",0))
func sword() -> Dictionary: return c.providers.definitions.projection().resources["fixture.records:items/main.json"].records.sword
func attempt() -> Dictionary: return c.continue_to_menu("run")
func patch(fields: Dictionary) -> Dictionary: return Fixture.contribution("items/main.json","patch",[{"id":"sword","value":fields}])
func run() -> void:
	var output := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--result="): output = arg.trim_prefix("--result=")
		if arg.begins_with("--classic-source="): source = arg.trim_prefix("--classic-source=")
	if output.is_empty() or source.is_empty(): quit(2); return
	t.sandbox = output.get_base_dir()
	c = Controller.new()
	c.providers.definitions.dispose(); c.providers.definitions = Registry.new()
	var schema := Schema.new()
	var shipped: String = t.sandbox.path_join("shipped/main.json")
	Fixture.write(shipped,Fixture.contribution("items/main.json","replace",[Fixture.record("sword",1)]))
	c.providers.definitions.register_adapter(schema,shipped.get_base_dir(),["main.json"])
	c.start({"executable_dir":t.sandbox.path_join("executable"),"per_user_dir":t.sandbox.path_join("user")})
	c.settings.effective["startup/show_setup"] = true
	var loose: String = c.mods.root.path_join("Overrides/loose.json")
	Fixture.write(loose,patch({"tags":["loose"]}))
	c.select_folder(source)
	t.check("initial setup validates unpublished DATA","optional_setup",c.route)
	t.check("initial candidate is not publication",false,c.menu_entered)
	var first := ticket(); var validated: int = schema.validations
	c.providers.faults.menu = true
	t.check("unknown continuation choice rejects before work",false,c.continue_to_menu("wrong").ok)
	t.check("unchanged Continue still checks real menu readiness","menu_recovery",attempt().route)
	t.check("unchanged Continue reuses DATA",true,c.providers.preparation_timings.reused_data)
	t.check("unchanged Continue preserves candidate ticket",first,ticket())
	t.check("unchanged Continue does not rerun validators",validated,schema.validations)
	t.check("menu failure publishes nothing",{},c.providers.definitions.active())
	c.prepared_content.resources = {"fixture.records:items/main.json":{"records":{"sword":{"value":{"power":999}}}}}
	attempt()
	t.check("caller-mutated projection cannot change authoritative candidate",1,int(sword().value.power))
	c.settings.apply({"view/crosshair":false})
	attempt(); t.check("ordinary UI preference preserves validated DATA",first,ticket())
	c.check_content(); t.check("explicit Rebuild Definitions still prepares cleanly",true,ticket() > first)
	first = ticket()
	var a: Dictionary = t.manifest("prep.a"); a.content = ["data.json"]
	var b: Dictionary = t.manifest("prep.b"); b.content = ["data.json"]; b.dependencies = [{"id":"prep.a"}]
	var folder: String = c.mods.root.path_join("Mods/A")
	Fixture.write(folder.path_join("mod.json"),a); Fixture.write(folder.path_join("data.json"),patch({"label":"Alpha"}))
	var zip: String = c.mods.root.path_join("Mods/B.zip")
	t.archive(zip,{"mod.json":JSON.stringify(b),"data.json":JSON.stringify(patch({"power":6}))})
	c.mods.rescan(); c.mods.edit("prep.a","toggle"); c.mods.edit("prep.b","toggle")
	attempt()
	t.check("MOD selection revision forces full validation",true,ticket() > first and not c.providers.preparation_timings.reused_data)
	t.check("folder then dependent ZIP precedence",6,int(sword().value.power))
	t.check("captured loose override remains last",["loose"],sword().value.tags)
	first = ticket(); var revision: int = c.mods.revision
	Fixture.write(folder.path_join("data.json"),patch({"label":"Bravo"}))
	attempt()
	t.check("folder payload edit without rescan invalidates",true,ticket() > first and c.mods.revision == revision)
	t.check("folder byte edit is actually validated","Bravo",sword().value.label)
	first = ticket(); t.archive(zip,{"mod.json":JSON.stringify(b),"data.json":JSON.stringify(patch({"power":8}))})
	attempt(); t.check("ZIP byte edit without rescan invalidates",true,ticket() > first)
	t.check("changed ZIP contribution is applied",8,int(sword().value.power))
	Fixture.write(folder.path_join("data.json"),patch({"ref":"missing"}))
	t.check("changed invalid reference rejects publication","package_recovery",attempt().route)
	t.check("failed candidate has no reuse identity",{},c.providers._prepared_data)
	var failed: Dictionary = c.providers.definitions.projection()
	t.check("explicit omission remains available",true,c.providers.definitions.omit(failed.issues[0].token,failed.ticket,c.mods).ok)
	attempt(); t.check("omission builds clean valid remainder",true,c.prepared_content.ok)
	t.check("omitted file remains recorded",1,c.providers.definitions.projection().omitted.size())
	Fixture.write(folder.path_join("data.json"),patch({"label":"Again"})); c.mods.rescan()
	attempt(); t.check("rescan clears obsolete omission",0,c.providers.definitions.projection().omitted.size())
	t.check("repaired mod is adopted","Again",sword().value.label)
	first = ticket(); c.mods.manage("duplicate","Second profile")
	attempt(); t.check("profile change invalidates",true,ticket() > first)
	first = ticket(); Fixture.write(shipped,Fixture.contribution("items/main.json","replace",[Fixture.record("sword",3)]))
	attempt(); t.check("declared shipped byte change invalidates",true,ticket() > first)
	DirAccess.remove_absolute(shipped)
	t.check("missing required source disables reuse and rejects entry","package_recovery",attempt().route)
	t.check("missing source publishes nothing",{},c.providers.definitions.active())
	Fixture.write(shipped,Fixture.contribution("items/main.json","replace",[Fixture.record("sword",3)]))
	attempt(); t.check("source repair rebuilds through normal validation",true,c.prepared_content.ok)
	schema.mutate_path = shipped
	schema.mutate_payload = Fixture.contribution("items/main.json","replace",[Fixture.record("sword",3),Fixture.record("proof",2)])
	c.check_content()
	t.check("source changed during validation leaves no reuse identity",{},c.providers._prepared_data)
	t.check("changing source is not retroactively claimed validated",false,c.providers.definitions.projection().resources["fixture.records:items/main.json"].records.has("proof"))
	attempt(); t.check("Continue validates the changed source afresh",true,c.providers.definitions.projection().resources["fixture.records:items/main.json"].records.has("proof"))
	var reader := Reader.new(); reader.path = t.sandbox.path_join("controlled-source.bin")
	Fixture.write(reader.path,"ONE"); c.providers.classic._active["CONTROLLED"] = reader
	c.check_content(); first = ticket(); Fixture.write(reader.path,"TWO")
	attempt(); t.check("same-length controlled classic source change invalidates",true,ticket() > first)
	first = ticket(); Fixture.write(loose,patch({"tags":["next-launch"]}))
	attempt(); t.check("external loose edit does not live-rebuild",first,ticket())
	t.check("captured loose bytes remain authoritative",["loose"],sword().value.tags)
	first = ticket(); c.providers.definitions.prepare(c.mods)
	attempt(); t.check("independent DATA rebuild retires the provider ticket",true,ticket() > first+1)
	var factory := Factory.new(); factory.path = folder.path_join("data.json")
	c.providers.hud_views = preload("res://scripts/ui/hud_views.gd").new()
	c.providers.hud_views.stage("prep.a","1.0.0",factory.create)
	c.check_content(); first = ticket(); factory.change = true
	attempt(); t.check("factory input mutation is observed before reuse",true,ticket() > first)
	t.check("factory mutation is validated","During factory",sword().value.label)
	var presentation := Presentation.new(); c.providers.presentation = presentation
	c.check_content(); first = ticket(); presentation.ok = false
	t.check("changed font staging failure prevents entry",false,attempt().ok)
	t.check("font readiness was refreshed",true,presentation.calls >= 2)
	t.check("failed composite preparation cannot be reused",{},c.providers._prepared_data)
	presentation.ok = true; c.providers.presentation = null
	c.providers.formulas.stage("missing.provider","1.0.0",[])
	t.check("new invalid formula registration rejects before entry","formula_preflight",attempt().kind)
	c.providers.formulas = preload("res://scripts/rule/formula_registry.gd").new()
	attempt(); first = ticket()
	c.providers.definitions.faults.publish = true
	t.check("publication fault still rejects",false,attempt().ok)
	t.check("publication fault does not lock MOD",false,c.mods.locked)
	c.providers.definitions.faults.clear(); c.providers.faults.clear()
	c.storage.adapter.faults.mod_profiles_publish = true
	t.check("profile publication failure still rejects",false,c.continue_to_menu("save").ok)
	t.check("profile failure publishes no DATA",{},c.providers.definitions.active())
	c.storage.adapter.faults.clear()
	var reentrant: Array = []
	c.providers.before_menu = func():
		reentrant.append(c.mods.edit("prep.a","toggle").ok)
		reentrant.append(c.providers.prepare_content(c.mods).get("kind"))
		reentrant.append(c.continue_to_menu("run").get("kind"))
	t.check("Save and Continue commits current validated candidate","main_menu",c.continue_to_menu("save").route)
	t.check("reservations reject reentrant mutations",[false,"busy","busy"],reentrant)
	t.check("commit releases reuse identity",{},c.providers._prepared_data)
	t.check("normal menu entry locks MOD",true,c.mods.locked)
	first = ticket(); c.continue_to_menu("run"); t.check("repeat Continue stays idempotent",first,ticket())
	c.open_setup(); c.cancel_setup(); t.check("post-entry setup cannot reprepare",first,ticket())
	c.providers.dispose(); c.logger.stop("Focused setup preparation complete"); c.storage.adapter.release()
	var ok: bool = t.checks.all(func(item: Dictionary): return item.expected == item.actual)
	var file := FileAccess.open(output,FileAccess.WRITE)
	file.store_string(JSON.stringify({"ok":ok,"fixture":"setup-preparation-v1","count":t.checks.size(),"checks":t.checks,"engine":Engine.get_version_info()},"\t")); file.close()
	quit(0 if ok else 1)
