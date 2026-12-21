extends "res://scripts/av/creation_art.gd"
var _voices := {}
var _pack_textures := {} # Realized immutable exports, released at AV disposal.
var preferences: RefCounted
var submissions := {"open":0,"edit":0,"close":0,"confirm":0}
# Text already painted in SPBK00I0.IMG, in its 259x164 logical image space.
# This describes the baseline pixels, never the selected layout or mod artwork.
const FRAME_CAPTIONS := {
	"forget":[[3,152,38,9],"delete"],"up":[[48,152,38,9],"up"],
	"sort":[[90,152,38,9],"sort"],"down":[[132,152,38,9],"down"],"exit":[[216,149,43,15],"exit"]}
func caption_in_frame(frame: Dictionary, id: String, geometry: Array, caption: String) -> bool:
	if not frame.get("ok",false) or frame.get("resolution") != "baseline" or not FRAME_CAPTIONS.has(id) or caption.to_lower() != FRAME_CAPTIONS[id][1]: return false
	# JSON profile coordinates are floating-point; source pixel metadata is int.
	for index in 4:
		if float(geometry[index]) != float(FRAME_CAPTIONS[id][0][index]): return false
	return true
func dispose() -> void:
	for voice in _voices.values():
		if is_instance_valid(voice): voice.stop(); voice.queue_free()
	_voices.clear(); _pack_textures.clear(); preferences = null; super.dispose()
func declare(providers: RefCounted) -> Dictionary:
	classic = providers.classic; media = providers.media; definitions = providers.definitions; preferences = providers.local_audio_preferences
	for entry in [["frame","SPBK00I0.IMG"],["icons","ICON00I0.IMG"],["symbols","MASK04I0.IMG"]]:
		var target: String = "spellbook."+entry[0]
		var r: Dictionary = media.register_target(target,"image",[],_decode_once.bind(target,classic.creation_image.bind(entry[1])))
		if not r.ok: return r
	# Dedicated targets let a package reskin quick use independently of
	# creation's list picker and the learned spellbook.
	var frame: Dictionary = media.register_target("quick-use.frame","image",[],_decode_once.bind("quick-use.frame",classic.creation_image.bind("PICK00I0.IMG")))
	if not frame.ok: return frame
	var thumb: Dictionary = media.register_target("quick-use.thumb","image",[],_scrollbar_thumb_baseline)
	if not thumb.ok: return thumb
	var click: Dictionary = media.register_target("quick-use.confirm","audio",[],_sound_baseline.bind({"ordinal":360}))
	if not click.ok: return click
	for entry in [["open",384],["edit",362],["close",362]]:
		var r: Dictionary = media.register_target("spellbook."+entry[0],"audio",[],_sound_baseline.bind({"ordinal":entry[1]}))
		if not r.ok: return r
	return {"ok":true}
func play(host: Node, kind: String) -> void:
	if kind not in submissions: return
	if not is_instance_valid(_voices.get(kind)):
		var target := "quick-use.confirm" if kind == "confirm" else "spellbook."+kind
		var made: Dictionary = preload("res://scripts/av/replacement_instances.gd").audio(media.resolve(target,"audio"))
		if not made.ok: return
		_voices[kind] = made.player; host.add_child(made.player)
	var voice: AudioStreamPlayer = _voices[kind]
	voice.volume_linear = 0.0 if preferences.value("audio/mute") else float(preferences.value("audio/effects_percent"))/100.0
	voice.play(); submissions[kind] += 1
func icon(kind: String, index: int) -> Texture2D:
	var r: Dictionary = resolve("spellbook.icons" if kind == "icon" else "spellbook.symbols")
	if not r.ok or index < 0 or index >= (preload("res://scripts/magic/definitions.gd").SPELL_ICON_COUNT if kind == "icon" else 5): return null
	# Top-origin source pixels; replacements retain logical atlas geometry.
	var logical := Vector2(320,64) if kind == "icon" else Vector2(40,80)
	var rect := Rect2((index%20)*16,(index/20)*16,16,16) if kind == "icon" else Rect2(0 if kind == "target" else 24,index*16,24 if kind == "target" else 16,16)
	var ratio: Vector2 = r.texture.get_size()/logical
	var atlas := AtlasTexture.new(); atlas.atlas = r.texture; atlas.region = Rect2(rect.position*ratio,rect.size*ratio); return atlas
func spell_icon(choice: Variant) -> Dictionary:
	var Icons = preload("res://scripts/data/spell_icons.gd")
	if not Icons.choice(choice,true): return {"ok":false,"kind":"invalid_spell_icon"}
	if not choice is Dictionary:
		var texture := icon("icon",int(choice))
		return {"ok":true,"texture":texture,"label":""} if texture != null else {"ok":false,"kind":"unavailable_spell_icon"}
	var read: Dictionary = definitions.point_query(Icons.DOMAIN,{"op":"icon","pack":choice.pack,"icon":choice.icon})
	if not read.ok: return read
	var value: Dictionary = read.value
	var key := JSON.stringify([read.content,value.atlas])
	if not _pack_textures.has(key):
		var selected: Dictionary = media.export_resource(value.atlas.provider,value.atlas.key,"image")
		if not selected.ok: return selected
		var resource: Dictionary = selected.resource
		var image := Image.create_from_data(resource.width,resource.height,false,Image.FORMAT_RGBA8,resource.rgba)
		_pack_textures[key] = ImageTexture.create_from_image(image)
	var texture: Texture2D = _pack_textures[key]
	var cell := texture.get_size()/Vector2(value.columns,value.rows)
	var atlas := AtlasTexture.new(); atlas.atlas = texture; atlas.region = Rect2(Vector2(value.cell[0],value.cell[1])*cell,cell)
	return {"ok":true,"texture":atlas,"label":value.label,"pack_label":value.pack_label}
