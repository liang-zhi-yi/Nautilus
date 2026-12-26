extends Node

const FILM_SHADER=preload("res://film.gdshader")
const Quality=preload("res://scripts/quality.gd")

var env:=Environment.new()
var lens:=CameraAttributesPractical.new()
var lights:Array[OmniLight3D]=[]
var emergency:Array[OmniLight3D]=[]
var sweep_lights:Array[SpotLight3D]=[]
var managed_lights:Array[Light3D]=[]
var shadow_lights:Array[Light3D]=[]
var work_lamp:OmniLight3D
var power:=true
var cold:StandardMaterial3D
var scene_clock:=0.0
var preset:=Quality.QUALITY_ULTRA

func setup(host:Node3D,cold_material:StandardMaterial3D)->void:
    cold=cold_material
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
    lens.dof_blur_amount=.027
    lens.dof_blur_far_distance=2.8
    lens.dof_blur_far_transition=4.5
    for z in [3.5,.52,-2.45]:
        lights.append(globe(host,Vector3(0,2.57,z),"b4d5dc",.89 if z>0. else 1.36,4.2,z<0.))
    for z in [-3.11,0,3.11]:
        for x in [-1.31,1.31]:
            emergency.append(globe(host,Vector3(x,2.13,z),"ff5521",.38,1.53))
            globe(host,Vector3(x,.21,z),"ff591c",.245,1.48)
    for z in [-.746,-2.235,2.23]:
        var rim=globe(host,Vector3(1.64,1.66,z),"51cddd",.86,2.17)
        rim.light_specular=.013
        var ray=SpotLight3D.new()
        host.add_child(ray)
        managed_lights.append(ray)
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
        globe(host,Vector3(.0,2.42,z),"ffb975",.73,2.47)
    globe(host,Vector3(-1.15,1.59,.75),"2fffb8",.11,1.02)
    work_lamp=globe(host,Vector3(-1.011,1.868,-3.054),"ffb467",.92,2.93,false)
    work_lamp.light_specular=.33
    work_lamp.light_volumetric_fog_energy=1.13
    for z in [-2.24,.75]:
        globe(host,Vector3(-1.269,2.085,z),"ffe4aa",.244,.97)
    var fx=ColorRect.new()
    fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fx.mouse_filter=Control.MOUSE_FILTER_IGNORE
    var layer=ShaderMaterial.new()
    layer.shader=FILM_SHADER
    fx.material=layer
    host.add_child(fx)
    var probe=ReflectionProbe.new()
    for z in [-3.1,3.1]:
        var a=globe(host,Vector3(1.01,.49,z),"ff622a",.41,2.28)
        a.light_specular=.29
    var fill=globe(host,Vector3(-.16,1.1,-2.7),"94b2bd",.52,2.92)
    fill.light_specular=.085
    var edge=globe(host,Vector3(.85,1.99,-1.05),"81d5ee",.79,3.48)
    edge.light_specular=.68
    lights.append(fill)
    lights.append(edge)
    probe.size=Vector3(4.65,3.32,9.1)
    probe.position=Vector3(0,1.5,0)
    probe.box_projection=true
    probe.interior=true
    probe.intensity=1.24
    host.add_child(probe)
    for l in managed_lights:
        if l.shadow_enabled:
            shadow_lights.append(l)

func globe(host:Node3D,pos:Vector3,col:String,energy:float,dist:float,shadow:=false)->OmniLight3D:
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
    host.add_child(a)
    managed_lights.append(a)
    return a

func register_light(light:Light3D)->void:
    if light==null:return
    if light not in managed_lights:managed_lights.append(light)
    if light.shadow_enabled and light not in shadow_lights:shadow_lights.append(light)

func apply_quality(quality:int)->void:
    preset=quality
    var cfg=Quality.CONFIG[quality]
    env.ssr_enabled=cfg.ssr
    env.volumetric_fog_enabled=cfg.volumetric_fog
    for l in managed_lights:
        l.shadow_enabled=cfg.shadows and l in shadow_lights

func switch_power()->void:
    power=not power
    for a in lights:a.visible=power
    for a in emergency:a.light_energy=.38 if power else 1.22
    if cold:
        cold.emission_energy_multiplier=3.85 if power else 0
        cold.albedo_color=Color("c4e7ef") if power else Color("28313a")
    env.ambient_light_energy=.079 if power else .054

func sweep_step(dt:float)->void:
    scene_clock+=dt
    for i in sweep_lights.size():
        var q=scene_clock*.65+i*2.17
        sweep_lights[i].light_energy=(5.43 if i<2 else 2.46)*(.94+.132*sin(q)+.061*sin(3.1*q))
