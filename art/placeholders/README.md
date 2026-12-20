# Placeholder art

## Objects

`object_frames.tres` holds plain shapes. Open it in Godot and replace the frames, but keep the animation names:

`motorcycle_idle`, `motorcycle_honk`, `roomba_clean`, `roomba_beep`, `tv_on`, `tv_off`, `washer_on`, `washer_off`,
`creaky_board`, `squeaky_toy`, `bricks`

## Items

In `scenes/item.tscn`: `big_gift` is a placeholder.

## Characters

Add these to `art/character_frames.tres`. The number is the character id. Until they exist the idle pose is shown.

| Animation | Used by |
|---|---|
| `dizzy_4`, `dizzy_5` | Players after a bump |
| `ride_4`, `ride_5` | Players on the Roomba |
| `sleep_11` to `sleep_14` | Sleepers |
| `bark_27` | Dog |
| `honk_6`, `laugh_6` | Santa |

Characters that borrow someone else's sprites: the dog is cat 27 and Santa is polar bear 6.
To give them their own, add `idle_`, `up_`, `down_` and `right_` with a new number, then change `character_id` on their
AnimatedSprite2D in `scenes/dog.tscn`, `scenes/santa.tscn`, `scenes/santa_helper.tscn` and the Santa in `scenes/levels/village.tscn`.

## Houses in the village

The roofs in `scenes/objects/village_house.tscn` are two polygons.
