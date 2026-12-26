extends Node

var pilot:=CharacterBody3D.new()
var cam:=Camera3D.new()
var lamp:=SpotLight3D.new()
var low:=false
var step:=0.0
var pitch:=-0.072
var yaw:=.15
var env:Environment
var lens:CameraAttributesPractical

func setup(host:Node3D,environment:Environment,camera_lens:CameraAttributesPractical)->void:
    env=environment
    lens=camera_lens
    var cs=CollisionShape3D.new()
    var cap=CapsuleShape3D.new()
    cap.height=1.76
    cap.radius=.255
    cs.shape=cap
    cs.position.y=.89
    pilot.add_child(cs)
    host.add_child(pilot)
    pilot.position=Vector3(.465,.02,2.59)
    pilot.rotation.y=yaw
    pilot.add_child(cam)
    cam.position.y=1.59
    cam.fov=61
    cam.near=.035
    cam.rotation.x=pitch
    cam.attributes=lens
    cam.environment=env
    cam.add_child(lamp)
    lamp.spot_range=8.1
    lamp.spot_angle=26
    lamp.spot_angle_attenuation=2.1
    lamp.light_energy=5.1
    lamp.light_color=Color("fff4df")
    lamp.shadow_enabled=true
    lamp.position=Vector3(.1,-.16,-.1)
    lamp.visible=false
    var win=get_window()
    if win:
        win.size_changed.connect(apply_resolution)
    else:
        push_warning("Window unavailable; resolution scaling will not track window changes.")

func look(relative:Vector2)->void:
    pitch=clampf(pitch-relative.y*.00165,-1.47,1.47)
    yaw-=relative.x*.00165
    pilot.rotation.y=yaw
    cam.rotation.x=pitch

func physics_step(dt:float)->void:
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

func set_low(value:bool)->void:
    low=value
    if env:
        env.ssr_enabled=not low
        env.volumetric_fog_enabled=not low
    apply_resolution()

func apply_resolution()->void:
    var win=get_window()
    if win==null:return
    get_viewport().scaling_3d_scale=minf(1.,(1280. if low else 1600.)/maxi(1,win.size.x))
