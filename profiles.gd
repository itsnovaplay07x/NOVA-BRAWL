extends RefCounted
const LEGACY="user://nova.cfg"
static func path(uid:String)->String:
	return "user://brawl-"+uid+".cfg"
static func claim(uid:String)->bool:
	var target=path(uid)
	var old=ConfigFile.new()
	if FileAccess.file_exists(target) or old.load(LEGACY)!=OK:return false
	if not old.get_value("lobby","v1",null) is Dictionary:return false
	return DirAccess.rename_absolute(LEGACY,target)==OK
