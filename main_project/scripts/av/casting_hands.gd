extends Control
## View-only child of the existing first-person world/HUD composition.
## No gameplay release callback, wall clock or presentation RNG.
var core: RefCounted
var providers: RefCounted
var diagnostic := {}
var _textures := {}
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
func retire(scope: String) -> void:
	if scope != _scope: return
	_scope = ""; _textures.clear(); _texture = null; diagnostic.clear(); sampled_frame = -1; queue_redraw()
static func sample(cast: Dictionary) -> int:
	if cast.is_empty(): return -1
	if cast.phase == "windup": return mini(4,int(int(cast.elapsed_ns)*5/maxi(1,int(cast.windup_ns))))
	return 5 if int(cast.elapsed_ns)-int(cast.windup_ns) < int(cast.recovery_ns)/2 else 0
func _process(_seconds: float) -> void:
	_texture = null; sampled_frame = -1
	if core == null or not core.snapshot().ready: queue_redraw(); return
	var state: Dictionary = core.casting.presentation(core.player_actor)
	if not state.visible: queue_redraw(); return
	_scope = state.session; sampled_frame = sample(state.cast)
	var p: Dictionary = state.policy
	var key := JSON.stringify([p,sampled_frame])
	if not _textures.has(key):
		var read: Dictionary = providers.classic.casting_image(p.file,sampled_frame)
		if not read.ok: diagnostic = read; queue_redraw(); return
		var logical: Vector2 = read.image.get_size()
		var texture: Texture2D = ImageTexture.create_from_image(read.image)
		var provenance: Dictionary = read.provenance
		if not p.images.is_empty():
			var ref: Dictionary = p.images[sampled_frame]
			var replacement: Dictionary = providers.media.export_resource(ref.provider,ref.key,"image")
			if not replacement.ok: diagnostic = replacement; queue_redraw(); return
			texture = ImageTexture.create_from_image(replacement.resource.image)
			provenance = replacement.provenance
		_textures[key] = {"texture":texture,"logical":logical,"provenance":provenance,"geometry":read.provenance}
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
