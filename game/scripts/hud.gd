extends CanvasLayer

const FONT_NAMES=["PingFang SC","Hiragino Sans GB","Microsoft YaHei","SimHei","Noto Sans CJK SC","WenQuanYi Micro Hei","sans-serif"]
const HINT_DEFAULT="WASD 移动 · Shift 快走 · 右键 近看 · C 运镜 · L 照明 · F 手电 · M 静音 · P 性能 · Tab 鼠标 · Esc 菜单"
const HINT_RELEASED="Click 恢复视角 · Esc 退出"
const RELEASE_NOTICE="按 Esc 再次退出 / 点击继续漫游"
const TOAST_SECONDS:=1.6
const HUD_MARGIN:=22.0
const TOAST_TOP:=28.0
const CROSSHAIR_SIZE:=4.0

var main
var enabled:=false
var _captured:=false
var _touring:=false
var _font:SystemFont
var _hud_root:Control
var _crosshair:ColorRect
var _hint_panel:PanelContainer
var _hint_label:Label
var _toast_panel:PanelContainer
var _toast_label:Label
var _toast_tween:Tween

func setup(main_node,enabled_flag:bool)->void:
    main=main_node
    enabled=enabled_flag
    if not enabled:
        visible=false
        set_process(false)
        return
    _font=SystemFont.new()
    _font.font_names=PackedStringArray(FONT_NAMES)
    _build()
    visible=true
    set_process(true)
    sync_state()
    var viewport=get_viewport()
    if viewport:
        viewport.size_changed.connect(_layout)

func sync_state()->void:
    if not enabled:return
    _captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
    _touring=main.reel.touring
    _apply_state()

func _build()->void:
    _hud_root=Control.new()
    _hud_root.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(_hud_root)
    _crosshair=ColorRect.new()
    _crosshair.color=Color(0.8,0.95,0.95,0.5)
    _crosshair.size=Vector2(CROSSHAIR_SIZE,CROSSHAIR_SIZE)
    _crosshair.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _hud_root.add_child(_crosshair)
    _hint_panel=PanelContainer.new()
    _hint_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _hint_panel.add_theme_stylebox_override("panel",_make_panel_style(Color(0.012,0.03,0.04,0.34),Color(0.32,0.58,0.62,0.18),5,10))
    _hint_label=Label.new()
    _hint_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _apply_font(_hint_label,13,Color(0.78,0.9,0.9,0.6))
    _hint_label.text=HINT_DEFAULT
    _hint_panel.add_child(_hint_label)
    _hud_root.add_child(_hint_panel)
    _toast_panel=PanelContainer.new()
    _toast_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _toast_panel.add_theme_stylebox_override("panel",_make_panel_style(Color(0.012,0.035,0.045,0.58),Color(0.38,0.68,0.7,0.3),7,14))
    _toast_label=Label.new()
    _toast_label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    _apply_font(_toast_label,14,Color(0.86,0.96,0.94,0.92))
    _toast_panel.add_child(_toast_label)
    _toast_panel.visible=false
    add_child(_toast_panel)

func _make_panel_style(bg:Color,border:Color,margin_v:float,margin_h:float)->StyleBoxFlat:
    var style=StyleBoxFlat.new()
    style.bg_color=bg
    style.border_color=border
    style.set_border_width_all(1)
    style.set_corner_radius_all(2)
    style.content_margin_left=margin_h
    style.content_margin_right=margin_h
    style.content_margin_top=margin_v
    style.content_margin_bottom=margin_v
    return style

func _apply_font(label:Label,font_size:int,color:Color)->void:
    label.add_theme_font_override("font",_font)
    label.add_theme_font_size_override("font_size",font_size)
    label.add_theme_color_override("font_color",color)
    label.add_theme_color_override("font_shadow_color",Color(0,0,0,0.4))
    label.add_theme_constant_override("shadow_offset_x",1)
    label.add_theme_constant_override("shadow_offset_y",1)

func _process(_dt:float)->void:
    if not enabled:return
    var captured=Input.mouse_mode==Input.MOUSE_MODE_CAPTURED
    var touring=main.reel.touring
    if captured==_captured and touring==_touring:return
    _captured=captured
    _touring=touring
    _apply_state()

func _apply_state()->void:
    _hud_root.visible=not _touring
    _crosshair.visible=_captured and not _touring
    _hint_label.text=HINT_DEFAULT if _captured else HINT_RELEASED
    _layout()

func _layout()->void:
    if not enabled or _hud_root==null:return
    var view=get_viewport().get_visible_rect().size
    _hud_root.position=Vector2.ZERO
    _hud_root.size=view
    _crosshair.position=Vector2(floor((view.x-CROSSHAIR_SIZE)*.5),floor((view.y-CROSSHAIR_SIZE)*.5))
    _resize_panel(_hint_panel)
    _hint_panel.position=Vector2(HUD_MARGIN,view.y-_hint_panel.size.y-HUD_MARGIN)
    if _toast_panel.visible:
        _resize_panel(_toast_panel)
        _position_toast()

func _resize_panel(panel:PanelContainer)->void:
    panel.reset_size()

func _position_toast()->void:
    var view=get_viewport().get_visible_rect().size
    _toast_panel.position=Vector2(floor((view.x-_toast_panel.size.x)*.5),TOAST_TOP)

func show_toast(text:String)->void:
    if not enabled:return
    _toast_label.text=text
    _toast_panel.visible=true
    _resize_panel(_toast_panel)
    _position_toast()
    if _toast_tween and _toast_tween.is_valid():
        _toast_tween.kill()
    _toast_tween=_toast_panel.create_tween()
    _toast_tween.tween_interval(TOAST_SECONDS)
    _toast_tween.tween_callback(_hide_toast)

func _hide_toast()->void:
    _toast_panel.visible=false

func show_release_hint()->void:
    show_toast(RELEASE_NOTICE)
