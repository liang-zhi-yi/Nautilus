extends AudioStreamPlayer

const HULL_STREAM=preload("res://hull.ogg")
const SHUTDOWN_MIX_CYCLES:=2
const SHUTDOWN_TIMEOUT_MS:=1000
const BUS_NAME:="Nautilus"
const LAYER_RATE:=16000
const STRESS_SECONDS:=3.2
const VENT_SECONDS:=1.2
const PURGE_SECONDS:=2.0
const PING_SECONDS:=.7
const STRESS_MIN_DB:=-34.0
const STRESS_MAX_DB:=-14.0
const STRESS_MIN_PITCH:=.92
const STRESS_MAX_PITCH:=1.06

var bus_index:=-1
var muted:=false
var layers_enabled:=false
var stress_player:AudioStreamPlayer
var vent_player:AudioStreamPlayer
var purge_player:AudioStreamPlayer
var ping_player:AudioStreamPlayer
var _streams:={}
var _stress_norm:=-1.0

func setup(enable_layers:=true)->void:
    bus_index=_ensure_bus()
    bus=BUS_NAME if bus_index>=0 else "Master"
    muted=false
    stream_paused=false
    if bus_index>=0:
        AudioServer.set_bus_mute(bus_index,false)
    var bed:AudioStreamOggVorbis=HULL_STREAM
    bed.loop=true
    stream=bed
    volume_db=-44.
    play()
    create_tween().tween_property(self,"volume_db",-2.5,.9)
    layers_enabled=enable_layers
    if layers_enabled:
        _setup_layers()

func _ensure_bus()->int:
    var idx=AudioServer.get_bus_index(BUS_NAME)
    if idx==-1:
        idx=AudioServer.bus_count
        AudioServer.add_bus(idx)
        AudioServer.set_bus_name(idx,BUS_NAME)
    AudioServer.set_bus_send(idx,"Master")
    return idx

func _audio_bus_name()->String:
    return BUS_NAME if AudioServer.get_bus_index(BUS_NAME)>=0 else "Master"

func toggle_mute()->void:
    muted=not muted
    if bus_index>=0:
        AudioServer.set_bus_mute(bus_index,muted)
    stream_paused=muted

func set_pressure_stress(norm:float)->void:
    if stress_player==null:return
    var n=clampf(norm,0.0,1.0)
    if absf(n-_stress_norm)<.0005:return
    _stress_norm=n
    stress_player.volume_db=lerpf(STRESS_MIN_DB,STRESS_MAX_DB,n)
    stress_player.pitch_scale=lerpf(STRESS_MIN_PITCH,STRESS_MAX_PITCH,n)

func play_vent()->void:
    if not layers_enabled or vent_player==null:return
    vent_player.stop()
    vent_player.play()

func play_purge()->void:
    if not layers_enabled or purge_player==null:return
    purge_player.stop()
    purge_player.play()

func play_sonar_ping()->void:
    if not layers_enabled or ping_player==null:return
    ping_player.stop()
    ping_player.play()

func _setup_layers()->void:
    _streams={
        "stress":_make_stress_wav(),
        "vent":_make_noise_wav(VENT_SECONDS,"vent"),
        "purge":_make_noise_wav(PURGE_SECONDS,"purge"),
        "ping":_make_ping_wav(),
    }
    var bus_name=_audio_bus_name()
    stress_player=_make_layer_player("stress",STRESS_MAX_DB,bus_name)
    vent_player=_make_layer_player("vent",-9.0,bus_name)
    purge_player=_make_layer_player("purge",-7.0,bus_name)
    ping_player=_make_layer_player("ping",-12.0,bus_name)
    _stress_norm=-1.0
    set_pressure_stress(1.0)
    stress_player.play()

func _make_layer_player(key:String,db:float,bus_name:String)->AudioStreamPlayer:
    var p=AudioStreamPlayer.new()
    p.stream=_streams[key]
    p.bus=bus_name
    p.volume_db=db
    add_child(p)
    return p

func _make_stress_wav()->AudioStreamWAV:
    var count=int(LAYER_RATE*STRESS_SECONDS)
    var data:=PackedByteArray()
    data.resize(count*2)
    for i in count:
        var u=float(i)/float(count)
        var v=sin(TAU*144.0*u)*.55+sin(TAU*231.0*u+.7)*.26+sin(TAU*370.0*u+1.9)*.12+sin(TAU*1021.0*u+.3)*.025
        v*=.68+.32*sin(TAU*2.0*u-.8)
        data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*24000.0))
    return _make_wav(data,true,count)

func _make_noise_wav(seconds:float,kind:String)->AudioStreamWAV:
    var count=int(LAYER_RATE*seconds)
    var data:=PackedByteArray()
    data.resize(count*2)
    var noise=1234567 if kind=="vent" else 7654321
    var prev_white:=0.0
    var hp:=0.0
    var lp:=0.0
    var lp2:=0.0
    for i in count:
        var t=float(i)/float(LAYER_RATE)
        var u=float(i)/float(maxi(1,count-1))
        noise=(noise*1103515245+12345)&0x7fffffff
        var white=float((noise>>8)&0xffff)/32768.0-1.0
        var v:=0.0
        if kind=="vent":
            hp=.92*(hp+white-prev_white)
            prev_white=white
            lp+=.36*(hp-lp)
            v=lp*2.4*minf(1.0,t/.06)*pow(1.0-u,1.35)
        else:
            hp=.96*(hp+white-prev_white)
            prev_white=white
            lp+=.22*(hp-lp)
            lp2+=.11*(hp-lp2)
            var flutter=.86+.14*sin(TAU*9.5*t)
            v=(lp*.85+lp2*.75)*2.3*minf(1.0,t/.08)*pow(1.0-u,1.15)*flutter+sin(TAU*42.0*t)*.06*pow(1.0-u,1.15)
        data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*26000.0))
    return _make_wav(data,false,count)

func _make_ping_wav()->AudioStreamWAV:
    var count=int(LAYER_RATE*PING_SECONDS)
    var data:=PackedByteArray()
    data.resize(count*2)
    for i in count:
        var t=float(i)/float(LAYER_RATE)
        var u=float(i)/float(maxi(1,count-1))
        var env=minf(1.0,t/.004)*exp(-t*6.2)
        if u>.97:env*=maxf(0.0,(1.0-u)/.03)
        var v=(sin(TAU*780.0*t)*.52+sin(TAU*1170.0*t)*.17+sin(TAU*1560.0*t)*.08)*env
        data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*26000.0))
    return _make_wav(data,false,count)

func _make_wav(data:PackedByteArray,looping:bool,frames:int)->AudioStreamWAV:
    var wav:=AudioStreamWAV.new()
    wav.format=AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate=LAYER_RATE
    wav.stereo=false
    wav.data=data
    if looping:
        wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
        wav.loop_begin=0
        wav.loop_end=frames
    return wav

func _dispose_layer(player:AudioStreamPlayer)->void:
    if player==null:return
    player.stop()
    player.stream=null
    player.queue_free()

func shutdown()->void:
    stop()
    stream=null
    _dispose_layer(stress_player)
    _dispose_layer(vent_player)
    _dispose_layer(purge_player)
    _dispose_layer(ping_player)
    stress_player=null
    vent_player=null
    purge_player=null
    ping_player=null
    _streams.clear()
    _stress_norm=-1.0
    layers_enabled=false
    muted=false
    stream_paused=false
    if bus_index>=0:
        AudioServer.set_bus_mute(bus_index,false)
    if not is_inside_tree():return
    var tree=get_tree()
    var started=Time.get_ticks_msec()
    var since=AudioServer.get_time_since_last_mix()
    var mixes=0
    while mixes<SHUTDOWN_MIX_CYCLES and Time.get_ticks_msec()-started<SHUTDOWN_TIMEOUT_MS:
        await tree.process_frame
        var elapsed=AudioServer.get_time_since_last_mix()
        if elapsed<since:
            mixes+=1
        since=elapsed
