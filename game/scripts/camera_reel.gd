extends Node

var main
var cam:Camera3D
var lens:CameraAttributesPractical
var lighting
var player
var record:=false
var touring:=false
var tour_time:=0.0
var saved_cam:Transform3D
var saved_power:=true
var saved_flash:=false

func setup(main_node,camera:Camera3D,camera_lens:CameraAttributesPractical,lighting_node,player_node,record_enabled:bool)->void:
    main=main_node
    cam=camera
    lens=camera_lens
    lighting=lighting_node
    player=player_node
    record=record_enabled

func start()->void:
    saved_power=lighting.power
    saved_flash=player.lamp.visible
    player.lamp.visible=false
    saved_cam=cam.transform
    tour_time=0.
    touring=true
    if not lighting.power:lighting.switch_power()
    dolly(0.)

func end()->void:
    touring=false
    cam.transform=saved_cam
    cam.fov=61.
    player.lamp.visible=saved_flash
    if lighting.power!=saved_power:lighting.switch_power()
    lens.dof_blur_far_enabled=false
    lens.dof_blur_far_distance=2.8
    lens.dof_blur_amount=.027
    lens.dof_blur_far_transition=4.5
    if record:main.quit_game()

func step(dt:float)->void:
    if not touring:return
    tour_time+=dt
    if tour_time>=20.0:
        end()
    else:dolly(tour_time)

func compose(t:float,a:Vector3,b:Vector3,c:Vector3,d:Vector3,f:float,far_distance:float)->void:
    var u=t*.62+smoothstep(0.,1.,t)*.38
    cam.global_position=a.lerp(b,u)
    cam.look_at(c.lerp(d,u))
    cam.fov=f
    lens.dof_blur_far_enabled=far_distance>0. and not player.low
    lens.dof_blur_far_distance=maxf(.7,far_distance)
    lens.dof_blur_far_transition=1.7
    lens.dof_blur_amount=.056

func dolly(t:float)->void:
    if t<5.:
        compose(t/5.,Vector3(.48,1.37,3.46),Vector3(.13,1.52,1.57),Vector3(-.46,1.35,-3.64),Vector3(-.07,1.45,-3.58),57.,0.)
    elif t<8.9:
        compose((t-5.)/3.9,Vector3(-.66,1.43,1.32),Vector3(-.434,1.76,.78),Vector3(-1.41,1.578,.78),Vector3(-1.52,1.52,.122),48.,1.32)
    elif t<12.6:
        compose((t-8.9)/3.7,Vector3(.73,1.38,.03),Vector3(1.01,1.624,-1.1),Vector3(2.14,1.58,-1.128),Vector3(2.,1.55,-2.11),56.,0.)
    elif t<16.2:
        compose((t-12.6)/3.6,Vector3(-.547,1.453,-1.34),Vector3(-.211,1.541,-1.911),Vector3(-1.53,1.697,-2.074),Vector3(-1.02,1.664,-3.278),49.,1.5)
    else:
        if t>17.39 and lighting.power:lighting.switch_power()
        compose((t-16.2)/3.8,Vector3(-.51,1.54,-.795),Vector3(-.031,1.34,-2.235),Vector3(.148,1.399,-3.94),Vector3(0.,1.397,-3.95),60.,0.)
