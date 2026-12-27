extends SceneTree
func _initialize():
	var d=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("PASS_INPUT")))
	var t=d.ticket
	var game=preload("res://battle/match.gd").new(int(t.mode),int(t.hero),int(t.power),int(t.skill))
	var me=game.actors[0]
	var i=0
	var rows=d.inputs
	for j in range(12600):
		while i<rows.size() and rows[i][0]==j:
			var row=rows[i]
			var vector=Vector2(row[2],row[3])
			if vector.length()>1.00001:
				quit(1)
				return
			if row[1]==0:me.move=vector
			else:game.fire(me,vector,row[1]==2)
			i+=1
		game.step(1./30.)
		if game.winner!=-2:
			if i==rows.size() and i>=3:
				print("RESULT ",JSON.stringify({seconds=floori(game.elapsed),win=game.winner==0,damage=me.dealt,heal=me.healed}))
				quit()
			else:quit(1)
			return
	quit(1)
