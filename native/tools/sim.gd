extends SceneTree
const M=preload("res://battle/match.gd")
func _initialize():
	for m in 8:
		var s=M.new(m)
		s.automatic=true
		var start=Time.get_ticks_msec()
		for p in s.map.spawns:
			assert(s.map.grid.get_id_path(s.map.cell(p),Vector2i.ZERO).size()>0)
		for i in 7200:
			s.step(1./30)
			if s.winner!=-2:break
		print(m," ",s.map.NAMES[m]," ",s.winner," ",s.scores," time ",roundi(s.elapsed)," kills ",s.actors.map(func(a):return a.kills)," cpu ms ",Time.get_ticks_msec()-start)
		assert(s.winner!=-2)
	quit()
