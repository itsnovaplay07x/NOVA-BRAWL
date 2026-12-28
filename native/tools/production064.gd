extends SceneTree
class Session:
	var uid="fixture064"
	var URL=OS.get_environment("TEST_URL")
	var access=OS.get_environment("TEST_ACCESS")
func _initialize():run.call_deferred()
func run():
	var session=Session.new()
	assert(session.URL.begins_with("http://127.0.0.1:"))
	var path=preload("res://profiles.gd").path(session.uid)
	var old=ConfigFile.new()
	old.set_value("lobby","v1",{"player":"Nora","xp":530,"cups":87,"mode":3,"music":0,"coins":9,"gems":1})
	assert(old.save(path)==OK)
	for i in 2:
		var a=load("res://main.tscn").instantiate()
		a.session=session
		a.profile_path=path
		root.add_child(a)
		while not a.shop.connected:await process_frame
		assert(a.data.player=="Nora" and a.data.xp==530 and a.data.cups==87 and a.data.mode==3 and a.data.music==0)
		assert(not a.data.test_wallet and not a.season_ui.enabled and a.data.gems==0)
		assert(a.data.coins==25*i)
		a.go("Shop")
		await process_frame
		for item in a.shop.stock:
			if item.has("paise"):assert(item.disabled)
			if item.sku.begins_with("gift.") and i==0:a.shop.buy(item.sku)
		while a.shop.busy:await process_frame
		assert(a.data.coins==25 and a.data.gems==0)
		a.go("Season")
		await process_frame
		a.go("Passes")
		await process_frame
		a.audio.stop()
		a.queue_free()
		await process_frame
	print("PASS normal wallet, disabled payments, legacy profile, preview, 25 Coins gift and restart")
	await create_timer(.65).timeout
	quit()
