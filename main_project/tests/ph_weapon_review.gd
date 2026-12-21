extends RefCounted
## Exercise actual package discovery, per-field diagnostics and atomic retries.
const P = preload("res://tests/ph_weapon_poison.gd")
const Edits = preload("res://tests/ph_return_mods.gd")
const Adventure = preload("res://scripts/data/enemy_archetypes.gd")
const PATH := "Mods/Coatings/weapons.json"

static func review(h, source: String) -> void:
	var ctrl: RefCounted = h.host.controller
	var defs: RefCounted = ctrl.providers.definitions
	var mods: RefCounted = ctrl.mods
	if not P.install(h): return
	Edits.patch(h,PATH,[{"id":P.POLICY,"value":{"chance":100.1}}])
	Edits.patch(h,"Overrides/note.json",[{"id":P.POLICY,"value":{"provenance":{"source":"Keep unrelated B"}}}])
	mods.rescan()
	ctrl.select_folder(source)
	h.check("invalid chance rejected atomically",true,not ctrl.prepared_content.ok and defs.content_ticket() < 0)
	if not h.result().ok: return
	var targets := ["missing-weapon-poison","inflict-disease-witches-pox","cure-poison","dungeon-rat-loadout","missing-policy"]
	var map := {"dungeon-rat-loadout":P.POLICY,"dungeon-thief-loadout":"missing-policy"}
	Edits.patch(h,PATH,[{"id":P.POLICY,"value":{"pool":targets.slice(0,3)}},{"id":Adventure.COATINGS,"value":{"loadouts":map}}])
	mods.rescan()
	ctrl.check_content()
	var broken: Dictionary = ctrl.prepared_content
	var issues: Array = broken.get("issues",[])
	h.observations.issues = issues
	h.check("failed joins leave prior publication intact",true,not broken.ok and defs._active.is_empty() and defs.content_ticket() < 0)
	h.check("no duplicate or unrelated errors",5,issues.size())
	for target: String in targets:
		h.check("actual A field despite B annotation "+target,true,issues.any(func(i): return i.get("target") == target and i.get("provider",{}).get("provider") == P.PACKAGE and i.provider.file == "weapons.json" and i.omittable))
	if not h.result().ok: return
	h.check("omit A",true,defs.omit(issues[0].token,broken.ticket,mods).ok)
	ctrl.check_content()
	var fixed: Dictionary = ctrl.prepared_content
	h.check("recovery succeeds",true,fixed.ok)
	if not fixed.ok:
		h.observations.recovery = fixed.get("issues",[])
		return
	var row: Dictionary = defs.candidate_domains(fixed.ticket,[Adventure.DOMAIN]).resources["npc.archetypes:catalog"].records[P.POLICY]
	h.check("stock odds and independent B restored",[5,"Keep unrelated B"],[int(row.value.chance),row.value.provenance.source])
	Edits.patch(h,PATH,[{"id":P.POLICY,"value":{"chance":0}}])
	var self_only: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/magic/condition_models.json")).entries.filter(func(e): return e.id == P.BASE)[0].value.value
	self_only.recipients = "living-self"
	# Loose inputs are frozen at first intake. Re-scan the installed
	# package to test two independently recoverable target-side edits.
	var package: Dictionary = h.manifest(P.PACKAGE)
	package.capabilities = ["data.npc-archetypes-v1","data.magic-conditions-v1"]
	package.content = ["weapons.json","recipient.json","loadout.json"]
	h.write(mods.root.path_join("Mods/Coatings/mod.json"),JSON.stringify(package))
	Edits.patch(h,"Mods/Coatings/loadout.json",[{"id":"dungeon-orc-loadout","value":{"entries":[],"equipment_layout":"none"}}])
	h.write(mods.root.path_join("Mods/Coatings/recipient.json"),JSON.stringify({"domain":"magic.conditions","path":"profiles","operation":"patch","entries":[{"id":P.BASE,"value":{"value":self_only}}]}))
	mods.rescan()
	h.check("stale preparation refused",false,defs.check_commit(fixed.ticket,mods).ok)
	h.check("old omission cannot remove new contribution",false,defs.omit(issues[0].token,broken.ticket,mods).ok)
	ctrl.check_content()
	var incompatible: Dictionary = ctrl.prepared_content
	issues = incompatible.get("issues",[])
	h.observations.recipient = issues
	h.check("incompatible model and removed layout",true,not incompatible.ok and issues.size() == 2)
	for target in [P.BASE,"dungeon-orc-loadout"]:
		var file := "recipient.json" if target == P.BASE else "loadout.json"
		h.check("reject changed definition "+file,true,issues.any(func(i): return i.get("target") == target and i.get("provider",{}).get("file") == file and i.omittable))
	if not h.result().ok: return
	# Restore the loadout in the package and use real candidate omission
	# to recover just the incompatible MAGIC edit.
	package.content.erase("loadout.json")
	h.write(mods.root.path_join("Mods/Coatings/mod.json"),JSON.stringify(package))
	mods.rescan()
	ctrl.check_content()
	incompatible = ctrl.prepared_content
	issues = incompatible.get("issues",[])
	h.check("only recipient issue remains",true,not incompatible.ok and issues.size() == 1 and issues[0].get("target") == P.BASE)
	if not h.result().ok: return
	h.check("omit self-only model",true,defs.omit(issues[0].token,incompatible.ticket,mods).ok)
	ctrl.check_content()
	if not ctrl.prepared_content.ok:
		h.check("recovered disabled profile",true,false)
		return
	ctrl.continue_to_menu("run")
	var ticket: int = defs.content_ticket()
	var published: Dictionary = defs.query(Adventure.DOMAIN,"catalog",P.POLICY)
	h.check("opt-out still locked",true,published.ok and published.record.value.chance == 0 and mods.locked)
	if not h.result().ok: return
	var dice := P.Fixed.new()
	h.check("published disable bypasses both draws",true,P.Constructor.choose_coating(published.record.value,20,{"id":"right"},dice,{}) and dice.bounds.is_empty())
	h.check("stale invalid candidate cannot replace locked publication",true,not defs.check_commit(broken.ticket,mods).ok and not mods.rescan().ok and ticket == defs.content_ticket() and published == defs.query(Adventure.DOMAIN,"catalog",P.POLICY))
