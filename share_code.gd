extends RefCounted
# QR version 4-L, byte mode, one RS block, mask 0. Four-module quiet zone.
const N=33
static func mul(x,y):
	var z=0
	for i in 8:
		if y&1:z^=x
		y>>=1
		x<<=1
		if x&256:x^=285
	return z
static func image(text):
	var bytes=text.to_utf8_buffer()
	assert(bytes.size()<=78)
	var data=[64|(bytes.size()>>4)]
	var carry=bytes.size()<<4
	for c in bytes:
		data.append((carry&240)|(c>>4))
		carry=c<<4
	data.append(carry&240)
	var pad=236
	while data.size()<80:
		data.append(pad)
		pad^=253
	var poly=[1]
	var root=1
	for i in 20:
		poly.append(0)
		for j in range(i+1,0,-1):poly[j]^=mul(poly[j-1],root)
		root=mul(root,2)
	var block=data.duplicate()
	block.resize(100)
	for i in range(80,100):block[i]=0
	for i in 80:
		var lead=block[i]
		for j in 21:block[i+j]^=mul(poly[j],lead)
	data.append_array(block.slice(80))
	var m={}
	for i in N:
		m[Vector2i(6,i)]=i%2==0
		m[Vector2i(i,6)]=i%2==0
	for center in [Vector2i(3,3),Vector2i(29,3),Vector2i(3,29),Vector2i(26,26)]:
		var align=center==Vector2i(26,26)
		var r=2 if align else 4
		for x in range(-r,r+1):
			for y in range(-r,r+1):
				var dist=maxi(abs(x),abs(y))
				m[center+Vector2i(x,y)]=dist!=1 if align else dist!=2 and dist!=4
	for i in 15:
		var bit=bool(0x77c4&(1<<i))
		if i<8:
			m[Vector2i(8,i if i<6 else i+1)]=bit
			m[Vector2i(32-i,8)]=bit
		else:
			m[Vector2i(7 if i==8 else 14-i,8)]=bit
			m[Vector2i(8,18+i)]=bit
	m[Vector2i(8,25)]=true
	var k=0
	var up=true
	var right=32
	while right>0:
		if right==6:right-=1
		for j in N:
			var y=32-j if up else j
			for x in [right,right-1]:
				var p=Vector2i(x,y)
				if m.has(p):continue
				var bit=k<800 and bool(data[k>>3]&(128>>(k%8)))
				m[p]=bit!=((x+y)%2==0)
				k+=1
		right-=2
		up=not up
	var img=Image.create(41,41,false,Image.FORMAT_RGB8)
	img.fill(Color.WHITE)
	for p in m:
		if m[p] and p.x>=0 and p.y>=0 and p.x<N and p.y<N:img.set_pixel(p.x+4,p.y+4,Color.BLACK)
	return img
