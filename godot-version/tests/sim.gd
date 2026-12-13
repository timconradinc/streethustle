extends SceneTree
## Plays many random games through the rules to catch errors. Run with -s.

func _init() -> void:
	var stats := {"cops": 0, "deaths": 0, "coat": 0, "gun": 0, "doctor": 0, "notice": 0, "wins": 0}
	var best := -999999999
	var worst := 999999999
	for s in 300:
		var g := Game.new()
		g.new_game(s)
		if s % 2 == 0:
			g.cash += 6000
		while not g.game_over:
			while not g.pending.is_empty() and not g.game_over:
				var p: Dictionary = g.pending[0]
				stats[p["type"]] += 1
				match p["type"]:
					"cops":
						if not g.guns.is_empty() and g.rng.randf() < 0.6:
							g.cop_fight()
						else:
							g.cop_run()
					"coat":
						g.accept_coat()
					"gun":
						g.accept_gun_offer()
					"doctor":
						g.accept_doctor()
					_:
						g.decline()
			if g.game_over:
				break
			# sell everything sellable, buy cheapest-relative good
			for i in Game.GOODS.size():
				if g.inventory[i] > 0 and g.prices[i] > 0 and g.prices[i] > g.avg_paid(i):
					g.sell(i, g.inventory[i])
			if g.at_home():
				g.repay(g.cash / 2)
			if g.at_gun_shop() and g.guns.is_empty() and g.cash > 8000:
				g.buy_gun(3)
			var bi := -1
			var bestr := 2.0
			for i in Game.GOODS.size():
				if g.prices[i] > 0:
					var r := float(g.prices[i]) / float(Game.GOODS[i]["max"])
					if r < bestr and g.max_buy(i) > 0:
						bestr = r
						bi = i
			if bi >= 0 and bestr < 0.5:
				g.buy(bi, g.max_buy(bi))
			var dest := g.rng.randi_range(0, Game.LOCATIONS.size() - 1)
			if dest == g.loc:
				dest = (dest + 1) % Game.LOCATIONS.size()
			if g.is_last_day():
				for i in Game.GOODS.size():
					if g.inventory[i] > 0 and g.prices[i] > 0:
						g.sell(i, g.inventory[i])
			g.jet(dest)
		if g.dead:
			stats["deaths"] += 1
		best = maxi(best, g.final_score)
		worst = mini(worst, g.final_score)
	print("SIM ", stats, " best=", best, " worst=", worst)
	quit()
