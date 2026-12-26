extends RefCounted
const NAMES=["Crystal Mine","Toxic Desert","Jungle Ruins","Nova Stadium","Iron Vault","Frozen Fortress","Neon District","Outlaw Town"]
const STEP=1.35
const HALF=Vector2(9.5,11.5)*STEP
const WALL=1
const WATER=2
const BRUSH=3
const CRATE=4
const PALETTE=[
	["7763af","463575","aea1ea","58ffd9","e855ff","2998c4"],
	["e8ae59","a35042","ff9050","8fce4e","ffe26d","14a2a8"],
	["63ad72","356055","c5ce7c","1b8050","ffb33b","13bbdb"],
	["48b986","264eaa","48d8ff","8bf453","ffde48","36bfff"],
	["7789aa","363961","aab9d9","52bc93","ffb11a","ff783c"],
	["94cced","4377b2","f2ffff","32a7bd","b682ff","268adf"],
	["55459c","261e56","b351dd","12d7a5","ff4599","29baff"],
	["d99562","793e48","e97244","96bb4c","ffe490","42c1cb"]]
# Half layouts mirrored about the center. Each rectangle is x,z,width,depth.
const LAYOUTS=[
	[[[-6,-7,4,1],[3,-6,1,4],[-2,-4,2,1],[-7,-2,2,3],[1,-1,2,1]],[[6,-7,2,4]],[[0,-8,3,2],[-6,-6,2,3],[4,-3,2,3],[-3,-2,2,2]],[[2,-6],[-3,-4],[6,-1],[-5,-1]]],
	[[[-6,-5,2,2],[4,-7,3,1],[-2,-8,1,3],[2,-3,3,1],[-3,-2,1,3]],[[6,-3,2,3]],[[-6,-8,3,2],[1,-7,2,3],[-7,-2,3,2],[1,-2,1,2]],[[0,-6],[4,-5],[-4,-3],[-7,-6],[1,-1],[6,-5]]],
	[[[0,-8,1,2],[-5,-6,1,4],[3,-5,4,1],[2,-2,1,3],[-3,-3,2,1]],[[5,-4,2,4],[-4,-8,3,2]],[[1,-7,4,2],[-8,-5,3,3],[-3,-1,2,2],[3,-3,2,2]],[[2,-6],[4,-4],[-1,-4],[-6,-2],[1,-2],[7,-6]]],
	[[[-6,-8,3,1],[4,-8,3,1],[-2,-6,4,1],[-7,-3,3,1],[3,-3,1,3]],[],[[-7,-6,3,2],[4,-5,3,2],[-3,-2,2,2]],[[2,-6],[-3,-6],[4,-2],[-4,-1]]],
	[[[-5,-8,1,4],[3,-8,3,1],[-1,-6,3,1],[5,-5,1,4],[-6,-2,3,1],[-2,-1,1,2]],[[7,-6,2,5],[-8,-8,2,4]],[[0,-4,3,2],[-4,-5,2,2],[3,-1,2,2]],[[2,-7],[-3,-6],[3,-4],[-1,-2]]],
	[[[-6,-8,3,2],[4,-8,3,2],[-2,-5,1,3],[2,-5,1,3],[-7,-2,3,1],[4,-2,3,1]],[[0,-7,2,2],[-8,-6,2,3]],[[-4,-5,2,3],[3,-6,2,4],[-2,-1,2,1]],[[1,-4],[-5,-5],[6,-3],[-3,-1]]],
	[[[-6,-7,1,5],[3,-7,4,1],[0,-5,2,1],[5,-4,1,3],[-3,-3,2,1]],[[7,-5,1,6],[-8,-6,1,4]],[[-5,-7,3,2],[2,-4,3,2],[-5,-1,2,2]],[[2,-6],[-3,-4],[4,-1],[-1,-4]]],
	[[[-6,-7,5,1],[3,-7,1,3],[-6,-5,1,3],[0,-4,2,1],[5,-3,3,1],[-2,-2,1,2]],[[6,-8,2,4]],[[-5,-5,3,2],[4,-6,2,3],[1,-2,3,1],[-8,-1,3,2]],[[1,-6],[-4,-3],[4,-4],[-1,-3]]]]
var tiles={}
var grid=AStarGrid2D.new()
var mode
var spawns=[]
var crates={}
var palette
func _init(m,custom={}):
	mode=m
	palette=PALETTE[m]
	var layout=LAYOUTS[m]
	for k in 4:
		for r in layout[k]:
			for x in range(r[0],r[0]+(r[2] if k!=3 else 1)):
				for z in range(r[1],r[1]+(r[3] if k!=3 else 1)):
					for signum in [-1,1]:tiles[Vector2i(x,z)*signum]=k+1
	if m==1 or m==2:
		for i in 10:
			var theta=PI*.5+TAU*(i if m==1 else floor(i/2.)*2+(.22 if i%2 else -.22))/10.
			var p=Vector2i(roundi(cos(theta)*8),roundi(sin(theta)*10))
			spawns.append(Vector2(p)*STEP)
			tiles.erase(p)
	else:
		for i in 6:
			var p=Vector2i([0,-4,4][i%3],10)*(1 if i<3 else -1)
			spawns.append(Vector2(p)*STEP)
			tiles.erase(p)
	for p in [Vector2i.ZERO,Vector2i(0,9),Vector2i(0,-9)]:tiles.erase(p)
	if not custom.is_empty():
		tiles=custom.tiles.duplicate()
		for i in 6:spawns[i]=Vector2(custom.starts[i])*STEP
	grid.region=Rect2i(-9,-11,19,23)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for p in tiles:
		if tiles[p]!=BRUSH:grid.set_point_solid(p)
		if tiles[p]==CRATE:crates[p]=1500
func cell(p):
	return Vector2i((p/STEP).round())
func solid(p):
	return not grid.region.has_point(p) or grid.is_point_solid(p)
func free_at(p):
	for v in [Vector2(-.4,-.4),Vector2(.4,-.4),Vector2(-.4,.4),Vector2(.4,.4)]:
		if solid(cell(p+v)):return false
	return true
func slide(p,d):
	var q=p+Vector2(d.x,0)
	if free_at(q):p=q
	q=p+Vector2(0,d.y)
	if free_at(q):p=q
	return p
func remove_block(c):
	grid.set_point_solid(c,false)
	tiles.erase(c)
	crates.erase(c)
func ray(p,end,walking=false):
	var steps=maxi(1,ceili(p.distance_to(end)/.36))
	for i in range(1,steps+1):
		var pt=p.lerp(end,i/float(steps))
		if walking:
			if not free_at(pt):return false
		else:
			var k=tiles.get(cell(pt),0)
			if k==WALL or k==CRATE:return false
	return true
func waypoint(p,goal):
	var from=cell(p)
	var dest=cell(goal)
	if solid(dest):
		var best=INF
		for offset in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var candidate=cell(goal)+offset
			var dist=Vector2(candidate).distance_to(Vector2(from))
			if not solid(candidate) and dist<best:
				best=dist
				dest=candidate
	if solid(dest):return p
	if dest==from:return goal
	var path=grid.get_id_path(from,dest)
	if path.size()<2:return Vector2(from)*STEP
	for i in range(mini(3,path.size()-1),0,-1):
		var pt=Vector2(path[i])*STEP
		if ray(p,pt,true):return pt
	return Vector2(from)*STEP
