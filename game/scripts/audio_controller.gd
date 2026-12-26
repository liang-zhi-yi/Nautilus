extends AudioStreamPlayer

const HULL_STREAM=preload("res://hull.ogg")
const SHUTDOWN_DRAIN_SECONDS:=.25

func setup()->void:
    var bed:AudioStreamOggVorbis=HULL_STREAM
    bed.loop=true
    stream=bed
    volume_db=-44.
    play()
    create_tween().tween_property(self,"volume_db",-2.5,.9)

func toggle_mute()->void:
    stream_paused=not stream_paused

func shutdown()->void:
    stop()
    stream=null
    if is_inside_tree():
        await get_tree().create_timer(SHUTDOWN_DRAIN_SECONDS,true,false,true).timeout
