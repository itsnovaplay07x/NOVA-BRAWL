extends RefCounted
const R=preload("res://roster.gd")
const DEFAULT={favorite="PIP",suit=false,color=0,scene=0,title=0,badges=[0,0]}
static func init(d):
	if not d.has("card"):
		d.card=DEFAULT.duplicate(true)
		d.card.favorite=d.hero
		d.card.suit=d.get("equipped",[]).has(R.NAMES.find(d.hero))
	if not d.has("stats"):
		d.stats={plays=[0,0,0,0,0],wins=[0,0,0,0,0,0,0,0],total=0,lost=0,kills=0,run=0,best=0,peak=0}
		var rows=d.get("matches041",[]).duplicate()
		rows.reverse()
		for row in rows:add(d,row)
	d.stats.peak=maxi(d.stats.peak,d.cups)
static func add(d,row):
	var s=d.stats
	s.total+=1
	s.plays[R.NAMES.find(row.hero)]+=1
	s.kills+=row.kills
	if row.result=="VICTORY":
		s.wins[row.mode]+=1
		s.run+=1
		s.best=maxi(s.best,s.run)
	else:
		s.run=0
		s.lost+=int(row.result=="DEFEAT")
	d.profile_dirty=true
static func valid(n):
	var re=RegEx.new()
	re.compile("^[\\p{L}\\p{N}][\\p{L}\\p{M}\\p{N} _-]{1,9}$")
	if not re.search(n):return false
	var flat=n.to_lower().replace(" ","").replace("_","").replace("-","").replace("0","o").replace("1","i").replace("4","a").replace("3","e")
	for word in ["admin","moderator","novasupport","fuck","shit","bitch","cunt","nigg","chutiya","madarch","bhenchod","porn","nazi"]:
		if word in flat:return false
	return true
static func tag(uid):
	return "#"+("nova-brawl/public/v1/"+uid).sha256_text().left(24).to_upper()
