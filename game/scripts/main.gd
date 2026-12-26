extends Node3D

@onready var materials=$Materials
@onready var lighting=$Lighting
@onready var collisions=$Collisions
@onready var player=$Player
@onready var reel=$Reel
@onready var audio=$Audio
@onready var debug_tools=$Debug

var preview:=OS.get_cmdline_user_args().has("shots")
var record:=OS.get_cmdline_user_args().has("reel")
var _quitting:=false

func _ready():
    get_tree().auto_accept_quit=false
    var cold=materials.apply(self)
    lighting.setup(self,cold)
    collisions.setup(self)
    player.setup(self,lighting.env,lighting.lens)
    reel.setup(self,player.cam,lighting.lens,lighting,player,record)
    audio.setup()
    debug_tools.setup(self,lighting,player,audio,reel)
    if record:
        preview=true
        reel.start()
    elif OS.get_cmdline_user_args().has("check"):
        preview=true
        debug_tools.verify()
    elif OS.get_cmdline_user_args().has("bench") or OS.get_cmdline_user_args().has("lowbench"):
        if OS.get_cmdline_user_args().has("lowbench"):
            player.set_low(true)
        preview=true
        debug_tools.benchmark()
    elif preview: debug_tools.shots()
    else: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _process(dt:float):
    lighting.sweep_step(dt)
    reel.step(dt)

func _physics_process(dt):
    if preview or reel.touring:return
    player.physics_step(dt)

func _unhandled_input(e):
    handle_input(e)

func handle_input(e):
    if preview:return
    if e is InputEventKey and e.pressed and not e.echo:
        if e.keycode==KEY_M:
            audio.toggle_mute()
            return
        if reel.touring:
            reel.end()
            return
        if e.keycode==KEY_C:
            reel.start()
            return
        if e.keycode==KEY_P:
            player.set_low(not player.low)
            return
        match e.keycode:
            KEY_ESCAPE:quit_game()
            KEY_F:player.lamp.visible=not player.lamp.visible
            KEY_L:lighting.switch_power()
            KEY_F11:
                var win=get_window()
                if win:
                    win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
                    player.apply_resolution.call_deferred()
            KEY_TAB:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if reel.touring:return
    if e is InputEventMouseButton and e.pressed:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        player.look(e.screen_relative)

func _notification(what):
    if what==NOTIFICATION_WM_CLOSE_REQUEST:
        quit_game()

func quit_game(code:=0)->void:
    if _quitting:return
    _quitting=true
    await audio.shutdown()
    get_tree().quit(code)
