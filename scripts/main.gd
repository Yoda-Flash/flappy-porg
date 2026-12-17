extends Node

@export var asteroid_variants: Array[PackedScene]
const spawn_weights = [15.0, 12.0, 10.0, 1.0]
var rng := RandomNumberGenerator.new()

const asteroids_scene = preload("res://scenes/asteroids.tscn")
#loading our asteroids scene so we can make copies of it

var SPACING = 450.0
#how far apart each pair of asteroids is

const SPAWN_AHEAD = 1500.0
#how far in front of santa we create asteroids

const GAP_Y_MIN = 205.0
const GAP_Y_MAX = 435.0
#the lowest and highest the centre of the gap can be.
#(the playable area is from y=64 to y=576, our gap is 220 tall,
#and i left a 30px margin so the gap never touches the floor or ceiling)

var next_asteroid_x = 900.0
#where the very first pair goes

var asteroid_list = []
#all the asteroids that currently exist, oldest first

var score = 0 #NEW
var game_over = false #NEW
var can_restart = false #NEW

@onready var player = $Player
@onready var borders = $Borders
@onready var score_label = $UI/ScoreLabel #NEW
@onready var message_label = $UI/MessageLabel #NEW
func _ready() -> void: #NEW
	player.died.connect(_on_player_died)
	#whenever the player emits "died", run the function at the bottom of this script

func _process(delta: float) -> void:
	borders.position.x = player.position.x

	#hide the "press space" message as soon as santa takes off (NEW)
	if player.started and not game_over:
		message_label.hide()
		if not $AudioStreamPlayer.playing:
			$AudioStreamPlayer.play()

	#keep creating asteroids until we've got enough in front of santa
	while next_asteroid_x < player.position.x + SPAWN_AHEAD:
		spawn_asteroids(next_asteroid_x)
		next_asteroid_x += SPACING

	#delete the oldest asteroids once they're way behind santa.
	#(they're stored oldest first, so we only ever need to check the first one!)
	if asteroid_list.size() > 0 and asteroid_list[0].position.x < player.position.x - 1000.0:
		asteroid_list.pop_front().queue_free()
		
	#press space to try again once we've crashed (NEW)
	if can_restart and Input.is_action_just_pressed("Jump"):
		get_tree().reload_current_scene()
		if not $AudioStreamPlayer.playing:
			$AudioStreamPlayer.play()

func spawn_asteroids(x: float) -> void:
	var asteroids = asteroids_scene.instantiate()
	asteroids.position = Vector2(x, randf_range(GAP_Y_MIN, GAP_Y_MAX))
	
	var top = asteroids.get_node("TopMarker")
	var top_body := asteroid_variants[rng.rand_weighted(spawn_weights)].instantiate() as StaticBody2D
	if !top_body.name.begins_with("StarDestroyer"):
		SPACING = 450
		top_body.rotation = rng.randf_range(0.0, TAU)
		top.position = Vector2(0, -96)
		top.position = Vector2(0, -min(214, randf_range(544-320, 96)))
	else: 
		SPACING = 900
		top.position = Vector2(128, -randf_range(192, 160))
	top.add_child(top_body)
	
	var bottom = asteroids.get_node("BottomMarker")
	var bottom_body := asteroid_variants[rng.rand_weighted(spawn_weights)].instantiate() as StaticBody2D
	if !bottom_body.name.begins_with("StarDestroyer"):
		SPACING = 450
		bottom_body.rotation = rng.randf_range(0.0, TAU)
		bottom.position = Vector2(0, min(214, randf_range(544-320, 96)))
	else: 
		SPACING = 900
		bottom.position = Vector2(128, randf_range(192, 160))
	bottom.add_child(bottom_body)
	
	#randf_range picks a random decimal number between the two we give it
	asteroids.scored.connect(_on_scored) #NEW
	add_child(asteroids)
	asteroid_list.append(asteroids)

func _on_scored() -> void: #NEW
	score += 1
	score_label.text = str(score)

func _on_player_died() -> void: #NEW
	game_over = true
	message_label.text = "you have failed to evade the empire :(\npress space to try again"
	message_label.show()
	await get_tree().create_timer(0.5).timeout
	#"await" pauses this function for half a second so you can't instantly restart
	#by accident while you're still spamming the jump button
	can_restart = true
