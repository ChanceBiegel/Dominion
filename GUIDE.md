# Guide to the code

## Where do I change...

| I want to change... | Look in |
|---|---|
| A card's cost, image, sound or effects | `Resources/Cards` (no code) |
| How much an effect does (draw 2 or 3 cards) | `Resources/Effects` (no code) |
| What an effect does | `Scripts/Effects` |
| Turns, phases, money, actions, buys | `Scripts/Autoloads/game_manager.gd` |
| Shop stock and buying rules | `Scripts/Autoloads/shop_manager.gd` |
| Sounds and music | `Scenes/audio_manager.tscn` |
| Your hand, deck, discard pile and played cards | `Scripts/Cards/card_manager.gd` |
| Dragging and hovering a card | `Scripts/Cards/card.gd` |
| What the opponent decides | `Scripts/Opponent/ai_player.gd` |
| How the opponent's turn looks, and how fast it goes | `Scripts/Opponent/opponent_view.gd`, or `OpponentArea` in the Inspector |
| Labels and buttons during a game | `Scripts/UI/ui_manager.gd` |
| The shop screen | `Scripts/UI/shop_layer.gd` |
| The screen where you choose cards | `Scripts/UI/choice_layer.gd` |
| The menus, and the preset sets of 10 cards | `Scripts/UI/main_menu.gd`, `Scripts/UI/new_game_menu.gd` |
| The table and the mat | `TableBackground` in `Scenes/Game.tscn` |
| Fonts, buttons and tooltips | `Assets/UI/game_theme.tres` |

## The folders in Scripts

- **Autoloads**: always loaded, and usable from every script by name: `GameManager`, `ShopManager`, `CardDB`, `AudioManager`.
- **Cards**: what a card is (`card_data.gd`), and your cards on the table.
- **Effects**: one small script for each thing a card can do.
- **Opponent**: the computer player.
- **UI**: the screens, menus and labels.

## What happens when you play a card

1. You drop a `Card` on the mat. `card_manager.gd` puts it in the row and sends the signal `card_played`.
2. `game_manager.gd` takes one action and calls `play()` on the card's `CardData`.
3. `CardData` runs its effects from top to bottom.
4. An effect calls functions such as `add_money()` or `draw_cards()`.
5. `game_manager.gd` sends signals such as `money_changed`, and `ui_manager.gd` updates the labels.

## The two players

An effect gets a `manager`: the player who plays the card. That is `GameManager` for you and
an `AIPlayer` for the opponent. Both have the same functions, so an effect works for both.

`GameManager` passes everything about your cards on to `card_manager.gd`. So if you want effects
to do something completely new with cards, add a function with the same name in three places:
`game_manager.gd`, `card_manager.gd` and `ai_player.gd`.

The opponent is split in three:

- `ai_player.gd` has its cards and decisions.
- `opponent_view.gd` shows them.
- `opponent_controller.gd` goes through its turn step by step.

## Add a card with existing effects (no code)

1. Duplicate a card in `Resources/Cards`.
2. Give it its own `id`, for example `my_card`. Two cards can't have the same one.
3. Set the cost, type, image and effects. You can add several effects.

The card now appears in the new game menu by itself. The opponent only buys cards that are
listed in `choose_buy()` in `ai_player.gd`.

## Add a new effect

1. Make a script in `Scripts/Effects`, for example `draw_and_pay.gd`:

   ```gdscript
   class_name DrawAndPay extends EffectResource
   ## Draw cards and get money.

   @export var cards: int = 1
   @export var money: int = 1

   func on_card_played(manager: Node):
   	manager.add_money(money)
   	await manager.draw_cards(cards)
   ```

2. In `Resources/Effects`, choose **Create New > Resource**, pick `DrawAndPay` and fill in the numbers.
3. Drag that file into the **Effects** list of a card.

Use `await` for everything that moves or chooses cards. The game then waits until it is done.

What an effect can call on `manager`:

| Function | What it does |
|---|---|
| `add_money(2)`, `add_actions(1)`, `increase_purchases(1)` | More money, actions or buys |
| `await draw_cards(2)` | Draw cards |
| `get_hand()`, `get_discard_pile()` | Look at the cards |
| `await choose_cards(text, cards, least, most, purpose)` | Let the player choose; `purpose` helps the opponent decide, for example `&"trash"` |
| `await discard_from_hand(cards)` | Discard cards |
| `await trash_from_hand(cards)` | Trash cards |
| `await put_on_deck(cards)` | Put cards from the hand on the deck |
| `await gain_card(&"silver", Place.DISCARD)` | Take a card from the shop for free |

For an attack, start with `var victim: Node = await get_victim(manager)` and stop if it is `null`.
Moat is then taken care of. `militia_attack.gd` is a good example.

## Good to know

- **Names:** files are written `like_this.gd`, classes `LikeThis`, and functions that only their own script uses `_like_this()`.
- **Move or rename files inside Godot** (in the FileSystem panel), so it updates the links.
- **Test the opponent's buying rules:** open `Tools/ai_simulation.tscn` and press F6. It plays 300 games and prints the results.
