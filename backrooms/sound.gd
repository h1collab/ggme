extends Node

var bed: AudioStreamPlayer
var fx: AudioStreamPlayer
var foot: AudioStreamPlayer
var loops: Array[AudioStreamWAV]=[]
var hits: Array[AudioStreamWAV]=[]
var quiet := false
var last_mode := -1
const RATE := 22050

func _ready() -> void:
	bed=AudioStreamPlayer.new();add_child(bed)
	fx=AudioStreamPlayer.new();add_child(fx)
	foot=AudioStreamPlayer.new();add_child(foot)
	loops.resize(10)
	hits.resize(15)

func get_loop(i:int)->AudioStreamWAV:
	if loops[i]==null: loops[i]=_clip(i,4.8 if i==9 else 4.0,true)
	return loops[i]

func _get_hit(i:int)->AudioStreamWAV:
	if hits[i]==null: hits[i]=_clip(i,[.23,.20,.78,.30,1.35,.96,1.65,.61,.26,.385,.94,.82,.69,.42,.81][i],false)
	return hits[i]

func _clip(kind: int, sec: float, loop_it: bool) -> AudioStreamWAV:
	var size:=int(sec*RATE)
	var pcm:=PackedByteArray();pcm.resize(size*2)
	var random:=RandomNumberGenerator.new();random.seed=199302+kind*99
	var smooth:=0.0
	for i in size:
		var t:=float(i)/RATE
		var white:=random.randf_range(-1,1)
		smooth=lerpf(smooth,white,.065)
		var x:=0.0
		if loop_it:
			match kind:
				0: x=.094*sin(TAU*60*t)+.033*sin(TAU*120*t)+.026*smooth
				1: x=(.12+.035*sin(TAU*1.5*t))*sin(TAU*60*t)+.045*sin(TAU*117*t)+.086*smooth+.012*white
				2: x=(.08+.06*cos(TAU*.75*t))*(sin(TAU*173*t)+.42*sin(TAU*346*t))+.086*sin(TAU*52*t)+.15*smooth
				3: x=.117*sin(TAU*40*t)+.065*sin(TAU*41*t)+.12*smooth+.025*sin(TAU*93*t)
				4: x=.19*sin(TAU*46*t)+.075*sin(TAU*(94*t))+.105*smooth+.027*sin(TAU*196*t)
				5: x=(.36+.18*sin(TAU*.50*t))*smooth+.038*sin(TAU*53*t)+.023*sin(TAU*79*t)
				6: x=.035*sin(TAU*36*t)+.095*smooth+.015*white
				7: x=(.22+.12*sin(TAU*.50*t))*smooth+.028*sin(TAU*56*t)+.018*sin(TAU*163*t)
				8: x=.12*smooth+.035*sin(TAU*44*t)+.028*sin(TAU*45*t)+.015*sin(TAU*182*t)
				9:
					var beat:=fmod(t,.40)
					var note:=int(t/.20)
					var bass_freq:float=[55.,55.,65.406,51.913,55.,82.407,65.406,49.][note%8]
					var note_time:=fmod(t,.20)
					var punch:=smoothstep(0.,.006,beat)*exp(-beat*12.5)
					var bass_env:=smoothstep(0.,.008,note_time)*exp(-note_time*9.8)
					var kick:=sin(TAU*(48.*beat+2.8*(1.-exp(-beat*32.))))*punch*.46
					var ostinato:=(sin(TAU*bass_freq*note_time)+.37*sin(TAU*bass_freq*2.002*note_time))*bass_env*.22
					var hat:=white*exp(-note_time*73.)*smoothstep(0.,.002,note_time)*.11
					var alarm:=sin(TAU*(220.*t+.10*sin(TAU*1.25*t)))*(.031+.036*pow(sin(TAU*1.25*t),2))
					x=kick+ostinato+hat+alarm
		else:
			var envelope:=smoothstep(0.,.014,t)*pow(clampf(1.-t/sec,0.,1.),1.6)
			match kind:
				0: x=(smooth*.85+.09*white+sin(TAU*86*t)*.51)*envelope
				1: x=(smooth*.71+.20*white+sin(TAU*113*t)*.45)*envelope
				2: x=(smooth*.54+sin(TAU*(57*t-13*t*t))*.94+.1*white)*envelope
				3: x=(.45*sin(TAU*661*t)+.23*sin(TAU*991*t)+.18*smooth)*envelope
				4: x=(.49*smooth+.29*white+.3*sin(TAU*(210*t-72*t*t)))*envelope
				5: x=(.42*sin(TAU*261.63*t)+.31*sin(TAU*329.63*t)+.18*sin(TAU*392.*t))*envelope
				6: x=(.49*smooth+.23*sin(TAU*(143*t-18*t*t))+.12*sin(TAU*(357*t-40*t*t)))*envelope
				7: x=(.48*sin(TAU*748*t)+.19*sin(TAU*1496*t)+.09*smooth)*envelope
				8: x=(.95*smooth+.15*white+.30*sin(TAU*84*t))*envelope
				9: x=(.49*smooth+.12*white+.80*sin(TAU*(64*t-21*t*t)))*envelope
				10: x=(.27*smooth+.39*sin(TAU*(44*t+7*t*t))+.15*sin(TAU*133*t))*envelope
				11: x=(.56*smooth+.095*white+.17*sin(TAU*(161*t-31*t*t)))*envelope
				12: x=(.54*smooth+.06*white+.27*sin(TAU*(80*t-19*t*t)))*envelope
				13: x=(.8*smooth+.13*white+.38*sin(TAU*(134*t-38*t*t)))*envelope
				14: x=(.66*sin(TAU*(48.*t+2.9*(1.-exp(-t*17.))))+.49*smooth+.10*white)*envelope
		pcm.encode_s16(i*2,int(clampf(x,-1,1)*27700))
	if loop_it:
		# Godot's PCM mixer can read loop_end inclusively on a partial block.
		# Supply the wrapped first sample without changing the audible loop length.
		pcm.resize((size+1)*2)
		pcm.encode_s16(size*2,pcm.decode_s16(0))
	var out:=AudioStreamWAV.new();out.format=AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate=RATE;out.data=pcm
	if loop_it:
		out.loop_mode=AudioStreamWAV.LOOP_FORWARD;out.loop_end=size
	return out

func ambient(i: int) -> void:
	if last_mode==i and bed.playing: return
	last_mode=i
	bed.stream=get_loop(i)
	bed.volume_db=-80 if quiet else (-11 if last_mode==9 else -14)
	bed.play()

func cue(i: int) -> void:
	if quiet: return
	fx.stream=_get_hit(i);fx.volume_db=-11 if i==2 else -15;fx.play()

func warm_lobby_step()->void:
	# Keep the sound the same; avoid synthesizing the first footstep while walking.
	_get_hit(0)

func step(is_carpet: bool, sprint: bool, outdoors: bool=false,wet:bool=false) -> void:
	if quiet: return
	foot.stream=_get_hit(13 if wet else (8 if outdoors else (0 if is_carpet else 1)))
	foot.volume_db=-25 if not sprint else -20
	foot.pitch_scale=randf_range(.87,1.11)
	foot.play()

func mute(value: bool) -> void:
	quiet=value
	bed.volume_db=-80 if quiet else (-11 if last_mode==9 else -14)
	if quiet: fx.stop();foot.stop()

func indoor_mix(indoors: bool) -> void:
	bed.volume_db=-80 if quiet else (-24 if indoors else -14)
