extends SceneTree
## Focused pixel and preflight lifetime checks, without a game session.
const Resources = preload("res://scripts/av/enemy_visual_resources.gd")
const Images = preload("res://scripts/data/classic_image.gd")

class Source extends RefCounted:
	var ticket := 1
	var available := true
	var reads := 0
	var replacement := false

	func content_ticket() -> int: return ticket

	func query(_domain: String, _path: String, id: String) -> Dictionary:
		var source := {"kind":"classic","archive":1,"record":0,"frame":0}
		if replacement: source = {"kind":"export","provider":"test","key":"image"}
		var value := {"kind":"image","source":source,"world_size":[1,2],"pivot":[0,0]}
		if id == "enemy": value = {"kind":"profile","states":{"idle":{"directions":[{"images":["sprite"]}]}}}
		return {"ok":true,"record":{"value":value,"winner":"test"}}

	func mobile_image(_archive: int, _record: int, _frame: int) -> Dictionary:
		reads += 1
		if not available: return {"ok":false,"kind":"unavailable"}
		return {"ok":true,"resource":{"image":Image.create(1,1,false,Image.FORMAT_RGBA8)},"provenance":{"source":"fixture"}}

	func export_resource(_provider: String, _key: String, _kind: String) -> Dictionary:
		return mobile_image(1,0,0)

var failures := []
var checks := 0

func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok: failures.append(label)

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var codec := Images.new()
	var rgb := PackedByteArray()
	var indices := PackedByteArray()
	for i in 256:
		rgb.append(i)
		rgb.append(255-i)
		rgb.append((37*i)%256)
		indices.append((71*i)%256)
	indices.append(0)
	var pixels := {"ok":true,"width":257,"height":1,"indices":indices}
	for alpha in range(-1,256):
		var expected := PackedByteArray()
		for i in indices:
			expected.append_array(rgb.slice(i*3,i*3+3))
			expected.append(0 if i == alpha else 255)
		var result := codec.rgba(pixels,codec.palette(rgb),alpha)
		check("exact RGBA at alpha "+str(alpha),result.ok and result.rgba == expected)
	check("invalid alpha rejected",not codec.rgba(pixels,codec.palette(rgb),256).ok)
	check("short palette rejected",not codec.rgba(pixels,{"ok":true,"rgb":rgb.slice(1)},0).ok)
	for replacement in [false,true]:
		var source := Source.new()
		source.replacement = replacement
		var active := Resources.new()
		active.definitions = source
		active.classic = source
		active.media = source
		var attempt := active.preparation()
		check("checked candidate",attempt.profile("enemy").ok and source.reads == 1)
		check("pending entry leaves live owner untouched",active._images.is_empty() and active._ticket == -1)
		var candidate: WeakRef = weakref(attempt)
		attempt = null
		check("discard releases candidate",candidate.get_ref() == null)
		attempt = active.preparation()
		check("retry checks current source",attempt.profile("enemy").ok and source.reads == 2)
		source.available = false
		check("custom or selected export failure at binding",not active.profile("enemy",attempt).ok and source.reads == 3)
		source.ticket += 1
		check("old content cannot satisfy new ticket",not active.profile("enemy",attempt).ok and active._textures.is_empty())
		source.available = true
		check("repair and retry",active.profile("enemy").ok and active.reused == 0 and active.decodes == 1)
		active.clear()
		check("retirement",active._textures.is_empty() and active._images.is_empty() and active.decodes == 0)
	print(JSON.stringify({"ok":failures.is_empty(),"checks":checks,"failures":failures}))
	quit(0 if failures.is_empty() else 1)
