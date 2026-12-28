extends Node

signal mission_reset()

const PRESSURE_MIN:=3.68
const PRESSURE_MAX:=5.22
const RADAR_RATE:=1.22
const PING_DECAY_SECONDS:=.65
const PRESSURE_SMOOTH_RATE:=5.0
const ALARM_RISE_RATE:=2.5
const ALARM_FALL_RATE:=.6
const ALARM_EPSILON:=.001
const PURGE_DECAY_SECONDS:=2.0
const VENT_DECAY_SECONDS:=1.2
const VENT_PULSE_VALUE:=.45
const SHADER_EPSILON:=.002

var active:=false
var main
var mission
var lighting
var materials
var audio
var radar_phase:=0.0
var sonar_ping:=0.0
var pressure_norm:=1.0
var ping_count:=0
var alarm_level:=0.0
var purge_pulse:=0.0
var vent_pulse:=0.0
var purge_turbulence:=0.0
var deck_alarm:=0.0
var alarm_vignette:=0.0
var _last_phase_param:=-999.0
var _last_ping_param:=-999.0
var _last_purge_turbulence:=-999.0
var _last_deck_alarm:=-999.0
var _last_alarm_vignette:=-999.0

func setup(main_node,mission_state,lighting_node,materials_node,audio_node,active_flag:bool)->void:
    main=main_node
    mission=mission_state
    lighting=lighting_node
    materials=materials_node
    audio=audio_node
    active=active_flag
    radar_phase=0.0
    sonar_ping=0.0
    ping_count=0
    alarm_level=0.0
    purge_pulse=0.0
    vent_pulse=0.0
    purge_turbulence=0.0
    deck_alarm=0.0
    alarm_vignette=0.0
    pressure_norm=pressure_norm_for(mission.pressure if mission else PRESSURE_MAX)
    _last_phase_param=-999.0
    _last_ping_param=-999.0
    _last_purge_turbulence=-999.0
    _last_deck_alarm=-999.0
    _last_alarm_vignette=-999.0
    if lighting:lighting.reset_diegetic()
    _write_effects(0.0,0.0,0.0)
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
    elif sonar_ping>0.0:
        sonar_ping=maxf(0.0,sonar_ping-dt/PING_DECAY_SECONDS)
    return wrapped

func _process(dt:float)->void:
    if not active:return
    if mission==null:return
    var alarm_target=clampf((mission.pressure-4.20)/(5.22-4.20),0.0,1.0)
    if alarm_target>alarm_level:
        alarm_level=minf(alarm_target,alarm_level+ALARM_RISE_RATE*dt)
    elif alarm_target<alarm_level:
        alarm_level=maxf(alarm_target,alarm_level-ALARM_FALL_RATE*dt)
    if alarm_level<ALARM_EPSILON and alarm_target<=0.0:
        alarm_level=0.0
    if purge_pulse>0.0:
        purge_pulse=maxf(0.0,purge_pulse-dt/PURGE_DECAY_SECONDS)
    if vent_pulse>0.0:
        vent_pulse=maxf(0.0,vent_pulse-dt/VENT_DECAY_SECONDS)
    purge_turbulence=clampf(maxf(purge_pulse,vent_pulse),0.0,1.0)
    deck_alarm=alarm_level
    alarm_vignette=alarm_level
    var target=pressure_norm_for(mission.pressure)
    pressure_norm=clampf(lerpf(pressure_norm,target,1.0-exp(-dt*PRESSURE_SMOOTH_RATE)),0.0,1.0)
    if audio:audio.set_pressure_stress(pressure_norm)
    if lighting:lighting.update_diegetic(mission.pressure,mission.stage,alarm_level,purge_pulse,dt)
    advance_phase(dt)
    _write_radar(radar_phase,sonar_ping)
    _write_effects(purge_turbulence,deck_alarm,alarm_vignette)

func _write_radar(phase:float,ping:float)->void:
    if materials==null or materials.radar_material==null:return
    if phase!=_last_phase_param:
        materials.radar_material.set_shader_parameter("radar_phase",phase)
        _last_phase_param=phase
    if ping!=_last_ping_param:
        materials.radar_material.set_shader_parameter("sonar_ping",ping)
        _last_ping_param=ping

func _effect_changed(value:float,last:float)->bool:
    if value==0.0:
        return last!=0.0
    return absf(value-last)>SHADER_EPSILON

func _write_effects(turb:float,deck:float,vignette:float)->void:
    if materials and materials.ocean_material and _effect_changed(turb,_last_purge_turbulence):
        materials.ocean_material.set_shader_parameter("purge_turbulence",turb)
        _last_purge_turbulence=turb
    if materials and not materials.deck_metal_materials.is_empty() and _effect_changed(deck,_last_deck_alarm):
        for mat in materials.deck_metal_materials:
            mat.set_shader_parameter("deck_alarm",deck)
        _last_deck_alarm=deck
    if lighting and lighting.film_material and _effect_changed(vignette,_last_alarm_vignette):
        lighting.film_material.set_shader_parameter("alarm_vignette",vignette)
        _last_alarm_vignette=vignette

func _sync_effect_values()->void:
    purge_turbulence=clampf(maxf(purge_pulse,vent_pulse),0.0,1.0)
    deck_alarm=alarm_level
    alarm_vignette=alarm_level
    _write_effects(purge_turbulence,deck_alarm,alarm_vignette)

func on_mission_action(spot_id:String,result:Dictionary)->void:
    if not active:return
    if result.is_empty() or not bool(result.get("changed",false)):return
    if spot_id=="valve_v04":
        vent_pulse=VENT_PULSE_VALUE
        if audio:audio.play_vent()
        _sync_effect_values()
    elif spot_id=="valve_v05":
        purge_pulse=1.0
        if audio:audio.play_purge()
        _sync_effect_values()

func reset()->void:
    radar_phase=0.0
    sonar_ping=0.0
    ping_count=0
    alarm_level=0.0
    purge_pulse=0.0
    vent_pulse=0.0
    purge_turbulence=0.0
    deck_alarm=0.0
    alarm_vignette=0.0
    _last_phase_param=-999.0
    _last_ping_param=-999.0
    _last_purge_turbulence=-999.0
    _last_deck_alarm=-999.0
    _last_alarm_vignette=-999.0
    pressure_norm=pressure_norm_for(mission.pressure if mission else PRESSURE_MAX)
    if lighting:lighting.reset_diegetic()
    if active:
        _write_radar(0.0,0.0)
        if audio:audio.set_pressure_stress(pressure_norm)
    else:
        _write_radar(-1.0,0.0)
    _write_effects(0.0,0.0,0.0)
    mission_reset.emit()
