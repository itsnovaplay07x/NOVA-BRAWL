extends RefCounted
const R=preload("res://roster.gd")
const Map=preload("res://battle/maps.gd")
const SAFE=[Vector2(0,12.15),Vector2(0,-12.15)]
const ZONES=[Vector2(-4,0),Vector2(4,0)]
const BOT=["Echo","Rook","Iris","Mochi","Rift","Jet","Pebble","Ace","Juno"]
var map
var mode
var difficulty
var actors=[]
var shots=[]
var spare=[]
var events=[]
var zones=[]
var drops=[]
var scores=[0,0]
var winner=-2
var rank=0
var elapsed=0.
var clock=150.
var radius=20.
var kicker=-1
var carrier=-1
var ball=Vector2.ZERO
var velocity=Vector2.ZERO
var overtime=false
var countdown=0.
var leader=-1
var spawn_time=1.
var round_no=1
var survival
var automatic=false
var quiet=0.
var training=false
static func range_map():
	var tiles={}
	for side in [-1,1]:
		for j in 5:
			tiles[Vector2i(side*6,j-2)]=Map.WALL
			tiles[Vector2i(side*(j+2),-6)]=Map.BRUSH
		for j in 3:
			tiles[Vector2i(side*4,j+4)]=Map.WATER
			tiles[Vector2i(side*4,j-2)]=Map.CRATE
	return {tiles=tiles,starts=[Vector2i(0,2),Vector2i(-2,3),Vector2i(2,3),Vector2i(0,0),Vector2i(-2,-2),Vector2i(2,-2)]}
func _init(m,hero=0,power=1,diff=1,user="You",custom={}):
	mode=m
	difficulty=diff
	map=Map.new(m,custom)
	survival=m in [1,2]
	if m==4:scores=[30000,30000]
	if m==5:clock=60
	for i in map.spawns.size():
		var k=(hero+(i if survival else [0,1,2,3,4,2][i]))%5
		var team=i if m==1 else floori(i/2.) if m==2 else floori(i/3.)
		var hp=R.stat(R.HP[k],power)
		actors.append(dict_actor(i,team,k,hp,power,user))
func dict_actor(i,team,k,hp,power,user):
	return {id=i,team=team,k=k,name=user.left(14) if i==0 else "AI "+BOT[i-1],hp=hp,cap=hp,dmg=R.stat(R.DMG[k],power),p=map.spawns[i],face=Vector2.UP if map.spawns[i].y>0 else Vector2.DOWN,v=Vector2.ZERO,move=Vector2.ZERO,ammo=3.,charge=0,lock=0.,hurt=0.,shield=0.,dead=0.,boost=0,gems=0,bounty=2,think=i*.025,deaths=0,kills=0,dealt=0,taken=0,healed=0,obj=0}
func visible_to(a,b):
	return a.team==b.team or b.lock>0 or b.hurt>2.5 or map.tiles.get(map.cell(b.p))!=Map.BRUSH or a.p.distance_to(b.p)<2.7
func enemy(a,clear=false):
	var best=INF
	var target
	for b in actors:
		if b.team==a.team or b.hp<=0 or not visible_to(a,b):continue
		var d=a.p.distance_to(b.p)
		if survival and d>10:continue
		if d<best and (not clear or map.ray(a.p,b.p)):
			best=d
			target=b
	return target
func finish(t):
	if winner==-2:winner=t
func compare():
	return -1 if scores[0]==scores[1] else int(scores[1]>scores[0])
func teams():
	var live={}
	for b in actors:
		if b.hp>0:live[b.team]=true
	return live.keys()
func heal(a,b,n):
	n=mini(n,b.cap-b.hp)
	b.hp+=n
	a.healed+=n
	if n:events.append(["heal",b.p,n,a.id])
func hit(a,b,n):
	if b.hp<=0 or (a!=null and (b.team==a.team or b.shield>0)):return
	n=mini(b.hp,n)
	b.hp-=n
	b.taken+=n
	b.hurt=3.
	if a!=null:a.dealt+=n
	events.append(["hit",b.p,n,b.id])
	if b.hp>0:return
	b.deaths+=1
	events.append(["out",b.p,(a.name if a!=null else "Storm")+" › "+b.name,b.id])
	if a!=null:
		a.kills+=1
		if mode==7:
			scores[a.team]+=b.bounty
			a.obj+=b.bounty
			a.bounty=mini(7,a.bounty+1)
	b.bounty=2
	if carrier==b.id:carrier=-1
	for i in b.gems:drops.append(b.p+Vector2.RIGHT.rotated(i*2.4)*.28)
	b.gems=0
	if survival and b.boost:drops.append(b.p)
	b.boost=0
	b.dead=12. if mode==2 else 3.
	if survival and b.team==0 and not teams().has(0):rank=teams().size()+1
func revive(a,p):
	a.p=p
	a.hp=a.cap
	a.dead=0.
	a.shield=1.6
	a.hurt=0.
	a.v=Vector2.ZERO
	a.ammo=3.
	a.lock=0.
func reset_round():
	quiet=1.1
	shots.clear()
	zones.clear()
	carrier=-1
	ball=Vector2.ZERO
	velocity=Vector2.ZERO
	for a in actors:revive(a,map.spawns[a.id])
func strike(a,q,n,special):
	var connected=false
	for b in actors:
		if b.team!=a.team and b.hp>0 and b.shield<=0 and b.p.distance_to(q)<HIT_RADIUS:
			hit(a,b,n)
			connected=true
			break
	if mode==4 and q.distance_to(SAFE[1-a.team])<1.15:
		var damage=mini(scores[1-a.team],n)
		scores[1-a.team]-=damage
		a.obj+=damage
		events.append(["hit",q,damage,-1])
		if scores[1-a.team]==0:finish(a.team)
		connected=true
	if connected and not special:a.charge=mini(100,a.charge+25)
	return connected
func break_box(c,n):
	map.crates[c]-=n
	if map.crates[c]<=0:
		map.remove_block(c)
		events.append(["break",Vector2(c)*Map.STEP,0,-1])
		if survival:drops.append(Vector2(c)*Map.STEP)
func aim(a):
	if a.id==carrier:return a.p.direction_to(Vector2(0,-16 if a.team==0 else 16))
	var b=enemy(a,true)
	if b!=null and b.p.distance_to(a.p)<R.RANGE[a.k]+1:return a.p.direction_to(b.p)
	if mode==4 and a.p.distance_to(SAFE[1-a.team])<R.RANGE[a.k]+1:return a.p.direction_to(SAFE[1-a.team])
	var dest=a.face
	var dist=R.RANGE[a.k]+1.
	for c in map.crates:
		var p=Vector2(c)*Map.STEP
		if a.p.distance_to(p)<dist:
			dist=a.p.distance_to(p)
			dest=a.p.direction_to(p)
	return dest
const BURST_STEPS=[18,0,34,16,0]
const HIT_RADIUS=.68
const BLAST=3.2
const SWEEP=1.25
const HEAL_RADIUS=3.4
const SPEEDS=[14,62,25,19,12]
func burst_end(a,d):
	var end=a.p
	for i in BURST_STEPS[a.k]:
		var next=end+d*.32
		if a.k==3 and not map.free_at(next):break
		if a.k==0 and (not map.ray(end,next) or strike_near(a,end)):break
		end=next
	return end
func preview(a,d,special):
	if d.is_zero_approx():d=aim(a)
	if d.is_zero_approx():d=a.face
	d=d.normalized()
	if carrier==a.id:return {kind="pass",end=a.p+8*d,r=.22}
	if special:
		var end=burst_end(a,d)
		return {kind=["blast","area","pierce","dash","heal"][a.k],end=end,r=BLAST if a.k<2 else HEAL_RADIUS if a.k==4 else SWEEP}
	var end=a.p
	var steps=9 if a.k==1 else ceili(R.RANGE[a.k]/.14)
	for i in steps:
		end=a.p+d*R.RANGE[a.k]*(i+1)/steps
		var c=map.cell(end)
		if map.crates.has(c) or map.tiles.get(c)==Map.WALL or not map.grid.region.has_point(c):break
		var stop=false
		for b in actors:
			if b.team!=a.team and b.hp>0 and b.shield<=0 and visible_to(a,b) and b.p.distance_to(end)<HIT_RADIUS:stop=true
		if stop or (mode==4 and end.distance_to(SAFE[1-a.team])<1.15):break
	return {kind="melee" if a.k==1 else "shot",end=end,r=HIT_RADIUS}
func fire(a,d,special=false):
	if quiet>0 or a.hp<=0 or a.lock>0 or winner!=-2 or (special and a.charge<100):return false
	if d.is_zero_approx():d=aim(a)
	if d.is_zero_approx():d=a.face
	d=d.normalized()
	if carrier==a.id:
		carrier=-1
		kicker=a.id
		velocity=d*19
		a.lock=.32
		return true
	if special:
		if a.charge<100:return false
		a.charge=0
	elif a.ammo<1:return false
	else:a.ammo-=1
	a.face=d
	a.lock=.42 if special else .29
	a.shield=0.
	events.append(["super" if special else "fire",a.p,a.k,a.id])
	var n=roundi(a.dmg*(1+.14*a.boost))
	if special:
		if a.k==4:
			zones.append([a.id,a.p,5.,0.])
			return true
		var end=burst_end(a,d)
		events.append(["burst",end,a.p,a.id])
		for b in actors:
			if b.hp<=0 or b.team==a.team or b.shield>0:continue
			if in_burst(a,b.p,end):
				hit(a,b,n*2)
				if a.k==1:
					for i in 9:b.p=map.slide(b.p,a.p.direction_to(b.p)*.31)
		for c in map.crates.keys():
			if in_burst(a,Vector2(c)*Map.STEP,end):break_box(c,n*2)
		if mode==4 and in_burst(a,SAFE[1-a.team],end):
			var damage=mini(scores[1-a.team],n*2)
			scores[1-a.team]-=damage
			a.obj+=damage
			if not scores[1-a.team]:finish(a.team)
		if a.k==3:a.p=end
	elif a.k==1:
		# Sweep the fist immediately, stopping at the first solid tile or target.
		for j in 9:
			var q=a.p+d*R.RANGE[1]*(j+1)/9.
			var c=map.cell(q)
			if map.crates.has(c):
				break_box(c,n)
				break
			if map.tiles.get(c)==Map.WALL or strike(a,q,n,false):break
		events.append(["punch",a.p+d*1.7,a.p,a.id])
	else:
		var s={} if spare.is_empty() else spare.pop_back()
		s.p=a.p
		s.dir=d
		s.id=a.id
		s.left=R.RANGE[a.k]
		s.damage=n
		shots.append(s)
	return true
func strike_near(a,p):
	for b in actors:
		if a.team!=b.team and b.hp>0 and p.distance_to(b.p)<.65:return true
	return false
func in_burst(a,p,end):
	if a.k<2:return p.distance_to(end)<BLAST
	return Geometry2D.get_closest_point_to_segment(p,a.p,end).distance_to(p)<SWEEP
func projectiles(dt):
	for i in range(shots.size()-1,-1,-1):
		var s=shots[i]
		var a=actors[s.id]
		var step_length=minf(s.left,SPEEDS[a.k]*dt)
		var parts=ceili(step_length/.28)
		for j in parts:
			s.p+=s.dir*step_length/parts
			var c=map.cell(s.p)
			if map.crates.has(c):
				break_box(c,s.damage)
				s.left=0
				break
			if map.tiles.get(c)==Map.WALL or not map.grid.region.has_point(c) or strike(a,s.p,s.damage,false):
				s.left=0
				break
		s.left-=step_length
		if s.left<=0:
			spare.append(s)
			shots.remove_at(i)
	for z in zones.duplicate():
		z[2]-=dt
		z[3]-=dt
		if z[3]<=0:
			z[3]=.75
			for b in actors:
				if b.hp>0 and actors[z[0]].team==b.team and b.p.distance_to(z[1])<HEAL_RADIUS:heal(actors[z[0]],b,520)
		if z[2]<=0:zones.erase(z)
func football(dt):
	if carrier>=0:
		ball=actors[carrier].p
		if abs(ball.x)<3.4 and abs(ball.y)>14.7:goal()
		return
	for i in 3:
		var q=ball+velocity*dt/3.
		if abs(q.x)<3.4 and abs(q.y)>14.7:
			ball=q
			goal()
			return
		var next=map.slide(ball,q-ball)
		if next.x!=q.x:velocity.x*=-.65
		if next.y!=q.y:velocity.y*=-.65
		ball=next
	velocity=velocity.move_toward(Vector2.ZERO,dt*14)
	for a in actors:
		if a.hp>0 and a.lock<=0 and a.p.distance_to(ball)<.9:
			carrier=a.id
			velocity=Vector2.ZERO
			break
func goal():
	var team=int(ball.y>0)
	scores[team]+=1
	var scorer=carrier if carrier>=0 else kicker
	if scorer>=0 and actors[scorer].team==team:actors[scorer].obj+=1
	kicker=-1
	if scores[team]>=2 or overtime:finish(team)
	else:reset_round()
func objectives(dt):
	if survival or mode==5:
		radius=maxf(0,16.-(elapsed*.32 if survival else (60-clock)*.34))
		for b in actors:
			if b.hp>0 and b.p.length()>=radius:hit(null,b,ceili(dt*1150))
		var live=teams()
		if live.size()<=1:
			var t=live.front() if live.size() else -1
			if survival:
				if t==0:rank=1
				finish(t)
			else:
				if t>=0:scores[t]+=1
				if t>=0 and scores[t]==2:finish(t)
				else:
					round_no+=1
					clock=60.
					radius=20.
					reset_round()
			return
	if mode==0 or survival:
		spawn_time-=dt
		if mode==0 and spawn_time<=0:
			spawn_time=4.
			drops.append(Vector2.RIGHT.rotated(elapsed)*.52)
		for i in range(drops.size()-1,-1,-1):
			for b in actors:
				if b.hp>0 and drops[i].distance_to(b.p)<1.:
					drops.remove_at(i)
					if survival:b.boost+=1
					else:b.gems+=1
					b.obj+=1
					break
		if survival:return
		scores=[0,0]
		for b in actors:scores[b.team]+=b.gems
		var t=compare() if maxi(scores[0],scores[1])>=10 else -1
		if t!=leader:
			leader=t
			countdown=12.
		if leader>=0:
			countdown-=dt
			if countdown<=0:finish(leader)
	elif mode==3:football(dt)
	elif mode==6:
		for z in ZONES:
			var here=[[],[]]
			for a in actors:
				if a.hp>0 and z.distance_to(a.p)<2.55:here[a.team].append(a)
			for t in 2:
				if here[t].size() and not here[1-t].size():
					scores[t]=minf(100.,scores[t]+2.*dt)
					for a in here[t]:a.obj+=dt
		if maxf(scores[0],scores[1])>=100:finish(compare())
	if clock<=0 and mode!=5:
		if mode==3 and not overtime and compare()==-1:
			overtime=true
			clock=45.
			for c in map.tiles.keys():
				if map.tiles[c] in [Map.WALL,Map.CRATE]:
					map.remove_block(c)
					events.append(["break",Vector2(c)*Map.STEP,0,-1])
		elif mode!=0 or leader==-1:finish(compare())
func think(a):
	a.think=[.36,.21,.13][difficulty]
	if survival and a.lock<-.4:a.think*=1.25
	var b=enemy(a)
	var target=enemy(a,true)
	var goal=b.p if b!=null else Vector2.ZERO
	var dist=INF if b==null else a.p.distance_to(b.p)
	var reach=R.RANGE[a.k]
	var shot=Vector2.ZERO
	if target!=null and target.p.distance_to(a.p)<reach+.4:
		shot=a.p.direction_to(target.p+target.v*target.p.distance_to(a.p)*difficulty*.024)
		if dist<reach*.62 and reach>4:goal=a.p.lerp(b.p,-.25)
	match mode:
		0:
			if a.gems>=4 and leader==a.team:goal=map.spawns[a.id]
			elif drops.size() or a.id%3==0 or b==null:goal=Vector2.ZERO
		1,2:
			if dist>reach:
				if elapsed<7 and dist>8:goal=a.p
				elif dist>8:goal=a.p.limit_length(maxf(0,radius-4))
				if mode==2 and actors[a.id^1].hp>0 and a.p.distance_to(actors[a.id^1].p)>5:goal=actors[a.id^1].p
				var near=INF
				for c in map.crates:
					var p=Vector2(c)*Map.STEP
					var r=a.p.distance_to(p)
					if r<minf(near,8) and p.length()<radius-1:
						near=r
						goal=p
						if near<=reach:shot=a.p.direction_to(p)
		3:
			if carrier==a.id:
				goal=Vector2(0,-14 if a.team==0 else 14)
				shot=Vector2.ZERO
				if a.p.distance_to(goal)<8 and map.ray(a.p,goal,true):shot=a.p.direction_to(goal)
				else:
					for mate in actors:
						if mate.team==a.team and mate.hp>0 and mate.p.distance_to(goal)<a.p.distance_to(goal)-3 and mate.p.distance_to(a.p)<9 and map.ray(a.p,mate.p,true):shot=a.p.direction_to(mate.p)
			elif carrier<0 or actors[carrier].team!=a.team:goal=ball
			else:goal=Vector2((a.id%3-1)*3,-10 if a.team==0 else 10)
		4:
			if a.id%3==2 and b!=null and b.p.distance_to(SAFE[a.team])<9:goal=b.p
			else:
				goal=SAFE[1-a.team]
				if goal.distance_to(a.p)<reach+.8 and map.ray(a.p,goal):
					shot=a.p.direction_to(goal)
					goal=a.p
		6:goal=ZONES[(a.id%3 if a.id%3!=2 else int(elapsed/14))%2]
	var shortest=INF
	for item in drops:
		var r=item.distance_to(a.p)
		if r<shortest and (r<7 or mode==0 and leader!=a.team):
			goal=item
			shortest=r
	if mode==0 and a.gems==0 and leader==a.team:
		for mate in actors:
			if mate.team==a.team and mate.gems>3:goal=mate.p.move_toward(Vector2.ZERO,2.5)
	if a.hp<a.cap*.28 and b!=null and dist<6 and carrier!=a.id:
		goal=map.spawns[a.id]
		for c in map.tiles:
			if map.tiles[c]!=Map.BRUSH:continue
			var p=Vector2(c)*Map.STEP
			if p.distance_to(a.p)<5 and p.distance_to(b.p)>dist+1:
				goal=p
				break
	if survival or mode==5:
		if a.p.length()>radius-2 or goal.length()>radius:goal=Vector2.ZERO
	var dest=map.waypoint(a.p,goal)
	a.move=a.p.direction_to(dest) if a.p.distance_to(dest)>.12 else Vector2.ZERO
	if difficulty and carrier!=a.id and a.p.length()<radius-2:
		for s in shots:
			var rel=a.p-s.p
			if actors[s.id].team!=a.team and rel.length()<3 and rel.dot(s.dir)>0 and absf(rel.cross(s.dir))<.55:
				var side=s.dir.orthogonal()*signf(rel.dot(s.dir.orthogonal())+.01)
				if map.free_at(a.p+side*.8):a.move=side
				break
	var support=false
	if a.k==4:
		for mate in actors:
			if mate.team==a.team and mate.hp>0 and mate.hp<mate.cap*.8 and a.p.distance_to(mate.p)<3.4:support=true
	if a.charge==100 and carrier!=a.id and (support or (a.k!=4 and target!=null and target.p.distance_to(a.p)<[6,3,10,5,0][a.k])):
		fire(a,shot,true)
	elif not shot.is_zero_approx() and a.lock<-[.53,.21,.06][difficulty]:fire(a,shot.rotated(sin(elapsed*5+a.id)*[.15,.05,0][difficulty]))
func step(dt):
	if winner!=-2:return
	events.clear()
	elapsed+=dt
	if quiet>0:
		quiet-=dt
		return
	if not training:clock-=dt
	for a in actors:
		if a.hp<=0:
			if mode in [1,5]:continue
			a.dead-=dt
			if a.dead<=0:
				if mode==2:
					var mate=actors[a.id^1]
					if mate.hp>0:revive(a,mate.p)
				else:revive(a,map.spawns[a.id])
			continue
		a.shield-=dt
		a.hurt-=dt
		a.lock-=dt
		a.ammo=minf(3.,a.ammo+dt/R.RELOAD[a.k])
		if a.hurt<=0 and a.lock<-.8:a.hp=mini(a.cap,a.hp+roundi(a.cap*dt*.105))
		if training and a.id!=0:
			if a.team==0 and a.hp>a.cap*.7 and zones.is_empty():a.hp=int(a.cap*.36)
		elif a.id!=0 or automatic:
			a.think-=dt
			if a.think<=0:think(a)
		a.v=a.v.move_toward(a.move*R.SPEED[a.k],dt*33)
		if a.lock<=0 and a.v.length()>.2:a.face=a.v.normalized()
		a.p=map.slide(a.p,a.v*dt)
		for b in actors:
			if b.id>=a.id or b.hp<=0:continue
			var gap=a.p.distance_to(b.p)
			if gap<1.1:
				var push=(b.p.direction_to(a.p) if gap else Vector2.RIGHT)*(.56-gap*.5)
				a.p=map.slide(a.p,push)
				b.p=map.slide(b.p,-push)
	projectiles(dt)
	if not training:objectives(dt)
