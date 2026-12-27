extends RefCounted

enum Stage { INSPECT_LOG, ISOLATE_OXYGEN, VENT_BALLAST, PURGE_TANKS, RESET_SYS, UNLOCK_HATCH, COMPLETE }

const INITIAL_PRESSURE:=5.22
const SAFE_LIMIT:=4.20
const VENT_PRESSURE:=4.62
const PURGED_PRESSURE:=3.68

const LOG_TITLE:="BALLAST LOG"
const LOG_BODY:="01:47  0522  !!\n压载舱压差 5.22 MPa，已超过 B-03 舱门最大允许压差 4.20 MPa。\n处置规程：阅读日志 → 隔离 V-03 OXYGEN → 开启 V-04 BALLAST 泄压（5.22 → 4.62 MPa）→ 执行 V-05 PURGE 吹除（4.62 → 3.68 MPa）→ 确认 SYS 配电箱就绪 → 解锁 B-03 舱门。"
const INTERCOM_TITLE:="INTERCOM · 值班简报"
const INTERCOM_BODY:="值班室简报：\nB-03 压载舱压力异常，压差 5.22 MPa，超过 B-03 舱门允许上限 4.20 MPa。\n请按规程完成排压后再尝试解锁 B-03；后舱 B-02 已气密隔离，请专注处置。"
const SONAR_TITLE:="SONAR · 舱外读数"

var stage:int=Stage.INSPECT_LOG
var pressure:float=INITIAL_PRESSURE
var log_read:=false
var oxygen_isolated:=false
var ballast_vented:=false
var tanks_purged:=false
var sys_reset:=false
var hatch_unlocked:=false

func reset()->void:
    stage=Stage.INSPECT_LOG
    pressure=INITIAL_PRESSURE
    log_read=false
    oxygen_isolated=false
    ballast_vented=false
    tanks_purged=false
    sys_reset=false
    hatch_unlocked=false

func is_safe()->bool:
    return pressure<=SAFE_LIMIT+0.0001

func is_complete()->bool:
    return stage==Stage.COMPLETE

func get_objective_text()->String:
    match stage:
        Stage.INSPECT_LOG:return "阅读 BALLAST LOG 确认超压异常"
        Stage.ISOLATE_OXYGEN:return "关闭并隔离 V-03 OXYGEN"
        Stage.VENT_BALLAST:return "开启 V-04 BALLAST 泄压"
        Stage.PURGE_TANKS:return "执行 V-05 PURGE 吹除"
        Stage.RESET_SYS:return "确认 SYS 配电箱就绪复位"
        Stage.UNLOCK_HATCH:return "解锁 B-03 气密舱门"
        Stage.COMPLETE:return "紧急排压完成 · 按 R 重置演练"
    return ""

func interact(id:String)->Dictionary:
    match id:
        "ballast_log":return _inspect_log()
        "valve_v03":return _valve_v03()
        "valve_v04":return _valve_v04()
        "valve_v05":return _valve_v05()
        "sys_panel":return _sys_panel()
        "hatch_b03":return _hatch_b03()
        "intercom":return _briefing(INTERCOM_TITLE,INTERCOM_BODY)
        "sonar_console":return _briefing(SONAR_TITLE,_sonar_body())
        "hatch_b02":return _briefing("B-02 后舱门",_hatch_b02_body())
    return _result(false,"无效的交互目标","deny")

func _inspect_log()->Dictionary:
    var first=not log_read
    if first:
        log_read=true
        if stage==Stage.INSPECT_LOG:stage=Stage.ISOLATE_OXYGEN
    var msg="已读取 BALLAST LOG：01:47 / 0522 !! 压差 5.22 MPa 超限" if first else "重读 BALLAST LOG：01:47 / 0522 !! 压差 5.22 MPa 超限"
    return _result(true,msg,"click",LOG_TITLE,LOG_BODY,first)

func _valve_v03()->Dictionary:
    if not log_read:
        return _result(false,"请先阅读 BALLAST LOG 确认超压异常（01:47 / 0522 !!）","deny")
    if oxygen_isolated:
        return _result(true,"V-03 OXYGEN 已隔离 · 当前压差 %s MPa"%_pressure_text(),"click")
    oxygen_isolated=true
    if stage==Stage.ISOLATE_OXYGEN:stage=Stage.VENT_BALLAST
    return _result(true,"V-03 OXYGEN 已关闭隔离","click","","",true)

func _valve_v04()->Dictionary:
    if not oxygen_isolated:
        var msg="请先阅读 BALLAST LOG 并隔离 V-03 OXYGEN" if not log_read else "未隔离 V-03 OXYGEN，禁止开启 V-04 BALLAST 泄压"
        return _result(false,msg,"deny")
    if ballast_vented:
        return _result(true,"V-04 BALLAST 已开启 · 当前压差 %s MPa"%_pressure_text(),"click")
    ballast_vented=true
    pressure=VENT_PRESSURE
    if stage==Stage.VENT_BALLAST:stage=Stage.PURGE_TANKS
    return _result(true,"V-04 BALLAST 泄压开启：5.22 → 4.62 MPa","vent","","",true)

func _valve_v05()->Dictionary:
    if not ballast_vented:
        var msg="请先隔离 V-03 OXYGEN，再开启 V-04 BALLAST 泄压" if not oxygen_isolated else "请先开启 V-04 BALLAST 泄压，再执行 V-05 PURGE 吹除"
        return _result(false,msg,"deny")
    if tanks_purged:
        return _result(true,"V-05 PURGE 已完成 · 当前压差 %s MPa"%_pressure_text(),"click")
    tanks_purged=true
    pressure=PURGED_PRESSURE
    if stage==Stage.PURGE_TANKS:stage=Stage.RESET_SYS
    return _result(true,"V-05 PURGE 吹除完成：4.62 → 3.68 MPa，进入安全区","purge","","",true)

func _sys_panel()->Dictionary:
    if not tanks_purged:
        if not log_read:return _result(false,"请先阅读 BALLAST LOG 并完成 V-03 / V-04 / V-05 排压规程","deny")
        if not oxygen_isolated:return _result(false,"请先关闭隔离 V-03 OXYGEN","deny")
        if not ballast_vented:return _result(false,"请先开启 V-04 BALLAST 泄压","deny")
        return _result(false,"压差 4.62 MPa 仍高于 4.20 MPa，请先执行 V-05 PURGE 吹除","deny")
    if sys_reset:
        return _result(true,"SYS 配电箱已就绪 · 压差 %s MPa"%_pressure_text(),"click")
    sys_reset=true
    if stage==Stage.RESET_SYS:stage=Stage.UNLOCK_HATCH
    return _result(true,"SYS 配电箱就绪复位 · 压差 3.68 MPa，可解锁 B-03","confirm","","",true)

func _hatch_b03()->Dictionary:
    if hatch_unlocked:
        return _result(true,"B-03 舱门已解锁 · 压差 %s MPa（按 R 重置演练）"%_pressure_text(),"click")
    if not sys_reset:
        if not log_read:
            return _result(false,"B-03 舱门锁定：压差 5.22 MPa 超过 4.20 MPa 上限；请先阅读 BALLAST LOG 并完成排压规程","deny")
        if not oxygen_isolated:
            return _result(false,"B-03 舱门锁定：压差 5.22 MPa 超限；请先关闭隔离 V-03 OXYGEN","deny")
        if not ballast_vented:
            return _result(false,"B-03 舱门锁定：压差 5.22 MPa 超限；请先开启 V-04 BALLAST 泄压","deny")
        if not tanks_purged:
            return _result(false,"B-03 舱门锁定：压差 4.62 MPa 仍超过 4.20 MPa 上限；请先执行 V-05 PURGE 吹除","deny")
        return _result(false,"B-03 舱门锁定：压差已降至 3.68 MPa，但 SYS 配电箱尚未复位；请先确认 SYS 就绪","deny")
    if not is_safe():
        return _result(false,"B-03 舱门锁定：压差 %s MPa 超过 4.20 MPa 上限，禁止解锁"%_pressure_text(),"deny")
    hatch_unlocked=true
    stage=Stage.COMPLETE
    return _result(true,"B-03 舱门已解锁 · 紧急排压完成（按 R 重置演练）","confirm","","",true)

func _briefing(title:String,body:String)->Dictionary:
    return _result(true,"","click",title,body)

func _pressure_text()->String:
    return "%.2f"%pressure

func _sonar_body()->String:
    var status="超标" if pressure>SAFE_LIMIT else "安全"
    return "压载舱外压：%.2f MPa（上限 4.20 MPa，%s）\n艇体姿态稳定，未发现外部异常回波。\n提示：按规程依次操作 V-03 / V-04 / V-05。"%[pressure,status]

func _hatch_b02_body()->String:
    return "后舱气密隔离锁定中，当前不可通行。\n请先完成 B-03 压载舱紧急排压并解锁 B-03 舱门。\n当前压差：%.2f MPa（上限 4.20 MPa）"%pressure

func _result(ok:bool,message:String,sfx:String,title:="",body:="",changed:=false)->Dictionary:
    return {"ok":ok,"message":message,"sfx":sfx,"briefing_title":title,"briefing_body":body,"changed":changed}
