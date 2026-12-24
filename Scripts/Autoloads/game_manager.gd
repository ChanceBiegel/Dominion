extends Node
## Keeps track of the game: the two players, the turns and phases, and when it is over.

enum Phase {ACTION, BUY, CLEANUP, OPPONENT}

var human := HumanPlayer.new()  # you
var opponent: Player  # OpponentController puts its AIPlayer here
var has_opponent: bool = false  # set by OpponentController; without one, turns skip the opponent
var game_end_triggered: bool = false
var current_phase: Phase = Phase.ACTION
signal phase_entered(phase: Phase)
signal busy_changed
var busy: bool = false  # true while an action card you played is still doing its work
var announcer: Callable  # shows a short message; set by OpponentController
signal cleanup_started
signal game_over
signal opponent_turn_started
signal opponent_turn_finished


func _ready() -> void:
	human.name = "HumanPlayer"
	add_child(human)
	reset()

func reset() -> void:
	current_phase = Phase.ACTION
	game_end_triggered = false
	busy = false
	human.reset_turn_resources()

## While you are busy with an action card, you can't play another one or end the phase.
func set_busy(value: bool) -> void:
	busy = value
	busy_changed.emit()

## Shows a short message in the middle of the screen and waits until it is gone.
func announce(text: String) -> void:
	if announcer.is_valid():
		await announcer.call(text)

func next_phase() -> void:
	if busy:
		return  # first finish the card you played
	match current_phase:
		Phase.ACTION:
			current_phase = Phase.BUY
		Phase.BUY:
			current_phase = Phase.CLEANUP
			human.reset_turn_resources()
			cleanup_started.emit()
		Phase.CLEANUP:
			if game_end_triggered:
				game_over.emit()
				return
			if has_opponent:
				current_phase = Phase.OPPONENT
				phase_entered.emit(current_phase)
				opponent_turn_started.emit()
				await opponent_turn_finished
				if game_end_triggered:  # the opponent's last buy may have ended the game
					game_over.emit()
					return
			current_phase = Phase.ACTION
		Phase.OPPONENT:
			return  # the button is disabled anyway; nothing to advance while the opponent plays
	phase_entered.emit(current_phase)

func trigger_game_end() -> void:
	game_end_triggered = true
