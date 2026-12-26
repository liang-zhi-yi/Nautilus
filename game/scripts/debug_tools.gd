extends Node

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
    var dir_error=DirAccess.make_dir_recursive_absolute(path)
    if dir_error!=OK or not DirAccess.dir_exists_absolute(path):
        printerr("Cannot create NAUT_SHOTS directory '%s' (error %d)."%[path,dir_error])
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
    for keycode in [KEY_C,KEY_C,KEY_P,KEY_P,KEY_M,KEY_M]:
        var event=InputEventKey.new()
        event.keycode=keycode
        event.pressed=true
        main.preview=false
        main.handle_input(event)
        if reel.touring:reel.dolly(18.)
        main.preview=true
    if not lighting.power or reel.touring or player.low or audio.stream_paused or not cam.transform.is_equal_approx(was):
        failures+=1
    print("checks failed ",failures)
    main.quit_game(failures)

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
    print("BENCH ",get_viewport().size," avgFPS ",1000000.*times.size()/(last-t0)," p95ms ",times[int(.95*times.size())]," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
    main.quit_game()
