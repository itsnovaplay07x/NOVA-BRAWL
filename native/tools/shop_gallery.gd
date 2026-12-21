extends SceneTree
var a
func _initialize():
	run.call_deferred()
func shot(n):
	await create_timer(.69).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("/workspace/phase3/"+n+".png")
	print(n)
func fixture(suffix=""):
	return JSON.parse_string(FileAccess.get_file_as_string("/workspace/phase3/fixture"+suffix))
func run():
	root.mode=Window.MODE_WINDOWED
	root.size=Vector2i(1280,720)
	a=load("res://main.tscn").instantiate()
	root.add_child(a)
	var shop=a.shop
	shop.apply(fixture())
	a.go("Shop")
	for i in 5:
		shop.set_tab(i)
		await shot("shop"+str(i))
		if i==4:
			shop.scroll.scroll_horizontal=9999
			await shot("resources")
	for i in 5:
		a.library.index=i
		shop.choose_skin(true,false)
		a.go("Wardrobe")
		await shot("style"+str(i))
		a.back()
	shop.set_tab(3)
	for k in 3:
		shop.inspect(shop.stock.filter(func(x):return x.sku=="box"+str(k))[0])
		if k==0:await shot("confirm")
		shop.pending={sku=shop.chosen.sku}
		shop.received(0,200,[],JSON.stringify(fixture(str(k))).to_utf8_buffer())
		await create_timer(.88).timeout
		await shot("open"+str(k))
		a.back()
	a.go("Ledger")
	await shot("ledger")
	a.queue_free()
	await create_timer(.5).timeout
	quit()
