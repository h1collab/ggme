extends Control

const UI_FONT = preload("res://ferry/fonts/SourceSans3-Regular.otf")
const INK_PATH := "res://ferry/fonts/LXGWWenKaiLite-Regular.ttf"
var writing_font: Font
var entered := ""
var unlocked := false

func _ready() -> void:
	writing_font=load(INK_PATH) as Font if ResourceLoader.exists(INK_PATH,"FontFile") else UI_FONT
	queue_redraw()

func update_sheet(value:String, solved:bool) -> void:
	entered=value
	unlocked=solved
	queue_redraw()

func _draw() -> void:
	if writing_font==null: return
	draw_rect(Rect2(0,0,900,570),Color("#eee5cf"))
	draw_rect(Rect2(33,29,834,512),Color("#b1a487"),false,2.0,true)
	var rng:=RandomNumberGenerator.new()
	rng.seed=4218
	for i in 820:
		draw_rect(Rect2(rng.randf_range(2,898),rng.randf_range(2,568),2,1),Color(.18,.13,.08,.10))
	draw_string(UI_FONT,Vector2(60,85),"PIER 04     /     CORRECTION SLIP",HORIZONTAL_ALIGNMENT_LEFT,-1,38,Color("#665338"))
	draw_string(UI_FONT,Vector2(60,157),"42",HORIZONTAL_ALIGNMENT_LEFT,-1,44,Color("#81422f"))
	draw_string(UI_FONT,Vector2(134,150),"NAME TO BE RESTORED",HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("#665338"))
	for y in [247,314,381,448]:
		draw_line(Vector2(59,y),Vector2(841,y),Color("#bdaf94"),1.7,true)
	var row:="";
	var baseline:=235.0
	for char_index in entered.length():
		var glyph:=entered.substr(char_index,1)
		if writing_font.get_string_size(row+glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,51).x>775:
			_write_row(row,baseline)
			row=""
			baseline+=67
		row+=glyph
	if not row.is_empty(): _write_row(row,baseline)
	if unlocked:
		draw_string(UI_FONT,Vector2(62,509),"AMENDMENT ACCEPTED  /  DRAWER RELEASED",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color("#445b50"))

func _write_row(value:String,baseline:float) -> void:
	draw_string(writing_font,Vector2(63,baseline),value,HORIZONTAL_ALIGNMENT_LEFT,-1,51,Color("#202e38"))
