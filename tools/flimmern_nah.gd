extends SceneTree
## Sucht Flaechen, die weniger als 7 mm auseinander liegen (Kisten wachsen bis 2 cm je Seite, siehe netz.gd kiste).
## Die vielen Treffer "0 100/600", "0 600/600", "0 600/100" sind unsichtbare Rueckseiten in der Hauswand.
func _initialize():
	var Plan=load("res://stadt/plan.gd"); var Block=load("res://stadt/block.gd"); var Netz=load("res://bau/netz.gd")
	var tr:={}; var bsp:={}
	for z in Plan.alle():
		if absi(z.x)>3 or absi(z.y)>4: continue
		var g=Netz.new(); g.klein=Netz.new(); Block.baue(z,g)
		var eb:={}
		for n in [g,g.klein]+([g.mittel] if g.mittel else []):
			for i in range(0,n.idx.size()-5,6):
				var nor:Vector3=n.n[n.idx[i]]; var a:=nor.abs().max_axis_index()
				if absf(nor[a])<0.999: continue
				var u:=(a+1)%3; var w:=(a+2)%3
				var p0:Vector3=n.v[n.idx[i]]; var r:=Rect2(p0[u],p0[w],0,0); var ok:=true
				for k in 6:
					var q:Vector3=n.v[n.idx[i+k]]; r=r.expand(Vector2(q[u],q[w])); ok=ok and absf(q[a]-p0[a])<0.0005
				if not ok or (a==1 and nor.y<0): continue
				if r.get_area()<0.05: continue
				for b in [floori(p0[a]/0.007),floori(p0[a]/0.007)+1]:
					eb.get_or_add([a,int(signf(nor[a])),b],[]).append([r,n.c[n.idx[i]],int(n.uv[n.idx[i]].x)*100+int(n.uv[n.idx[i]].y),p0[a]])
		for key in eb:
			var l:Array=eb[key]
			l.sort_custom(func(x,y): return x[0].position.x<y[0].position.x)
			for i in l.size():
				var j:=i+1
				while j<l.size() and l[j][0].position.x<l[i][0].end.x:
					var s:Rect2=l[i][0].intersection(l[j][0]); var c:Color=l[i][1]; var d:Color=l[j][1]
					if s.size.x>0.04 and s.size.y>0.04 and s.get_area()>0.05 and absf(l[i][3]-l[j][3])<0.007 and (l[i][2]!=l[j][2] or absf(c.r-d.r)+absf(c.g-d.g)+absf(c.b-d.b)>0.04):
						var was:="%d %s/%s"%[key[0]%2,l[i][2],l[j][2]]
						tr[was]=int(tr.get(was,0))+1
						if bsp.get(was,[]).size()<2: bsp.get_or_add(was,[]).append([z,snappedf(l[i][3],.001),snappedf(l[j][3],.001),s,c.to_html(false),d.to_html(false)])
					j+=1
	var sm:=0
	for k in tr: sm+=tr[k]
	print("nah: ",sm)
	var ks:=tr.keys(); ks.sort_custom(func(a,b): return tr[a]>tr[b])
	for k in ks.slice(0,16): print(k,"  ",tr[k],"  ",bsp[k])
	quit()
