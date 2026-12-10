extends "res://tests/magic_periodic_cases.gd"
## All five real elemental routes, captured at each eligible casting frame.
func result() -> Dictionary:
	var r := super.result(); r.fixture = "magic-periodic-v1"; return r
func install_hands() -> void:
	var root: String = host.controller.mods.root.path_join("Mods/HandsReview")
	var package := manifest("hands.review"); package.content = ["spells.json","scenario.json"]
	package.capabilities = ["data.magic-definitions-v1","data.m2-scenario-v1"]
	var spells := []; var grants: Array = JSON.parse_string(FileAccess.get_file_as_string("res://content/scenarios/ph_geometry.json")).entries[0].value.magic.grants
	for element: String in Magic.ELEMENTS:
		var id := "hands-"+element
		spells.append(authored(id,"projectile",element,[component("lesser-damage-health",1)]))
		grants.append({"spell":id,"source":"disposable-hand-review","protected":false})
	write(root.path_join("spells.json"),JSON.stringify({"domain":Magic.DOMAIN,"path":"catalog","operation":"add","entries":spells}))
	write(root.path_join("scenario.json"),JSON.stringify({"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"privateers-hold-geometry","value":{"magic":{"grants":grants}}}]}))
	write(root.path_join("mod.json"),JSON.stringify(package)); host.controller.mods.rescan()
	if not host.controller.mods.pending().entries.any(func(e: Dictionary): return e.id == "hands.review" and e.enabled): host.controller.mods.edit("hands.review","toggle")
func run(h: Control, input: Dictionary) -> Dictionary:
	configure(h); host.set_physics_process(false); install_hands()
	if DisplayServer.get_name() != "headless": host.get_window().size = Vector2i(1280,800)
	host.controller.select_folder(input.classic_source)
	check("current complete hand-review composition validates",true,host.controller.prepared_content.ok)
	if not host.controller.prepared_content.ok: observations.failure = host.controller.prepared_content; return result()
	host.controller.continue_to_menu("run"); host.render(); shell.synchronize_startup()
	core.provider = HealthEntry.new(shell); core.provider.laboratory = lab; lab.core = weakref(core)
	core.health_effects.applied.connect(observe)
	select_control("Explore Privateer's Hold"); await wait_entry(); await frames(4)
	check("ordinary PH entry for casting hands",true,core.snapshot().ready)
	if not core.snapshot().ready: return result()
	hold = core.gates.acquire("casting-test",core.snapshot().session,["simulation"])
	if DisplayServer.get_name() != "headless": shell.focus_changed(true)
	retire_fixture_enemy()
	var hands: Control = shell.first_person_visuals.casting_hands
	observations.frames = []
	for element: String in Magic.ELEMENTS:
		refill()
		var begun := begin_spell("hands-"+element)
		check("actual elemental cast begins "+element,true,begun.ok)
		if not begun.ok: observations[element] = begun; continue
		for step in 7:
			if step > 0: check("eligible frame advance "+element+str(step),true,tick(40).ok)
			await frames(2)
			var expected: int = [0,1,2,3,4,5,0][step]
			check("authoritative source frame "+element+str(step),expected,preload("res://scripts/av/casting_hands.gd").sample(core.casting.presentation(core.player_actor).cast))
			hands._process(0.0)
			var policy: Dictionary = core.casting.presentation(core.player_actor).policy
			var expected_small: bool = expected in policy.small.map(func(n): return int(n))
			check("small source frame has its declared inset "+element+str(step),true,is_equal_approx(float(hands.size.x)*float(policy.small_offset) if expected_small else 0.0,float(hands._left.position.x)))
			if DisplayServer.get_name() != "headless":
				check("actual hand consumer frame "+element+str(step),expected,hands.sampled_frame)
				check("source frame decoded "+element+str(step),true,hands.diagnostic.get("ok",false))
				observations.frames.append({"element":element,"step":step,"frame":hands.sampled_frame,"size":hands.size,"parent_size":shell.first_person_visuals.size,"left":hands._left,"right":hands._right,"texture":hands._texture.get_size() if hands._texture != null else Vector2.ZERO,"composition":host.controller.providers.view_composition.geometry})
				await shot("hands-"+element+"-"+str(step))
		check("element recovery ends "+element,true,tick(40).ok)
		await frames(2)
		check("finished element retires hand phase "+element,false,core.casting.casting(core.player_actor))
	var actor: String = core.player_actor; var scope: String = core.snapshot().session
	var maximum: int = core.actors.vital_projection(scope,actor).maximum.health
	check("real healing deficit setup",true,set_pool(actor,"health",maxi(1,maximum-15)).ok)
	refill(); var before: int = health(); var notices: int = shell.gameplay_hud.submitted
	check("actual healing starts",true,begin_spell("starter-lesser-healing").ok)
	check("actual healing settles",true,tick(280).ok)
	check("real healing changes CHAR",true,health() > before)
	observations.heal_notices = {"before":notices,"after":shell.gameplay_hud.submitted}
	check("successful healing has no stock HUD popup",notices,shell.gameplay_hud.submitted)
	check("regeneration deficit setup",true,set_pool(actor,"health",maxi(1,maximum-20)).ok)
	refill(); notices = shell.gameplay_hud.submitted
	check("actual regeneration starts",true,begin_spell("starter-regeneration").ok)
	check("actual regeneration initial pulse settles",true,tick(280).ok)
	var active := periodic_rows()
	check("regeneration has a real next pulse",1,active.size())
	if not active.is_empty(): check("actual later regeneration pulse settles",true,advance_to(int(active[0].periodic.next_ms)))
	observations.regen_notices = {"before":notices,"after":shell.gameplay_hud.submitted}
	check("regeneration pulses have no stock HUD popup",notices,shell.gameplay_hud.submitted)
	await shot("healing-without-popup")
	shell.gameplay_hud.profile.notices.routes["magic.restored"] = "routine" # Detached UI policy projection; no hot publication is claimed.
	check("opt-in restoration setup",true,set_pool(actor,"health",maxi(1,maximum-10)).ok)
	refill(); notices = shell.gameplay_hud.submitted
	check("actual opt-in healing starts",true,begin_spell("starter-lesser-healing").ok and tick(280).ok)
	check("HUD authors can opt into restoration notices",true,shell.gameplay_hud.submitted > notices)
	shell.gameplay_hud.profile.notices.routes["magic.restored"] = "off"
	check("failure notice routing stays available","announcement",shell.gameplay_hud.profile.notices.routes.get("magic.blocked"))
	core.gates.release(hold,"casting-test"); hold = 0; await return_title()
	check("hand teardown releases current textures",true,hands._textures.is_empty() and hands._texture == null)
	return result()
