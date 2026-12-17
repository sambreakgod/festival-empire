extends AudioStreamPlayer

const LOOPS = {
	"Rock": preload("res://assets/rock.wav"),
	"Techno": preload("res://assets/techno.wav"),
	"Drum & bass": preload("res://assets/breaks.wav")
}
var muted = false


func sync(game):
	var show = game.show
	var act = show.slots[show.current_slot()]
	if muted or not show.live or act == "":
		stop()
		return
	var track = LOOPS.get(game.catalog.artists[act].genre)
	if stream != track:
		stream = track
	if track and not playing:
		volume_db = -9
		play()
