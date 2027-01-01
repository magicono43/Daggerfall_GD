extends RefCounted
const Files = preload("res://tests/ph_crossing_mods.gd")
const Profile = preload("res://scripts/data/quick_use_profile.gd")
const PACKAGE := "quick.trial"
const IDS := ["regular-014","regular-013","regular-030"]

const LONG_NAME := "Potion de vigueur exceptionnelle pour les explorateurs de donjons"
const EMPTY := "Vous ne portez actuellement aucun objet magique utilisable."

func _options(h, root: String) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var actions: bool = h.stage=="quick-actions"
	var manifest := {"manifest_version":1,"id":PACKAGE,"name":"Picker options","version":"1.0.0",
		"capabilities":["data.quick-use-profile-v1","data.item-construction-v1","text-catalog-v1","locale-fonts-v1"],
		"content":["view.json","labels.csv","fonts.json","bottle.json"]}
	if not Files._put(root.path_join("mod.json"),manifest) or not _translations(root): return false
	var edits := {"show_actions":true}
	if not actions:
		edits.empty_window = true
		var loose := Files.envelope(Profile.DOMAIN,"profiles","patch",[{"id":"default","value":{"show_actions":false}}])
		if not Files._put(mods.root.path_join("Overrides/plain.json"),loose): return false
	var layout := Files.envelope(Profile.DOMAIN,"profiles","patch",[{"id":"default","value":edits}])
	if not Files._put(root.path_join("view.json"),layout): return false
	var id := "potion-221871"
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/alchemy.json")).entries
	var special: Dictionary = entries.filter(func(r): return r.id==id)[0].value.special
	# The shipped correction applies only to its original input. A package
	# supplying the entire special record must declare its own knowledge.
	special.identified = true
	special.label.fr = LONG_NAME
	var bottle := Files.envelope("item.construction","profiles","patch",[{"id":id,"value":{"special":special}}])
	return Files._put(root.path_join("bottle.json"),bottle) and Files._enable(mods,PACKAGE)

func install(h) -> bool:
	if h.stage in ["quick-actions","quick-window"]:
		return _options(h,h.host.controller.mods.root.path_join("Mods/QuickTrial"))
	if h.stage not in ["quick-strict","quick-loose","quick-views","quick-review","quick-potion-review","quick-changed"]: return true
	var mods: RefCounted = h.host.controller.mods
	var root: String = mods.root.path_join("Mods/QuickTrial")
	var example := "res://tests/fixtures/IdentifyFirst/"
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(example+"mod.json"))
	var powers: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(example+"powers.json"))
	var rows: Array = powers.entries
	if not Files._put(root.path_join("powers.json"),powers): return false
	if h.stage in ["quick-loose","quick-views"] and not _customize(h,root,manifest): return false
	if h.stage in ["quick-strict","quick-potion-review"]:
		manifest.capabilities.append_array(["data.item-construction-v1","data.world-interaction-v1"])
		manifest.content.append_array(["strict.json","access.json"])
		var bottles := []
		var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/items/alchemy.json")).entries
		for id in ["potion-221117","potion-221871"]:
			var special: Dictionary = entries.filter(func(r): return r.id==id)[0].value.special
			special.identified = false
			special.require_identification = id=="potion-221117"
			special.label.en = "Trial Ward" if special.require_identification else "Trial Stamina"
			bottles.append({"id":id,"value":{"special":special}})
		if not Files._put(root.path_join("strict.json"),Files.envelope("item.construction","profiles","patch",bottles)): return false
		var rule := {"id":"ordinary","value":{"drink_from":[]}}
		if not Files._put(root.path_join("access.json"),Files.envelope("move.interactions","profiles","patch",[rule])): return false
	if not Files._put(root.path_join("mod.json"),manifest): return false
	if h.stage in ["quick-loose","quick-views"]:
		for row: Dictionary in rows:
			row.value.require_identification = false
			if row.id == "regular-014":
				row.value.use_schedule = "shared-release"
				row.value.powers = [
					{"trigger":"used","spell":"classic-spell-004","cost":10},
					{"trigger":"used","spell":"classic-spell-004","cost":2,"added":true}]
			if row.id == "regular-013":
				row.value.use_schedule = "shared-release"
				row.value.events = {"breaks":{"attribute":"luck","amount":9,"minutes":6}}
				row.value.powers = [
					{"trigger":"used","spell":"trial-lamp","cost":7,"added":true,"charges":{"maximum":3,"debit":1,"minutes":0}},
					{"trigger":"used","spell":"classic-spell-034","cost":10},
					{"trigger":"used","spell":"classic-spell-034","cost":3,"added":true}]
		if not Files._put(mods.root.path_join("Overrides/allowed.json"),Files.envelope("item.loot","catalog","patch",rows)): return false
	return Files._enable(mods,PACKAGE) and (h.stage not in ["quick-loose","quick-views"] or _dependent(mods))

func _dependent(mods: RefCounted) -> bool:
	var zip := ZIPPacker.new()
	var name := "relic.grants"
	var manifest := {"manifest_version":1,"id":name,"name":"Favors","version":"1.0.0","dependencies":[{"id":PACKAGE,"version":"1.0.0"}],"capabilities":["data.loot-v1","data.magic-definitions-v1"],"content":["mask.json","forms.json"]}
	var mask := Files.envelope("item.loot","catalog","patch",[
		{"id":"artifact-masque","value":{"powers":[{"trigger":"masque","divisor":4}]}},
		{"id":"artifact-skull","value":{"powers":[{"trigger":"skull","cost":100,"range":4}]}}])
	var forms := Files.envelope("magic.definitions","catalog","patch",[
		{"id":"vampire","value":{"compatible":["wereboar"]}},
		{"id":"wereboar","value":{"compatible":["vampire","moon-wolf"],"form_abilities":["classic-spell-003"]}}])
	var wolf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/transformations.json")).entries.filter(func(e): return e.id=="werewolf")[0].value
	wolf.compatible = ["wereboar"]
	wolf.priority = 40
	var lamp: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/utility_spells.json")).entries.filter(func(e): return e.id=="starter-light")[0].value
	lamp.name = "Trial Lamp"
	lamp.effects[0].settings.duration.base = 8
	var extra := Files.envelope("magic.definitions","catalog","add",[{"id":"moon-wolf","value":wolf},{"id":"trial-lamp","value":lamp}])
	manifest.content.append("extra.json")
	if zip.open(mods.root.path_join("Mods/Favors.zip"))!=OK: return false
	var data := {"mod.json":manifest,"mask.json":mask,"forms.json":forms,"extra.json":extra}
	for file: String in data:
		if zip.start_file(file)!=OK or zip.write_file(JSON.stringify(data[file]).to_utf8_buffer())!=OK or zip.close_file()!=OK: return false
	return zip.close()==OK and Files._enable(mods,name)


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
	var hide_list := false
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
		if hide_list: rows[0].get_parent().hide()
		last = page.duplicate(true)
		return super.present(page)

func create() -> Control:
	if fail_create: return null
	var candidate := Replacement.new()
	latest = weakref(candidate)
	return candidate

func wrong() -> Control:
	return Control.new()

func _translations(root: String) -> bool:
	var french := {"schema":"locale-fonts-v1","kind":"locale","locale":"fr","roles":{"body":"recovery-sans","title":"recovery-sans","small-ui":"recovery-sans"},"coverage":"Quick-use fixture only","offer":false}
	if not Files._put(root.path_join("fonts.json"),Files.envelope("text.fonts","installed","add",[{"id":"trial-fr","value":french}])): return false
	var file := FileAccess.open(root.path_join("labels.csv"),FileAccess.WRITE)
	if file == null: return false
	file.store_line("schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value")
	for target in [["use",USE],["back",BACK],["empty",EMPTY]]:
		file.store_line("text-catalog-v1,text-token-v1,quick-use,fr,"+target[0]+",add,en,false,false,,false,"+target[1])
	file.close()
	return true

func _customize(h, root: String, manifest: Dictionary) -> bool:
	var registry: RefCounted = h.host.controller.providers.quick_use_views
	if not registry.stage(PANEL,"1.0.0",create).ok: return false
	manifest.capabilities.append_array(["data.quick-use-profile-v1","data.media-v1","text-catalog-v1","locale-fonts-v1"])
	manifest.content.append_array(["view.json","labels.csv","fonts.json","exports.json","targets.json","dose.json"])
	manifest.capabilities.append("data.item-construction-v1")
	var dose := {"id":"dfu-item-078","value":{"special":{"elemental":false,"save":false}}}
	if not Files._put(root.path_join("dose.json"),Files.envelope("item.construction","profiles","patch",[dose])): return false
	if not _translations(root): return false
	var edits := {"show_actions":true,"empty_window":true,"view":PANEL,"sort":"name","back":[21,114,52,11],"use":[83,114,78,11],"selected":"602090"}
	if not Files._put(root.path_join("view.json"),Files.envelope(Profile.DOMAIN,"profiles","patch",[{"id":"default","value":edits}])): return false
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
	var thumb := Image.create(5,3,false,Image.FORMAT_RGBA8)
	thumb.fill(Color.CYAN)
	if thumb.save_png(root.path_join("thumb.png")) != OK: return false
	var exports := [Media.export_entry("thumb","thumb.png"),Media.export_entry("panel","panel.png"),Media.export_entry("click","click.wav","pcm-wav-v1","audio")]
	var targets := [Media.target("quick-use.thumb",PACKAGE,"thumb"),Media.target("quick-use.frame",PACKAGE,"panel"),Media.target("quick-use.confirm",PACKAGE,"click","audio")]
	return Files._put(root.path_join("exports.json"),Media.envelope("exports","add",exports)) and Files._put(root.path_join("targets.json"),Media.envelope("targets","add",targets))

func review_potions(h, source: String) -> void:
	var controller: RefCounted = h.host.controller
	var registry: RefCounted = controller.providers.definitions
	var mods: RefCounted = controller.mods
	var root: String = mods.root.path_join("Mods/QuickTrial")
	var path: String = root.path_join("strict.json")
	var valid: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	var id: String = valid.entries[0].id
	var later := {"id":id,"value":{"provenance":{"source":"Later note"}}}
	Files._put(mods.root.path_join("Overrides/note.json"),Files.envelope("item.construction","profiles","patch",[later]))
	# Loose inputs are captured once at startup, even through recovery.
	var loose := {"id":"ordinary","value":{"drink_from":["ordinary"]}}
	var policy_path: String = mods.root.path_join("Overrides/permission.json")
	Files._put(policy_path,Files.envelope("move.interactions","profiles","patch",[loose]))
	var failed_ticket := -1
	for field in ["identified","require_identification","drink_from"]:
		var file := "strict.json"
		var invalid: Dictionary = valid.duplicate(true)
		if field=="drink_from":
			file = "access.json"
			var rule := {"id":"ordinary","value":{"drink_from":["shop"]}}
			invalid = Files.envelope("move.interactions","profiles","patch",[rule])
		else:
			invalid.entries[0].value.special[field] = 1
		Files._put(root.path_join(file),invalid)
		mods.rescan()
		controller.select_folder(source)
		var failed: Dictionary = controller.prepared_content
		var issues: Array = failed.get("issues",[])
		h.observations[field] = issues
		h.check(field+" attributed to installed source",true,not failed.ok and issues.size()==1 and issues[0].get("provider",{}).get("provider")==PACKAGE and issues[0].provider.file==file and issues[0].omittable)
		if not h.result().ok: return
		failed_ticket = failed.ticket
		h.check(field+" has no partial publication",true,registry.content_ticket()<0 and not registry.check_commit(failed_ticket,mods).ok)
		Files._put(path,valid)
	var rule := {"id":"ordinary","value":{"drink_from":[]}}
	Files._put(root.path_join("access.json"),Files.envelope("move.interactions","profiles","patch",[rule]))
	# The disk edit is for a future start. Rescanning installed packages
	# must still commit the initial loose permission.
	Files._put(policy_path,Files.envelope("move.interactions","profiles","patch",[rule]))
	mods.rescan()
	controller.select_folder(source)
	h.check("Corrected permissions prepare",true,controller.prepared_content.ok)
	if not h.result().ok: return
	controller.continue_to_menu("run")
	var bottle: Dictionary = registry.query("item.construction","profiles",id).record
	var permission: Dictionary = registry.query("move.interactions","profiles","ordinary").record
	h.check("Installed hidden identity survives loose note",true,bottle.fields.special.provider==PACKAGE and not bottle.value.special.identified and bottle.value.special.require_identification and bottle.fields.provenance.provider=="@loose")
	h.observations.permission = [permission.fields.drink_from.provider,permission.value.drink_from]
	h.check("Initial loose permission wins despite live edit",true,permission.fields.drink_from.provider=="@loose" and permission.value.drink_from==["ordinary"])
	var ticket: int = registry.content_ticket()
	h.check("Lock refuses stale plan and rescan",true,ticket>0 and not registry.check_commit(failed_ticket,mods).ok and not mods.rescan().ok and registry.content_ticket()==ticket and registry.query("item.construction","profiles",id).record==bottle)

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
	var members: Array = stock.powers.duplicate(true)
	members.append({"trigger":"used","added":true,"spell":"missing-member","cost":2})
	var group := {"id":edit.id,"value":{"powers":members,"use_schedule":"shared-release"}}
	Files._put(path,Files.envelope("item.loot","catalog","patch",[group]))
	mods.rescan()
	controller.check_content()
	var invalid: Dictionary = controller.prepared_content
	var broken: Array = invalid.get("issues",[])
	h.observations.invalid_member = broken
	h.check("bad group never published",true,not invalid.ok and registry.content_ticket()<0 and not registry.check_commit(recovery.ticket,mods).ok)
	h.check("bad member points past later price",true,broken.any(func(issue): return issue.get("target")=="missing-member" and issue.get("provider",{}).get("provider")==PACKAGE and issue.provider.file=="powers.json" and issue.omittable))
	if not h.result().ok: return
	# Both sources exist. Open requires a different interaction contract.
	# A separate priority patch also makes two compatible forms ambiguous.
	var folder := path.get_base_dir()
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join("mod.json")))
	spec.capabilities.append("data.magic-definitions-v1")
	spec.content.append_array(["forms.json","priority.json"])
	Files._put(folder.path_join("mod.json"),spec)
	Files._put(folder.path_join("forms.json"),Files.envelope("magic.definitions","catalog","patch",[
		{"id":"vampire","value":{"compatible":["wereboar"]}},
		{"id":"wereboar","value":{"compatible":["vampire"]}}]))
	Files._put(folder.path_join("priority.json"),Files.envelope("magic.definitions","catalog","patch",[{"id":"wereboar","value":{"priority":10}}]))
	members.back().spell = "classic-spell-017"
	Files._put(path,Files.envelope("item.loot","catalog","patch",[group]))
	mods.rescan()
	controller.check_content()
	var mixed: Dictionary = controller.prepared_content
	var conflicts: Array = mixed.get("issues",[])
	h.observations.incompatible_sources = conflicts
	h.check("only the two incompatible consumers",2,conflicts.size())
	h.check("invalid references did not publish",true,not mixed.ok and registry.content_ticket()<0)
	h.check("ambiguous forms point to the priority winner",true,conflicts.any(func(issue): return issue.get("provider",{}).get("file")=="priority.json" and issue.omittable))
	if not h.result().ok: return
	Files._put(folder.path_join("priority.json"),Files.envelope("magic.definitions","catalog","patch",[{"id":"wereboar","value":{"priority":31}}]))
	# Repairing the priority must leave just the incompatible group.
	mods.rescan()
	controller.check_content()
	var impossible: Dictionary = controller.prepared_content
	var targeting: Array = impossible.get("issues",[])
	h.observations.invalid_target = targeting
	h.check("valid NPC and starting spell references remain valid",1,targeting.size())
	h.check("interactive member rejected before spend",true,not impossible.ok and targeting.any(func(issue): return issue.get("target")=="classic-spell-017" and issue.get("provider",{}).get("file")=="powers.json" and issue.omittable))
	if not h.result().ok: return
	members.back().spell = "classic-spell-009"
	Files._put(path,Files.envelope("item.loot","catalog","patch",[group]))
	mods.rescan()
	controller.check_content()
	var repaired: Dictionary = controller.prepared_content
	h.check("repaired group prepares cleanly",true,repaired.ok and not registry.check_commit(invalid.ticket,mods).ok)
	if not repaired.ok: return
	var fixed: Dictionary = registry.candidate_domains(repaired.ticket,["item.loot"]).resources["item.loot:catalog"].records[edit.id]
	h.check("repaired group keeps stable identity",found.identity,fixed.identity)
	h.check("repaired group keeps later price",321,fixed.value.price)
	var json := preload("res://scripts/save/bounded_json.gd")
	h.check("repaired group keeps both members",json.normalize(members.duplicate(true)),json.normalize(fixed.value.powers.duplicate(true)))
	# Installed edits invalidate prior preparation. Inspect the actual failing
	# reference and ensure the selected provider owns its diagnostic.
	var root: String = path.get_base_dir()
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(root.path_join("mod.json")))
	manifest.capabilities.append("data.quick-use-profile-v1")
	manifest.content = ["invalid-view.json"]
	Files._put(root.path_join("mod.json"),manifest)
	for option: String in Profile.OPTIONS:
		var bad := {"id":"default","value":{option:1}}
		Files._put(root.path_join("invalid-view.json"),Files.envelope(Profile.DOMAIN,"profiles","patch",[bad]))
		mods.rescan()
		controller.check_content()
		var rejected: Dictionary = controller.prepared_content
		var errors: Array = rejected.get("issues",[])
		h.observations[option] = errors
		h.check(option+" attributed, no publication",true,not rejected.ok and registry.content_ticket()<0 and not registry.check_commit(rejected.ticket,mods).ok and errors.size()==1 and errors[0].provider.provider==PACKAGE and errors[0].provider.file=="invalid-view.json" and errors[0].reason.contains(option) and errors[0].omittable)
		if not h.result().ok: return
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
