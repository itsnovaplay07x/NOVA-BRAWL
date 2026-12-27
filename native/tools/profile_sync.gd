extends SceneTree
class Session:
	var URL=OS.get_environment("QA_BASE")
	var access=OS.get_environment("QA_SESSION")
	var uid="local-test"
func _initialize():run.call_deferred()
func boot(n):
	var app=load("res://main.tscn").instantiate()
	app.session=Session.new()
	assert(OS.has_feature("editor") and app.session.URL.begins_with("http://127.0.0.1:"))
	app.profile_path="user://"+n+".cfg"
	root.add_child(app)
	await app.shop.request.request_completed
	await process_frame
	while app.passport.pending:await process_frame
	assert(app.passport.enabled)
	return app
func run():
	var a=await boot("one")
	a.go("Profile")
	a.passport.begin()
	a.edit.text="Pilot"
	a.passport.change("scene",1)
	a.passport.commit()
	while a.passport.pending:await process_frame
	assert(a.data.get("profile_rev")==1)
	a.audio.stop()
	a.queue_free()
	await process_frame
	a=await boot("two")
	assert(a.data.card.scene==1 and a.data.player=="Pilot" and a.data.coins==0 and a.data.gems==0)
	print("PASS second Godot device restored profile through Worker")
	a.data.player="Offline"
	a.data.profile_rev=0
	a.data.profile_dirty=true
	a.passport.sync()
	while a.passport.pending:await process_frame
	assert(a.passport.conflict!=null and a.data.player=="Offline")
	a.passport.resolve(false)
	assert(a.data.player=="Pilot" and a.config.has_section("recovery"))
	print("PASS stale client retained offline changes until explicit cloud selection and backup")
	a.audio.stop()
	a.queue_free()
	await create_timer(.7).timeout
	quit()
