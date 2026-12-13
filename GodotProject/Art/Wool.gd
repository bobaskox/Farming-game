extends "res://Art/PaintedMesh.gd"

var palette:Array

# A raised tapering spiral following a lock's curved surface.
func lock(p:Vector3,normal:Vector3,r:float,phase:float) -> void:
	oval(p,Vector3.ONE*r,palette[1],0,7)
	var right:=normal.cross(Vector3.UP if absf(normal.y)<.9 else Vector3.FORWARD).normalized()
	var up:=normal.cross(right)
	var last_a:=Vector3.ZERO
	var last_b:=Vector3.ZERO
	var last_c:=Vector3.ZERO
	for i in 13:
		var t:=float(i)/12
		var angle:=phase+t*6.6
		var radial:=right*cos(angle)+up*sin(angle)
		var d:=.77-.69*t
		var w:=.21-.11*t
		var a:=p+r*(radial*(d-w)+normal*sqrt(.86-(d-w)*(d-w)))
		var b:=p+r*(radial*d+normal*sqrt(1.17-d*d))
		var c:=p+r*(radial*(d+w)+normal*sqrt(1.0-(d+w)*(d+w)))
		if i>0:
			tri(last_a,a,last_b,palette[1])
			tri(last_b,a,b,palette[1])
			tri(last_b,b,last_c,palette[2])
			tri(last_c,b,c,palette[2])
		last_a=a
		last_b=b
		last_c=c
