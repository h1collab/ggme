extends Control

const BODY = preload("res://ferry/fonts/SourceSans3-Regular.otf")
const DISPLAY = preload("res://ferry/fonts/BebasNeue-Regular.ttf")
const NAME := "M. VENN"
var erased := 0.0

func set_erase(progress: float) -> void:
	if is_equal_approx(erased,progress): return
	erased=progress
	queue_redraw()

func _label(at:Vector2,value:String,px:int,tone:Color,display:=false) -> void:
	draw_string(DISPLAY if display else BODY,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tone)

func _draw() -> void:
	var ink := Color("#292925")
	var gray := Color("#616053")
	draw_rect(Rect2(0,0,1280,768),Color("#f2ebd9"))
	var rng:=RandomNumberGenerator.new()
	rng.seed=317041
	for i in 2300:
		var dot:=Vector2(rng.randf_range(0,1280),rng.randf_range(0,768))
		draw_rect(Rect2(dot,Vector2(rng.randf_range(1,4),rng.randf_range(1,2))),Color(.24,.20,.13,rng.randf_range(.035,.14)))
	for i in 27:
		draw_rect(Rect2(613+i,0,1,768),Color(.23,.16,.10,(1.0-absf(i-13)/14.0)*.28))
	draw_rect(Rect2(25,24,574,720),Color("#776b57"),false,2.5,true)
	draw_rect(Rect2(654,24,601,720),Color("#776b57"),false,2.5,true)
	_label(Vector2(65,82),"PORT AUTHORITY   /   RETURN SERVICE",26,gray)
	_label(Vector2(62,180),"PASSENGER",87,ink,true)
	_label(Vector2(62,268),"REGISTER",87,ink,true)
	draw_line(Vector2(65,306),Vector2(561,306),gray,3,true)
	_label(Vector2(65,390),"TERMINAL 04",44,ink,true)
	_label(Vector2(65,449),"HARBOR NIGHT CROSSING",28,gray)
	_label(Vector2(66,630),"03:17",87,Color("#81533a"),true)
	_label(Vector2(75,687),"LOCAL TIME  /  ARCHIVE COPY",22,gray)
	_label(Vector2(694,86),"FORM PA–04   /   NIGHT LOG",24,gray)
	_label(Vector2(693,155),"ROLL CALL",68,ink,true)
	_label(Vector2(699,208),"NO.",27,gray)
	_label(Vector2(808,208),"NAME / DUTY",27,gray)
	for j in 6:
		var y := 223.0+j*70.0
		draw_line(Vector2(686,y),Vector2(1228,y),Color("#a19780"),1.9,true)
	draw_line(Vector2(777,222),Vector2(777,646),Color("#a19780"),1.9,true)
	for j in 4:
		_label(Vector2(700,274+70*j),"%02d" % (38+j),30,gray)
		_label(Vector2(808,274+70*j),["R. DANE","I. REED","L. HALEN","T. COLE"][j],33,ink)
	draw_rect(Rect2(691,511,534,61),Color(.55,.34,.16,.08))
	_label(Vector2(701,557),"42",32,Color("#81533a"))
	_label(Vector2(699,687),"CHECKED BY WATCH  /  PIER 04",23,gray)
	var cursor := Vector2(806,559)
	for j in NAME.length():
		var glyph:=NAME.substr(j,1)
		var kept:=1.0-smoothstep(float(j)*.105,float(j)*.105+.27,erased)
		_label(cursor,glyph,41,Color(.13,.11,.085,kept),true)
		cursor.x+=DISPLAY.get_string_size(glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,41).x
	if erased>.01:
		var haze := minf(erased*6.0,1.0)
		for i in 272:
			var px:=rng.randf_range(807,951)
			var py:=rng.randf_range(524,562)
			var falloff:=1.0-clampf(absf(py-547.0)/24.0,0.0,1.0)
			if px<807+145*erased:
				var alpha:=haze*falloff*(.50-.42*smoothstep(.25,1.0,erased))*rng.randf()
				draw_circle(Vector2(px,py),rng.randf_range(.7,2.5),Color(.13,.105,.07,alpha),true,-1,true)
