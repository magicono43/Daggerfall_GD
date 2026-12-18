extends RefCounted
## Controlled melee contact, real combat rolls, casting, Shield debit and AV.
const DATA = preload("res://scripts/data/combat_feedback.gd")
const WARD := {"provider":"defense.fixture","key":"ward"}

static func install(c: RefCounted, root: String, package: Dictionary) -> void:
	package.capabilities.append_array(["data.media-v1","data.combat-feedback-v1"])
	package.content.append_array(["ward.json","feedback.json"])
	var file := FileAccess.open(root.path_join("ward.wav.bytes"),FileAccess.WRITE)
	file.store_buffer(FileAccess.get_file_as_bytes("res://content/media/verification/pcm-16-1-22050.wav.bytes"))
	file.close()
	var media := {"schema":"media-declarations-v1","kind":"export","type":"audio","file":"ward.wav.bytes","profile":"pcm-wav-v1"}
	c.write(root.path_join("ward.json"),JSON.stringify({"domain":"media.assets","path":"exports","operation":"add","entries":[{"id":"ward","value":media}]}))
	var patch := {"domain":DATA.DOMAIN,"path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"shield_melee":{"enabled":false}}}]}
	c.write(root.path_join("feedback.json"),JSON.stringify(patch))
	patch.entries[0].value.shield_melee = {"impact":[WARD],"voice":false,"flash":false}
	c.write(c.host.controller.mods.root.path_join("Overrides/ward-feedback.json"),JSON.stringify(patch))

func validate(c: RefCounted) -> void:
	var adapter := DATA.new()
	var policy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/combat/feedback.json")).entries[0].value
	policy.erase("shield_melee")
	c.check("older complete feedback policy remains valid","",adapter.validate_record("stock",policy))
	for bad in [false,{"enabled":0},{"voice":"no"},{"flash":1},{"impact":[-1]},{"natural_impact":["bad"]},{"flashy":true}]:
		policy.shield_melee = bad
		c.check("bad Shield policy rejected "+str(bad),true,not adapter.validate_record("stock",policy).is_empty())
	policy.shield_melee = {"impact":[WARD],"natural_impact":[]}
	c.check("custom ward and silent unarmed clips validate","",adapter.validate_record("stock",policy))
	var resources := {DATA.DOMAIN+":profiles":{"records":{"stock":{"value":policy}}}}
	policy.erase("audio")
	c.check("missing Shield audio export rejected",1,adapter.validate_references(resources).size())
	resources["media.assets:exports/defense.fixture"] = {"records":{"ward":{"value":{"type":"image"}}}}
	c.check("image cannot substitute for Shield audio",1,adapter.validate_references(resources).size())
	resources["media.assets:exports/defense.fixture"].records.ward.value.type = "audio"
	c.check("audio reference closes",[],adapter.validate_references(resources))
	# Equal clip and image lists must still be validated against distinct types.
	policy.profiles = {"humanoid":{"blood":{"images":[WARD]},"parry":[],"impact":[],"light_voice":[],"heavy_voice":[]}}
	policy.models = {"humanoid":"humanoid"}
	for field in ["swing_sources","environment","player_voices"]: policy.erase(field)
	policy.swing = []
	c.check("Shield audio cannot double as blood art",1,adapter.validate_references(resources).size())

func voice_seed(alternatives := 2) -> int:
	var trial := RandomNumberGenerator.new()
	for value in 64:
		trial.seed = value
		trial.randi_range(0,alternatives-1)
		if trial.randi_range(0,99) < 40: return value
	return -1

func run(c: RefCounted) -> void:
	var core: RefCounted = c.core
	var scope: String = core.snapshot().session
	var player: String = core.player_actor
	var av: Node3D = c.shell.combat_feedback
	var audio: Node3D = av.playback
	if not await c.cast_checked("starter-shield"): return
	var rows: Array = c.effect_rows("shield")
	c.check("Shield ready for melee",1,rows.size())
	if rows.size() != 1: return
	var actor: String = core.enemies.sensory_roster(scope)[0]
	var source: Dictionary = core.items.equipment.attack_sources(scope,actor).sources[0]
	var ctx: Dictionary = core.casting.world.context()
	var point: Vector3 = ctx.poses[player].position
	var before: int = c.health()
	var initial: int = rows[0].shield.remaining
	var prefs: RefCounted = av.preferences
	var custom: bool = c.stage == "feedback-mod"
	if custom:
		validate(c)
		var clips: Array = av._policy.get("shield_melee",{}).get("impact",[])
		c.check("loose ward overrides packaged opt-out",true,clips == [WARD])
		if clips != [WARD]: return
		c.check("ward prepared before melee",true,audio._clips.has(JSON.stringify(clips[0])))
	c.check("voice preference applied","accepted",prefs.select(prefs.PLAYER_VOICES,true).application)
	var seed_value := voice_seed()
	c.check("AV seed available",true,seed_value >= 0)
	await c.shot("shield-before")
	var sample := {}
	var attempts := 0
	var cached: int = audio._clips.size()
	var misses := 0
	core.gates.release(c.hold,"casting-test"); c.hold = 0
	for i in 32:
		var operation := "shield-melee-"+str(i)
		var request := {"session":scope,"operation":operation,"attack":operation,"actor":actor,"target":player,
			"source":source,"direction":"","elapsed_ms":0,"layout":core.world._ticket,"origin":"enemy",
			"contact":{"point":point,"origin":ctx.poses[actor].position},"aim":{}}
		av._rng.seed = seed_value
		var settled: Dictionary = core.physical.resolve(request)
		attempts += 1
		if not settled.ok:
			c.observations.contact_failure = settled
			break
		for component: Dictionary in settled.receipt.components:
			if component.kind in ["miss","gate-failed"]:
				var miss: Dictionary = av.decisions.get(JSON.stringify([operation,component.id,player]),{})
				c.check("unsuccessful attack while shielded "+operation,[106,null,0],[int(miss.get("sound",-1)),miss.get("voice"),int(av._flash_remaining*1000)])
				misses += 1
			if not component.get("physical",{}).has("shield"): continue
			var key := JSON.stringify([operation,component.id,player])
			var decision: Dictionary = av.decisions.get(key,{})
			var impact: Dictionary = audio.voices.get(key+":impact",{})
			var voice: Dictionary = audio.voices.get(key+":voice",{})
			if custom and not impact.is_empty():
				var expected: AudioStream = audio._clips.get(JSON.stringify(av._policy.shield_melee.impact[0]))
				c.check("custom WAV reaches real impact voice",true,expected is AudioStreamWAV and impact.node.stream.data == expected.data)
			sample = {"damage":component.Dp,"loss":component.actual_loss,"shield":component.physical.shield,
				"maximum":component.physical.maximum,"decision":decision.duplicate(true),"flash":av._flash_remaining,
				"impact_started":impact.get("started",false),"voice_started":voice.get("started",false),
				"at_contact":impact.get("point") == point,"serial":audio._serial}
			var draws: Dictionary = core.randomness.snapshot()
			var cursor: int = av._after_cue
			c.check("repeated settlement succeeds",true,core.physical.resolve(request).ok)
			c.check("retry has no new draws or cues",[draws,cursor,sample.serial],[core.randomness.snapshot(),av._after_cue,audio._serial])
			break
		var released: Dictionary = core.physical.release_target(core.combat,operation)
		if not released.ok:
			c.observations.release_failure = released
			break
		if not sample.is_empty():
			c.check("melee AV choices released",false,av._operations.has(operation))
			break
	c.hold = core.gates.acquire("casting-test",scope,["simulation"])
	c.observations.melee = {"contact":sample,"attempts":attempts,"misses":misses,"cached":cached,"new_decodes":audio._clips.size()-cached}
	c.check("positive melee hit reaches Shield",true,not sample.is_empty())
	if sample.is_empty(): return
	c.check("no cold hit decode in this encounter",cached,audio._clips.size())
	c.check("shielded melee consumes only protection",[before,0,initial-sample.damage],[c.health(),sample.loss,c.effect_rows("shield")[0].shield.remaining])
	# The overlay is updated in _process, not on a physics tick.
	for frame in 2: await c.host.get_tree().process_frame
	c.observations.flash = [av._flash.visible,av._flash_remaining,str(av._flash.get_rect()),prefs.value(prefs.FLASH),av.is_processing()]
	await c.shot("shield-struck")
	c.check("impact starts at the player",[true,true],[sample.impact_started,sample.at_contact])
	if custom:
		c.check("modded natural strike uses custom clip",true,sample.decision.sound == WARD)
		c.check("custom ward disables pain and flash",[null,false,false],[sample.decision.voice,sample.voice_started,av._flash.visible])
	else:
		c.check("shielded natural strike uses DFU impact sound",true,int(sample.decision.get("sound",-1)) in [110,111])
		c.check("seeded pain uses incoming damage and plays",[true,true],[sample.decision.heavy,sample.voice_started])
		c.check("shielded melee triggers the injury flash",true,av._flash.visible)
		await variants(c,actor,point)

# Additional controlled AV deliveries use the same consumer after the real hit
# has expired. End the course here, as the observer has seen synthetic cue IDs.
func variants(c: RefCounted, actor: String, point: Vector3) -> void:
	var core: RefCounted = c.core
	var av: Node3D = c.shell.combat_feedback
	var prefs: RefCounted = av.preferences
	var baseline: Dictionary = av._policy
	c.check("normal hit flash expires",true,c.tick(200).ok and av._flash_remaining == 0.0)
	var draws: Dictionary = core.randomness.snapshot()
	prefs.select(prefs.PLAYER_VOICES,false)
	prefs.select(prefs.FLASH,"off")
	core.gates.release(c.hold,"casting-test"); c.hold = 0
	for variant in ["disabled","silent","arrow","ordinary","partial"]:
		var health_loss := 2 if variant in ["ordinary","partial"] else 0
		var policy: Dictionary = baseline.shield_melee
		match variant:
			"disabled": policy = {"enabled":false}
			"silent": policy = {"impact":[],"flash":false,"voice":false}
			"ordinary": policy = {"impact":[86]}
		av._policy = baseline.merged({"shield_melee":policy},true)
		var damage := {"requested":14,"maximum":45,"attribution":{"cause":"physical-arrow" if variant == "arrow" else "physical-melee"}}
		if variant == "ordinary": damage.requested = health_loss
		else: damage["shield"] = {"absorbed":14-health_loss,"damage":health_loss,"category":"physical"}
		var operation: String = "shield-"+variant
		var key := JSON.stringify([operation,"one",core.player_actor])
		var event := {"session":core.snapshot().session,"operation":operation,"attack":operation,
			"cue_sequence":av._after_cue+1,"actor":actor,"target":core.player_actor,"model":"humanoid",
			"source":{"kind":"weapon","profile":"dfu-item-116"},"point":point,
			"component":{"id":"one","kind":"positive","actual_loss":health_loss,"death":false,"physical":damage}}
		av._rng.seed = voice_seed(5)
		av.present(event)
		var decision: Dictionary = av.decisions[key]
		if variant in ["disabled","silent","arrow"]:
			c.check("no Shield cues for "+variant,[null if variant == "silent" else 106,null,0],
				[null if decision.sound == null else int(decision.sound),decision.voice,int(av._flash_remaining*1000)])
		else:
			c.check("ordinary weapon impact "+variant,true,int(decision.sound) in range(108,113))
			c.check("voice severity "+variant,variant == "partial",decision.heavy)
			c.check("disabled player voices block a successful roll "+variant,[true,false],
				[decision.voice != null,av.playback.voices.has(key+":voice")])
		av.release_operation(operation)
	av._policy = baseline
	c.hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	c.check("feedback consumes no gameplay RNG",draws,core.randomness.snapshot())
	for frame in 2: await c.host.get_tree().process_frame
	c.check("flash off hides active overlay",[true,false],[av._flash_remaining > 0,av._flash.visible])
	prefs.select(prefs.FLASH,"reduced")
	for frame in 2: await c.host.get_tree().process_frame
	c.check("reduced flash uses steady configured alpha",true,av._flash.visible and is_equal_approx(av._flash.color.a,baseline.player_flash.reduced_alpha))
