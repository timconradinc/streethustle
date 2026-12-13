extends SceneTree
## Opens every dialog of the main screen once to catch errors. Run with -s.

func _init() -> void:
	var main: Control = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var g: Game = main.game
	main.call("_start_from_intro")
	g.cash = 50000
	var cmds := ["_cmd_buy", "_cmd_sell", "_cmd_drop", "_cmd_loan", "_cmd_bank", "_cmd_stash", "_cmd_quit", "_cmd_jet"]
	for c in cmds:
		main.call(c)
		await process_frame
		print("opened ", c, " open=", main.dialog_open)
		main.call("_close_dialog")
		await process_frame
	# drive the loan shark: pay back via keys
	main.call("_cmd_loan")
	main.call("_press", KEY_P)
	await process_frame
	await process_frame
	main.call("_press", KEY_ENTER)
	await process_frame
	print("debt after repay ", g.debt, " cash ", g.cash)
	# bank deposit
	main.call("_cmd_bank")
	main.call("_press", KEY_D)
	await process_frame
	await process_frame
	main.call("_press", KEY_ENTER)
	await process_frame
	print("bank ", g.bank, " cash ", g.cash)
	main.call("_press", KEY_K)
	main.call("_press", KEY_W)
	await process_frame
	await process_frame
	main.call("_press", KEY_ENTER)
	await process_frame
	print("bank after withdraw ", g.bank, " cash ", g.cash)
	# gun shop
	g.loc = 5
	main.refresh()
	main.call("_cmd_guns")
	main.call("_press", KEY_D)
	await process_frame
	print("guns ", g.guns)
	# cops
	for i in Game.GOODS.size():
		if g.prices[i] > 0:
			g.buy(i, 1)
			break
	g.start_cops()
	main.call("_process_pending")
	await process_frame
	var rounds := 0
	while main.dialog_open and rounds < 30:
		main.call("_press", KEY_F if g.pending.size() > 0 and g.pending[0]["type"] == "cops" else KEY_ESCAPE)
		await process_frame
		await process_frame
		rounds += 1
	print(g.messages.slice(-8))
	print("after cops: health ", g.health, " cash ", g.cash, " rounds ", rounds, " over ", g.game_over)
	# game over screen
	g.end_game("test")
	main.call("_process_pending")
	await process_frame
	print("game over open ", main.dialog_open)
	quit()
