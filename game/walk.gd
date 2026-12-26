extends Node3D
var pilot:=CharacterBody3D.new()
var cam:=Camera3D.new()
var lamp:=SpotLight3D.new()
var lights:Array[OmniLight3D]=[]
var power:=true
var emergency:Array[OmniLight3D]=[]
var work_lamp:OmniLight3D
var elapsed:=0.0
var touring:=false
var tour_time:=0.0
var saved_cam:Transform3D
var saved_power:=true
var saved_flash:=false
var record:=OS.get_cmdline_user_args().has("reel")
var sound:=AudioStreamPlayer.new()
var fx:ColorRect
var sweep_lights:Array[SpotLight3D]=[]
var low:=false
var scene_clock:=0.0
var lens:=CameraAttributesPractical.new()
var preview:bool=OS.get_cmdline_user_args().has("shots")
var step:=0.0
var pitch:=-0.072
var yaw:=.15
var cold:StandardMaterial3D
var floor_maps=[preload("res://metal_plate_Diffuse.jpg"),preload("res://metal_plate_nor_gl.jpg"),preload("res://metal_plate_Rough.jpg")]
var wall_maps=[preload("res://metal_plate_02_Diffuse.jpg"),preload("res://metal_plate_02_nor_gl.jpg"),preload("res://metal_plate_02_Rough.jpg")]
var env:=Environment.new()
func _ready():
    var model=preload("res://cabin.glb").instantiate()
    add_child(model)
    for obj in model.get_children():
        if not obj is MeshInstance3D: continue
        for i in obj.mesh.get_surface_count():
            var a=obj.mesh.surface_get_material(i)
            var tag=a.resource_name
            if tag.is_empty():tag=obj.name
            if tag.begins_with("Glow"):
                var glow={"GlowCool":["c4e7ef",3.85],"GlowGreen":["7dffd0",1.85],"GlowHot":["ff5619",3.12],"GlowBulb":["ffb364",6.25]}[tag]
                a.emission_enabled=true
                a.emission=Color(glow[0])
                a.emission_energy_multiplier=glow[1]
                if tag=="GlowCool":cold=a
            elif tag=="GaugeGlass":
                var glass=ShaderMaterial.new()
                glass.shader=preload("res://glass.gdshader")
                glass.set_shader_parameter("grime",wall_maps[0])
                obj.set_surface_override_material(i,glass)
            elif tag in ["Radar","Ocean"]:
                var sm=ShaderMaterial.new()
                sm.shader=preload("res://radar.gdshader") if tag=="Radar" else preload("res://ocean.gdshader")
                sm.set_shader_parameter("grime",wall_maps[0])
                obj.set_surface_override_material(i,sm)
            elif obj.name!="Markings" and tag not in ["Gasket","Stencil","Paper","Cord"]:
                var sm=ShaderMaterial.new()
                sm.shader=preload("res://metal.gdshader")
                var deck=tag=="Diamond"
                var maps=floor_maps if deck else wall_maps
                sm.set_shader_parameter("sheet",maps[0])
                sm.set_shader_parameter("bump",maps[1])
                sm.set_shader_parameter("rough",maps[2])
                sm.set_shader_parameter("m",a.metallic)
                sm.set_shader_parameter("r",a.roughness)
                sm.set_shader_parameter("tint",a.albedo_color)
                sm.set_shader_parameter("deck",deck)
                sm.set_shader_parameter("stripe",tag=="Stripe")
                sm.set_shader_parameter("grime",wall_maps[0])
                obj.set_surface_override_material(i,sm)
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("18212c")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("a6bac1")
    env.ambient_light_energy=.079
    env.tonemap_mode=Environment.TONE_MAPPER_AGX
    env.tonemap_exposure=1.21
    env.ssao_enabled=true
    env.ssao_radius=.37
    env.ssao_intensity=3.9
    env.ssil_enabled=false
    env.ssr_enabled=true
    env.ssr_max_steps=52
    env.ssr_depth_tolerance=.15
    env.glow_enabled=true
    env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
    env.glow_intensity=.45
    env.fog_enabled=true
    env.fog_light_color=Color("478495")
    env.fog_light_energy=.44
    env.fog_density=.009
    env.adjustment_enabled=true
    env.adjustment_saturation=.88
    env.adjustment_contrast=1.023
    env.volumetric_fog_enabled=true
    env.volumetric_fog_density=.018
    env.volumetric_fog_albedo=Color("b1c7d1")
    env.volumetric_fog_anisotropy=.24
    env.volumetric_fog_length=9.
    env.volumetric_fog_detail_spread=1.1
    env.volumetric_fog_ambient_inject=.06
    cam.attributes=lens
    lens.dof_blur_amount=.027
    lens.dof_blur_far_distance=2.8
    lens.dof_blur_far_transition=4.5
    cam.environment=env
    for z in [3.5,.52,-2.45]:
        lights.append(globe(Vector3(0,2.57,z),"b4d5dc",.89 if z>0. else 1.36,4.2,z<0.))
    for z in [-3.11,0,3.11]:
        for x in [-1.31,1.31]:
            emergency.append(globe(Vector3(x,2.13,z),"ff5521",.38,1.53))
            globe(Vector3(x,.21,z),"ff591c",.245,1.48)
    for z in [-.746,-2.235,2.23]:
        var rim=globe(Vector3(1.64,1.66,z),"51cddd",.86,2.17)
        rim.light_specular=.013
        var ray=SpotLight3D.new()
        add_child(ray)
        ray.position=Vector3(2.02,1.81,z)
        ray.look_at(Vector3(-1.,-.59,z-.54))
        ray.light_color=Color("75d9ec")
        ray.spot_range=4.15
        ray.spot_angle=21.
        ray.spot_angle_attenuation=.54
        ray.light_energy=5.65 if z<0 else 2.4
        ray.light_volumetric_fog_energy=3.15
        ray.light_specular=.34
        sweep_lights.append(ray)
    for z in [-3.62,3.62]:
        globe(Vector3(.0,2.42,z),"ffb975",.73,2.47)
    globe(Vector3(-1.15,1.59,.75),"2fffb8",.11,1.02)
    work_lamp=globe(Vector3(-1.011,1.868,-3.054),"ffb467",.92,2.93,false)
    work_lamp.light_specular=.33
    work_lamp.light_volumetric_fog_energy=1.13
    for z in [-2.24,.75]:
        globe(Vector3(-1.269,2.085,z),"ffe4aa",.244,.97)
    fx=ColorRect.new()
    fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var layer=ShaderMaterial.new()
    layer.shader=preload("res://film.gdshader")
    fx.material=layer
    add_child(fx)
    var probe=ReflectionProbe.new()
    for z in [-3.1,3.1]:
        var a=globe(Vector3(1.01,.49,z),"ff622a",.41,2.28)
        a.light_specular=.29
    var fill=globe(Vector3(-.16,1.1,-2.7),"94b2bd",.52,2.92)
    fill.light_specular=.085
    var edge=globe(Vector3(.85,1.99,-1.05),"81d5ee",.79,3.48)
    edge.light_specular=.68
    lights.append(fill)
    lights.append(edge)
    probe.size=Vector3(4.65,3.32,9.1)
    probe.position=Vector3(0,1.5,0)
    probe.box_projection=true
    probe.interior=true
    probe.intensity=1.24
    add_child(probe)
    for y in [-.06,3.11]:
        block(Vector3(0,y,0),Vector3(5,.12,10))
    for side in [-1,1]:
        block(Vector3(0,1.45,side*4.086),Vector3(5,3,.6))
    block(Vector3(2.06,1.4,0),Vector3(.58,3,9))
    block(Vector3(-1.98,1.4,0),Vector3(.36,3,9))
    block(Vector3(-1.692,1.4,0),Vector3(1.09,3,5.91))
    var cs=CollisionShape3D.new()
    var cap=CapsuleShape3D.new()
    cap.height=1.76
    cap.radius=.255
    cs.shape=cap
    cs.position.y=.89
    pilot.add_child(cs)
    add_child(pilot)
    pilot.position=Vector3(.465,.02,2.59)
    pilot.rotation.y=yaw
    pilot.add_child(cam)
    block(Vector3(-1.04,1.85,-3.117),Vector3(.18,.37,.214))
    block(Vector3(1.454,.61,-3.8),Vector3(.45,1.24,.39))
    cam.position.y=1.59
    cam.fov=61
    cam.near=.035
    cam.rotation.x=pitch
    cam.add_child(lamp)
    lamp.spot_range=8.1
    lamp.spot_angle=26
    lamp.spot_angle_attenuation=2.1
    lamp.light_energy=5.1
    lamp.light_color=Color("fff4df")
    lamp.shadow_enabled=true
    lamp.position=Vector3(.1,-.16,-.1)
    lamp.visible=false
    get_window().size_changed.connect(apply_resolution)
    add_child(sound)
    var bed:AudioStreamOggVorbis=preload("res://hull.ogg")
    bed.loop=true
    sound.stream=bed
    sound.volume_db=-44.
    sound.play()
    create_tween().tween_property(sound,"volume_db",-2.5,.9)
    if record:
        preview=true
        start_reel()
    elif OS.get_cmdline_user_args().has("check"):
        preview=true
        verify()
    elif OS.get_cmdline_user_args().has("bench") or OS.get_cmdline_user_args().has("lowbench"):
        if OS.get_cmdline_user_args().has("lowbench"):
            low=true
            env.ssr_enabled=false
            env.volumetric_fog_enabled=false
            apply_resolution()
        preview=true
        benchmark()
    elif preview: shots()
    else: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func globe(pos:Vector3,col:String,energy:float,dist:float,shadow:=false)->OmniLight3D:
    var a=OmniLight3D.new()
    a.position=pos
    a.light_color=Color(col)
    a.light_energy=energy
    a.omni_range=dist
    a.shadow_enabled=shadow
    a.shadow_bias=.035
    a.shadow_normal_bias=.3
    a.light_size=.037 if shadow else .073
    a.light_volumetric_fog_energy=.32
    a.light_specular=.75 if shadow else .215
    add_child(a)
    return a

func block(pos:Vector3,dimensions:Vector3):
    var body=StaticBody3D.new()
    var cs=CollisionShape3D.new()
    var cub=BoxShape3D.new()
    cub.size=dimensions
    cs.shape=cub
    body.position=pos
    body.add_child(cs)
    add_child(body)

func switch():
    power=not power
    for a in lights:a.visible=power
    for a in emergency:a.light_energy=.38 if power else 1.22
    if cold:cold.emission_energy_multiplier=3.85 if power else 0
    if cold:cold.albedo_color=Color("c4e7ef") if power else Color("28313a")
    env.ambient_light_energy=.079 if power else .054

func _unhandled_input(e):
    if preview:return
    if e is InputEventKey and e.pressed and not e.echo:
        if e.keycode==KEY_M:
            sound.stream_paused=not sound.stream_paused
            return
        if touring:
            end_reel()
            return
        if e.keycode==KEY_C:
            start_reel()
            return
        if e.keycode==KEY_P:
            low=not low
            env.ssr_enabled=not low
            env.volumetric_fog_enabled=not low
            apply_resolution()
            return
        match e.keycode:
            KEY_ESCAPE:get_tree().quit()
            KEY_F:lamp.visible=not lamp.visible
            KEY_L:switch()
            KEY_F11:
                var win=get_window()
                win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
                apply_resolution.call_deferred()
            KEY_TAB:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if touring:return
    if e is InputEventMouseButton and e.pressed:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        pitch=clampf(pitch-e.screen_relative.y*.00165,-1.47,1.47)
        yaw-=e.screen_relative.x*.00165
        pilot.rotation.y=yaw
        cam.rotation.x=pitch

func _physics_process(dt):
    if preview or touring:return
    var d=Vector3.ZERO
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        d=Vector3(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),0,int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).normalized()
    var speed=1.64 if not Input.is_key_pressed(KEY_SHIFT) else 2.77
    pilot.velocity=pilot.velocity.move_toward(pilot.basis*d*speed,dt*12.)
    pilot.velocity.y=-.55
    pilot.move_and_slide()
    var move=pilot.get_real_velocity().length()
    step+=move*dt*4.9
    cam.position.y=lerpf(cam.position.y,1.59+sin(step)*.012*minf(move,1.),dt*10.)
    lens.dof_blur_far_enabled=Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not low
    cam.fov=lerpf(cam.fov,40. if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 61.,dt*9.)
func shots():
    var path=OS.get_environment("NAUT_SHOTS")
    var views=[
        ["entry",Vector3(.18,1.59,2.72),Vector3(-.032,1.18,-3.05),68.],
        ["bridge",Vector3(.465,1.46,2.59),Vector3(-.456,1.336,-3.5),61.],
        ["hatch",Vector3(-.57,1.53,-.886),Vector3(.19,1.41,-3.9),63.],
        ["sonar",Vector3(.043,1.515,1.67),Vector3(-1.53,1.469,.33),57.],
        ["detail",Vector3(-.453,1.34,-1.41),Vector3(-1.543,1.568,-2.22),54.],
        ["port",Vector3(.35,1.48,-.16),Vector3(2.12,1.51,-1.29),64.],
        ["red",Vector3(.15,1.52,2.54),Vector3(-.28,1.32,-3.45),64.]]
    for a in views:
        if a[0]=="red":switch()
        cam.global_position=a[1]
        cam.look_at(a[2])
        cam.fov=a[3]
        for i in 34:await RenderingServer.frame_post_draw
        get_viewport().get_texture().get_image().save_png(path+"/"+a[0]+".png")
        print("captured ",a[0]," ",Engine.get_frames_per_second())
    get_tree().quit()



func verify():
    await get_tree().physics_frame
    var failures=0
    for d in [Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT,Vector3.LEFT]:
        pilot.position=Vector3(.0,.025,0.)
        var hit=pilot.move_and_collide(d*6.)
        print("check ",d," ",pilot.position)
        if not hit or pilot.position.length()<.78 or pilot.position.length()>3.58:
            failures+=1
    for code in [KEY_L,KEY_F,KEY_L,KEY_F]:
        var key=InputEventKey.new()
        key.keycode=code
        key.pressed=true
        preview=false
        _unhandled_input(key)
        preview=true
        if (code==KEY_L and power==lamp.visible) or (code==KEY_F and power!=lamp.visible):
            pass
        else:failures+=1
    var was=cam.transform
    for keycode in [KEY_C,KEY_C,KEY_P,KEY_P,KEY_M,KEY_M]:
        var event=InputEventKey.new()
        event.keycode=keycode
        event.pressed=true
        preview=false
        _unhandled_input(event)
        if touring:dolly(18.)
        preview=true
    if not power or touring or low or sound.stream_paused or not cam.transform.is_equal_approx(was):
        failures+=1
    print("checks failed ",failures)
    get_tree().quit(failures)


func benchmark():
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
    get_tree().quit()





func apply_resolution():
    get_viewport().scaling_3d_scale=minf(1.,(1280. if low else 1600.)/maxi(1,get_window().size.x))

func start_reel():
    saved_power=power
    saved_flash=lamp.visible
    lamp.visible=false
    saved_cam=cam.transform
    tour_time=0.
    touring=true
    if not power:switch()
    dolly(0.)

func end_reel():
    touring=false
    cam.transform=saved_cam
    cam.fov=61.
    lamp.visible=saved_flash
    if power!=saved_power:switch()
    lens.dof_blur_far_enabled=false
    lens.dof_blur_far_distance=2.8
    lens.dof_blur_amount=.027
    lens.dof_blur_far_transition=4.5
    if record:get_tree().quit()

func _process(dt:float):
    scene_clock+=dt
    for i in sweep_lights.size():
        var q=scene_clock*.65+i*2.17
        sweep_lights[i].light_energy=(5.43 if i<2 else 2.46)*(.94+.132*sin(q)+.061*sin(3.1*q))
    if touring:
        tour_time+=dt
        if tour_time>=20.0:
            end_reel()
        else:dolly(tour_time)

func compose(t:float,a:Vector3,b:Vector3,c:Vector3,d:Vector3,f:float,far_distance:float):
    var u=t*.62+smoothstep(0.,1.,t)*.38
    cam.global_position=a.lerp(b,u)
    cam.look_at(c.lerp(d,u))
    cam.fov=f
    lens.dof_blur_far_enabled=far_distance>0. and not low
    lens.dof_blur_far_distance=maxf(.7,far_distance)
    lens.dof_blur_far_transition=1.7
    lens.dof_blur_amount=.056

func dolly(t:float):
    if t<5.:
        compose(t/5.,Vector3(.48,1.37,3.46),Vector3(.13,1.52,1.57),Vector3(-.46,1.35,-3.64),Vector3(-.07,1.45,-3.58),57.,0.)
    elif t<8.9:
        compose((t-5.)/3.9,Vector3(-.66,1.43,1.32),Vector3(-.434,1.76,.78),Vector3(-1.41,1.578,.78),Vector3(-1.52,1.52,.122),48.,1.32)
    elif t<12.6:
        compose((t-8.9)/3.7,Vector3(.73,1.38,.03),Vector3(1.01,1.624,-1.1),Vector3(2.14,1.58,-1.128),Vector3(2.,1.55,-2.11),56.,0.)
    elif t<16.2:
        compose((t-12.6)/3.6,Vector3(-.547,1.453,-1.34),Vector3(-.211,1.541,-1.911),Vector3(-1.53,1.697,-2.074),Vector3(-1.02,1.664,-3.278),49.,1.5)
    else:
        if t>17.39 and power:switch()
        compose((t-16.2)/3.8,Vector3(-.51,1.54,-.795),Vector3(-.031,1.34,-2.235),Vector3(.148,1.399,-3.94),Vector3(0.,1.397,-3.95),60.,0.)


