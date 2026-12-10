extends RefCounted
## DATA owns immutable pack/icon identities and bounded detached page/point reads.
const DOMAIN := "ui.spell-icons"
const VERSION := "spell-icon-pack-v1"
const CLASSIC_COUNT := 69
const N = preload("res://scripts/data/actor_input_formats.gd")
const IDs = preload("res://scripts/mod/package_library.gd")
var media: RefCounted
var _ticket := -1
var _valid := false
var _packs := {}
var _listing := []
var builds := 0
func dispose() -> void:
	_packs.clear(); _listing.clear(); media = null; _valid = false
static func keys(v: Variant, expected: Array) -> bool: return v is Dictionary and v.size() == expected.size() and v.has_all(expected)
static func choice(v: Variant, source := false) -> bool:
	return N.integer(v,0,65535 if source else CLASSIC_COUNT-1) or (keys(v,["pack","icon"]) and IDs.valid_id(v.pack) and v.pack != "classic" and IDs.valid_id(v.icon))
static func canonical(v: Variant) -> Variant:
	return {"pack":str(v.pack),"icon":str(v.icon)} if v is Dictionary else int(v)
static func same(a: Variant, b: Variant) -> bool: return N.equal_input(canonical(a),canonical(b))
func declaration() -> Dictionary:
	return {"id":VERSION,"domain":DOMAIN,"operations":["add","replace","patch"],"reference_domains":[DOMAIN,"media.assets"],"capabilities":["data."+VERSION]}
func validate_resource_path(path: String) -> String: return "" if path == "packs" else "Spell icon packs use packs."
func bundled_contributions() -> Array: return []
func patch_record(previous: Dictionary, fields: Dictionary) -> Dictionary: return {"ok":true,"value":previous.merged(fields,true).duplicate(true)}
func validate_record(id: String, v: Dictionary) -> String:
	if id == "classic" or not keys(v,["schema","label","order","atlas","columns","rows","icons","provenance"]) or v.schema != VERSION: return "Complete custom spell icon pack required; classic is reserved."
	if not v.label is String or v.label.is_empty() or v.label.length() > 2000 or not N.integer(v.order,-1000000,1000000) or not v.provenance is Dictionary or v.provenance.is_empty(): return "Spell icon pack label/order/provenance required."
	if not keys(v.atlas,["provider","key"]) or not (v.atlas.provider == "@loose" or IDs.valid_id(v.atlas.provider)) or not IDs.valid_id(v.atlas.key): return "Exact image export required for spell icon atlas."
	if not N.integer(v.columns,1,65536) or not N.integer(v.rows,1,65536) or not v.icons is Array or v.icons.is_empty() or v.icons.size() > 65536: return "Valid atlas grid and nonempty bounded icon collection required."
	var seen := {}
	for icon in v.icons:
		if not keys(icon,["id","label","cell"]) or not IDs.valid_id(icon.id) or seen.has(icon.id) or not icon.label is String or icon.label.is_empty() or icon.label.length() > 2000: return "Unique stable icon IDs and literal labels required."
		if not icon.cell is Array or icon.cell.size() != 2 or not N.integer(icon.cell[0],0,int(v.columns)-1) or not N.integer(icon.cell[1],0,int(v.rows)-1): return "Icon cell must be inside its declared atlas grid."
		seen[icon.id] = true
	return ""
func begin_candidate(_mods: RefCounted, ticket: int, _registry: RefCounted) -> void:
	_ticket = ticket; _valid = false; _packs.clear(); _listing.clear()
func validate_references(resources: Dictionary) -> Array:
	var issues := []; builds += 1
	for id: String in resources.get(DOMAIN+":packs",{}).get("records",{}):
		var record: Dictionary = resources[DOMAIN+":packs"].records[id]; var v: Dictionary = record.value
		var export_row: Dictionary = resources.get("media.assets:exports/"+v.atlas.provider,{}).get("records",{}).get(v.atlas.key,{})
		var extent: Dictionary = media.candidate_image_extent(_ticket,v.atlas.key,export_row) if media != null else {"ok":false}
		if not extent.ok or int(extent.width)%int(v.columns) != 0 or int(extent.height)%int(v.rows) != 0 or int(extent.width)/int(v.columns) != int(extent.height)/int(v.rows):
			issues.append({"source":id,"reason":"Spell icon atlas needs a declared image export with an integral square-cell grid."}); continue
		var icons := {}; var order := []
		for icon: Dictionary in v.icons:
			icons[icon.id] = {"pack":id,"icon":icon.id,"label":icon.label,"cell":[int(icon.cell[0]),int(icon.cell[1])],"ordinal":order.size()}; order.append(icon.id)
		_packs[id] = {"label":v.label,"atlas":v.atlas.duplicate(true),"columns":int(v.columns),"rows":int(v.rows),"icons":icons,"order":order}
		_listing.append({"id":id,"label":v.label,"count":order.size(),"order":int(v.order),"winner":record.winner.duplicate(true)})
	_listing.sort_custom(func(a: Dictionary,b: Dictionary): return a.order < b.order if a.order != b.order else a.id < b.id)
	return issues
func finish_candidate(_resources: Dictionary, valid: bool) -> void:
	_valid = valid
	if not valid: _packs.clear(); _listing.clear()
func point_query(ticket: int, context: Dictionary) -> Dictionary:
	if not _valid or ticket != _ticket: return {"ok":false,"kind":"before_readiness","reason":"Published icon packs required."}
	if context.get("op") == "packs": return {"ok":true,"packs":_listing.duplicate(true),"content":ticket}
	var id: Variant = context.get("pack")
	if not id is String or not _packs.has(id): return {"ok":false,"kind":"missing_icon_pack","reason":"Custom spell icon pack is unavailable."}
	var pack: Dictionary = _packs[id]
	if context.get("op") == "page":
		if not N.integer(context.get("offset"),0,65536) or not N.integer(context.get("limit"),1,256): return {"ok":false,"kind":"invalid_icon_page"}
		var icons := []
		for index in range(int(context.offset),mini(pack.order.size(),int(context.offset)+int(context.limit))): icons.append(pack.icons[pack.order[index]].duplicate(true))
		return {"ok":true,"icons":icons,"count":pack.order.size(),"label":pack.label,"content":ticket}
	if context.get("op") == "icon" and context.get("icon") is String and pack.icons.has(context.icon):
		return {"ok":true,"value":pack.icons[context.icon].merged({"atlas":pack.atlas,"columns":pack.columns,"rows":pack.rows,"pack_label":pack.label}).duplicate(true),"content":ticket}
	return {"ok":false,"kind":"missing_spell_icon","reason":"Custom spell icon is unavailable."}
