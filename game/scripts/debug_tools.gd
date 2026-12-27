extends Node

const Quality=preload("res://scripts/quality.gd")

var main
var lighting
var player
var audio
var reel
var cam:Camera3D

func setup(main_node,lighting_node,player_node,audio_node,reel_node)->void:
    main=main_node
    lighting=lighting_node
    player=player_node
    audio=audio_node
    reel=reel_node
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
    for action in ["move_forward","move_back","move_left","move_right","sprint","zoom","toggle_flashlight","toggle_lights","toggle_mute","toggle_perf","toggle_tour","toggle_fullscreen","release_mouse","back_or_quit","exit_tour"]:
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
    if not audio.stream_paused or not reel.touring:failures+=1
    press_key(KEY_M)
    if audio.stream_paused or not reel.touring:failures+=1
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
