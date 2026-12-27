extends Node

func setup(host:Node3D)->void:
    for y in [-.06,3.11]:
        block(host,Vector3(0,y,0),Vector3(5,.12,10))
    for side in [-1,1]:
        block(host,Vector3(0,1.45,side*4.086),Vector3(5,3,.6))
    block(host,Vector3(2.06,1.4,0),Vector3(.58,3,9))
    block(host,Vector3(-1.98,1.4,0),Vector3(.36,3,9))
    block(host,Vector3(-1.692,1.4,0),Vector3(1.09,3,5.91))
    block(host,Vector3(-1.04,1.85,-3.117),Vector3(.18,.37,.214))
    block(host,Vector3(1.454,.61,-3.8),Vector3(.45,1.24,.39))

func block(host:Node3D,pos:Vector3,dimensions:Vector3)->void:
    var body=StaticBody3D.new()
    var cs=CollisionShape3D.new()
    var cub=BoxShape3D.new()
    cub.size=dimensions
    cs.shape=cub
    body.position=pos
    body.add_child(cs)
    host.add_child(body)
