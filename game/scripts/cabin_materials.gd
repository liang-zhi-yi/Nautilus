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

func apply(host:Node3D)->StandardMaterial3D:
    var cold:StandardMaterial3D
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
                if tag=="GlowCool":cold=a as StandardMaterial3D
            elif tag=="GaugeGlass":
                var glass=ShaderMaterial.new()
                glass.shader=GLASS_SHADER
                glass.set_shader_parameter("grime",WALL_MAPS[0])
                obj.set_surface_override_material(i,glass)
            elif tag in ["Radar","Ocean"]:
                var sm=ShaderMaterial.new()
                sm.shader=RADAR_SHADER if tag=="Radar" else OCEAN_SHADER
                sm.set_shader_parameter("grime",WALL_MAPS[0])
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
                obj.set_surface_override_material(i,sm)
    return cold
