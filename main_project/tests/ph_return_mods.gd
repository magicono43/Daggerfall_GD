extends RefCounted
## Real discovery, publication, lock, decision, return and cold continuation
## for the optional selection formats. Only disposable user roots are edited.
const Oracle = preload("res://tests/ph_stronghold_cases.gd")
const Adapter = preload("res://scripts/data/enemy_archetypes.gd")
const PROFILE := "ground-melee-baseline"
const PACKAGE := "marker.review"
const MAPPED := ["","dungeon-rogue","dungeon-rat","dungeon-nightblade","dungeon-archer","dungeon-rat","dungeon-grizzly-bear"]
const MODES := ["high-installed","high-loose","high-mapped","high-weighted"]

static func patch(h, file: String, edits: Array) -> void:
	h.write(h.host.controller.mods.root.path_join(file),JSON.stringify({"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":edits}))

static func selection(h, file: String, fields: Dictionary) -> void:
	patch(h,file,[{"id":PROFILE,"value":fields}])

static func install(h, course) -> bool:
	var mods: RefCounted = h.host.controller.mods
	var mode: String = h.case_mode
	if mode == "high-mapped": return Oracle.install(h)
	if mode == "high-weighted":
		selection(h,"Overrides/weights.json",{"correlation":"classic-flags","candidates":[{"archetype":"dungeon-nightblade","weight":3},{"archetype":"dungeon-rogue","weight":1}]})
		mods.rescan()
		return true
	# Keep every stock type while adding a sixteenth eligible dry body.
	var installed := Oracle.TABLE.duplicate()
	installed[10] = "dungeon-thief"
	installed[18] = "dungeon-vampire"
	installed[19] = "dungeon-nightblade"
	course.table = installed.duplicate()
	if mode == "high-loose": course.table[19] = "dungeon-knight"
	if h.stage == "returned": return true # Use the writer's persisted files.
	var package: Dictionary = h.manifest(PACKAGE)
	package.capabilities = ["data.npc-archetypes-v1"]
	package.content = ["markers.json"]
	h.write(mods.root.path_join("Mods/Markers/mod.json"),JSON.stringify(package))
	selection(h,"Mods/Markers/markers.json",{"candidates":installed})
	if mode == "high-loose": selection(h,"Overrides/markers.json",{"candidates":course.table})
	selection(h,"Overrides/note.json",{"provenance":{"source":"Unrelated later edit"}})
	mods.rescan()
	mods.edit(PACKAGE,"toggle")
	var enabled: bool = mods.pending().entries.any(func(e): return e.id == PACKAGE and e.enabled)
	h.check("installed marker profile enabled",true,enabled)
	return enabled

static func publication(h, course) -> void:
	var reg: RefCounted = h.host.controller.providers.definitions
	var mods: RefCounted = h.host.controller.mods
	var row: Dictionary = reg.query("npc.archetypes","catalog",PROFILE).record
	var mode: String = h.case_mode
	var winner := str(row.fields.candidates.provider)
	var expected: String = {"high-mapped":"stronghold.nightblade","high-weighted":"@loose","high-installed":PACKAGE,"high-loose":"@loose"}[mode]
	h.check("locked marker field winner",expected,winner)
	h.check("active plan cannot rescan",true,mods.locked and not mods.rescan().ok)
	h.check("marker patch does not edit rest",Oracle.TABLE,reg.query("time.rest","policies","dungeon").record.value.encounters.tables["2"])
	if mode in ["high-installed","high-loose"]:
		h.check("annotation survives independently","@loose",row.fields.provenance.provider)
		h.check("ordered field resolution",course.table,row.value.candidates)
		h.check("seed retained across column replacement",50050,int(row.value.classic_candidates.location_id))
		h.check("expanded reachable set",16,Adapter.population_choices(row.value,1).size())
		row.value.candidates[19] = "dungeon-rat"
		h.check("queries detach the locked winner",course.table[19],reg.query("npc.archetypes","catalog",PROFILE).record.value.candidates[19])
	else:
		h.check("legacy override clears seeded branch",[],row.value.classic_candidates)
		h.check("flag correlation retained",["classic-flags",winner],[row.value.correlation,row.fields.correlation.provider])
	h.observations.publication = {"winner":winner,"counts":reg.catalog_counts(),"ticket":reg.content_ticket()}

static func validation(h, source: String) -> void:
	var ctrl: RefCounted = h.host.controller
	var defs: RefCounted = ctrl.providers.definitions
	var mods: RefCounted = ctrl.mods
	var profile: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/npc/caster_population.json")).entries[0].value
	var adapter := Adapter.new()
	var bad := Oracle.TABLE.duplicate()
	bad[19] = {"archetype":"dungeon-rat","weight":1}
	for edit: Dictionary in [{"candidates":Oracle.TABLE.slice(0,19)},{"candidates":Oracle.TABLE+["dungeon-warrior"]},{"candidates":bad},{"classic_candidates":{"location_id":-1}},{"classic_candidates":{"location_id":65536}},{"classic_candidates":{"location_id":1.5}},{"classic_candidates":{"location_id":50050,"flag":1}},{"candidates":Oracle.TABLE,"correlation":"classic-flags"},{"candidates":[{"archetype":"dungeon-rogue","weight":1}],"classic_candidates":{"location_id":50050}}]:
		var changed := adapter.patch_record(profile,edit)
		h.check("invalid ordered input "+str(h.checks.size()),false,adapter.validate_record(PROFILE,changed.value).is_empty())
	var blank := adapter.patch_record(profile,{"classic_candidates":[]})
	h.check("explicit clearing selects independent L16 positions even when Off",Oracle.TABLE.slice(12,20),Adapter.population_policy(blank.value,false,16).candidates)
	var legacy := adapter.patch_record(profile,{"correlation":"classic-flags"})
	h.check("correlation-only keeps old weighted opening",Oracle.TABLE.slice(0,6),legacy.value.candidates.map(func(r): return r.archetype))
	var bindings := []
	for flag in range(1,7): bindings.append({"flag":flag,"archetype":MAPPED[flag]})
	var switchable := adapter.patch_record(profile,{"candidates":legacy.value.candidates,"classic_candidates":bindings})
	h.check("switchable weighted override valid","",adapter.validate_record(PROFILE,switchable.value))
	h.check("classic branch of weighted L16 override",bindings,Adapter.population_policy(switchable.value,false,16).candidates)
	h.check("independent branch of weighted L16 override",legacy.value.candidates,Adapter.population_policy(switchable.value,true,16).candidates)
	var correlated := adapter.patch_record(switchable.value,{"correlation":"classic-flags"})
	h.check("correlation-only edit clears old flag array",["",[]],[adapter.validate_record(PROFILE,correlated.value),correlated.value.classic_candidates])
	var mapped := adapter.patch_record(profile,{"classic_candidates":bindings})
	h.check("ordered table supports a classic branch replacement","",adapter.validate_record(PROFILE,mapped.value))
	h.check("ordered alternate still scales",Oracle.TABLE.slice(12),Adapter.population_policy(mapped.value,true,16).candidates)
	var reseeded := adapter.patch_record(profile,{"classic_candidates":{"location_id":50049}})
	h.check("a different seed changes classic positions",Oracle.columns(50049,16),Array(Adapter.population_policy(reseeded.value,false,16).columns))
	var package: Dictionary = h.manifest(PACKAGE)
	package.capabilities = ["data.npc-archetypes-v1"]
	package.content = ["markers.json"]
	h.write(mods.root.path_join("Mods/Markers/mod.json"),JSON.stringify(package))
	var path := "Mods/Markers/markers.json"
	selection(h,path,{"candidates":Oracle.TABLE.slice(0,19)})
	patch(h,"Overrides/notes.json",[
		{"id":PROFILE,"value":{"provenance":{"source":"Keep annotation"}}},
		{"id":"dungeon-wraith-body","value":{"provenance":{"source":"Keep body annotation"}}},
		{"id":"dungeon-spellsword","value":{"provenance":{"source":"Keep actor annotation"}}}])
	var rest := {"domain":"time.rest","path":"policies","operation":"patch","entries":[{"id":"dungeon","value":{"encounters":{"tables":{"2":["dungeon-rat"]}}}}]}
	h.write(mods.root.path_join("Overrides/rest-only.json"),JSON.stringify(rest))
	mods.rescan()
	mods.edit(PACKAGE,"toggle")
	ctrl.select_folder(source)
	h.check("real short table rejected atomically",true,not ctrl.prepared_content.ok and defs.content_ticket() < 0)
	if ctrl.prepared_content.ok: return
	var broken := Oracle.TABLE.duplicate()
	broken[19] = "absent-high-column"
	patch(h,path,[
		{"id":PROFILE,"value":{"candidates":broken}},
		{"id":"dungeon-wraith-body","value":{"locomotion":"ground"}},
		{"id":"dungeon-spellsword","value":{"movement":"spectral-flight"}}])
	mods.rescan()
	ctrl.check_content()
	var failed: Dictionary = ctrl.prepared_content
	var issues: Array = failed.get("issues",[])
	h.observations.issues = issues
	h.check("no partial publication",true,not failed.ok and defs.content_ticket() < 0 and defs._active.is_empty())
	var missing := issues.filter(func(i): return i.get("target") == "absent-high-column")
	var body := issues.filter(func(i): return i.get("referring",{}).get("record") == "dungeon-wraith-body")
	var movement := issues.filter(func(i): return i.get("referring",{}).get("record") == "dungeon-spellsword")
	h.check("one broken high reference",1,missing.size())
	h.check("one diagnostic per invalid join",[1,1,3],[body.size(),movement.size(),issues.size()])
	for issue: Dictionary in missing+body+movement:
		h.check("actual failing field despite later edit",true,issue.get("provider",{}).get("provider") == PACKAGE and issue.provider.file == "markers.json" and issue.omittable)
	if missing.size() != 1 or not missing[0].get("omittable",false): return
	h.check("only offending contribution omitted",true,defs.omit(missing[0].token,failed.ticket,mods).ok)
	ctrl.check_content()
	var fixed: Dictionary = ctrl.prepared_content
	h.check("recovery rebuild succeeds",true,fixed.ok)
	if not fixed.ok:
		h.observations.rebuild = fixed.get("issues",[])
		return
	var recovered: Dictionary = defs.candidate_domains(fixed.ticket,["npc.archetypes","time.rest"]).resources
	var records: Dictionary = recovered["npc.archetypes:catalog"].records
	h.check("actor annotation survives omission","Keep actor annotation",records["dungeon-spellsword"].value.provenance.source)
	h.check("later profile and body notes survive",["Keep annotation","Keep body annotation"],[records[PROFILE].value.provenance.source,records["dungeon-wraith-body"].value.provenance.source])
	h.check("rest-only edit stays separate",[["dungeon-rat"],Oracle.TABLE],[recovered["time.rest:policies"].records.dungeon.value.encounters.tables["2"],records[PROFILE].value.candidates])
	selection(h,path,{"candidates":Oracle.TABLE})
	mods.rescan()
	h.check("stale preparation rejected after source revision",false,defs.check_commit(fixed.ticket,mods).ok)
	h.check("obsolete omission cannot affect replacement",false,defs.omit(missing[0].token,failed.ticket,mods).ok)
