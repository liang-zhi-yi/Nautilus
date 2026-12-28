extends Node

const CABIN_SCENE=preload("res://cabin.glb")
const METAL_SHADER=preload("res://metal.gdshader")
const GLASS_SHADER=preload("res://glass.gdshader")
const RADAR_SHADER=preload("res://radar.gdshader")
const OCEAN_SHADER=preload("res://ocean.gdshader")
const FLOOR_MAPS=[preload("res://metal_plate_Diffuse.jpg"),preload("res://metal_plate_nor_gl.jpg"),preload("res://metal_plate_Rough.jpg")]
const WALL_MAPS=[preload("res://metal_plate_02_Diffuse.jpg"),preload("res://metal_plate_02_nor_gl.jpg"),preload("res://metal_plate_02_Rough.jpg")]
const GLOW_SETTINGS={
    "GlowCool":["c4e7ef",3.85],
    "GlowGreen":["7dffd0",1.85],
    "GlowHot":["ff5619",3.12],
    "GlowBulb":["ffb364",6.25],
}
const METAL_SKIP_TAGS=["Gasket","Stencil","Paper","Cord"]
# Model-derived anchors from cabin.glb porthole/radar geometry; the matching
# shader uniform defaults mirror these values, so update both if the model moves.
const OCEAN_PORTHOLE_Z_FRONT:=2.23
const OCEAN_PORTHOLE_Z_MID:=-.746
const OCEAN_PORTHOLE_Z_AFT:=-2.235
const OCEAN_PORTHOLE_THRESHOLD_FRONT:=0.0
const OCEAN_PORTHOLE_THRESHOLD_AFT:=-1.48
const OCEAN_PORTHOLE_CENTER_Y:=1.565
const OCEAN_PORTHOLE_RADIUS:=.453
const RADAR_CENTER:=Vector2(-.75,1.61)
const RADAR_RADIUS:=.363
const METAL_REFLECT_Z0:=.746
const METAL_REFLECT_Z1:=2.235
const METAL_REFLECT_X:=.72
var radar_material:ShaderMaterial
var glow_materials:Dictionary={}
var ocean_material:ShaderMaterial
var metal_materials:Array[ShaderMaterial]=[]
var deck_metal_materials:Array[ShaderMaterial]=[]

func apply(host:Node3D)->StandardMaterial3D:
    var cold:StandardMaterial3D
    glow_materials.clear()
    ocean_material=null
    metal_materials.clear()
    deck_metal_materials.clear()
    var model=CABIN_SCENE.instantiate()
    host.add_child(model)
    for obj in model.get_children():
        if not obj is MeshInstance3D: continue
        if obj.mesh==null:
            push_warning("Cabin mesh '%s' has no mesh; skipping material overrides."%obj.name)
            continue
        for i in obj.mesh.get_surface_count():
            var a=obj.mesh.surface_get_material(i)
            if a==null:
                push_warning("Cabin surface %d of '%s' has no material; skipping override."%[i,obj.name])
                continue
            var tag=a.resource_name
            if tag.is_empty():tag=obj.name
            if tag.begins_with("Glow"):
                var glow=GLOW_SETTINGS.get(tag)
                if glow==null:
                    push_warning("Unknown glow material '%s' on '%s'; keeping original material."%[tag,obj.name])
                    continue
                a.emission_enabled=true
                a.emission=Color(glow[0])
                a.emission_energy_multiplier=glow[1]
                glow_materials[tag]=a
                if tag=="GlowCool":cold=a as StandardMaterial3D
            elif tag=="GaugeGlass":
                var glass=ShaderMaterial.new()
                glass.shader=GLASS_SHADER
                glass.set_shader_parameter("grime",WALL_MAPS[0])
                obj.set_surface_override_material(i,glass)
            elif tag=="Radar":
                var sm=ShaderMaterial.new()
                sm.shader=RADAR_SHADER
                sm.set_shader_parameter("radar_center",RADAR_CENTER)
                sm.set_shader_parameter("radar_radius",RADAR_RADIUS)
                radar_material=sm
                obj.set_surface_override_material(i,sm)
            elif tag=="Ocean":
                var sm=ShaderMaterial.new()
                sm.shader=OCEAN_SHADER
                sm.set_shader_parameter("grime",WALL_MAPS[0])
                sm.set_shader_parameter("porthole_z_front",OCEAN_PORTHOLE_Z_FRONT)
                sm.set_shader_parameter("porthole_z_mid",OCEAN_PORTHOLE_Z_MID)
                sm.set_shader_parameter("porthole_z_aft",OCEAN_PORTHOLE_Z_AFT)
                sm.set_shader_parameter("porthole_threshold_front",OCEAN_PORTHOLE_THRESHOLD_FRONT)
                sm.set_shader_parameter("porthole_threshold_aft",OCEAN_PORTHOLE_THRESHOLD_AFT)
                sm.set_shader_parameter("porthole_center_y",OCEAN_PORTHOLE_CENTER_Y)
                sm.set_shader_parameter("porthole_radius",OCEAN_PORTHOLE_RADIUS)
                sm.set_shader_parameter("purge_turbulence",0.0)
                ocean_material=sm
                obj.set_surface_override_material(i,sm)
            elif obj.name!="Markings" and tag not in METAL_SKIP_TAGS:
                var sm=ShaderMaterial.new()
                sm.shader=METAL_SHADER
                var deck=tag=="Diamond"
                var maps=FLOOR_MAPS if deck else WALL_MAPS
                sm.set_shader_parameter("sheet",maps[0])
                sm.set_shader_parameter("bump",maps[1])
                sm.set_shader_parameter("rough",maps[2])
                sm.set_shader_parameter("m",a.metallic)
                sm.set_shader_parameter("r",a.roughness)
                sm.set_shader_parameter("tint",a.albedo_color)
                sm.set_shader_parameter("deck",deck)
                sm.set_shader_parameter("stripe",tag=="Stripe")
                sm.set_shader_parameter("grime",WALL_MAPS[0])
                sm.set_shader_parameter("porthole_reflect_z0",METAL_REFLECT_Z0)
                sm.set_shader_parameter("porthole_reflect_z1",METAL_REFLECT_Z1)
                sm.set_shader_parameter("porthole_reflect_x",METAL_REFLECT_X)
                if deck or tag=="Stripe":
                    sm.set_shader_parameter("deck_alarm",0.0)
                    deck_metal_materials.append(sm)
                metal_materials.append(sm)
                obj.set_surface_override_material(i,sm)
    return cold
