extends "res://scripts/data/layout_inputs.gd"
## Same DATA owner/validators/override precedence, with the shipping M2 layout.
const Sites = preload("res://scripts/data/classic_locations.gd")
var _sites: RefCounted
var _publication: WeakRef

func begin_candidate(mods: RefCounted, ticket: int, registry: RefCounted) -> void:
	super.begin_candidate(mods,ticket,registry)
	_publication = weakref(registry)
	_sites = Sites.new()

func point_query(ticket: int, request: Dictionary) -> Dictionary:
	if ticket != _ticket or not _index.get("ok",false) or _publication.get_ref() == null:
		return F.fail("Published layout required.",DOMAIN)
	if request.get("op") not in ["classic-grid","classic-unit","street-input"]:
		return F.fail("Unsupported layout query.",DOMAIN)
	return _sites.query(self,_publication.get_ref(),request)

func _generate_baseline(direct: bool, cache: RefCounted = null) -> Array:
	var contributions: Array = super._generate_baseline(direct,cache)
	contributions.append({"root":"res://content/scenarios","file":"m2_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/m2_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"ph_geometry_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/ph_geometry_layout.json")})
	contributions.append({"root":"res://content/scenarios","file":"gothway_layout.json","version":VERSION,"bytes":FileAccess.get_file_as_bytes("res://content/scenarios/gothway_layout.json")})
	return contributions
