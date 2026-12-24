# Guide to the code

## How the scripts connect

Purple is your side, green is the opponent's, and gray is shared. A solid arrow means "calls or
starts", a dashed arrow means "extends". The screens in `Scripts/UI` are left out, except `UIManager`.

```mermaid
flowchart TB
    UI["<b>UIManager</b><br/>Labels and buttons"] --> GM["<b>GameManager</b><br/>Turns and phases"]
    GM --> HP["<b>HumanPlayer</b><br/>You"]
    GM --> OC["<b>OpponentController</b><br/>Runs its turn"]
    HP --> CM["<b>CardManager</b><br/>Moves your cards"]
    CM --> C["<b>Card</b><br/>One you can drag"]
    OC --> AI["<b>AIPlayer</b><br/>Cards and decisions"]
    AI --> OV["<b>OpponentView</b><br/>Shows its cards"]
    OV --> CV["<b>CardVisual</b><br/>Only a picture"]
    HP -. extends .-> P["<b>Player</b><br/>Money and actions"]
    AI -. extends .-> P
    C --> CD["<b>CardData</b><br/>Cost, image, effects"]
    CV --> CD
    CD --> E["<b>Effects</b><br/>What a card does"]
    E ~~~ SM["<b>ShopManager</b><br/>Used everywhere"]
    E ~~~ DB["<b>CardDB</b><br/>Used everywhere"]
    E ~~~ AM["<b>AudioManager</b><br/>Used everywhere"]

    classDef you fill:#dcd9fb,stroke:#534ab7,color:#26215c
    classDef opponent fill:#c9eedf,stroke:#0f6e56,color:#04342c
    classDef shared fill:#efefef,stroke:#5e5e5e,color:#2c2c2c
    class HP,CM,C you
    class OC,AI,OV,CV opponent
    class UI,GM,P,CD,E,SM,DB,AM shared
```

## Where do I change...

| I want to change... | Look in |
|---|---|
| A card's cost, image, sound or effects | `Resources/Cards` (no code) |
| How much an effect does (draw 2 or 3 cards) | `Resources/Effects` (no code) |
| What an effect does | `Scripts/Effects` |
| Money, actions, buys, and what else effects can ask of a player | `Scripts/player.gd` |
| Turns, phases and the end of the game | `Scripts/Autoloads/game_manager.gd` |
| Shop stock and buying rules | `Scripts/Autoloads/shop_manager.gd` |
| Sounds and music | `Scenes/audio_manager.tscn` |
| Your hand, deck, discard pile and played cards | `Scripts/Cards/card_manager.gd` |
| Dragging and hovering a card | `Scripts/Cards/card.gd` |
| The curve of both hands | `Scripts/Cards/hand_fan.gd` |
| The shadow under the cards | `Assets/UI/card_shadow.tres` (no code) |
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

1. You drop a `Card` on the mat. `card_manager.gd` puts it in the row and calls `play()` on you, the `HumanPlayer`.
2. `human_player.gd` takes one action and calls `play()` on the card's `CardData`.
3. `CardData` runs its effects from top to bottom.
4. An effect calls functions such as `add_money()` or `draw_cards()`.
5. The player (`player.gd`) sends signals such as `money_changed`, and `ui_manager.gd` updates the labels.

## The two players

An effect gets a `player`: the one who plays the card. There are two:

- **You** are a `HumanPlayer` (`Scripts/human_player.gd`). It passes everything about your cards on to `card_manager.gd`.
- **The opponent** is an `AIPlayer` (`Scripts/Opponent/ai_player.gd`).

Other scripts reach them with `GameManager.human` and `GameManager.opponent`, for example
`GameManager.human.money`.

Both extend `Player` (`Scripts/player.gd`). That script lists everything an effect can ask, so
every effect works for both. To let effects do something completely new, add a function to
`player.gd`, and then your own version of it in `human_player.gd` (often with the real work in
`card_manager.gd`) and in `ai_player.gd`.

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

   func on_card_played(player: Player):
   	player.add_money(money)
   	await player.draw_cards(cards)
   ```

2. In `Resources/Effects`, choose **Create New > Resource**, pick `DrawAndPay` and fill in the numbers.
3. Drag that file into the **Effects** list of a card.

Use `await` for everything that moves or chooses cards. The game then waits until it is done.

Type `player.` and Godot shows what you can use. The most important ones:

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

For an attack, start with `var victim: Player = await get_victim(player)` and stop if it is `null`.
Moat is then taken care of. `militia_attack.gd` is a good example.

## Good to know

- **Names:** files are written `like_this.gd`, classes `LikeThis`, and functions that only their own script uses `_like_this()`.
- **Move or rename files inside Godot** (in the FileSystem panel), so it updates the links.
- **Test the opponent's buying rules:** open `Tools/ai_simulation.tscn` and press F6. It plays 300 games and prints the results.
