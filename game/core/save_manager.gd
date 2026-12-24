extends RefCounted

# Only solo sessions use this store. Check a staged write before replacing a valid slot.
const VERSION = 1
var path := "user://campus_day_v1.sav"
var recovered := false

func has_save() -> bool:
    return path!="" and (FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak"))

func read_file(file: String) -> Dictionary:
    if not FileAccess.file_exists(file):
        return {}
    var stream := FileAccess.open(file,FileAccess.READ)
    if not stream or stream.get_length()<8 or stream.get_length()>4194304:
        return {}
    var data = stream.get_var(false)
    stream.close()
    if not data is Dictionary or data.get("version")!=VERSION:
        return {}
    for key in ["stats","time","quests","npc","items","lesson","campus"]:
        if not data.get(key) is Dictionary:
            return {}
    if not data.get("position") is Vector3 or not data.position.is_finite():
        return {}
    return data

func read() -> Dictionary:
    if path=="":
        return {}
    var data := read_file(path)
    recovered = data.is_empty() and FileAccess.file_exists(path+".bak")
    return read_file(path+".bak") if recovered else data

func write(state: Dictionary) -> bool:
    if path=="":
        return true
    state.version = VERSION
    var tmp := path+".tmp"
    var out := FileAccess.open(tmp,FileAccess.WRITE)
    if not out:
        return false
    out.store_var(state,false)
    out.flush()
    var valid := out.get_error()==OK
    out.close()
    if not valid or read_file(tmp).is_empty():
        return false
    if FileAccess.file_exists(path) and not recovered:
        if DirAccess.rename_absolute(path,path+".bak")!=OK:
            return false
    if DirAccess.rename_absolute(tmp,path)!=OK:
        return false
    recovered = false
    return true
