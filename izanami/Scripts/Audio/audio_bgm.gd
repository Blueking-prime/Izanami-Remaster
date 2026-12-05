extends AudioStreamPlayer

class_name AudioBGM

enum TRACK {
	TOWN, DEMONITARIUM, DUNGEON, BATTLE, MAIN
}

var current_track: StringName
var current_scene: Node

func set_background_music():
	if current_scene == get_tree().current_scene: return

	current_scene = get_tree().current_scene

	if current_scene is Town:
		_set_town_bgm(current_scene.name)
	elif current_scene is Demonitarium:
		set_bg_audio_track('demonitarium_bgm')
	elif current_scene is Dungeon:
		_set_dungeon_bgm(current_scene.dungeon_name)
	elif current_scene is Battle:
		_set_battle_bgm()
	elif current_scene is MainMenu:
		set_bg_audio_track('main_menu_bgm')


	#print('Playing: ', stream)
	#print('Current Scene: ', current_scene)


func _set_town_bgm(scene_name: StringName):
	var _track: StringName
	match scene_name:
		_: _track = 'town_bgm'

	set_bg_audio_track(_track)

func _set_dungeon_bgm(scene_name: StringName):
	var _track: StringName
	match scene_name:
		_: _track = 'dungeon_bgm'

	set_bg_audio_track(_track)

func _set_battle_bgm():
	var _track: StringName = 'battle_bgm'
	if current_scene.demonitarium:
		pass
	elif current_scene.dungeon:
		match current_scene.dungeon.dungeon_name:
			_: pass
	elif current_scene.town:
		match current_scene.town.name:
			_: pass

	set_bg_audio_track(_track)


func quiet(state: bool):
	if state:
		volume_db -= 10
	else :
		volume_linear = Checks.settings_flags.BGM_volume

func pause(): stream_paused = true

func resume(): stream_paused = false

func set_bg_audio_track(track: StringName):
	if track == current_track: return

	get_stream_playback().switch_to_clip_by_name(track)
	current_track = track

	if not playing:
		play()

	get_parent().track_changed.emit()

func get_current_audio_track_name() -> String:
	return get_current_sudio_track_stream().resource_path.get_file().get_basename().to_snake_case().capitalize()

func get_current_sudio_track_stream() -> AudioStream:
	return stream.get_clip_stream(_get_track_index(current_track))

func _get_track_index(track: StringName) -> int:
	match track:
		'town_bgm': return TRACK.TOWN
		'demonitarium_bgm': return TRACK.DEMONITARIUM
		'dungeon_bgm': return TRACK.DUNGEON
		'battle_bgm': return TRACK.BATTLE
		'main_menu_bgm': return TRACK.MAIN

		_: return TRACK.MAIN
