class_name Game
extends RefCounted
## All the rules of Street Hustle. The screen (main.gd) only shows this state
## and calls these functions. Every number here is listed in MECHANICS.md.

const START_CASH := 2000
const START_DEBT := 5500
const START_BANK := 0
const START_COAT := 100
const MAX_DAYS := 30
const MAX_HEALTH := 100
const DEBT_RATE := 0.10          # loan grows 10% each day
const BANK_RATE := 0.05          # savings grow 5% each day
const MAX_DEBT := 30000          # the Shark won't lend past this
const MIN_GOODS_IN_MARKET := 7   # each market sells 7..12 of the 12 goods
const SPECIAL_CHANCE := 0.15     # chance of a price crash/spike on arrival
const CHEAP_DIVISOR := 4
const DEAR_MULTIPLIER := 4
const COP_FACTOR := 0.40         # cop chance = location police% x this (only when carrying)
const COP_HP := 5
const PLAYER_HIT_CHANCE := 0.60
const COP_HIT_CHANCE := 0.30
const COP_DAMAGE_MIN := 3
const COP_DAMAGE_MAX := 8
const RUN_BASE_CHANCE := 0.65
const RUN_PER_EXTRA_COP := 0.07
const RUN_MIN_CHANCE := 0.20
const COP_REWARD_MIN := 1000
const COP_REWARD_MAX := 1500     # per cop beaten
const DOCTOR_MIN := 1000
const DOCTOR_MAX := 3000
const MUG_CHANCE := 0.05
const MUG_MIN := 0.10
const MUG_MAX := 0.30
const FIND_CHANCE := 0.08
const FIND_MIN := 3
const FIND_MAX := 10
const COAT_CHANCE := 0.08
const COAT_PRICE_MIN := 150
const COAT_PRICE_MAX := 250
const COAT_EXTRA := 20
const GUN_OFFER_CHANCE := 0.04
const FLAVOR_CHANCE := 0.06
const GUN_SELL_BACK := 0.5
const THUG_DEBT := 16500         # 3x starting debt
const THUG_CHANCE := 0.20
const THUG_DAMAGE_MIN := 5
const THUG_DAMAGE_MAX := 15

const GOODS := [
	{"name": "Acid", "min": 1000, "max": 4400, "special": "cheap",
		"msg": "A basement lab flooded the streets with acid. Prices crashed!"},
	{"name": "Cocaine", "min": 15000, "max": 29000, "special": "dear",
		"msg": "Narcs seized a cocaine shipment at the harbor. Prices are sky high!"},
	{"name": "Hashish", "min": 480, "max": 1280, "special": "cheap",
		"msg": "A freighter from the south just unloaded tons of hash. Dirt cheap!"},
	{"name": "Heroin", "min": 5500, "max": 13000, "special": "dear",
		"msg": "A heroin ring got busted downtown. Prices went through the roof!"},
	{"name": "Ludes", "min": 11, "max": 60, "special": "cheap",
		"msg": "Somebody cleaned out a pharmacy warehouse. Ludes for pennies!"},
	{"name": "MDA", "min": 1500, "max": 4400, "special": "", "msg": ""},
	{"name": "Opium", "min": 540, "max": 1250, "special": "dear",
		"msg": "Harbor patrol sank an opium boat. Opium is scarce and pricey!"},
	{"name": "PCP", "min": 1000, "max": 2500, "special": "", "msg": ""},
	{"name": "Peyote", "min": 220, "max": 700, "special": "", "msg": ""},
	{"name": "Shrooms", "min": 630, "max": 1300, "special": "", "msg": ""},
	{"name": "Speed", "min": 90, "max": 250, "special": "dear",
		"msg": "Long-haul truckers bought up every pill in town. Speed costs a fortune!"},
	{"name": "Weed", "min": 315, "max": 890, "special": "cheap",
		"msg": "A bumper harvest hit the streets. Weed prices hit rock bottom!"},
]

const LOCATIONS := [
	{"name": "Old Docks", "police": 10, "home": true, "guns": false},
	{"name": "Neon Strip", "police": 70, "home": false, "guns": false},
	{"name": "Riverside Park", "police": 15, "home": false, "guns": false},
	{"name": "Downtown", "police": 90, "home": false, "guns": false},
	{"name": "Pier Arcade", "police": 20, "home": false, "guns": false},
	{"name": "Southside", "police": 50, "home": false, "guns": true},
	{"name": "Eastgate", "police": 40, "home": false, "guns": false},
	{"name": "Harbor Island", "police": 60, "home": false, "guns": false},
]

const GUNS := [
	{"name": "Pocket .22", "price": 2900, "damage": 4, "space": 4},
	{"name": "9mm Pistol", "price": 3000, "damage": 4, "space": 4},
	{"name": ".38 Revolver", "price": 3500, "damage": 5, "space": 4},
	{"name": "Snub .45", "price": 3100, "damage": 7, "space": 4},
]

const FLAVOR := [
	"A street preacher yells that the end is near. Nobody listens.",
	"You hear sirens a few blocks over. Not your problem... yet.",
	"A kid on a bike tries to sell you a 'genuine' gold watch.",
	"Somebody spray-painted 'SAL WANTS HIS MONEY' on a wall. Charming.",
	"A busker plays the same three chords for an hour.",
]

const SHARK_NAME := "Sal the Shark"
const COP_NAME := "Sgt. Doyle"

var rng := RandomNumberGenerator.new()
var day := 1
var loc := 0
var cash := START_CASH
var debt := START_DEBT
var bank := START_BANK
var health := MAX_HEALTH
var coat_size := START_COAT
var inventory: Array[int] = []
var paid: Array[int] = []      # total paid for what's in the coat (for average price)
var stash: Array[int] = []
var guns: Array[int] = []      # indices into GUNS
var prices: Array[int] = []    # 0 = not sold here today
var messages: Array[String] = []
var pending: Array = []        # queue of encounter dictionaries the screen must resolve
var game_over := false
var dead := false
var end_reason := ""
var final_score := 0


func new_game(seed_value: int = -1) -> void:
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	day = 1
	loc = 0
	cash = START_CASH
	debt = START_DEBT
	bank = START_BANK
	health = MAX_HEALTH
	coat_size = START_COAT
	inventory.clear()
	paid.clear()
	stash.clear()
	prices.clear()
	for i in GOODS.size():
		inventory.append(0)
		paid.append(0)
		stash.append(0)
		prices.append(0)
	guns.clear()
	messages.clear()
	pending.clear()
	game_over = false
	dead = false
	end_reason = ""
	final_score = 0
	add_msg("Welcome to Harbor City. You owe %s $%s and have %d days to make it right." % [SHARK_NAME, money(START_DEBT), MAX_DAYS])
	add_msg("Buy low, sell high. Sal and the bank are here at the Old Docks.")
	var news := gen_market()
	for m in news:
		add_msg(m)


static func money(n: int) -> String:
	var neg := n < 0
	var s := str(absi(n))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "," + out
	return ("-" if neg else "") + out


func add_msg(text: String) -> void:
	messages.append(text)
	if messages.size() > 60:
		messages.remove_at(0)


func location_name() -> String:
	return LOCATIONS[loc]["name"]


func at_home() -> bool:
	return LOCATIONS[loc]["home"]


func at_gun_shop() -> bool:
	return LOCATIONS[loc]["guns"]


func goods_carried() -> int:
	var total := 0
	for n in inventory:
		total += n
	return total


func space_used() -> int:
	var used := goods_carried()
	for g in guns:
		used += int(GUNS[g]["space"])
	return used


func free_space() -> int:
	return maxi(0, coat_size - space_used())


func net_worth() -> int:
	return cash + bank - debt


func gun_damage() -> int:
	var d := 0
	for g in guns:
		d += int(GUNS[g]["damage"])
	return d


# ---------------------------------------------------------------- market

func gen_market() -> Array[String]:
	var news: Array[String] = []
	var n := GOODS.size()
	var order: Array[int] = []
	for i in n:
		order.append(i)
		prices[i] = 0
	for i in range(n - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := order[i]
		order[i] = order[j]
		order[j] = t
	var count := rng.randi_range(MIN_GOODS_IN_MARKET, n)
	for k in count:
		var g: int = order[k]
		prices[g] = rng.randi_range(int(GOODS[g]["min"]), int(GOODS[g]["max"]))
	if rng.randf() < SPECIAL_CHANCE:
		var specials: Array[int] = []
		for i in n:
			if GOODS[i]["special"] != "":
				specials.append(i)
		var g: int = specials[rng.randi_range(0, specials.size() - 1)]
		var base := rng.randi_range(int(GOODS[g]["min"]), int(GOODS[g]["max"]))
		if GOODS[g]["special"] == "cheap":
			prices[g] = maxi(1, base / CHEAP_DIVISOR)
		else:
			prices[g] = base * DEAR_MULTIPLIER
		news.append(GOODS[g]["msg"])
	return news


func max_buy(i: int) -> int:
	if prices[i] <= 0:
		return 0
	return mini(cash / prices[i], free_space())


func buy(i: int, n: int) -> bool:
	if n <= 0 or n > max_buy(i):
		return false
	var cost := prices[i] * n
	cash -= cost
	inventory[i] += n
	paid[i] += cost
	add_msg("You bought %d %s for $%s." % [n, GOODS[i]["name"], money(cost)])
	return true


func sell(i: int, n: int) -> bool:
	if prices[i] <= 0 or n <= 0 or n > inventory[i]:
		return false
	var gain := prices[i] * n
	paid[i] -= int(round(float(paid[i]) * n / inventory[i]))
	inventory[i] -= n
	if inventory[i] == 0:
		paid[i] = 0
	cash += gain
	add_msg("You sold %d %s for $%s." % [n, GOODS[i]["name"], money(gain)])
	return true


func drop(i: int, n: int) -> bool:
	if n <= 0 or n > inventory[i]:
		return false
	paid[i] -= int(round(float(paid[i]) * n / inventory[i]))
	inventory[i] -= n
	if inventory[i] == 0:
		paid[i] = 0
	add_msg("You dumped %d %s in a trash can." % [n, GOODS[i]["name"]])
	return true


func avg_paid(i: int) -> int:
	if inventory[i] <= 0:
		return 0
	return int(round(float(paid[i]) / inventory[i]))


# ---------------------------------------------------------------- home: loan, bank, stash

func max_borrow() -> int:
	return maxi(0, MAX_DEBT - debt)


func repay(n: int) -> bool:
	n = mini(n, mini(cash, debt))
	if n <= 0:
		return false
	cash -= n
	debt -= n
	add_msg("You paid %s $%s. You still owe $%s." % [SHARK_NAME, money(n), money(debt)])
	return true


func borrow(n: int) -> bool:
	n = mini(n, max_borrow())
	if n <= 0:
		return false
	cash += n
	debt += n
	add_msg("%s lends you $%s. You now owe $%s." % [SHARK_NAME, money(n), money(debt)])
	return true


func deposit(n: int) -> bool:
	n = mini(n, cash)
	if n <= 0:
		return false
	cash -= n
	bank += n
	add_msg("You deposited $%s. Bank balance: $%s." % [money(n), money(bank)])
	return true


func withdraw(n: int) -> bool:
	n = mini(n, bank)
	if n <= 0:
		return false
	bank -= n
	cash += n
	add_msg("You withdrew $%s. Bank balance: $%s." % [money(n), money(bank)])
	return true


func stash_put(i: int, n: int) -> bool:
	if n <= 0 or n > inventory[i]:
		return false
	var cost_part := int(round(float(paid[i]) * n / inventory[i]))
	paid[i] -= cost_part
	inventory[i] -= n
	stash[i] += n
	add_msg("You hid %d %s in your stash." % [n, GOODS[i]["name"]])
	return true


func stash_take(i: int, n: int) -> bool:
	n = mini(n, free_space())
	if n <= 0 or n > stash[i]:
		return false
	stash[i] -= n
	inventory[i] += n
	add_msg("You took %d %s from your stash." % [n, GOODS[i]["name"]])
	return true


# ---------------------------------------------------------------- guns

func can_buy_gun(g: int) -> bool:
	return cash >= int(GUNS[g]["price"]) and free_space() >= int(GUNS[g]["space"])


func buy_gun(g: int, price: int = -1) -> bool:
	if price < 0:
		price = int(GUNS[g]["price"])
	if cash < price or free_space() < int(GUNS[g]["space"]):
		return false
	cash -= price
	guns.append(g)
	add_msg("You bought a %s for $%s." % [GUNS[g]["name"], money(price)])
	return true


func sell_gun(slot: int) -> bool:
	if slot < 0 or slot >= guns.size():
		return false
	var g := guns[slot]
	var price := int(int(GUNS[g]["price"]) * GUN_SELL_BACK)
	guns.remove_at(slot)
	cash += price
	add_msg("You sold your %s for $%s." % [GUNS[g]["name"], money(price)])
	return true


# ---------------------------------------------------------------- travel

func is_last_day() -> bool:
	return day >= MAX_DAYS


func jet(dest: int) -> bool:
	if game_over or not pending.is_empty():
		return false
	if is_last_day():
		end_game("Your %d days are up." % MAX_DAYS)
		return true
	if dest == loc or dest < 0 or dest >= LOCATIONS.size():
		return false
	day += 1
	debt = int(ceil(debt * (1.0 + DEBT_RATE)))
	bank = int(floor(bank * (1.0 + BANK_RATE)))
	loc = dest
	add_msg("--- Day %d: you take the night bus to %s." % [day, location_name()])
	for m in gen_market():
		add_msg(m)
		pending.append({"type": "notice", "title": "Street news", "text": m})
	roll_events()
	if day == MAX_DAYS:
		add_msg("This is your last day. Sell everything and settle up!")
	return true


func roll_events() -> void:
	if debt > THUG_DEBT and rng.randf() < THUG_CHANCE:
		var hurt := rng.randi_range(THUG_DAMAGE_MIN, THUG_DAMAGE_MAX)
		health -= hurt
		var t := "%s's collectors find you and remind you about your $%s debt. (-%d health)" % [SHARK_NAME, money(debt), hurt]
		add_msg(t)
		pending.append({"type": "notice", "title": "Collectors", "text": t})
		if health <= 0:
			kill("%s's collectors went too far." % SHARK_NAME)
			return
	var police: float = float(LOCATIONS[loc]["police"]) / 100.0
	if goods_carried() > 0 and rng.randf() < police * COP_FACTOR:
		start_cops()
		return
	var r := rng.randf()
	var edge := MUG_CHANCE
	if r < edge:
		if cash > 0:
			var lost := int(cash * rng.randf_range(MUG_MIN, MUG_MAX))
			cash -= lost
			var t := "You got mugged on the night bus! They took $%s." % money(lost)
			add_msg(t)
			pending.append({"type": "notice", "title": "Mugged!", "text": t})
		return
	edge += FIND_CHANCE
	if r < edge:
		var g := rng.randi_range(0, GOODS.size() - 1)
		var n := mini(free_space(), rng.randi_range(FIND_MIN, FIND_MAX))
		if n > 0:
			inventory[g] += n
			var t := "You find %d %s in an abandoned locker!" % [n, GOODS[g]["name"]]
			add_msg(t)
			pending.append({"type": "notice", "title": "Lucky find", "text": t})
		return
	edge += COAT_CHANCE
	if r < edge:
		var price := rng.randi_range(COAT_PRICE_MIN, COAT_PRICE_MAX)
		if cash >= price:
			pending.append({"type": "coat", "price": price, "space": COAT_EXTRA})
		return
	edge += GUN_OFFER_CHANCE
	if r < edge:
		var g := rng.randi_range(0, GUNS.size() - 1)
		var price := int(int(GUNS[g]["price"]) * rng.randf_range(0.8, 1.1))
		if cash >= price and free_space() >= int(GUNS[g]["space"]):
			pending.append({"type": "gun", "gun": g, "price": price})
		return
	edge += FLAVOR_CHANCE
	if r < edge:
		add_msg(FLAVOR[rng.randi_range(0, FLAVOR.size() - 1)])


# ---------------------------------------------------------------- offers

func accept_coat() -> void:
	var o: Dictionary = pending.pop_front()
	if cash >= int(o["price"]):
		cash -= int(o["price"])
		coat_size += int(o["space"])
		add_msg("You bought a bigger trenchcoat. Room for %d now." % coat_size)


func accept_gun_offer() -> void:
	var o: Dictionary = pending.pop_front()
	buy_gun(int(o["gun"]), int(o["price"]))


func accept_doctor() -> void:
	var o: Dictionary = pending.pop_front()
	if cash >= int(o["price"]):
		cash -= int(o["price"])
		health = MAX_HEALTH
		add_msg("The back-alley doc patches you up for $%s." % money(int(o["price"])))


func decline() -> void:
	if not pending.is_empty():
		pending.pop_front()


# ---------------------------------------------------------------- cops

func start_cops() -> void:
	var deputies := rng.randi_range(0, mini(1 + day / 5, 6))
	var hp: Array[int] = []
	for i in deputies + 1:
		hp.append(COP_HP)
	var t := "%s is on your tail!" % COP_NAME
	if deputies > 0:
		t = "%s and %d %s are on your tail!" % [COP_NAME, deputies, "deputy" if deputies == 1 else "deputies"]
	add_msg(t)
	pending.push_front({"type": "cops", "hp": hp, "start": deputies + 1, "log": [t]})


func cops_alive(c: Dictionary) -> int:
	var n := 0
	for h in c["hp"]:
		if int(h) > 0:
			n += 1
	return n


func cop_fight() -> void:
	if pending.is_empty() or pending[0]["type"] != "cops" or guns.is_empty():
		return
	var c: Dictionary = pending[0]
	var lines: Array = []
	var hp: Array = c["hp"]
	for g in guns:
		var target := -1
		for k in hp.size():
			if int(hp[k]) > 0:
				target = k
				break
		if target < 0:
			break
		if rng.randf() < PLAYER_HIT_CHANCE:
			hp[target] = int(hp[target]) - int(GUNS[g]["damage"])
			if int(hp[target]) <= 0:
				lines.append("Your %s drops one of them!" % GUNS[g]["name"])
			else:
				lines.append("Your %s wings one of them." % GUNS[g]["name"])
		else:
			lines.append("You fire your %s and miss." % GUNS[g]["name"])
	if cops_alive(c) == 0:
		win_cops(c, lines)
		return
	cops_shoot(c, lines)


func cop_run() -> void:
	if pending.is_empty() or pending[0]["type"] != "cops":
		return
	var c: Dictionary = pending[0]
	var alive := cops_alive(c)
	var chance := clampf(RUN_BASE_CHANCE - RUN_PER_EXTRA_COP * (alive - 1), RUN_MIN_CHANCE, 0.95)
	if rng.randf() < chance:
		pending.pop_front()
		add_msg("You lose them in the alleys.")
		pending.push_front({"type": "notice", "title": "Escaped", "text": "You lose them in the alleys."})
		return
	cops_shoot(c, ["You can't shake them!"])


func cops_shoot(c: Dictionary, lines: Array) -> void:
	var hits := 0
	var total := 0
	for h in c["hp"]:
		if int(h) <= 0:
			continue
		if rng.randf() < COP_HIT_CHANCE:
			var dmg := rng.randi_range(COP_DAMAGE_MIN, COP_DAMAGE_MAX)
			hits += 1
			total += dmg
	health -= total
	if hits == 0:
		lines.append("They open fire... and miss.")
	else:
		lines.append("They hit you %d time%s! (-%d health)" % [hits, "" if hits == 1 else "s", total])
	c["log"] = lines
	if health <= 0:
		pending.pop_front()
		kill("You were gunned down by %s's squad." % COP_NAME)


func win_cops(c: Dictionary, lines: Array) -> void:
	pending.pop_front()
	var reward := 0
	for i in int(c["start"]):
		reward += rng.randi_range(COP_REWARD_MIN, COP_REWARD_MAX)
	cash += reward
	lines.append("You beat them all and find $%s in their pockets." % money(reward))
	var t := "\n".join(PackedStringArray(lines))
	add_msg("You beat %s's squad and found $%s." % [COP_NAME, money(reward)])
	if health < MAX_HEALTH:
		var price := rng.randi_range(DOCTOR_MIN, DOCTOR_MAX)
		if cash >= price:
			pending.push_front({"type": "doctor", "price": price})
	pending.push_front({"type": "notice", "title": "You won the fight", "text": t})


# ---------------------------------------------------------------- end

func kill(reason: String) -> void:
	health = 0
	dead = true
	end_game(reason)


func end_game(reason: String) -> void:
	game_over = true
	pending.clear()
	end_reason = reason
	final_score = 0 if dead else net_worth()
	add_msg("GAME OVER: " + reason)


static func rank_for(score: int) -> String:
	if score < 0:
		return "Flat broke - Sal is sharpening his knives"
	if score < 10000:
		return "Corner rookie"
	if score < 100000:
		return "Street hustler"
	if score < 1000000:
		return "Big shot"
	return "Harbor City kingpin"
