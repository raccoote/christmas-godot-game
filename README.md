# Bad Santa
When Santa Claus is feeling rebelious this year, its time for you and your buddy to take over the christmas delivery service. Cozy couch co-op game!!

<img width="1102" height="608" alt="image" src="https://github.com/user-attachments/assets/35fc2654-2427-4852-a351-80d3046d1d87" />

Day 1
- Set up player class with proper animation and 8 directions input. Add playerID(1, 2, 3, 4), character ID(determines the player skin) and walking speed as parameters.
- Set up two tile maps, one for the floor and one for furniture. Add collisions.
- Art: Create animations and sprites in aseprite

Day 2
- Scale pixel art (640x360 base resolution) with nearest neighbour algorithm based on display size (1080p, 1440p)
- Add a way to grab items, put them on the floor or on certain tabletops, furniture, or to give to your teammate.
- Add sprinting and walking.
- Add player camera

Day 3
- each sleeper has a noise meter that rises with nearby sprinting and thrown or dropped items, and decays over time. At full, they wake up and search for you (pathfinding...)
- dog patrols between waypoints with a simple vision cone (Area2D plus a raycast). If it sees you, it barks and wakes up everyone
- HideSpot nodes (furniture, fridge) that hold one player. A hidden player is invisible
- toss a small item to make noise elsewhere as a distraction??

Day 4
- Add menu ui and levels system.
- Add sfx and xmas music!
- Add timer
- Add house, going in and out

Day 5
- 3 to 5 playable levels

Day 6
- Add story and polish
- Add dialogue

Day 7   <---
- Wrap up!

What is left
- Real music and sounds: [audio/README.md](audio/README.md) lists every name.
- Real art for the placeholders: [art/placeholders/README.md](art/placeholders/README.md).
- Playtest with two people and tune the numbers.

## Controls

| | Player 1 | Player 2 |
|---|---|---|
| Move | Arrows | W A S D |
| Sprint | , | Shift |
| Action | . | T |
| Throw | / | R |

Esc pauses.

## Making a new house

1. Duplicate `scenes/levels/house_2.tscn`, for example as `house_5.tscn`.
2. Change `level_id`, `title`, `presents_needed`, `time_limit` and the dialogue on the root node.
3. Draw the rooms in the two tile maps and move the furniture, sleepers and traps around. Presents are `item.tscn`
   scenes under `Items`, with the animation set to a gift.
4. Add the id to `LEVELS` in `code/game.gd`, and put a `village_house.tscn` with that `level_id` in the village.

Walking routes are worked out from the collisions when the level starts, so there is nothing to bake.
Where to tune things: noise in `code/player.gd`, sleepers in `code/sleeper.gd`.


Shoot for moon:
- if two players sprint, they can bump into each other, creating noice, dizzy animation and their objects will fall down.
- light shaders
- isntead of level choosing, its a little map you can navigate each house and maybe talk to npcs. adds more story too
- two-handed presents
- Creaky floorboards (S): marked tiles that spike noise. Easy to build and adds route-planning.
- Squeaky toys and LEGO bricks (S): step on one and you make noise, which makes dropping or throwing items matter more.
- Light switches (M): turn off a nightlight to make a safe zone, or turn on a TV to lure a child into the room.
- Roomba (M): a second patrol enemy with a fixed, predictable path. It's also rideable as a gag.
- Sleeper types (M): a heavy sleeper (hard to wake), a light sleeper, and an insomniac who's randomly awake.
- give cookies and milk to santa. if you dont give for a long time, he start honking his motorcycle and wakes everyone
- Santa shows up at the last house and actually helps (or makes everything worse)
- random devices making noice: tv, washing machine. players can switch off to let them sleep, or switch on to distract sleepers and e.g. go into their bedroom!
