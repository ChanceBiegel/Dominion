extends Node
## Plays the game's sound effects. It is an autoload, so any script can call
## AudioManager.play_card_flick() and so on.
##
## Open Scenes/audio_manager.tscn to change a sound or its volume: every sound is its own
## AudioStreamPlayer there (Stream = the file, Volume dB = how loud). They are only used as
## templates: each time a sound plays, a copy with its own pitch and volume is used.

@export_group("Card flick")
## Pitch of the first and last card when several are drawn in a row (discarding goes the
## other way, from high to low). 1 = the original sound.
@export var flick_pitch_low: float = 0.9
@export var flick_pitch_high: float = 1.12
## Seconds of silence to skip at the start of the sound file.
@export var flick_skip: float = 0.19

@export_group("Coin")
## Seconds between coins when several treasures are played at once.
@export var coin_gap: float = 0.2
## How much higher each next coin sounds when they follow each other quickly.
@export var coin_pitch_step: float = 0.05
@export var coin_skip: float = 0.03

@export_group("Buy")
@export var buy_skip: float = 0.1

@export_group("Variation")
## Small random differences, so the same sound never plays twice in exactly the same way.
@export var random_pitch: float = 0.03
@export var random_volume_db: float = 1.0

@export_group("Testing")
## Go silent while another window is in front. Only when run from the editor, not in the
## finished game.
@export var mute_when_unfocused: bool = true

@onready var card_flick: AudioStreamPlayer = $CardFlick
@onready var coin: AudioStreamPlayer = $Coin
@onready var buy: AudioStreamPlayer = $Buy
@onready var action_card: AudioStreamPlayer = $ActionCard
@onready var music_game: AudioStreamPlayer = $Music_game
@onready var music_menu: AudioStreamPlayer = $Music_menu
@onready var button_menu: AudioStreamPlayer = $Button_Menu


var _last_coin: float = -10.0  # when the latest coin plays, in seconds
var _coin_streak: int = 0


func _ready() -> void:
	# Fires whenever a card leaves the shop, for you as well as the opponent.
	ShopManager.supply_changed.connect(play_buy.unbind(1))

func _notification(what: int) -> void:
	if not mute_when_unfocused or not OS.has_feature("editor"):
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		AudioServer.set_bus_mute(0, true)  # bus 0 is Master: all sound goes through it
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		AudioServer.set_bus_mute(0, false)

func play_button() -> void:
	_play(button_menu, 1.0, 0.0)

func play_music_game() -> void:
	_switch_music(music_game, music_menu)

func play_music_main_menu() -> void:
	_switch_music(music_menu, music_game)

func _switch_music(to: AudioStreamPlayer, from: AudioStreamPlayer) -> void:
	from.stop()
	if not to.playing:  # don't restart the song if it's already on
		to.play()
	
## A card is drawn, or moves to the discard pile or deck. Call it when that card starts moving.
## `progress` goes from 0 (low) to 1 (high); see row_progress().
func play_card_flick(progress: float = 0.5) -> void:
	_play(card_flick, lerpf(flick_pitch_low, flick_pitch_high, progress), flick_skip)


## Where card number `index` is in a row of `count` cards, from 0 to 1.
func row_progress(index: int, count: int) -> float:
	return 0.5 if count < 2 else float(index) / (count - 1)


## A treasure is played. Coins asked for at the same moment play one after another.
func play_coin() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var start := maxf(now, _last_coin + coin_gap)
	_coin_streak = _coin_streak + 1 if start - _last_coin < 0.6 else 0
	_last_coin = start
	var pitch := 1.0 + coin_pitch_step * mini(_coin_streak, 8)
	if start <= now:
		_play(coin, pitch, coin_skip)
	else:
		get_tree().create_timer(start - now).timeout.connect(_play.bind(coin, pitch, coin_skip))


## A card is bought from the shop.
func play_buy() -> void:
	_play(buy, 1.0, buy_skip)


## An action card is played. Its sound is set on the card itself (Play Sound in Resources/Cards);
## the ActionCard node only sets the volume.
func play_action_card(card: CardData) -> void:
	if card.play_sound == null:
		return  # this card has no sound of its own yet
	action_card.stream = card.play_sound
	_play(action_card, 1.0, 0.0)


func _play(template: AudioStreamPlayer, pitch: float, skip: float) -> void:
	var voice: AudioStreamPlayer = template.duplicate()
	voice.pitch_scale = pitch + randf_range(-random_pitch, random_pitch)
	voice.volume_db += randf_range(-random_volume_db, random_volume_db)
	voice.finished.connect(voice.queue_free)
	add_child(voice)
	voice.play(skip)
