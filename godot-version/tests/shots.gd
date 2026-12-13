extends SceneTree
## Saves pictures of every neighbourhood and the cop dialog into shots/. Run with -s (not headless).

func _init() -> void:
	var main: Control = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 30:
		await process_frame
	var g: Game = main.game
	var pre := "p_" if main.portrait else ""
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/%sintro.png" % pre))
	main.call("_start_from_intro")
	await process_frame
	g.buy(11, 3)
	for loc in 8:
		g.loc = loc
		main.refresh()
		for i in 5:
			await process_frame
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/%sloc%d.png" % [pre, loc]))
	main.call("_buy_quantity", 4)
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/%sqty.png" % pre))
	main.call("_close_dialog")
	await process_frame
	g.guns.append(3)
	g.start_cops()
	main.call("_process_pending")
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/%scops.png" % pre))
	quit()
