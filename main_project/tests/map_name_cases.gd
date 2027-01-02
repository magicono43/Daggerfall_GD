extends RefCounted
## Reference vectors computed separately from unsigned DFU DFRandom, English
## Internal_Strings and the published male biography banks. No player context.
const Names = preload("res://scripts/data/classic_building_policy.gd")
const RNG = preload("res://scripts/rule/classic_random.gd")

static func run(h, registry: RefCounted) -> void:
	var profile := preload("res://scripts/data/place_map_profile.gd")
	var validator := preload("res://scripts/data/automap_profile.gd").new()
	var stock: Dictionary = registry.query("loc.automap","profiles","default").record.value
	for places in [stock.get("places",{}),{"layers":{"details":true}},{"colors":{"road":"ff00ff"}}]:
		var resolved := profile.settings(places)
		h.check("roads require opt-in",true,not resolved.layers.roads and resolved.road_records==[46,47,55])
	for value in [true,false,1,"false",null]:
		h.check("road flag "+str(value),value is bool,profile.validate({"layers":{"roads":value}})=="")
	for records in [[0,63],[46.0,55.0,47.0],[4,19,20,21,22],range(64)]:
		h.check("valid road set "+str(records),"",profile.validate({"road_records":records}))
	for records in [false,null,"46",{},[],[true],["46"],[-1],[64],[128],[46.5],[46,46.0],range(65)]:
		var invalid := stock.merged({"places":{"road_records":records}},true)
		h.check("invalid road set "+str(records),true,validator.validate_record("default",invalid).contains("road_records"))
	h.check("omitted indoor access defaults closed",false,profile.settings(stock.get("places",{})).allow_indoor_browsing)
	for value in [true,false,1,0,"false",null,{}]:
		var candidate := stock.merged({"places":{"allow_indoor_browsing":value}},true)
		h.check("strict indoor setting "+str(value),value is bool,validator.validate_record("default",candidate)=="")
	for flag in ["region_first","extra_controls","pointer_borders","outlines"]:
		for value in [true,false,"true",0,null]:
			h.check("strict "+flag+" "+str(value),value is bool,profile.validate({flag:value})=="")
	for value in [100,5000,99,5001,100.5,"500",false]:
		h.check("interval "+str(value),value is int and value in [100,5000],profile.validate({"identify_ms":value})=="")
	for value in ["f036AC","-10000","abcd","oops!!",123456]:
		h.check("identify ink "+str(value),value is String and value=="f036AC",profile.validate({"colors":{"identify":value}})=="")
	var words := profile.settings({"translations":{"fr":{"travel_indoors":"fr"},"fr-CA":{"travel_indoors":"ca"},"default":{"travel_indoors":"fallback"}}})
	for pair in [["fr-CA","ca"],["fr_BE","fr"],["de","fallback"]]:
		h.check("map locale "+pair[0],pair[1],profile.text(words,pair[0]).travel_indoors)
	var route: Dictionary = registry.query("world.arrivals","packs/ph","entrance")
	h.check("name policy published",true,route.ok)
	if not route.ok: return
	var providers: RefCounted = h.host.controller.providers
	var art: RefCounted = providers.automap_art
	var planes: Dictionary = providers.classic.map_planes()
	h.check("world picker plane and palette",true,planes.ok and planes.picker.size()==64000 and planes.colors.size()==15 and planes.colors[14]==Color8(163,39,15))
	for id in ["legend","overview","region-17-0","find","enabled","disabled","border","right"]:
		var image: Dictionary = art.sheet(id)
		h.check("published map art "+id,true,image.ok)
		if not image.ok:
			h.observations.art_failure = image
			return
	h.check("valid stock map configuration","",profile.validate({}))
	h.check("reject malformed symbol",false,profile.validate({"symbols":{"pin":"reveal"}}).is_empty())
	h.check("reject overlapping buttons",false,profile.validate({"town":{"forward":[126,171,21,19]}}).is_empty())
	h.check("reject conflicting shortcuts",false,profile.validate({"keys":{"recenter":KEY_I}}).is_empty())
	h.check("retain translated name macro",false,profile.validate({"components":{"fr":{"%cn's Best":"Super"}}}).is_empty())
	var places: Dictionary = registry.point_query("geography.inputs",{"op":"region-places","region":"packs/classic#region-17"})
	h.check("effective region list",true,places.ok and places.ids.has("packs/classic#place-04328") and places.points.size()==3*places.ids.size())
	if not h.result().ok: return
	_missing_map(h,registry)
	if not h.result().ok: return
	var rules: Dictionary = route.record.value.building_rules
	var policy := Names.new(rules)
	var signed := RNG.from_signed(-1)
	h.check("private unsigned conversion",[15929,4409],[signed.raw().value,signed.raw().value])
	h.check("signed overflow rejected",true,RNG.from_signed(2147483648)==null)
	# Compare the real placed seed independently of the literal previously used at Gothway.
	var link: Dictionary = registry.point_query("layout.inputs",{"op":"classic-unit","site":"packs/classic#place-04328","placement":"placement-00003"})
	h.check("Gothway joined MAPS/RMB seed",2609,link.get("metadata",{}).get("building-0014",{}).get("name_seed"))
	var second: Dictionary = registry.point_query("layout.inputs",{"op":"classic-unit","site":"packs/classic#place-04329","placement":"placement-00000"})
	h.check("Burgley joined MAPS/RMB seed",24961,second.get("metadata",{}).get("building-0010",{}).get("name_seed"))
	h.check("pinned private name generator","dfu-dfrandom-v1",RNG.VERSION)
	if not h.result().ok: return
	for v in [
		[9,2609,17,0,"04328","First Class Supply Store",2],
		[9,33,17,0,"04328","The Adventurer's Trading Post",2],
		[9,24961,17,0,"04329","Lady Perane's Market",5],
		[9,1,17,0,"04329","Burgley's Best Merchandise",2],
		[9,63,17,0,"04329","The King's Market",2],
		[9,0,20,0,"05938","Doctor Rochem's Supplies",8],
		[15,2,17,0,"04328","The Pig and Ogre",2],
		[3,0,17,0,"04328","The Bank of Daggerfall",0],
		[14,0,17,21,"04328","The Order of Arkay",0],
		[11,0,17,82,"04328","The Order of Arkay",0],
		[16,0,17,0,"05362","Castle Daggerfall",0],
		[16,0,20,0,"05938","Castle Sentinel",0],
		[16,0,23,0,"08169","Castle Wayrest",0],
		[16,0,17,0,"04328","Palace",0],
		[17,0,17,0,"04328","",0],
		[1,0,17,0,"04328","",0]]:
		var result := policy.candidate(registry,"packs/classic#place-"+v[4],{"type":v[0],"name_seed":v[1],"faction":v[3]})
		h.check("private name %s seed %s in %s"%[v[0],v[1],v[2]],[true,v[5],v[6]],[result.ok,result.get("name","?"),result.get("draws",-1)])
		if not result.ok: h.observations.naming_failure = result
	for kind in [14,11,251]:
		h.check("unknown required context "+str(kind),false,policy.candidate(registry,"packs/classic#place-04328",{"type":kind,"name_seed":0,"faction":65535}).ok)
	var bad := rules.duplicate(true)
	bad.prefix = ["%unsafe"]
	h.check("reject unsupported macros",true,not Names.validate(bad).is_empty())

static func _missing_map(h, registry: RefCounted) -> void:
	# No reader, RNG draw or live character needed to check the saved join.
	var reader := preload("res://scripts/world/readables.gd")
	var facts := preload("res://scripts/world/discovery.gd").empty("1",{})
	var key := "packs/trial#gone"
	var identity := {"domain":"geography.inputs","package":"trial","local":key,"record":"gone"}
	var rule: Dictionary = registry.query("readables.works","catalog","map-stock").record.identity
	var mark := {"site":identity,"region":"packs/classic#region-17","name":"Old port","pixel":[109,158],
		"rule":rule,"note":"Old port was here.","precision":"exact","available":true}
	facts.sites[key] = {"identity":identity,"grants":{"map":rule}}
	var knowledge := {"map_records":[mark],"discovery":facts}
	var before := knowledge.duplicate(true)
	var check: Dictionary = reader.validate(registry,knowledge)
	h.check("missing notebook place disclosed without mutation",true,check.ok and check.get("disclosure")=="inactive-map-v1" and knowledge==before)
	for field: String in ["site","rule","orphan","region","grant","duplicate","wrong-kind"]:
		var bad := knowledge.duplicate(true)
		match field:
			"site": bad.map_records[0].site.package = "neighbor"
			"rule": bad.map_records[0].rule.record = "absent"
			"orphan": bad.discovery.sites.clear()
			"region": bad.map_records[0].region = "invalid"
			"grant": bad.discovery.sites[key].grants.map.package = "foreign"
			"duplicate": bad.map_records.append(mark)
			"wrong-kind": bad.discovery.defaults = {"@shipped/geography-inputs-v1":["packs/classic#region-17"]}
		h.check("reject unavailable map contradiction "+field,false,reader.validate(registry,bad).ok)
