extends AudioStreamPlayer

const HULL_STREAM=preload("res://hull.ogg")
const SHUTDOWN_MIX_CYCLES:=2
const SHUTDOWN_TIMEOUT_MS:=1000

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
    if not is_inside_tree():return
    var tree=get_tree()
    var started=Time.get_ticks_msec()
    var since=AudioServer.get_time_since_last_mix()
    var mixes=0
    while mixes<SHUTDOWN_MIX_CYCLES and Time.get_ticks_msec()-started<SHUTDOWN_TIMEOUT_MS:
        await tree.process_frame
        var elapsed=AudioServer.get_time_since_last_mix()
        if elapsed<since:
            mixes+=1
        since=elapsed
