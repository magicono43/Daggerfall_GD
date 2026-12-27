extends RefCounted
## Public feedback only. Results are worded at commitment. Instructions
## are regenerated for the current locale on opening the Journal.
const Text = preload("res://scripts/save/presentation.gd")

static func line(r, key: String, fallback: String, values := {}) -> String:
	return Text.text(r._registry,r.Words.locale(r),"reward."+key,fallback,values,"hud")

static func item(r, row: Dictionary) -> String:
	var op: Dictionary = row.op
	var name: String = row.name
	var material: String = op.material
	if material!="-": name = line(r,"material","{material:string:plain} {name:string:plain}",{"material":material.capitalize(),"name":name})
	if op.entry.quantity==1: return name
	return line(r,"units","{name:string:plain} x {count:string:plain}",{"name":name,"count":str(op.entry.quantity)})

static func result(r, row: Dictionary, status: String) -> String:
	var op: Dictionary = row.op
	match op.entry.verb:
		"gold": return line(r,"gold","You receive {amount:string:plain} gold pieces.",{"amount":str(row.receipt.terms.amount)})
		"standing":
			var name: String = r.core().factions._read("identity",op.target).get("name",op.target)
			var delta: int = row.receipt.actual
			return line(r,"standing","{name:string:plain} standing {change:string:plain}.",{"name":name,"change":("+" if delta>0 else "")+str(delta)})
		"item": return line(r,"item","You receive {item:string:plain}.",{"item":item(r,row)})
	if status=="unpaid": return line(r,"unpaid","You cannot afford the payment.")
	if status=="refused": return line(r,"refused","You declined the payment.")
	return line(r,"paid","You paid {amount:string:plain} gold pieces.",{"amount":str(op.entry.price+op.entry.fees)})

static func waiting(r, why: String) -> String:
	if why=="post": return line(r,"post","Use Actions in Journal History to collect.")
	if why=="confirm": return line(r,"confirm","Review your payment in the Journal.")
	if why=="admission_rejected": return line(r,"full","Too heavy. Make room, then use Journal Actions.")
	return line(r,"access","Check your belongings and claim in the Journal.")

static func owed(r, row: Dictionary) -> String:
	if row.reason=="confirm":
		var q: Dictionary = row.quote
		var name: String = r.core().factions._read("identity",q.recipient).get("name",q.recipient)
		var text := line(r,"terms","{name:string:plain} requests {total:string:plain} gold. Price {price:string:plain} gold, fees {fee:string:plain}. Pay {cash:string:plain} in coins. No change.",
			{"name":name,"total":str(q.price+q.fees),"price":str(q.price),"fee":str(q.fees),"cash":str(q.cash)})
		for debit in q.debits:
			text += "\n"+line(r,"letter","Letter #{id:string:plain} spends {face:string:plain} for {local:string:plain} gold.",{"id":debit.id.number,"face":str(debit.face),"local":str(debit.local)})
		return text
	var what := item(r,row) if row.op.entry.verb=="item" else line(r,"money","{amount:string:plain} gold",{"amount":str(row.op.get("amount",0))})
	if row.op.entry.verb=="pay": return waiting(r,row.reason)
	return line(r,"owed","Owed to you - {what:string:plain}.",{"what":what})+"\n"+waiting(r,row.reason)

static func button(r, row: Dictionary, action: String) -> String:
	if action=="refuse": return line(r,"refuse","Decline payment")
	if action=="pay": return line(r,"pay","Pay {amount:string:plain} gold",{"amount":str(row.op.entry.price+row.op.entry.fees)})
	if row.op.entry.verb=="pay": return line(r,"review","Review payment")
	var what := item(r,row) if row.op.entry.verb=="item" else line(r,"money","{amount:string:plain} gold",{"amount":str(row.op.amount)})
	return line(r,"claim","Claim {what:string:plain}",{"what":what})
