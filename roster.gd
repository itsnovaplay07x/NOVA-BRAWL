extends RefCounted
const NAMES=["PIP","TITAN","VOLT","SHADOW","MEDIX"]
const RARITY=["Starter","Rare","Super Rare","Epic","Mythic"]
const COLORS=["e97420","05ad7a","167be0","9840d3","e13769"]
const CLASS=["Damage Dealer","Tank","Marksman","Assassin","Support"]
const COST=[0,29,79,149,199]
const HP=[4000,7500,3200,3800,4500]
const DMG=[600,1100,1400,850,500]
const RANGE=[5.5,2.2,9.0,4.3,6.4]
const SPEED=[4.2,3.0,3.8,5.6,4.6]
const RELOAD=[.76,1.15,1.35,.62,.9]
const ATTACK=["Energy Blaster","Heavy Punch","Lightning Shot","Shadow Blades","Energy Pulse"]
const ULT=["Plasma Burst","Earthquake Smash","Thunder Strike","Phantom Dash","Healing Zone"]
const ABILITY=["Explodes around the nearest target.","Slams the ground and knocks nearby targets back.","Calls lightning down in a long, piercing line.","Dashes through enemies, cutting every target in the path.","Restores health to nearby allies over time."]
const BIO=["Sky Patrol’s smallest pilot flies straight into trouble. Pip’s plasma blaster makes a big first impression.","A gentle scrapyard giant who builds bridges on his days off. Those steel fists can level a city block.","A storm chaser with a pinpoint aim. Volt keeps a list of every shot she’s missed. It’s very short.","This midnight courier never takes the stairs. Twin moon blades leave a violet streak across the rooftops.","A fearless rescue drone with a very strict bedtime policy. Medix patches up allies between jokes."]
const PRICES=[20,50,100,200,350,500,800,1250,1875,2800]
static func stat(base,level):
	return roundi(base*(1.0+.1*maxi(0,level-1)))
static func normalize(data):
	if not data.has("roster"):data.roster={}
	for n in NAMES:
		if not data.roster.has(n):
			data.roster[n]={"power":1 if n=="PIP" else 0,"cups":0,"favorite":false}
	data.roster.PIP.power=maxi(1,data.roster.PIP.power)
	if data.hero not in NAMES or data.roster[data.hero].power==0:data.hero="PIP"
static func buy(data,i,expected):
	var item=data.roster[NAMES[i]]
	if item.power!=expected or expected>=11 or expected<0:return false
	var key="coins" if expected else "gems"
	var price=PRICES[expected-1] if expected else COST[i]
	if data[key]<price:return false
	data[key]-=price
	item.power+=1
	return true
