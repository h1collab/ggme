extends RefCounted

# Cross sections run from the rolled seat edge up to the top of the backrest.
const PROFILE := [
	Vector2(.282,.462),Vector2(.267,.497),Vector2(.215,.512),Vector2(.120,.506),
	Vector2(.015,.490),Vector2(-.100,.494),Vector2(-.183,.525),Vector2(-.225,.600),
	Vector2(-.245,.694),Vector2(-.266,.803),Vector2(-.295,.907),Vector2(-.307,.945)
]
const ROWS := 25
const SIDES := 13

static func build() -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in [0,1]:
		for j in range(ROWS):
			for i in range(SIDES):
				var v:=float(j)/(ROWS-1)
				var u:=float(i)/(SIDES-1)
				st.set_uv(Vector2(u,v))
				st.add_vertex(_point(u,v,layer==1))
	var panel := ROWS*SIDES
	for j in range(ROWS-1):
		for i in range(SIDES-1):
			var n:=j*SIDES+i
			_quad(st,n,n+SIDES,n+SIDES+1,n+1)
			_quad(st,panel+n,panel+n+1,panel+n+SIDES+1,panel+n+SIDES)
	for i in range(SIDES-1):
		var far:=(ROWS-1)*SIDES+i
		_quad(st,i,i+1,panel+i+1,panel+i)
		_quad(st,far,far+panel,far+panel+1,far+1)
	for j in range(ROWS-1):
		var n:=j*SIDES
		var far:=n+SIDES-1
		_quad(st,n,n+panel,n+panel+SIDES,n+SIDES)
		_quad(st,far,far+SIDES,far+panel+SIDES,far+panel)
	st.generate_normals()
	return st.commit()

static func _point(u:float,v:float,back:bool) -> Vector3:
	var at:=v*(PROFILE.size()-1)
	var idx:=mini(floori(at),PROFILE.size()-2)
	var a: Vector2=PROFILE[idx]
	var b: Vector2=PROFILE[idx+1]
	var before: Vector2=PROFILE[maxi(0,idx-1)]
	var after: Vector2=PROFILE[mini(PROFILE.size()-1,idx+2)]
	var p:=a.cubic_interpolate(b,before,after,at-idx)
	var x:=u*2.0-1.0
	var edge:=pow(absf(x),3.0)
	var half:=.284*(1.0-.12*smoothstep(.84,1.0,v))
	var thick:=.025*(.72+.28*(1.0-edge)) if back else 0.0
	# A cupped pan, a tapering back, and a slight roll at each outer edge.
	return Vector3(x*half,p.y+edge*.032*(1.0-smoothstep(.39,.57,v))-thick*(1.0-v),p.x+edge*.044*smoothstep(.43,.68,v)-thick*v)

static func _quad(st:SurfaceTool,a:int,b:int,c:int,d:int) -> void:
	for index in [a,b,c,a,c,d]:
		st.add_index(index)
