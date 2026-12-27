import json,csv,pathlib
quests=[['daily','Play 3 matches','play',3,150],['daily','Win once','win',1,150],['weekly','Deal 80000 damage','damage',80000,650],['weekly','Heal 3000 HP','heal',3000,400],['season','Play PIP 20 times','pip',20,900],['season','Play Gem Battle 15 times','mine',15,900],['premium','Win 15 matches','win',15,1000]]
c=dict(id='sky01',name='Sky Rush',days=30,prices=[249,399],art='city',bonusXP=2800,bonus=['100 Coins','100 Coins','Nova Box'],quests=quests,tiers=[],purchases=False)
rows=[]
total=0
for i in range(1,61):
 g=(i-1)//10
 xp=200+100*g
 total+=xp
 f={1:'Comet Icon',29:'Sky Scout',60:'Ultra Box'}.get(i,'Nova Box' if i%10==0 else f'{20+g*5} Coins')
 p={1:'Solar Icon',25:'Sun Chaser',60:'Solar PIP'}.get(i,'5 Gems' if i%10==0 else 'Ultra Box' if i%10==5 else f'{35+g*10} Coins')
 b={1:'Aurora Glow',15:'Aurora Icon',30:'Polar PIP',45:'Light Rider',60:'Aurora PIP'}.get(i,'5 Gems' if i in (20,40) else 'Nova Box' if i%10==0 else f'{10+g*5} Coins')
 rows.append([i,xp,total,f,p,b])
 c['tiers'].append([xp,f,p,b])
pathlib.Path('season.json').write_text(json.dumps(c,indent=1)+'\n')
with open('native/Sky-Rush.csv','w',newline='') as file:
 w=csv.writer(file)
 w.writerow(['Tier','XP step','XP cumulative','Free','Pass additional','Plus additional'])
 w.writerows(rows)
 for j,name in enumerate(['Free','Pass inclusive','Plus inclusive']):
  rewards=sum([r[3:4+j] for r in rows],[])
  counts=[sum(int(s.split()[0]) for s in rewards if s.endswith(unit)) for unit in ['Coins','Gems']]
  boxes=[rewards.count(k+' Box') for k in ['Nova','Ultra']]
  t=counts[0]+boxes[0]*300+boxes[1]*950
  print(name,counts,boxes,t)
  w.writerow([name,'Direct Coins','Gems','Nova boxes','Ultra boxes','Coins incl. boxes'])
  w.writerow(['Total',*counts,*boxes,t])
 w.writerow(['Approved design','Fixed boxes','Nova 300 Coins','Ultra 950 Coins','Zero Gems'])
 w.writerow(['30 days','Bonus 2800 XP','100 Coins','100 Coins','Nova Box','repeat'])
 w.writerows(quests)
