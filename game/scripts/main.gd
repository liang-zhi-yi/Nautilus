extends Node3D

const Quality=preload("res://scripts/quality.gd")

@onready var materials=$Materials
@onready var lighting=$Lighting
@onready var collisions=$Collisions
@onready var player=$Player
@onready var reel=$Reel
@onready var audio=$Audio
@onready var debug_tools=$Debug
@onready var hud=$HUD

var preview:=OS.get_cmdline_user_args().has("shots")
var record:=OS.get_cmdline_user_args().has("reel")
var cli_mode:=OS.get_cmdline_user_args().has("shots") or OS.get_cmdline_user_args().has("check") or OS.get_cmdline_user_args().has("bench") or OS.get_cmdline_user_args().has("highbench") or OS.get_cmdline_user_args().has("lowbench") or OS.get_cmdline_user_args().has("reel")
var quality:=Quality.QUALITY_ULTRA
var _quitting:=false

func _ready():
    get_tree().auto_accept_quit=false
    var cold=materials.apply(self)
    lighting.setup(self,cold)
    collisions.setup(self)
    player.setup(self,lighting.env,lighting.lens)
    lighting.register_light(player.lamp)
    apply_quality(Quality.QUALITY_ULTRA)
    reel.setup(self,player.cam,lighting.lens,lighting,player,record)
    audio.setup()
    debug_tools.setup(self,lighting,player,audio,reel)
    hud.setup(self,not cli_mode)
    if record:
        preview=true
        reel.start()
    elif OS.get_cmdline_user_args().has("check"):
        preview=true
        debug_tools.verify()
    elif OS.get_cmdline_user_args().has("bench") or OS.get_cmdline_user_args().has("highbench") or OS.get_cmdline_user_args().has("lowbench"):
        if OS.get_cmdline_user_args().has("highbench"):
            apply_quality(Quality.QUALITY_HIGH)
        elif OS.get_cmdline_user_args().has("lowbench"):
            apply_quality(Quality.QUALITY_LOW)
        preview=true
        debug_tools.benchmark()
    elif preview: debug_tools.shots()
    else:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
        hud.sync_state()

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
        if e.is_action_pressed("toggle_mute"):
            audio.toggle_mute()
            hud.show_toast("静音：开" if audio.stream_paused else "静音：关")
            return
        if e.is_action_pressed("toggle_fullscreen"):
            toggle_fullscreen()
            return
        if reel.touring:
            if e.is_action_pressed("toggle_tour") or e.is_action_pressed("back_or_quit") or e.is_action_pressed("exit_tour"):
                reel.end()
                hud.show_toast("退出运镜")
            return
        if e.is_action_pressed("toggle_tour"):
            reel.start()
            hud.show_toast("开始运镜")
            return
        if e.is_action_pressed("toggle_perf"):
            cycle_quality()
            return
        if e.is_action_pressed("back_or_quit"):
            handle_back()
            return
        if e.is_action_pressed("toggle_flashlight"):
            player.lamp.visible=not player.lamp.visible
            hud.show_toast("手电：开" if player.lamp.visible else "手电：关")
            return
        if e.is_action_pressed("toggle_lights"):
            lighting.switch_power()
            hud.show_toast("主照明：开" if lighting.power else "应急照明")
            return
        if e.is_action_pressed("release_mouse"):
            Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
            return
    if reel.touring:return
    if e is InputEventMouseButton and e.pressed:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        player.look(e.screen_relative)

func apply_quality(preset:int)->void:
    quality=preset
    lighting.apply_quality(preset)
    player.apply_quality(preset)

func cycle_quality()->void:
    var index=Quality.ORDER.find(quality)
    apply_quality(Quality.ORDER[(index+1)%Quality.ORDER.size()])
    hud.show_toast(Quality.LABEL[quality])

func toggle_fullscreen():
    var win=get_window()
    if win:
        win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
        player.apply_resolution.call_deferred()

func handle_back():
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
        hud.show_release_hint()
    else:
        quit_game()

func _notification(what):
    if what==NOTIFICATION_WM_CLOSE_REQUEST:
        quit_game()

func quit_game(code:=0)->void:
    if _quitting:return
    _quitting=true
    await audio.shutdown()
    get_tree().quit(code)
