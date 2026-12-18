extends Control
## View-only child of the existing first-person world/HUD composition.
## No gameplay release callback, wall clock or presentation RNG.
var core: RefCounted
var providers: RefCounted
var diagnostic := {}
var _textures := {}
const Frames = preload("res://scripts/av/hand_frame_preparation.gd")
var _frames := Frames.new()
var _selection := {}
var _replacement_pixels := 0
var _scope := ""
var _texture: Texture2D
var _left := Rect2()
var _right := Rect2()
var sampled_frame := -1
func bind(owner: RefCounted, source: RefCounted) -> void:
	core = owner; providers = source; mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	core.retiring.connect(retire)
	core.casting.changed.connect(_selected)
func retire(scope: String) -> void:
	if scope != _scope: return
	_frames.clear(); _selection = {}; _replacement_pixels = 0
	_scope = ""; _textures.clear(); _texture = null; diagnostic.clear(); sampled_frame = -1; queue_redraw()
func _exit_tree() -> void:
	_frames.clear()

func _selected(actor: String) -> void:
	if actor != core.player_actor or not core.casting.readied(actor) or core.casting.casting(actor): return
	prepare(core.casting.ready_art(actor))

func prepare(art: Dictionary) -> void:
	if art.is_empty() or art.session != core.snapshot().session or art.hands.is_empty(): return
	if _scope != art.session: retire(_scope); _scope = art.session
	var p: Dictionary = art.hands
	if _selection == p: return
	_selection = p
	if not is_instance_valid(providers.classic) or providers.classic.get_script() != Frames.Classic: return
	var requests := []
	for index in 6:
		var key := JSON.stringify([p,index])
		if not _textures.has(key): requests.append({"record":index,"index":0,"key":key})
	if requests.is_empty(): _frames.request({},[]); return
	_frames.request(providers.classic.casting_source(p.file),requests)

func _install(key: String, p: Dictionary, index: int, read: Dictionary, preview := false) -> Dictionary:
	var texture: Image = read.image
	var provenance: Dictionary = read.provenance
	if not p.images.is_empty():
		if providers.media == null: return {"ok":false,"kind":"missing_casting_media"}
		var ref: Dictionary = p.images[index]
		var replacement: Dictionary = providers.media.export_resource(ref.provider,ref.key,"image")
		if not replacement.ok: return replacement
		texture = replacement.resource.image
		if preview:
			var pixels := texture.get_width()*texture.get_height()
			if pixels+_replacement_pixels > Frames.MAX_PIXELS: return {"ok":false}
			_replacement_pixels += pixels
		provenance = replacement.provenance
	var logical: Vector2 = read.image.get_size()
	_textures[key] = {"texture":ImageTexture.create_from_image(texture),"logical":logical,"provenance":provenance,"geometry":read.provenance}
	return {"ok":true}

static func sample(cast: Dictionary) -> int:
	if cast.is_empty(): return -1
	if cast.phase == "windup": return mini(4,int(int(cast.elapsed_ns)*5/maxi(1,int(cast.windup_ns))))
	return 5 if int(cast.elapsed_ns)-int(cast.windup_ns) < int(cast.recovery_ns)/2 else 0
func _process(_seconds: float) -> void:
	_texture = null; sampled_frame = -1
	if core == null or not core.snapshot().ready: queue_redraw(); return
	if _frames.busy():
		for frame: Dictionary in _frames.take():
			if not _textures.has(frame.key): _install(frame.key,_selection,frame.index,frame,true)
	var state: Dictionary = core.casting.presentation(core.player_actor)
	if not state.visible: queue_redraw(); return
	_scope = state.session; sampled_frame = sample(state.cast)
	var p: Dictionary = state.policy
	var key := JSON.stringify([p,sampled_frame])
	if not _textures.has(key):
		var read: Dictionary = providers.classic.casting_image(p.file,sampled_frame)
		if not read.ok: diagnostic = read; queue_redraw(); return
		var installed := _install(key,p,sampled_frame,read)
		if not installed.ok: diagnostic = installed; return
	_texture = _textures[key].texture
	var extent: Vector2 = _textures[key].logical*Vector2(size.x/300.0,size.y/200.0)
	# Validated JSON indices can be float-valued. Array membership distinguishes
	# those from the integer sample, so compare their numeric frame identities.
	var offset := 0.0
	for frame in p.small:
		if int(frame) == sampled_frame: offset = float(p.small_offset); break
	_left = Rect2(Vector2(size.x*offset,size.y-extent.y),extent)
	_right = Rect2(Vector2(size.x*(1.0-offset),size.y-extent.y),Vector2(-extent.x,extent.y))
	diagnostic = {"ok":true,"frame":sampled_frame,"cast":state.cast.id,"provenance":_textures[key].provenance,"geometry":_textures[key].geometry}
	queue_redraw()
func _draw() -> void:
	if _texture == null: return
	draw_texture_rect(_texture,_left,false)
	draw_set_transform(Vector2(size.x,0),0,Vector2(-1,1))
	draw_texture_rect(_texture,_left,false)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
