import math,wave,array
for i,notes in enumerate([(880,340),(126,44),(1640,560),(580,128),(520,1040)]):
 for special in range(2):
  n=int(22050*(.65 if special else .32))
  out=array.array('h')
  for j in range(n):
   t=j/22050
   u=j/n
   f,b=notes
   phase=math.tau*t*(f+(b-f)*u*.5)
   if special:phase*=.72
   z=math.sin(phase)+.32*math.sin(phase*(1.5+i*.13))
   if special:z+=.48*math.sin(phase*2.01+6*math.sin(t*27))
   out.append(int(14000*z*(1-u)**2*min(1,j/110)))
  with wave.open('skill%d_%d.wav'%(i,special),'w') as file:
   file.setparams((1,2,22050,0,'NONE','NONE'))
   file.writeframes(out.tobytes())
