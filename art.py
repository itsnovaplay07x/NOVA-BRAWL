from PIL import Image,ImageDraw,ImageFilter
import random,math,numpy as np,wave
random.seed(11)
ink='#101737'; w='#fffade'; y='#ffda32'; a='#61faff'; r='#ff5868'; v='#dd78ff'
def p(c,*pts):
 d.polygon(pts,fill=c)
def box(c,x,t,b,h,k=6):
 d.rounded_rectangle((x,t,b,h),k,c)
def e(c,x,t,s,h=None):
 h=h or s
 d.ellipse((x-s,t-h,x+s,t+h),c)
def star(c,x,t,s,n=5,f=.52):
 d.polygon([(x+s*(f if i%2 else 1)*math.sin(i*math.pi/n),t-s*(f if i%2 else 1)*math.cos(i*math.pi/n)) for i in range(2*n)],c)
def bolt(c):
 p(c,54,15,82,15,61,44,81,44,35,91,46,58,26,58)
def face(c,x,t,s):
 p(c,x-s,t,x-s,t-s,x,t-s*.4,x+s,t-s,x+s,t)
 e(c,x,t,s,s*.74);box(ink,x-s*.79,t-s*.38,x+s*.79,t+s*.37,s*.37)
 for i in [-1,1]:e(w,x+i*s*.34,t,s*.09,s*.19)
for j,name in enumerate('fox crown ghost cup coin gem _ bell gear shop crew tasks pass pals club team ranks crystal solo duo ball vault knockout zone bounty icon'.split()):
 im=Image.new('RGBA',(100,100));d=ImageDraw.Draw(im)
 if j in (0,2):face([ '#ff8530',y,v][j],50,55,36)
 if j==1:p(y,20,75,11,26,36,45,50,16,64,45,89,26,80,75);box('#ff9421',20,69,80,80);e(r,50,56,8)
 if j==3:
  box(y,10,22,90,56,14);box(ink,17,29,83,49);box(y,43,46,57,79);box(y,26,74,74,84);box(y,24,13,76,64,24);box(y,22,13,78,25);star('#f58216',50,36,18)
 if j==4:e('#ff8412',50,53,39);e(y,50,48,38);e('#ffad11',50,48,30);star(w,50,47,26)
 if j in (5,17):
  c,b=(('#68ffac','#02b981') if j==5 else ('#ff9aff','#b534ff'))
  p(b,9,40,27,16,73,16,91,40,50,88);p(c,9,40,27,16,73,16,91,40);p(c,34,40,66,40,50,88);p(w,34,40,50,16,66,40)
 if j==6:continue
 if j==7:e('#ff9e22',50,78,10);e(y,50,23,10);box(y,23,22,77,72,25);p(y,24,52,76,52,87,75,13,75);e(r,75,25,14)
 if j==8:star(a,50,50,42,9,.72);e(w,50,50,31);e(ink,50,50,15)
 if j==9:
  box(y,18,33,82,82);box(ink,30,43,70,82)
  for i in range(5):
   x=10+16*i;c=[r,w][i%2];p(c,x,41,20+12*i,18,32+12*i,18,x+16,41);e(c,x+8,41,8)
 if j in (10,19):face(v,35,42,26);face(y,63,60,26)
 if j==11:box('#ff9527',21,15,79,87);box(w,27,23,73,81);box(a,36,10,64,29);p('#05af86',30,53,39,46,47,54,64,36,71,43,47,69)
 if j==12:box(y,9,23,91,77);e(ink,9,50,10);e(ink,91,50,10);star('#f67913',50,50,24)
 if j==13:
  for x,t,c in [(68,43,a),(36,52,y)]:box(c,x-23,t+5,x+23,t+31,13);e(c,x,t-12,17)
 if j==14:p('#43cfff',12,20,50,10,88,20,80,64,50,90,20,64);bolt(w)
 if j==15:box('#68ff93',12,39,88,61);box('#68ff93',39,12,61,88)
 if j==16:
  for x,h,c in [(15,46,a),(40,18,y),(65,59,r)]:box(c,x,h,x+20,82,3)
 if j==18:face('#7fff61',50,54,35)
 if j==20:e(w,50,50,38);star(ink,50,50,35,5,.49);e(y,50,50,11)
 if j==21:box(a,12,14,88,86);box('#2166b5',20,22,80,78);e(y,50,50,22);e(ink,50,50,11)
 if j==22:star(r,50,50,44,8);bolt(y)
 if j in (23,24):
  for s,c in [(38,[a,y][j-23]),(29,ink),(20,w),(12,r)]:e(c,50,50,s)
  if j==24:star(y,50,50,38)
 if j==25:box('#3422b7',0,0,99,99,0);star('#7351ff',50,50,78,12,.35);face('#ff792a',50,56,39);star(y,50,34,14,4)
 out=Image.new('RGBA',im.size,ink);out.putalpha(im.getchannel('A').filter(ImageFilter.MaxFilter(9)));out.alpha_composite(im);out.save(name+'.png')
im=Image.new('RGB',(1600,800));d=ImageDraw.Draw(im)
for i in range(800):
 t=min(1,i/523)
 d.line((0,i,1600,i),tuple(int(x+(z-x)*t) for x,z in zip((53,36,177),(84,237,255))))
for x in range(0,1600,6):
 for h in range(0,230,6):
  if (x+h)%12==0 and random.random()<(1-h/230)**2:e('#5447c6',x,h,1)
for i in range(50):
 x=random.randrange(1600);t=random.randrange(160,470)
 for k in range(5):e('#99f0ff',x+k*19,t,random.randrange(20,45),random.randrange(6,17))
for k,c,b in [(0,'#54bae9','#84e3fa'),(1,'#477ed7','#56acea'),(2,'#4046a8','#5261bf')]:
 for x in range(0,1600,54):
  t=random.randrange(225+k*80,460+k*59)+int(120*math.sin(x/480))
  box(c,x,t,x+62,800,0);box(c,x+21,t-31,x+26,t+8,0);box(b,x,t,x+14,800,0)
  for h in range(t+10,660,24):box(b,x+24,h,x+49,h+6,0)
box('#342484',0,600,1600,800,0)
for i in range(600,800,24):box('#5645be',0,i,1600,i+3,0)
for i in range(-15,16):p('#5645be',800+i*58,600,800+i*145,800,810+i*145,800)
im.save('city.png')
N=22050
def write(name,z):
 with wave.open(name+'.wav','w') as f:
  f.setparams((1,2,N,0,'NONE','NONE'));f.writeframes((np.clip(z,-1,1)*30000).astype('<i2').tobytes())
for name,notes in [('tap',[76,83]),('whoosh',[52,59,64]),('pick',[69,73,76,81]),('neon',[45,41,48,43,45,41,48,40])]:
 music=name=='neon';beat=.125 if music else (.028 if name=='tap' else .074)
 z=np.zeros(int(N*beat*(132 if music else len(notes)+2)))
 def play(i,m,h,g,drop=0):
  start=int(N*i*beat);u=z[start:start+int(N*h)];t=np.arange(len(u))/N
  q=2*np.pi*(440*2**((m-69)/12)*t+drop*(1-np.exp(-38*t)))
  u+=g*(np.sin(q)+.23*np.sin(2*q))*np.exp(-5*t/h)*np.minimum(1,t*300)
 for j,m in enumerate(notes):
  if not music:play(j,m,beat*2,.45);continue
  for k in [0,3,6,8,11,14]:play(16*j+k,m-12,.39,.34)
  for k in range(0,16,4):play(16*j+k,31,.27,.39,3);play(16*j+k+2,111,.045,.045,7)
  for k,s in enumerate([0,7,12,15 if m in (45,40) else 16,19,12,7,12]):
   play(16*j+2*k,m+s+12,.32,.13)
   play(16*j+2*k+3,m+s+12,.29,.045)
 if music:
  end=N*16
  z[:len(z)-end]+=z[end:]
  z=z[:end]
 write(name,z)
