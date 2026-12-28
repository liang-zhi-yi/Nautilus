extends Node3D

signal interacted(spot_id: String, changed: bool)

const Interactable=preload("res://scripts/interactable.gd")

const REACH:=2.8
const SPOTS=[
    {"id":"ballast_log","title":"BALLAST LOG","pos":Vector3(-1.408,1.378,-2.552),"radius":.38},
    {"id":"intercom","title":"INTERCOM","pos":Vector3(-1.406,1.398,-1.951),"radius":.36},
    {"id":"sonar_console","title":"SONAR","pos":Vector3(-1.48,1.56,.75),"radius":.38},
    {"id":"sys_panel","title":"SYS","pos":Vector3(-1.51,1.32,-4.168),"radius":.38},
    {"id":"valve_v03","title":"V-03 OXYGEN","pos":Vector3(1.777,1.403,3.58),"radius":.28},
    {"id":"valve_v04","title":"V-04 BALLAST","pos":Vector3(1.777,1.403,.75),"radius":.28},
    {"id":"valve_v05","title":"V-05 PURGE","pos":Vector3(1.777,1.403,-3.57),"radius":.28},
    {"id":"hatch_b03","title":"B-03","pos":Vector3(0.,1.32,-3.839),"radius":.34},
    {"id":"hatch_b02","title":"B-02","pos":Vector3(0.,1.32,3.839),"radius":.34},
]

var main
var player
var mission
var interactables:={}
var interactable_visuals:Dictionary={}
var focused_id:=""
var _focused_prompt:=""
var _query:PhysicsRayQueryParameters3D
var _audio_enabled:=false
var _audio_player:AudioStreamPlayer
var _streams:={}

func setup(host:Node3D,main_node,player_node,mission_state,audio_enabled:bool)->void:
    main=main_node
    player=player_node
    mission=mission_state
    _audio_enabled=audio_enabled
    interactables.clear()
    for spot in SPOTS:
        var area=Interactable.new()
        area.setup(spot["id"],spot["title"],spot["radius"])
        area.position=spot["pos"]
        host.add_child(area)
        interactables[spot["id"]]=area
    _query=PhysicsRayQueryParameters3D.new()
    _query.collision_mask=2
    _query.collide_with_bodies=false
    _query.collide_with_areas=true
    _query.hit_from_inside=false
    if _audio_enabled:
        _setup_audio()

func _physics_process(_dt:float)->void:
    if main==null:return
    if not main.can_interact():
        clear_focus()
        return
    var id=find_target_from_camera(player.cam)
    if id!=focused_id:
        focused_id=id
        _focused_prompt=_prompt_for(id) if not id.is_empty() else ""
        if main.hud:main.hud.set_interact_prompt(_focused_prompt)

func find_target_from_camera(camera:Camera3D)->String:
    if camera==null or not is_inside_tree():return ""
    var from=camera.global_position
    var dir=-camera.global_transform.basis.z
    return _find_target(from,from+dir*REACH)

func _find_target(from:Vector3,to:Vector3)->String:
    var space=get_world_3d().direct_space_state
    if space==null:return ""
    _query.from=from
    _query.to=to
    var hit=space.intersect_ray(_query)
    if hit.is_empty():return ""
    var collider=hit.get("collider")
    if collider==null:return ""
    var id=collider.get("interact_id")
    if id==null:return ""
    return str(id)

func interact_focused()->Dictionary:
    if focused_id.is_empty():return {}
    var result=mission.interact(focused_id)
    interacted.emit(focused_id,bool(result.get("changed",false)))
    return result

func refresh_prompt()->void:
    if focused_id.is_empty():return
    var prompt=_prompt_for(focused_id)
    if prompt!=_focused_prompt:
        _focused_prompt=prompt
        if main and main.hud:main.hud.set_interact_prompt(prompt)

func clear_focus()->void:
    if focused_id.is_empty() and _focused_prompt.is_empty():return
    focused_id=""
    _focused_prompt=""
    if main and main.hud:main.hud.set_interact_prompt("")

func _prompt_for(id:String)->String:
    match id:
        "ballast_log":return "[E] BALLAST LOG · 重读压载日志" if mission.log_read else "[E] BALLAST LOG · 阅读压载日志"
        "intercom":return "[E] INTERCOM · 接听值班简报"
        "sonar_console":return "[E] SONAR · 查看舱外读数"
        "sys_panel":return "[E] SYS · 查看配电箱状态" if mission.sys_reset else "[E] SYS · 确认配电箱就绪"
        "valve_v03":return "[E] V-03 OXYGEN · 已隔离（查看状态）" if mission.oxygen_isolated else "[E] V-03 OXYGEN · 关闭隔离"
        "valve_v04":return "[E] V-04 BALLAST · 查看泄压状态" if mission.ballast_vented else "[E] V-04 BALLAST · 开启泄压阀"
        "valve_v05":return "[E] V-05 PURGE · 查看吹除状态" if mission.tanks_purged else "[E] V-05 PURGE · 执行吹除"
        "hatch_b03":return "[E] B-03 · 已解锁（查看舱门）" if mission.hatch_unlocked else "[E] B-03 · 尝试解锁舱门"
        "hatch_b02":return "[E] B-02 · 检视后舱门"
    return ""

func play_sfx(kind:String)->void:
    if not _audio_enabled or _audio_player==null:return
    if not _streams.has(kind):return
    _audio_player.stop()
    _audio_player.stream=_streams[kind]
    _audio_player.play()

func shutdown()->void:
    if _audio_player:
        _audio_player.stop()
        _audio_player.stream=null
    _streams.clear()

func _setup_audio()->void:
    _audio_player=AudioStreamPlayer.new()
    _audio_player.volume_db=-8.0
    _audio_player.bus="Nautilus" if AudioServer.get_bus_index("Nautilus")>=0 else "Master"
    add_child(_audio_player)
    _streams={
        "click":_make_wav("click"),
        "deny":_make_wav("deny"),
        "vent":_make_wav("vent"),
        "purge":_make_wav("purge"),
        "confirm":_make_wav("confirm"),
    }

func _make_wav(kind:String)->AudioStreamWAV:
    var rate:=16000
    var seconds:=.05
    match kind:
        "deny":seconds=.16
        "vent":seconds=.30
        "purge":seconds=.45
        "confirm":seconds=.18
    var count:=maxi(1,int(rate*seconds))
    var data:=PackedByteArray()
    data.resize(count*2)
    var noise:=1234567
    var lp:=0.0
    for i in count:
        var t:=float(i)/float(rate)
        var u:=float(i)/float(maxi(1,count-1))
        var v:=0.0
        match kind:
            "click":
                v=(sin(TAU*1200.0*t)*.7+sin(TAU*2400.0*t)*.22)*exp(-t*85.0)
            "deny":
                v=(sin(TAU*(260.0-70.0*u)*t)+sin(TAU*(195.0-50.0*u)*t)*.5)*.35*minf(1.0,u*10.0)*(1.0-u*.7)
            "vent","purge":
                noise=(noise*1103515245+12345)&0x7fffffff
                var white=float((noise>>8)&0xffff)/32768.0-1.0
                lp+=(white-lp)*(.18 if kind=="vent" else .12)
                v=lp*(.75 if kind=="vent" else .9)*minf(1.0,u*8.0)*pow(1.0-u,1.2)
            "confirm":
                v=(sin(TAU*880.0*t)*.6+sin(TAU*1320.0*t)*.22)*minf(1.0,u*14.0)*exp(-u*3.2)
        data.encode_s16(i*2,int(clampf(v,-1.0,1.0)*28000.0))
    var wav:=AudioStreamWAV.new()
    wav.format=AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate=rate
    wav.stereo=false
    wav.data=data
    return wav
