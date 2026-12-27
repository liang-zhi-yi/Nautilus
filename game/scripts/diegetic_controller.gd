extends Node

const PRESSURE_MIN:=3.68
const PRESSURE_MAX:=5.22
const RADAR_RATE:=1.22
const PING_DECAY_SECONDS:=.65
const PRESSURE_SMOOTH_RATE:=5.0

var active:=false
var main
var mission
var materials
var audio
var radar_phase:=0.0
var sonar_ping:=0.0
var pressure_norm:=1.0
var ping_count:=0
var _last_phase_param:=-999.0
var _last_ping_param:=-999.0

func setup(main_node,mission_state,materials_node,audio_node,active_flag:bool)->void:
    main=main_node
    mission=mission_state
    materials=materials_node
    audio=audio_node
    active=active_flag
    radar_phase=0.0
    sonar_ping=0.0
    ping_count=0
    pressure_norm=pressure_norm_for(mission.pressure if mission else PRESSURE_MAX)
    _last_phase_param=-999.0
    _last_ping_param=-999.0
    if active:
        _write_radar(0.0,0.0)
        if audio:audio.set_pressure_stress(pressure_norm)
        set_process(true)
    else:
        _write_radar(-1.0,0.0)
        set_process(false)

func pressure_norm_for(pressure_mpa:float)->float:
    return clampf((pressure_mpa-PRESSURE_MIN)/(PRESSURE_MAX-PRESSURE_MIN),0.0,1.0)

func radar_period()->float:
    return TAU/RADAR_RATE

func advance_phase(dt:float)->bool:
    var prev=radar_phase
    radar_phase=fposmod(radar_phase+RADAR_RATE*dt,TAU)
    var wrapped=radar_phase<prev
    if wrapped:
        ping_count+=1
        sonar_ping=1.0
        if audio:audio.play_sonar_ping()
    if sonar_ping>0.0:
        sonar_ping=maxf(0.0,sonar_ping-dt/PING_DECAY_SECONDS)
    return wrapped

func _process(dt:float)->void:
    if not active:return
    if mission==null:return
    var target=pressure_norm_for(mission.pressure)
    pressure_norm=clampf(lerpf(pressure_norm,target,1.0-exp(-dt*PRESSURE_SMOOTH_RATE)),0.0,1.0)
    if audio:audio.set_pressure_stress(pressure_norm)
    advance_phase(dt)
    _write_radar(radar_phase,sonar_ping)

func _write_radar(phase:float,ping:float)->void:
    if materials==null or materials.radar_material==null:return
    if phase!=_last_phase_param:
        materials.radar_material.set_shader_parameter("radar_phase",phase)
        _last_phase_param=phase
    if ping!=_last_ping_param:
        materials.radar_material.set_shader_parameter("sonar_ping",ping)
        _last_ping_param=ping

func on_mission_action(spot_id:String,result:Dictionary)->void:
    if not active:return
    if result.is_empty() or not bool(result.get("changed",false)):return
    if spot_id=="valve_v04":
        if audio:audio.play_vent()
    elif spot_id=="valve_v05":
        if audio:audio.play_purge()

func reset()->void:
    radar_phase=0.0
    sonar_ping=0.0
    _last_phase_param=-999.0
    _last_ping_param=-999.0
    pressure_norm=pressure_norm_for(mission.pressure if mission else PRESSURE_MAX)
    if active:
        _write_radar(0.0,0.0)
        if audio:audio.set_pressure_stress(pressure_norm)
    else:
        _write_radar(-1.0,0.0)
