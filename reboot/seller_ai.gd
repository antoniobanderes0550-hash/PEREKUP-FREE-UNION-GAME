extends RefCounted
# Independent offline negotiation session.
var asking: int
var floor_price: int
var patience: int
var urgency: float
var honesty: float
var greed: float
var trust: float = 0.5
var closed: bool = false
var agreed_price: int = 0
var history: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func setup(price: int, seed_value: int) -> void:
	rng.seed = seed_value
	asking = maxi(1, price)
	urgency = rng.randf()
	honesty = rng.randf()
	greed = rng.randf()
	patience = rng.randi_range(2, 7)
	floor_price = maxi(1, int(asking * (0.80 + greed * 0.15 - urgency * 0.10)))
	trust = 0.5
	closed = false
	agreed_price = 0
	history.clear()

func respond(action: String, offer: int = 0, defect_found: bool = false) -> Dictionary:
	if closed:
		return {"state": "closed", "text": "Переговоры закончены."}
	var result: Dictionary = {}
	match action:
		"insult":
			trust = maxf(0.0, trust - 0.5)
			patience -= 2
			result = {"state": "talk", "text": "Следи за словами."}
		"inspect":
			trust = minf(1.0, trust + 0.1)
			result = {"state": "talk", "text": "Осматривай, не вопрос." if honesty > 0.4 else "Зачем? Машина и так нормальная."}
		"offer":
			if offer >= asking or (offer >= floor_price and (urgency + trust) > 0.9):
				agreed_price = offer
				closed = true
				result = {"state": "accepted", "price": offer, "text": "Договорились."}
			else:
				patience -= 2 if offer < floor_price else 1
				var concession: int = int((asking - floor_price) * (0.15 + urgency * 0.35))
				asking = maxi(floor_price, asking - concession)
				result = {"state": "counter", "price": asking, "text": "Могу уступить до %d рублей." % asking}
		"defect":
			if defect_found:
				floor_price = maxi(1, int(floor_price * 0.95))
				asking = maxi(floor_price, int(asking * 0.96))
				result = {"state": "counter", "price": asking, "text": "Ладно, учту ремонт."}
			else:
				result = {"state": "talk", "text": "Сначала покажи результаты диагностики."}
		"leave":
			closed = true
			result = {"state": "closed", "text": "До свидания."}
		_:
			result = {"state": "talk", "text": "Что конкретно интересует?"}
	if patience <= 0 and not closed:
		closed = true
		result = {"state": "closed", "text": "Всё, сделки не будет."}
	history.append({"action": action, "offer": offer, "response": result.duplicate(true)})
	return result
