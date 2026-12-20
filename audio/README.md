# Audio

Nothing is in here yet. Drop in a file with one of these names and the game plays it. No code changes needed.
Use `.ogg`, `.wav` or `.mp3`, for example `audio/sfx/honk.ogg`. Names without a file stay silent.

## Music (`audio/music`, loops by itself)

| Name | Where |
|---|---|
| `menu` | Main menu |
| `village` | The village |
| `house` | Inside every house. A level can have its own: change `music` on the level's root node |
| `finale` | The talk after the last house |

## Sounds (`audio/sfx`)

| Name | When |
|---|---|
| `footstep` | Every step while sprinting |
| `pick_up`, `put_down`, `throw`, `land` | Items |
| `deliver`, `all_delivered` | A present reaches the tree, and the last one does |
| `hide` | A player gets into a hide spot |
| `bump` | Two sprinting players run into each other |
| `creak`, `squeak`, `bricks` | Floorboard, squeaky toy, LEGO |
| `switch` | Lamps and devices |
| `tv`, `washer` | Every half second while the device is on, so keep them short |
| `wake_up`, `spotted`, `caught` | Sleepers |
| `bark` | Dog |
| `roomba_beep`, `ride` | Roomba |
| `santa_eat`, `honk`, `ho_ho_ho` | Santa |
| `door`, `locked` | House doors in the village |
| `talk` | Every line of dialogue |
| `menu_open`, `menu_close` | Pause menu |
| `level_won`, `level_lost` | Results |
