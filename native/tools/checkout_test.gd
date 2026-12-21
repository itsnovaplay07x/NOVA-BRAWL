extends SceneTree
class Session:
	var URL=OS.get_environment("QA_BASE")
	var access=OS.get_environment("QA_SESSION")
func _initialize():
	run.call_deferred()
func run():
	assert(OS.has_feature("editor") and OS.get_environment("QA_BASE").begins_with("http://127.0.0.1:"))
	var app=load("res://main.tscn").instantiate()
	app.session=Session.new()
	root.add_child(app)
	var shop=app.shop
	await shop.request.request_completed
	await process_frame
	assert(shop.connected and app.data.test_wallet and app.data.gems==10000)
	app.go("Shop")
	shop.set_tab(4)
	var packs=shop.stock.filter(func(x):return x.get("checkout",false))
	assert(packs.size()==6 and shop.price(packs[0]).contains("TEST"))
	if "save" in OS.get_cmdline_user_args():
		shop.inspect(packs[0])
		assert(app.history.back()=="Order")
		app.data.razor_order={id=OS.get_environment("QA_ORDER"),sku=packs[0].sku,creating=false}
		assert(app.save())
		print("PASS QA product selection, TEST MODE, confirmation and pending order saved")
	else:
		for frame in 900:
			if not shop.busy and shop.recovery_done:break
			await process_frame
		assert(shop.recovery_done and not shop.busy and shop.method=="check")
		assert(app.data.razor_order.id==OS.get_environment("QA_ORDER"))
		assert(shop.orders[0].status=="pending" and app.data.gems==10000)
		app.go("Ledger")
		print("PASS new Godot process restored pending order, rechecked provider fixture, no credit")
	app.queue_free()
	await create_timer(.4).timeout
	quit()
