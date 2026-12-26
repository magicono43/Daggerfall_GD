extends "res://scripts/data/layout_inputs.gd"
## Same DATA owner/validators/override precedence, with the shipping M2 layout.
const Sites = preload("res://scripts/data/classic_locations.gd")
var _sites: RefCounted
var _publication: WeakRef
var _dungeons := {}

func begin_candidate(mods: RefCounted, ticket: int, registry: RefCounted) -> void:
	super.begin_candidate(mods,ticket,registry)
	_publication = weakref(registry)
	_sites = Sites.new()
	_dungeons.clear()

func point_query(ticket: int, request: Dictionary) -> Dictionary:
	if ticket != _ticket or not _index.get("ok",false) or _publication.get_ref() == null:
		return F.fail("Published layout required.",DOMAIN)
	if request.get("op")=="regional-banks":
		return _sites.regional_banks(self,_publication.get_ref(),request.get("region"))
	if request.get("op") not in ["classic-grid","classic-unit","street-input","dungeon-gates"]:
		return F.fail("Unsupported layout query.",DOMAIN)
	return _sites.query(self,_publication.get_ref(),request)

func location_inputs(registry: RefCounted, ref_: String) -> Dictionary:
	if registry != _publication.get_ref() or not ref_.begins_with(BASE_PATH+"#place-"):
		return super.location_inputs(registry,ref_)
	if _dungeons.has(ref_) and registry.content_ticket() == _ticket:
		if not _sites.maps_current(self): return Sites.failure("MAPS source changed. Restart with the published edition.",ref_)
		return _dungeons[ref_].duplicate(true)
	var input := super.location_inputs(registry,ref_)
	if not input.ok or not input.data.get("dungeon",{}).get("present",false): return input
	var found: Dictionary = registry.point_query("world.arrivals",{"layout":ref_,"side":"dungeon"})
	if not found.ok: return found
	if not found.has("rules"): return input
	var generated := preload("res://scripts/data/classic_dungeon_layout.gd").build(self,registry,input,found)
	if generated.ok: Sites.remember(_dungeons,ref_,generated.duplicate(true),4)
	return generated

func _generate_baseline(direct: bool, cache: RefCounted = null) -> Array:
	var contributions: Array = super._generate_baseline(direct,cache)
	contributions.append({"root":"res://content/scenarios","file":"m2_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/m2_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"ph_geometry_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/ph_geometry_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"gothway_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/gothway_layout.json")})
	return contributions
