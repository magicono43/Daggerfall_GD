extends RefCounted
## Same native parchment and Yes/No controls for both inventory layouts.
const Dialog = preload("res://scripts/ui/creation_popup.gd")
const Feedback = preload("res://scripts/ui/inventory_feedback.gd")

static func message(t, kind: String) -> String:
	var defaults := {"empty":"Select goods first.","mixed":"Clear your selection before changing between buying and selling.",
		"market":"Prices are unavailable here.","invalid":"Check the marked quantities. Edit them or remove the goods.",
		"route":"This trade is no longer available.","insufficient_funds":"You do not have enough gold.",
		"admission_rejected":"You cannot carry this. Make room before trading.",
		"entry_limit":"Make room in your inventory.","unsupported_rate":"Credit is unavailable here.",
		"recovery":"Trade committed. Press OK to retry the unfinished step.",
		"wagon_unavailable":"Your wagon is unavailable.",
		"exact_tender_unavailable":"You need exact payment. No change is available."}
	return t.phrase(kind,defaults.get(kind,"These terms are unavailable. Check your selection."))

static func details(t, q: Dictionary) -> String:
	var p: Dictionary = q.price
	var lines := PackedStringArray()
	lines.append(t.phrase("stages","Value / condition / base / regional / shop / unit"))
	for i in p.lines.size():
		var r: Dictionary = p.lines[i]
		lines.append("%d. %d / %d / %d / %d / %d / %d  x%d = %d  %s"%[i+1,r.value,r.adjusted,r.b0,r.b1,r.b2,r.unit,r.quantity,r.subtotal,r.provider])
	lines.append("%s %s    %s %d / 1000    %s %d"%[t.phrase("condition","Condition"),p.policy.condition,t.phrase("region","Region"),p.region,t.phrase("quality","Quality"),p.quality])
	lines.append("%s %d    %s %d    %s %d"%[t.phrase("skill","Mercantile"),p.skill,t.phrase("personality","Personality"),p.personality,t.phrase("merchant","Merchant"),p.merchant])
	lines.append("%s %d / %d    %s"%[t.phrase("factors","Factors"),p.dm,p.dp,p.policy.rounding])
	lines.append("%s %d x (%d + %d) / 256 = %d"%[t.phrase("bargain","Bargain"),p.base,p.skill_factor,p.personality_factor,p.raw])
	lines.append("%s %d    %s %d    %s %d"%[p.provider,p.selected,t.phrase("minimum","Minimum"),p.minimum,t.phrase("final","Final"),p.amount])
	lines.append(q.route.price_inputs.region+"   "+q.market.policy)
	lines.append("%s %s / %s    %s %s"%[t.phrase("market_source","Market"),q.market.source,q.market.score,t.phrase("pricing","Pricing"),p.source])
	return "\n".join(lines)

static func summary(view, t, data: Dictionary) -> String:
	var q: Dictionary = data.quote
	var lines := PackedStringArray()
	if data.changed: lines.append(t.phrase("changed","The terms have changed. Please review them again."))
	if data.ok: lines.append(t.phrase("review","Do you wish to make this trade?"))
	else: lines.append(message(t,data.kind))
	var buy: bool = q.direction=="buy"
	var terms: Dictionary = q.get("terms",{})
	if q.has("price"):
		var unit: String = terms.get("unit","gold")
		var price: int = terms.get("price",q.price.amount)
		lines.append("%s %d %s"%[t.phrase("cost","Price") if buy else t.phrase("proceeds","You receive"),price,t.phrase("unit-"+unit,unit)])
		if not data.ok and terms.has("fees") and terms.fees>0:
			lines.append("%s %d    %s %d %s"%[t.phrase("fee","Fee"),terms.fees,t.phrase("pay","You pay"),terms.total,unit])
		if terms.has("available"): lines.append("%s %d %s"%[t.phrase("funds","Available"),terms.available,unit])
	if data.ok:
		if buy:
			lines.append("%s %d    %s %d    %s %d %s"%[t.phrase("coins","Coins"),terms.coin_debit,t.phrase("fee","Fee"),terms.fees,t.phrase("pay","You pay"),terms.total,terms.unit])
			for debit in terms.face_debits:
				lines.append("%s #%s   %d %s = %d %s    %s %d"%[t.phrase("letter","Letter of credit"),debit.id.number,debit.face,debit.face_unit,debit.local,debit.local_unit,t.phrase("remaining","Remaining"),debit.remaining])
		elif terms.form in ["letter","split"]:
			if terms.form=="split": lines.append("%s %d"%[t.phrase("coins","Coins"),terms.coin_count])
			lines.append("%s   %s   %d %s"%[t.phrase("letter","Letter of credit"),terms.issuer,terms.amount,terms.rate.face_unit])
		elif terms.form=="coin": lines.append("%s %d"%[t.phrase("coins","Coins"),terms.amount])
		var place: String = terms.options.delivery if buy else terms.options.proceeds
		var origin: String = terms.options.funding if buy else terms.options.sale_source
		if origin!="carried": lines.append(t.phrase("from","From")+" "+origin)
		lines.append(t.phrase("destination","Delivered to carried inventory") if place=="carried" else t.phrase("to","To")+" "+place)
	lines.append(t.phrase("receive","Goods you receive") if buy else t.phrase("give","Goods you give"))
	for i in q.lines.size():
		var line: Dictionary = q.lines[i]
		var read: Dictionary = view.shell.core.items.inspect(view.context.session,line.id)
		var name: String = view._name(read.record) if read.ok else t.phrase("removed","Unavailable")+" #"+line.id.number
		var warning: String = "" if line.eligible else "  ! "+t.phrase("left","Available")+" "+str(line.available)
		lines.append("%d. %s  x%d%s"%[i+1,name,line.quantity,warning])
	return "\n".join(lines)

static func show(view, parent: Control, classic: bool) -> Button:
	for control: Button in view.buttons.values(): control.disabled = true
	var t: RefCounted = view.shell.core.world.trade
	var data: Dictionary = view.trade_panel
	var adapter := Feedback.new(view,parent)
	if not classic: adapter.fit_inside_frame()
	var title: String = t.phrase("buy","Buy") if data.quote.direction=="buy" else t.phrase("sell","Sell")
	var body := details(t,data.quote) if view.trade_details else summary(view,t,data)
	var root := Dialog.choices(adapter,body,[],"trade",title)
	var height := clampf(root.size.y+30,110,176)
	root.position = Vector2(12,200-height)
	root.size = Vector2(308,height)
	var scroll: ScrollContainer = root.get_child(1)
	scroll.size = Vector2(288,height-60)
	view._pane_nodes["review-scroll"] = scroll
	var art: RefCounted = view.shell.host.controller.providers.creation_art
	var actions := [["trade-no",t.phrase("no","No") if data.ok else t.phrase("back","Back"),view.trade_reply.bind(data.token,false),254,40]]
	if data.ok and not view.trade_details: actions.append(["trade-yes",t.phrase("yes","Yes"),view.trade_reply.bind(data.token,true),206,40])
	if data.quote.has("price"): actions.append(["trade-details",t.phrase("summary","Summary") if view.trade_details else t.phrase("details","Details"),view.trade_toggle,11,63])
	if t.manual() and (view.trade_details or not data.ok):
		var cash: bool = t.options().payout=="coin"
		actions.append(["trade-payout",t.phrase("letter","Letter of credit") if cash else t.phrase("coins","Coins"),view.trade_payout.bind(data.token,"letter" if cash else "coin"),78,114])
	if not view.trade_details and (not t.manual() or data.ok):
		var line: Dictionary = data.quote.lines[view.trade_index]
		actions.append(["trade-remove",t.phrase("remove","Remove")+" "+str(view.trade_index+1),view.trade_remove.bind(data.token,line.id,data.quote.draft),78,74])
		if data.quote.lines.size()>1: actions.append(["trade-next",t.phrase("next","Next"),view.trade_next,156,46])
	for spec in actions:
		var b := Button.new()
		b.text = spec[1]
		b.tooltip_text = b.text
		b.clip_text = true
		root.add_child(b)
		b.position = Vector2(spec[3],height-30)
		var font: Font = art.popup_font(ThemeDB.fallback_font)
		if spec[0] in ["trade-yes","trade-no"] and spec[1]==str(spec[0]).trim_prefix("trade-").capitalize(): Dialog.style_choice(b,art,spec[1].to_lower(),font)
		else:
			for index in b.text.length():
				if not font.has_char(b.text.unicode_at(index)):
					font = ThemeDB.fallback_font
					break
			b.add_theme_font_override("font",font)
			b.add_theme_font_size_override("font_size",7)
			for state in ["normal","hover","pressed"]:
				var style := StyleBoxFlat.new()
				style.bg_color = Color("513923" if state=="normal" else "765234")
				b.add_theme_stylebox_override(state,style)
			b.add_theme_color_override("font_color",Dialog.TEXT_COLOR)
			b.size = Vector2(spec[4],16)
			var width := font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x
			if width>spec[4]-4:
				b.scale.x = (spec[4]-4)/width
				b.size.x = width+4
		view._bind_button(b,spec[0],spec[2])
	return view.buttons["trade-no"]
