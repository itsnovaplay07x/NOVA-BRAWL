extends SceneTree
const M=preload("res://battle/match.gd")
func _initialize():
	for k in 5:
		var t=M.new(7,k,3)
		var a=t.actors[0]
		var b=t.actors[3]
		a.p=Vector2.ZERO
		b.p=Vector2(1.5,0)
		assert(t.fire(a,Vector2.ZERO))
		for j in 12:t.projectiles(1./30)
		assert(b.hp==b.cap-a.dmg and a.charge==25)
		assert(not t.fire(a,Vector2.RIGHT,true))
		a.lock=0.
		a.charge=100
		a.hp-=1000
		assert(t.fire(a,Vector2.RIGHT,true))
		t.projectiles(.1)
		if k==4:assert(a.healed==520)
		else:assert(b.hp<b.cap-a.dmg)
		if k==1:assert(b.p.x>1.5)
		if k==3:assert(a.p.x>1.5)
		print(t.R.NAMES[k]," damage ",a.dealt," heal ",a.healed)
	var s=M.new(0)
	var p=s.actors[0]
	p.gems=10
	s.objectives(.1)
	assert(s.leader==0)
	s.hit(s.actors[3],p,9999)
	s.objectives(.1)
	assert(s.leader==-1 and s.drops.size()==10)
	p.dead=.01
	s.step(.04)
	assert(p.shield>0)
	s.hit(s.actors[3],p,9999)
	assert(p.hp==p.cap)
	s.hit(s.actors[1],p,500)
	assert(p.hp==p.cap)
	p.gems=10
	s.objectives(13.)
	assert(s.winner==0)
	s.finish(1)
	assert(s.winner==0)
	s=M.new(1)
	var c=s.map.crates.keys()[0]
	s.break_box(c,2000)
	assert(not s.map.solid(c) and s.drops.size()==1)
	s.actors[0].p=s.drops[0]
	s.objectives(.1)
	assert(s.actors[0].boost==1)
	s.elapsed=40.
	s.objectives(.2)
	assert(s.actors[1].taken>0)
	s.hit(null,s.actors[0],9999)
	assert(s.rank==10)
	s=M.new(2)
	s.hit(null,s.actors[0],9999)
	s.actors[0].dead=.01
	s.step(.04)
	assert(s.actors[0].hp>0)
	s=M.new(3)
	s.actors[0].p=Vector2.ZERO
	s.football(.1)
	assert(s.carrier==0)
	s.fire(s.actors[0],Vector2.RIGHT)
	assert(s.velocity.x>0)
	s.ball=Vector2(0,-15)
	s.football(.1)
	assert(s.scores[0]==1 and s.ball==Vector2.ZERO)
	s.clock=0.
	s.scores[1]=1
	s.objectives(.1)
	assert(s.overtime)
	s.ball=Vector2(0,15)
	s.football(.1)
	assert(s.winner==1)
	s=M.new(4)
	s.strike(s.actors[0],s.SAFE[1],30001,false)
	assert(s.winner==0)
	s=M.new(5)
	for round_id in 2:
		for j in [3,4,5]:s.hit(null,s.actors[j],9999)
		s.objectives(.1)
	assert(s.winner==0)
	s=M.new(6)
	s.actors[0].p=s.ZONES[0]
	s.actors[3].p=s.ZONES[0]
	s.objectives(.1)
	assert(s.scores[0]==0)
	s.actors[3].p=Vector2.ZERO
	s.objectives(.1)
	assert(s.scores[0]>0)
	s=M.new(7)
	s.hit(s.actors[3],s.actors[0],9999)
	assert(s.scores[1]==2 and s.actors[3].bounty==3)
	for c2 in s.map.tiles:
		if s.map.tiles[c2]==3:
			s.actors[1].p=Vector2(c2)*s.map.STEP
			assert(not s.visible_to(s.actors[3],s.actors[1]))
			break
	for m in [0,3,4,6,7]:
		for expected in [-1,0,1]:
			s=M.new(m)
			s.clock=0
			s.overtime=true
			if expected>=0:
				if m==0:s.actors[expected*3].gems=3
				else:s.scores[expected]+=1
			s.objectives(.01)
			assert(s.winner==expected)
	print("Rules OK")
	quit()
