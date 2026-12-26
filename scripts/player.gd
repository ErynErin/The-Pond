extends CharacterBody2D

const JUMP_VELOCITY = -600.0
const MAX_JUMPS = 2

@onready var sword: Node2D = $Sword
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var pivot: Node2D = $Pivot
@onready var animated_sprite: AnimatedSprite2D = $Pivot/AnimatedSprite2D

@export var shadow_path: NodePath
@onready var shadow: Sprite2D = get_node(shadow_path)
const SHADOW_SCALE_SPEED := 15.0
const SHADOW_MIN_FACTOR := 0.0
@onready var SHADOW_BASE_SCALE := shadow.scale
var shadow_ground_y := 0.0

var jumps_left: int = MAX_JUMPS

func _ready():
	set_physics_process(true)
	GameManager.player_died.connect(_on_player_died)

func _physics_process(delta: float) -> void:
	var SPEED = GameManager.speed
	if GameManager.current_health <= 0 or not GameManager.can_move:
		velocity.x = 0
	else:	
		var direction := Input.get_axis("left", "right")
		if direction:
			velocity.x = direction * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)

		# Handle jump (double jump support)
		if Input.is_action_just_pressed("jump") and jumps_left > 0:
			$JumpAudio.play()
			velocity.y = JUMP_VELOCITY
			jumps_left -= 1
			

		# Handle sprint
		if Input.is_action_pressed("Sprint") and Input.get_axis("left", "right"):
			velocity.x = move_toward(velocity.x, (velocity.x * 2), SPEED)

		# Flip character and sword
		if direction < 0:
			pivot.scale.x = direction
			sword.scale.x = direction * 0.6
		elif direction > 0:
			pivot.scale.x = direction
			sword.scale.x = direction * 0.6

	# Add gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
	else:
		# On floor: reset jumps
		jumps_left = MAX_JUMPS
	
	# Shadow
	if is_on_floor():
		shadow_ground_y = global_position.y

	shadow.global_position.x = global_position.x
	shadow.global_position.y = shadow_ground_y
	
	var scale_factor := 1.0

	if not is_on_floor():
		scale_factor = SHADOW_MIN_FACTOR

	shadow.scale = shadow.scale.lerp(SHADOW_BASE_SCALE * scale_factor, SHADOW_SCALE_SPEED * delta)

	# Animation
	if GameManager.can_move and GameManager.current_health > 0:
		if Input.is_action_just_pressed("attack"):
				sword.sword_attack()
		if is_on_floor():
			if velocity.x == 0:
				animated_sprite.play("idle")
			elif Input.is_action_pressed("Sprint"):
				animated_sprite.play("run")
			else:
				animated_sprite.play("walk")
		else:
			animated_sprite.play("idle")
	else:
		animated_sprite.play("idle")
		
	move_and_slide()

func take_damage(damage: float):
	GameManager.take_damage(damage)

func _on_hurt_box_area_entered(area) -> void:
	play_hurt_feedback()
	
	if area and area.owner:   
		print("Hit by: ", area.owner.name)
		
	if area != null:
		if area.owner.name == "Beetle":
			if area.owner.has_method("notify_player_hit"):
				area.owner.notify_player_hit()
			take_damage(10)
		elif "trash_type" in area.owner:
			take_damage(5)
		elif "ball_projectile" in area.owner:
			take_damage(5)
		elif "ink_projectile" in area.owner:
			take_damage(10)
		elif "damage_collider" in area.owner:
			take_damage(100)
		elif "Kingstar" in area.owner.name:
			take_damage(10)
		elif "AnglerFish" in area.owner:
			take_damage(10)
		elif "Minigame" == area.owner.name:
			take_damage(5)

func play_hurt_feedback() -> void:
	animation_player.play("hurt")

	var hurt_audio = $HurtAudio
	hurt_audio.pitch_scale = randf_range(0.9, 1.4)
	hurt_audio.play()

func _on_player_died():
	$DeathAudio.play()
	set_physics_process(false)
	animated_sprite.play("death")
	GameManager.player_died.disconnect(_on_player_died)
	await animated_sprite.animation_finished
	GameManager.current_health = GameManager.starting_health
	GameManager.coins = GameManager.coins - GameManager.caps_collected
	GameManager.set_player_movable(true)
	get_tree().reload_current_scene()
