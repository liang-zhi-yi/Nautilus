extends Node

const Quality=preload("res://scripts/quality.gd")
const MissionState=preload("res://scripts/mission_state.gd")

var main
var lighting
var player
var audio
var reel
var interactions
var cam:Camera3D

func setup(main_node,lighting_node,player_node,audio_node,reel_node,interactions_node)->void:
    main=main_node
    lighting=lighting_node
    player=player_node
    audio=audio_node
    reel=reel_node
    interactions=interactions_node
    cam=player.cam

func shots()->void:
    var path=OS.get_environment("NAUT_SHOTS")
    if path.is_empty():
        printerr("NAUT_SHOTS environment variable is not set; cannot save screenshots.")
        main.quit_game(1)
        return
    if FileAccess.file_exists(path):
        printerr("NAUT_SHOTS path '%s' is a regular file, not a directory; cannot save screenshots."%path)
        main.quit_game(1)
        return
    if not DirAccess.dir_exists_absolute(path):
        var dir_error=DirAccess.make_dir_recursive_absolute(path)
        if dir_error!=OK or not DirAccess.dir_exists_absolute(path):
            printerr("Cannot create NAUT_SHOTS directory '%s' (error %d)."%[path,dir_error])
            main.quit_game(1)
            return
    if not DirAccess.dir_exists_absolute(path):
        printerr("NAUT_SHOTS path '%s' is not a directory; cannot save screenshots."%path)
        main.quit_game(1)
        return
    var failures=0
    var views=[
        ["entry",Vector3(.18,1.59,2.72),Vector3(-.032,1.18,-3.05),68.],
        ["bridge",Vector3(.465,1.46,2.59),Vector3(-.456,1.336,-3.5),61.],
        ["hatch",Vector3(-.57,1.53,-.886),Vector3(.19,1.41,-3.9),63.],
        ["sonar",Vector3(.043,1.515,1.67),Vector3(-1.53,1.469,.33),57.],
        ["detail",Vector3(-.453,1.34,-1.41),Vector3(-1.543,1.568,-2.22),54.],
        ["port",Vector3(.35,1.48,-.16),Vector3(2.12,1.51,-1.29),64.],
        ["red",Vector3(.15,1.52,2.54),Vector3(-.28,1.32,-3.45),64.]]
    for a in views:
        if a[0]=="red":lighting.switch_power()
        cam.global_position=a[1]
        cam.look_at(a[2])
        cam.fov=a[3]
        for i in 34:await RenderingServer.frame_post_draw
        var save_error=get_viewport().get_texture().get_image().save_png(path+"/"+a[0]+".png")
        if save_error!=OK:
            printerr("Can't save screenshot at path: '%s/%s.png' (error %d)."%[path,a[0],save_error])
            failures+=1
        print("captured ",a[0]," ",Engine.get_frames_per_second())
    main.quit_game(failures)

func verify()->void:
    await get_tree().physics_frame
    var failures=0
    var bus_idx=AudioServer.get_bus_index("Nautilus")
    if bus_idx<0 or audio.bus!="Nautilus" or AudioServer.get_bus_send(bus_idx)!="Master":
        failures+=1
    if bus_idx>=0 and AudioServer.is_bus_mute(bus_idx):
        failures+=1
    if audio.layers_enabled or audio.stress_player!=null or audio.vent_player!=null or audio.purge_player!=null or audio.ping_player!=null or not audio._streams.is_empty():
        failures+=1
    for glow_tag in ["GlowCool","GlowGreen","GlowHot","GlowBulb"]:
        if not main.materials.glow_materials.has(glow_tag):
            failures+=1
    if lighting._diegetic_active or lighting.glow_green==null:
        failures+=1
    if main.materials.ocean_material==null or main.materials.deck_metal_materials.is_empty() or lighting.film_material==null:
        failures+=1
    else:
        var ocean_default=main.materials.ocean_material.get_shader_parameter("purge_turbulence")
        if ocean_default==null or not is_equal_approx(float(ocean_default),0.0):
            failures+=1
        var ocean_uniforms=[]
        for u in main.materials.ocean_material.shader.get_shader_uniform_list():
            ocean_uniforms.append(u.name)
        if "purge_turbulence" not in ocean_uniforms:
            failures+=1
        var deck_uniforms=[]
        for deck_mat in main.materials.deck_metal_materials:
            var deck_default=deck_mat.get_shader_parameter("deck_alarm")
            if deck_default==null or not is_equal_approx(float(deck_default),0.0):
                failures+=1
            if deck_uniforms.is_empty():
                for u in deck_mat.shader.get_shader_uniform_list():
                    deck_uniforms.append(u.name)
        if "deck_alarm" not in deck_uniforms:
            failures+=1
        var film_default=lighting.film_material.get_shader_parameter("alarm_vignette")
        if film_default==null or not is_equal_approx(float(film_default),0.0):
            failures+=1
        var film_uniforms=[]
        for u in lighting.film_material.shader.get_shader_uniform_list():
            film_uniforms.append(u.name)
        if "alarm_vignette" not in film_uniforms:
            failures+=1
    if not interactions.has_signal("interacted") or not (interactions.interactable_visuals is Dictionary) or not main.diegetic.has_signal("mission_reset"):
        failures+=1
    if main.diegetic._last_purge_turbulence!=0.0 or main.diegetic._last_deck_alarm!=0.0 or main.diegetic._last_alarm_vignette!=0.0:
        failures+=1
    for d in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
        player.pilot.position=Vector3(.0,.025,0.)
        var hit=player.pilot.move_and_collide(d*6.)
        print("check ",d," ",player.pilot.position)
        if not hit or player.pilot.position.length()<.78 or player.pilot.position.length()>3.58:
            failures+=1
    for code in [KEY_L,KEY_F,KEY_L,KEY_F]:
        var key=InputEventKey.new()
        key.keycode=code
        key.pressed=true
        main.preview=false
        main.handle_input(key)
        main.preview=true
        if (code==KEY_L and lighting.power==player.lamp.visible) or (code==KEY_F and lighting.power!=player.lamp.visible):
            pass
        else:failures+=1
    var was=cam.transform
    for keycode in [KEY_C,KEY_C,KEY_P,KEY_P,KEY_P,KEY_M,KEY_M]:
        var event=InputEventKey.new()
        event.keycode=keycode
        event.pressed=true
        main.preview=false
        main.handle_input(event)
        if reel.touring:reel.dolly(18.)
        main.preview=true
    if not lighting.power or reel.touring or player.low or audio.stream_paused or not cam.transform.is_equal_approx(was):
        failures+=1
    for action in ["move_forward","move_back","move_left","move_right","sprint","zoom","toggle_flashlight","toggle_lights","toggle_mute","toggle_perf","toggle_tour","toggle_fullscreen","release_mouse","back_or_quit","exit_tour","interact","reset_mission"]:
        if not InputMap.has_action(action) or InputMap.action_get_events(action).is_empty():
            failures+=1
    var probe=InputEventKey.new()
    probe.physical_keycode=KEY_W
    probe.keycode=KEY_W
    if not probe.is_action("move_forward"):failures+=1
    probe.physical_keycode=KEY_S
    probe.keycode=KEY_S
    if not probe.is_action("move_back"):failures+=1
    probe.physical_keycode=KEY_A
    probe.keycode=KEY_A
    if not probe.is_action("move_left"):failures+=1
    probe.physical_keycode=KEY_D
    probe.keycode=KEY_D
    if not probe.is_action("move_right"):failures+=1
    probe.physical_keycode=0
    probe.keycode=KEY_SHIFT
    if not probe.is_action("sprint"):failures+=1
    probe.keycode=KEY_E
    if not probe.is_action("interact"):failures+=1
    probe.keycode=KEY_R
    if not probe.is_action("reset_mission"):failures+=1
    var zoom_probe=InputEventMouseButton.new()
    zoom_probe.button_index=MOUSE_BUTTON_RIGHT
    if not zoom_probe.is_action("zoom"):failures+=1
    if main.hud.enabled or main.hud.visible:
        failures+=1
    press_key(KEY_C)
    if not reel.touring:failures+=1
    var w=InputEventKey.new()
    w.keycode=KEY_W
    w.physical_keycode=KEY_W
    w.pressed=true
    dispatch(w)
    if not reel.touring:failures+=1
    for code in [KEY_SHIFT,KEY_A,KEY_S,KEY_D,KEY_L,KEY_F,KEY_P,KEY_TAB]:
        press_key(code)
        if not reel.touring:failures+=1
    var power_before=lighting.power
    var lamp_before=player.lamp.visible
    press_key(KEY_L)
    press_key(KEY_F)
    if lighting.power!=power_before or player.lamp.visible!=lamp_before or not reel.touring:failures+=1
    press_key(KEY_M)
    if not audio.stream_paused or not audio.muted or not reel.touring or bus_idx<0 or not AudioServer.is_bus_mute(bus_idx):failures+=1
    press_key(KEY_M)
    if audio.stream_paused or audio.muted or not reel.touring or (bus_idx>=0 and AudioServer.is_bus_mute(bus_idx)):failures+=1
    press_key(KEY_C)
    if reel.touring:failures+=1
    press_key(KEY_C)
    if not reel.touring:failures+=1
    press_key(KEY_SPACE)
    if reel.touring:failures+=1
    press_key(KEY_C)
    if not reel.touring:failures+=1
    press_key(KEY_ESCAPE)
    if reel.touring or main._quitting:failures+=1
    if not cam.transform.is_equal_approx(was):failures+=1
    if not lighting.power or player.low or audio.stream_paused:failures+=1
    var baseline_shadow_lights=lighting.shadow_lights.size()
    if main.quality!=Quality.QUALITY_ULTRA or not lighting.env.ssr_enabled or not lighting.env.volumetric_fog_enabled or not get_viewport().use_taa or player.low:
        failures+=1
    if baseline_shadow_lights!=2 or lighting.managed_lights.size()!=32 or player.lamp not in lighting.shadow_lights:
        failures+=1
    if not shadow_state_matches(true):
        failures+=1
    press_key(KEY_P)
    if main.quality!=Quality.QUALITY_HIGH or lighting.env.ssr_enabled or not lighting.env.volumetric_fog_enabled or not get_viewport().use_taa or player.low:
        failures+=1
    if not shadow_state_matches(false) or not is_equal_approx(get_viewport().scaling_3d_scale,target_scale(Quality.CONFIG[Quality.QUALITY_HIGH].target_width)):
        failures+=1
    press_key(KEY_P)
    if main.quality!=Quality.QUALITY_LOW or lighting.env.ssr_enabled or lighting.env.volumetric_fog_enabled or get_viewport().use_taa or not player.low:
        failures+=1
    if not shadow_state_matches(false) or player.lens.dof_blur_far_enabled or not is_equal_approx(get_viewport().scaling_3d_scale,target_scale(Quality.CONFIG[Quality.QUALITY_LOW].target_width)):
        failures+=1
    press_key(KEY_P)
    if main.quality!=Quality.QUALITY_ULTRA or not lighting.env.ssr_enabled or not lighting.env.volumetric_fog_enabled or not get_viewport().use_taa or player.low or not shadow_state_matches(true):
        failures+=1
    if lighting.shadow_lights.size()!=baseline_shadow_lights:
        failures+=1
    var expected_spots={
        "ballast_log":Vector3(-1.408,1.378,-2.552),
        "intercom":Vector3(-1.406,1.398,-1.951),
        "sonar_console":Vector3(-1.48,1.56,.75),
        "sys_panel":Vector3(-1.51,1.32,-4.168),
        "valve_v03":Vector3(1.777,1.403,3.58),
        "valve_v04":Vector3(1.777,1.403,.75),
        "valve_v05":Vector3(1.777,1.403,-3.57),
        "hatch_b03":Vector3(0.,1.32,-3.839),
        "hatch_b02":Vector3(0.,1.32,3.839),
    }
    var stand_points={
        "ballast_log":Vector3(-.85,.02,-2.552),
        "intercom":Vector3(-.85,.02,-1.951),
        "sonar_console":Vector3(-.85,.02,.75),
        "sys_panel":Vector3(-.85,.02,-3.45),
        "valve_v03":Vector3(1.45,.02,3.45),
        "valve_v04":Vector3(1.45,.02,.75),
        "valve_v05":Vector3(1.45,.02,-3.30),
        "hatch_b03":Vector3(0.,.02,-3.45),
        "hatch_b02":Vector3(0.,.02,3.45),
    }
    if interactions.interactables.size()!=9:
        failures+=1
    var space=player.pilot.get_world_3d().direct_space_state
    for spot_id in expected_spots:
        if not interactions.interactables.has(spot_id):
            failures+=1
            continue
        var area=interactions.interactables[spot_id]
        if area.collision_layer!=2 or area.collision_mask!=0 or (area.collision_layer&1)!=0:
            failures+=1
        if not area.position.is_equal_approx(expected_spots[spot_id]):
            failures+=1
        var stand=stand_points[spot_id]
        var target=expected_spots[spot_id]
        var center=stand+Vector3(0.,.89,0.)
        if center.distance_to(target)>2.8:
            failures+=1
        var capsule=CapsuleShape3D.new()
        capsule.height=1.76
        capsule.radius=.255
        var shape_query=PhysicsShapeQueryParameters3D.new()
        shape_query.shape=capsule
        shape_query.transform=Transform3D(Basis(),center)
        shape_query.collision_mask=1
        shape_query.exclude=[player.pilot.get_rid()]
        if not space.intersect_shape(shape_query,1).is_empty():
            failures+=1
        player.pilot.position=stand
        player.pilot.rotation.y=0.
        player.cam.look_at(target)
        if interactions.find_target_from_camera(player.cam)!=spot_id:
            failures+=1
    if interactions._audio_enabled or interactions._audio_player!=null:
        failures+=1
    var ray_query=interactions._query
    if ray_query==null or ray_query.collision_mask!=2 or not ray_query.collide_with_areas or ray_query.collide_with_bodies:
        failures+=1
    main.mission.reset()
    main.close_briefing()
    press_key(KEY_R)
    if main.mission.stage!=MissionState.Stage.INSPECT_LOG or not is_equal_approx(main.mission.pressure,5.22):
        failures+=1
    for bad_id in ["valve_v03","valve_v04","valve_v05","sys_panel","hatch_b03"]:
        var bad_result=main.mission.interact(bad_id)
        if bad_result.ok or main.mission.stage!=MissionState.Stage.INSPECT_LOG or not is_equal_approx(main.mission.pressure,5.22):
            failures+=1
    for optional_id in ["intercom","sonar_console","hatch_b02"]:
        var optional_result=main.mission.interact(optional_id)
        if not optional_result.ok or str(optional_result.get("briefing_body","")).is_empty():
            failures+=1
        if main.mission.stage!=MissionState.Stage.INSPECT_LOG or not is_equal_approx(main.mission.pressure,5.22):
            failures+=1
    var log_result=main.mission.interact("ballast_log")
    if not log_result.ok or not main.mission.log_read or main.mission.stage!=MissionState.Stage.ISOLATE_OXYGEN:
        failures+=1
    if not str(log_result.get("briefing_body","")).contains("01:47") or not str(log_result.get("briefing_body","")).contains("0522"):
        failures+=1
    var v03_result=main.mission.interact("valve_v03")
    if not v03_result.ok or not main.mission.oxygen_isolated or main.mission.stage!=MissionState.Stage.VENT_BALLAST:
        failures+=1
    var v04_result=main.mission.interact("valve_v04")
    if not v04_result.ok or not main.mission.ballast_vented or main.mission.stage!=MissionState.Stage.PURGE_TANKS or not is_equal_approx(main.mission.pressure,4.62):
        failures+=1
    var v05_result=main.mission.interact("valve_v05")
    if not v05_result.ok or not main.mission.tanks_purged or main.mission.stage!=MissionState.Stage.RESET_SYS or not is_equal_approx(main.mission.pressure,3.68):
        failures+=1
    if not main.mission.is_safe():
        failures+=1
    var locked_hatch=main.mission.interact("hatch_b03")
    if locked_hatch.ok or main.mission.hatch_unlocked or main.mission.stage!=MissionState.Stage.RESET_SYS:
        failures+=1
    var sys_result=main.mission.interact("sys_panel")
    if not sys_result.ok or not main.mission.sys_reset or main.mission.stage!=MissionState.Stage.UNLOCK_HATCH:
        failures+=1
    var unlocked_hatch=main.mission.interact("hatch_b03")
    if not unlocked_hatch.ok or not main.mission.hatch_unlocked or main.mission.stage!=MissionState.Stage.COMPLETE or not main.mission.is_complete():
        failures+=1
    if not is_equal_approx(main.mission.pressure,3.68) or not main.mission.is_safe():
        failures+=1
    if not main.mission.interact("valve_v03").ok or main.mission.stage!=MissionState.Stage.COMPLETE:
        failures+=1
    # R is ignored when the mouse is released, when a briefing card is open, or during a tour.
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    press_key(KEY_R)
    if main.mission.stage!=MissionState.Stage.COMPLETE or not is_equal_approx(main.mission.pressure,3.68) or not main.mission.hatch_unlocked:
        failures+=1
    main.open_briefing("TEST BRIEFING","模拟简报内容")
    if not main.briefing_open:
        failures+=1
    press_key(KEY_R)
    if main.mission.stage!=MissionState.Stage.COMPLETE or not is_equal_approx(main.mission.pressure,3.68) or not main.briefing_open:
        failures+=1
    var mouse_before=Input.mouse_mode
    press_key(KEY_ESCAPE)
    if main.briefing_open or main._quitting or Input.mouse_mode!=mouse_before:
        failures+=1
    if main.mission.stage!=MissionState.Stage.COMPLETE or not is_equal_approx(main.mission.pressure,3.68):
        failures+=1
    main.open_briefing("TEST BRIEFING","模拟简报内容")
    press_key(KEY_E)
    if main.briefing_open or main._quitting:
        failures+=1
    if main.mission.stage!=MissionState.Stage.COMPLETE or not is_equal_approx(main.mission.pressure,3.68):
        failures+=1
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        press_key(KEY_R)
    else:
        main.mission.reset()
    if main.mission.stage!=MissionState.Stage.INSPECT_LOG or not is_equal_approx(main.mission.pressure,5.22):
        failures+=1
    if main.mission.log_read or main.mission.oxygen_isolated or main.mission.ballast_vented or main.mission.tanks_purged or main.mission.sys_reset or main.mission.hatch_unlocked:
        failures+=1
    if not complete_mission(main.mission):
        failures+=1
    press_key(KEY_TAB)
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        failures+=1
    press_key(KEY_R)
    if main.mission.stage!=MissionState.Stage.COMPLETE or not is_equal_approx(main.mission.pressure,3.68) or not main.mission.hatch_unlocked:
        failures+=1
    press_key(KEY_C)
    press_key(KEY_E)
    press_key(KEY_R)
    press_key(KEY_C)
    if reel.touring or main.mission.stage!=MissionState.Stage.COMPLETE or not is_equal_approx(main.mission.pressure,3.68) or main.briefing_open:
        failures+=1
    if main.hud.enabled or main.hud.visible:
        failures+=1
    if interactions._audio_player!=null and interactions._audio_player.bus!="Nautilus":
        failures+=1
    if main.materials==null or main.materials.radar_material==null:
        failures+=1
    else:
        var radar_mat=main.materials.radar_material
        var radar_phase_param=radar_mat.get_shader_parameter("radar_phase")
        var sonar_ping_param=radar_mat.get_shader_parameter("sonar_ping")
        if radar_phase_param==null or not is_equal_approx(float(radar_phase_param),-1.0):
            failures+=1
        if sonar_ping_param==null or not is_equal_approx(float(sonar_ping_param),0.0):
            failures+=1
        var radar_uniforms=[]
        for u in radar_mat.shader.get_shader_uniform_list():
            radar_uniforms.append(u.name)
        if not ("radar_phase" in radar_uniforms) or not ("sonar_ping" in radar_uniforms):
            failures+=1
    if main.diegetic==null or main.diegetic.active:
        failures+=1
    else:
        if not is_equal_approx(main.diegetic.pressure_norm_for(5.22),1.0):
            failures+=1
        var norm_462=main.diegetic.pressure_norm_for(4.62)
        if norm_462<.60 or norm_462>.62:
            failures+=1
        if not is_equal_approx(main.diegetic.pressure_norm_for(3.68),0.0):
            failures+=1
        if not is_equal_approx(main.diegetic.radar_period(),TAU/1.22):
            failures+=1
        var pings_before=main.diegetic.ping_count
        main.diegetic.radar_phase=TAU-.01
        var wrapped=main.diegetic.advance_phase(.02)
        if not wrapped or main.diegetic.ping_count!=pings_before+1 or not is_equal_approx(main.diegetic.sonar_ping,1.0):
            failures+=1
        main.diegetic.reset()
        if main.diegetic.ping_count!=0:
            failures+=1
        if absf(main.diegetic.radar_phase)>.0001 or absf(main.diegetic.sonar_ping)>.0001:
            failures+=1
        if main.materials and main.materials.radar_material:
            var reset_phase=main.materials.radar_material.get_shader_parameter("radar_phase")
            var reset_ping=main.materials.radar_material.get_shader_parameter("sonar_ping")
            if reset_phase==null or not is_equal_approx(float(reset_phase),-1.0):
                failures+=1
            if reset_ping==null or not is_equal_approx(float(reset_ping),0.0):
                failures+=1
    if not lighting.power:
        lighting.switch_power()
    var base_emergency=[]
    for emergency_light in lighting.emergency:
        base_emergency.append(emergency_light.light_energy)
    var base_lower_red=[]
    for lower_light in lighting.lower_red_lights:
        base_lower_red.append(lower_light.light_energy)
    var base_work=lighting.work_lamp.light_energy
    var base_fill=lighting.fill_light.light_energy
    var base_edge=lighting.edge_light.light_energy
    var base_green=lighting.glow_green.emission_energy_multiplier
    var base_cold=lighting.cold.emission_energy_multiplier
    lighting.set_diegetic_active(true)
    lighting.reset_diegetic()
    lighting.update_diegetic(5.22,MissionState.Stage.INSPECT_LOG,1.0,0.0,0.1)
    if not lighting._diegetic_active:
        failures+=1
    if lighting.emergency.is_empty() or lighting.emergency[0].light_energy<=base_emergency[0]:
        failures+=1
    if lighting.lower_red_lights.is_empty() or lighting.lower_red_lights[0].light_energy<=base_lower_red[0]:
        failures+=1
    if lighting.work_lamp.light_energy>=base_work:
        failures+=1
    if lighting.fill_light.light_energy>=base_fill or lighting.edge_light.light_energy>=base_edge:
        failures+=1
    if lighting.glow_green.emission_energy_multiplier>=base_green:
        failures+=1
    if lighting.cold.emission_energy_multiplier>=base_cold:
        failures+=1
    var sweep_phase_before=lighting._sweep_phase
    lighting.sweep_step(0.1)
    if not is_equal_approx(lighting._sweep_phase, sweep_phase_before + (0.65 + 0.32 * 1.0) * 0.1):
        failures+=1
    lighting.switch_power()
    if lighting.power or lighting.cold==null or lighting.cold.emission_energy_multiplier!=0.0:
        failures+=1
    for quality_check in [Quality.QUALITY_HIGH,Quality.QUALITY_LOW,Quality.QUALITY_ULTRA]:
        lighting.apply_quality(quality_check)
        if lighting.managed_lights.size()!=32 or lighting.shadow_lights.size()!=2:
            failures+=1
        if quality_check==Quality.QUALITY_ULTRA:
            if not shadow_state_matches(true):
                failures+=1
        elif not shadow_state_matches(false):
            failures+=1
    lighting.switch_power()
    if not lighting.power:
        failures+=1
    lighting.update_diegetic(5.22,MissionState.Stage.COMPLETE,0.0,0.0,0.016)
    for i in lighting.emergency.size():
        if not is_equal_approx(lighting.emergency[i].light_energy,base_emergency[i]):
            failures+=1
    for i in lighting.lower_red_lights.size():
        if not is_equal_approx(lighting.lower_red_lights[i].light_energy,base_lower_red[i]):
            failures+=1
    if not is_equal_approx(lighting.work_lamp.light_energy,base_work):
        failures+=1
    if not is_equal_approx(lighting.fill_light.light_energy,base_fill) or not is_equal_approx(lighting.edge_light.light_energy,base_edge):
        failures+=1
    if not is_equal_approx(lighting.glow_green.emission_energy_multiplier,base_green):
        failures+=1
    if not is_equal_approx(lighting.cold.emission_energy_multiplier,base_cold):
        failures+=1
    lighting.sweep_step(0.02)
    for i in lighting.sweep_lights.size():
        var sweep_q=lighting._sweep_phase+i*2.17
        var sweep_base=(5.43 if i<2 else 2.46)*(.94+.132*sin(sweep_q)+.061*sin(3.1*sweep_q))
        if not is_equal_approx(lighting.sweep_lights[i].light_energy,sweep_base):
            failures+=1
    lighting.set_diegetic_active(false)
    if lighting._diegetic_active:
        failures+=1
    if not is_equal_approx(lighting.emergency[0].light_energy,base_emergency[0]) or not is_equal_approx(lighting.lower_red_lights[0].light_energy,base_lower_red[0]):
        failures+=1
    if not is_equal_approx(lighting.work_lamp.light_energy,base_work) or not is_equal_approx(lighting.fill_light.light_energy,base_fill) or not is_equal_approx(lighting.edge_light.light_energy,base_edge):
        failures+=1
    if not is_equal_approx(lighting.glow_green.emission_energy_multiplier,base_green) or not is_equal_approx(lighting.cold.emission_energy_multiplier,base_cold):
        failures+=1
    if not lighting.power:
        failures+=1
    var ocean_mat=main.materials.ocean_material
    var film_mat=lighting.film_material
    var diegetic_node=main.diegetic
    diegetic_node.active=true
    diegetic_node.alarm_level=0.0
    diegetic_node.purge_pulse=0.0
    diegetic_node.vent_pulse=0.0
    diegetic_node._sync_effect_values()
    diegetic_node.on_mission_action("valve_v04",{"changed":true})
    if not is_equal_approx(diegetic_node.vent_pulse,.45) or not is_equal_approx(diegetic_node.purge_turbulence,.45):
        failures+=1
    if not is_equal_approx(float(ocean_mat.get_shader_parameter("purge_turbulence")),.45):
        failures+=1
    diegetic_node._process(.3)
    if not is_equal_approx(diegetic_node.vent_pulse,.2) or not is_equal_approx(diegetic_node.purge_turbulence,.2):
        failures+=1
    if not is_equal_approx(float(ocean_mat.get_shader_parameter("purge_turbulence")),.2):
        failures+=1
    diegetic_node.on_mission_action("valve_v05",{"changed":true})
    if not is_equal_approx(diegetic_node.purge_pulse,1.0) or not is_equal_approx(diegetic_node.purge_turbulence,1.0):
        failures+=1
    if not is_equal_approx(float(ocean_mat.get_shader_parameter("purge_turbulence")),1.0):
        failures+=1
    diegetic_node._process(.5)
    if not is_equal_approx(diegetic_node.purge_pulse,.75) or not is_equal_approx(diegetic_node.vent_pulse,0.0) or not is_equal_approx(diegetic_node.purge_turbulence,.75):
        failures+=1
    if not is_equal_approx(float(ocean_mat.get_shader_parameter("purge_turbulence")),.75):
        failures+=1
    diegetic_node.alarm_level=1.0
    diegetic_node._sync_effect_values()
    if not is_equal_approx(diegetic_node.deck_alarm,1.0) or not is_equal_approx(diegetic_node.alarm_vignette,1.0):
        failures+=1
    for deck_mat in main.materials.deck_metal_materials:
        if not is_equal_approx(float(deck_mat.get_shader_parameter("deck_alarm")),1.0):
            failures+=1
    if not is_equal_approx(float(film_mat.get_shader_parameter("alarm_vignette")),1.0):
        failures+=1
    diegetic_node.alarm_level=0.0
    diegetic_node.vent_pulse=0.0
    diegetic_node.purge_pulse=0.0
    diegetic_node._sync_effect_values()
    if diegetic_node.purge_turbulence!=0.0 or diegetic_node.deck_alarm!=0.0 or diegetic_node.alarm_vignette!=0.0:
        failures+=1
    if float(ocean_mat.get_shader_parameter("purge_turbulence"))!=0.0:
        failures+=1
    for deck_mat in main.materials.deck_metal_materials:
        if float(deck_mat.get_shader_parameter("deck_alarm"))!=0.0:
            failures+=1
    if float(film_mat.get_shader_parameter("alarm_vignette"))!=0.0:
        failures+=1
    diegetic_node.active=false
    diegetic_node.set_process(false)
    diegetic_node.reset()
    if diegetic_node.active:
        failures+=1
    if float(ocean_mat.get_shader_parameter("purge_turbulence"))!=0.0 or float(film_mat.get_shader_parameter("alarm_vignette"))!=0.0:
        failures+=1
    for deck_mat in main.materials.deck_metal_materials:
        if float(deck_mat.get_shader_parameter("deck_alarm"))!=0.0:
            failures+=1
    if not is_equal_approx(float(main.materials.radar_material.get_shader_parameter("radar_phase")),-1.0):
        failures+=1
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        press_key(KEY_ESCAPE)
        if Input.mouse_mode!=Input.MOUSE_MODE_VISIBLE or main._quitting:failures+=1
    else:
        press_key(KEY_TAB)
        if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:failures+=1
    print("checks failed ",failures)
    main.quit_game(failures)

func dispatch(event)->void:
    main.preview=false
    main.handle_input(event)
    main.preview=true

func press_key(code:int)->void:
    var event=InputEventKey.new()
    event.keycode=code
    event.pressed=true
    dispatch(event)

func complete_mission(mission)->bool:
    for id in ["ballast_log","valve_v03","valve_v04","valve_v05","sys_panel","hatch_b03"]:
        if not mission.interact(id).ok:return false
    return mission.stage==MissionState.Stage.COMPLETE

func shadow_state_matches(ultra:bool)->bool:
    var enabled_count=0
    for l in lighting.managed_lights:
        var should_be_lit=l in lighting.shadow_lights
        if ultra:
            if l.shadow_enabled!=should_be_lit:return false
        elif l.shadow_enabled:
            return false
        if l.shadow_enabled:
            enabled_count+=1
    if ultra:
        return enabled_count==lighting.shadow_lights.size()
    return enabled_count==0

func target_scale(target_width:int)->float:
    var win=player.get_window()
    if win==null:return 1.
    return minf(1.,float(target_width)/maxi(1,win.size.x))

func benchmark()->void:
    var times=[]
    for i in 55: await RenderingServer.frame_post_draw
    var t0=Time.get_ticks_usec()
    var last=t0
    while last-t0<6500000:
        var t=(last-t0)/6500000.0
        cam.global_position=Vector3(.18+.58*sin(TAU*t),1.59,2.72-5.*t)
        cam.look_at(Vector3(-.18-1.58*sin(2.*TAU*t),1.25,-3.1))
        await RenderingServer.frame_post_draw
        var now=Time.get_ticks_usec()
        times.append((now-last)*.001)
        last=now
    times.sort()
    print("PRESET ",Quality.NAME[main.quality])
    print("BENCH ",get_viewport().size," avgFPS ",1000000.*times.size()/(last-t0)," p95ms ",times[int(.95*times.size())]," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    main.quit_game()
