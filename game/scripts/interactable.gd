extends Area3D

var interact_id:=""
var display_name:=""
var radius:=.38

func setup(id:String,title:String,radius_value:float)->void:
    interact_id=id
    display_name=title
    radius=radius_value
    collision_layer=2
    collision_mask=0
    monitoring=false
    monitorable=true
    var shape=SphereShape3D.new()
    shape.radius=radius
    var cs=CollisionShape3D.new()
    cs.shape=shape
    add_child(cs)
