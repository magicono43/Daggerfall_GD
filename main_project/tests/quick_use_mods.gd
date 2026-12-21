extends RefCounted
const Files = preload("res://tests/ph_crossing_mods.gd")
const Profile = preload("res://scripts/data/quick_use_profile.gd")
const PACKAGE := "quick.trial"
const IDS := ["regular-014","regular-013","regular-030"]

func install(h) -> bool:
	if h.stage not in ["quick-strict","quick-loose","quick-review","quick-changed"]: return true
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/QuickTrial")
	var example := "res://tests/fixtures/IdentifyFirst/"
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(example+"mod.json"))
	var powers: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(example+"powers.json"))
	var rows: Array = powers.entries
	if not Files._put(root.path_join("powers.json"),powers): return false
	if h.stage == "quick-loose" and not _customize(h,root,manifest): return false
	if not Files._put(root.path_join("mod.json"),manifest): return false
	if h.stage == "quick-loose":
		for row: Dictionary in rows: row.value.require_identification = false
		if not Files._put(mods.root.path_join("Overrides/allowed.json"),Files.envelope("item.loot","catalog","patch",rows)): return false
	return Files._enable(mods,PACKAGE)

const Media = preload("res://tests/replacement_fixture.gd")
const Views = preload("res://scripts/ui/quick_use_views.gd")
const Power = preload("res://scripts/data/magic_loot.gd")
const USE := "Utiliser"
const BACK := "Retour"
const PANEL := "quick.trial"
var fail_create := false
var latest: WeakRef

class Replacement:
	extends "res://scripts/ui/quick_use_surface.gd"
	var last := {}
	var reject_page := false
	func build(layout: Dictionary, art: Dictionary) -> bool:
		if not super.build(layout,art): return false
		name = "TrialView"
		var outline := ReferenceRect.new()
		outline.editor_only = false
		outline.border_color = Color.CYAN
		outline.border_width = 1
		outline.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(outline)
		outline.size = size
		return true
	func present(page: Dictionary) -> bool:
		if reject_page: return false
		last = page.duplicate(true)
		return super.present(page)

func create() -> Control:
	if fail_create: return null
	var candidate := Replacement.new()
	latest = weakref(candidate)
	return candidate

func wrong() -> Control:
	return Control.new()

func _customize(h, root: String, manifest: Dictionary) -> bool:
	var registry: RefCounted = h.host.controller.providers.quick_use_views
	if not registry.stage(PANEL,"1.0.0",create).ok: return false
	manifest.capabilities.append_array(["data.quick-use-profile-v1","data.media-v1","text-catalog-v1","locale-fonts-v1"])
	manifest.content.append_array(["view.json","labels.csv","fonts.json","exports.json","targets.json"])
	var french := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Quick-use fixture only","offer":false}
	if not Files._put(root.path_join("fonts.json"),Files.envelope("text.fonts","installed","add",[{"id":"trial-fr","value":french}])): return false
	var edits := {"view":PANEL,"sort":"name","back":[21,114,52,11],"use":[83,114,78,11],"selected":"602090"}
	if not Files._put(root.path_join("view.json"),Files.envelope(Profile.DOMAIN,"profiles","patch",[{"id":"default","value":edits}])): return false
	var file := FileAccess.open(root.path_join("labels.csv"),FileAccess.WRITE)
	if file == null: return false
	file.store_line("schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value")
	for target in [["use",USE],["back",BACK],["empty","Vous ne portez actuellement aucun objet magique utilisable."]]:
		file.store_line("text-catalog-v1,text-token-v1,quick-use,fr,"+target[0]+",add,en,false,false,,false,"+target[1])
	file.close()
	var panel := Image.create(200,128,false,Image.FORMAT_RGBA8)
	panel.fill(Color("413956"))
	panel.fill_rect(Rect2i(20,22,150,80),Color("9b8569"))
	panel.fill_rect(Rect2i(181,23,5,82),Color("9b8569"))
	if panel.save_png(root.path_join("panel.png")) != OK: return false
	var samples := PackedByteArray()
	samples.resize(4410)
	for i in 2205: samples.encode_s16(i*2,int(sin(TAU*400*i/22050.0)*8000))
	var tone := AudioStreamWAV.new()
	tone.mix_rate = 22050
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.data = samples
	if tone.save_to_wav(root.path_join("click.wav")) != OK: return false
	var exports := [Media.export_entry("panel","panel.png"),Media.export_entry("click","click.wav","pcm-wav-v1","audio")]
	var targets := [Media.target("quick-use.frame",PACKAGE,"panel"),Media.target("quick-use.confirm",PACKAGE,"click","audio")]
	return Files._put(root.path_join("exports.json"),Media.envelope("exports","add",exports)) and Files._put(root.path_join("targets.json"),Media.envelope("targets","add",targets))

func review(h, source: String) -> void:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var mods: RefCounted = controller.mods
	var v := Views.new()
	h.check("stock reservation cannot be staged",false,v.stage(Profile.STOCK,"1.0.0",create).ok)
	v.stage(PANEL,"2.0.0",create)
	h.check("wrong package version refused",false,v.prepare(mods).ok)
	v = Views.new()
	v.stage(PANEL,"1.0.0",wrong)
	h.check("non-contract factory refused at preparation",false,v.prepare(mods).ok)
	h.check("unavailable factory refused",false,v.create("absent").ok)
	v = Views.new()
	v.stage(PANEL,"1.0.0",create)
	v.stage(PANEL,"1.0.0",create)
	h.check("duplicate rejected with no partial factory table",true,not v.prepare(mods).ok and not v.available(PANEL))
	h.check("late registration is sealed",false,v.stage("late","1.0.0",create).ok)
	var p := Profile.new()
	var layout: Dictionary = JSON.parse_string(p.bundled_contributions()[0].bytes.get_string_from_utf8()).entries[0].value
	h.check("hidden-effect sort refused",true,not p.validate_record("default",layout.merged({"sort":"effect"},true)).is_empty())
	h.check("unreachable Back invalid",true,not p.validate_record("default",layout.merged({"use":layout.back},true)).is_empty())
	var stock: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/magic_loot.json")).entries.filter(func(r): return r.id == "regular-014")[0].value
	stock.erase("require_identification")
	h.check("compatible omission permits use",true,Power.reason(stock).is_empty() and not stock.get("require_identification",false))
	var path: String = mods.root.path_join("Mods/QuickTrial/powers.json")
	var edit := {"id":"regular-014","value":{"require_identification":1}}
	Files._put(path,Files.envelope("item.loot","catalog","patch",[edit]))
	Files._put(mods.root.path_join("Overrides/later.json"),Files.envelope("item.loot","catalog","patch",[{"id":edit.id,"value":{"price":321}}]))
	mods.rescan()
	controller.select_folder(source)
	var failed: Dictionary = controller.prepared_content
	var issues: Array = failed.get("issues",[])
	h.observations.invalid = issues
	h.check("boolean issue attributed to real provider and field",true,not failed.ok and issues.size() == 1 and issues[0].get("provider",{}).get("provider") == PACKAGE and issues[0].provider.file == "powers.json" and issues[0].reason.contains("require_identification") and issues[0].omittable)
	h.check("no partial publication",true,registry.content_ticket() < 0 and not registry.check_commit(failed.ticket,mods).ok)
	if not h.result().ok: return
	h.check("only faulty contribution omitted",true,registry.omit(issues[0].token,failed.ticket,mods).ok)
	controller.check_content()
	var recovery: Dictionary = controller.prepared_content
	h.check("rebuild after omission",true,recovery.ok)
	if not recovery.ok: return
	var found: Dictionary = registry.candidate_domains(recovery.ticket,["item.loot"]).resources["item.loot:catalog"].records[edit.id]
	h.check("unrelated later edit retained",true,found.value.price == 321 and not found.value.require_identification and found.fields.price.provider == "@loose")
	# Installed edits invalidate prior preparation. Inspect the actual failing
	# reference and ensure the selected provider owns its diagnostic.
	var root: String = path.get_base_dir()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	manifest.capabilities.append("data.quick-use-profile-v1")
	manifest.content = ["invalid-view.json"]
	Files._put(root.path_join("mod.json"),manifest)
	Files._put(root.path_join("invalid-view.json"),Files.envelope(Profile.DOMAIN,"profiles","patch",[{"id":"default","value":{"view":"unknown.provider"}}]))
	mods.rescan()
	controller.check_content()
	var unavailable: Dictionary = controller.prepared_content
	issues = unavailable.get("issues",[])
	h.observations.invalid_view = issues
	h.check("view availability checked pre-menu",true,not unavailable.ok and issues.size() == 1 and issues[0].get("target") == "unknown.provider" and issues[0].provider.file == "invalid-view.json" and issues[0].omittable)
	h.check("obsolete candidate cannot commit",false,registry.check_commit(recovery.ticket,mods).ok)
	if not h.result().ok: return
	h.check("omit missing view",true,registry.omit(issues[0].token,unavailable.ticket,mods).ok)
	controller.check_content()
	if not controller.prepared_content.ok:
		h.check("view rebuild",true,false)
		return
	controller.continue_to_menu("run")
	var locked: Dictionary = registry.query("item.loot","catalog",edit.id)
	var ticket: int = registry.content_ticket()
	h.check("published survivor and stable identity",true,locked.ok and locked.record.identity == found.identity and locked.record.value.price == 321 and registry.query(Profile.DOMAIN,"profiles","default").record.value.view == Profile.STOCK)
	h.check("failed plan cannot replace locked content",true,not registry.check_commit(failed.ticket,mods).ok and not mods.rescan().ok and ticket == registry.content_ticket() and locked == registry.query("item.loot","catalog",edit.id))
