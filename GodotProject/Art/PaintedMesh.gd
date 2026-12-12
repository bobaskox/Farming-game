extends RefCounted

var st:SurfaceTool

func tri(a:Vector3,b:Vector3,c:Vector3,tone:String) -> void:
	st.set_color(Color(tone))
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)

# Cross sections run from the bottom up (height, half width, half depth).
func lathe(p:Vector3,rows:Array,tone:String,n:=12,rot:=Basis.IDENTITY) -> void:
	for j in range(1,rows.size()):
		var low:Vector3=rows[j-1]
		var high:Vector3=rows[j]
		for i in n:
			var a:=TAU*i/n
			var b:=TAU*(i+1)/n
			var l:=p+rot*Vector3(sin(a)*low.y,low.x,cos(a)*low.z)
			var r:=p+rot*Vector3(sin(b)*low.y,low.x,cos(b)*low.z)
			var u:=p+rot*Vector3(sin(a)*high.y,high.x,cos(a)*high.z)
			var v:=p+rot*Vector3(sin(b)*high.y,high.x,cos(b)*high.z)
			if low.y>0: tri(l,u,r,tone)
			if high.y>0: tri(r,u,v,tone)

func oval(p:Vector3,r:Vector3,tone:String,tilt:=0.0,n:=8) -> void:
	lathe(p,[Vector3(-r.y,0,0),Vector3(-r.y*.64,r.x*.77,r.z*.77),Vector3(0,r.x,r.z),Vector3(r.y*.64,r.x*.77,r.z*.77),Vector3(r.y,0,0)],tone,n,Basis(Vector3.BACK,tilt))

func line(a:Vector3,b:Vector3,r:float,tone:String) -> void:
	var axis:=b-a
	lathe(a,[Vector3(0,r,r),Vector3(axis.length(),r,r)],tone,6,Basis(Quaternion(Vector3.UP,axis.normalized())))
