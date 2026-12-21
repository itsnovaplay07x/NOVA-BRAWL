extends SceneTree
const M=preload("res://battle/match.gd")
func _initialize():
	for m in 8:
		var times=[]
		for k in 5:
			var s=M.new(m,k,1+k*2,k%3)
			s.automatic=true
			for p in s.map.spawns:
				assert(s.map.grid.get_id_path(s.map.cell(p),Vector2i.ZERO).size()>0)
			for j in 7000:
				s.step(1./30.)
				if s.winner!=-2:break
			assert(s.winner!=-2)
			times.append(roundi(s.elapsed))
		print(m," seconds PIP/TITAN/VOLT/SHADOW/MEDIX ",times)
	print("40 complete")
	quit()
