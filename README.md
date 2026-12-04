# Bad Santa
When Santa Claus is feeling rebelious this year, its time for you and your buddy to take over the christmas delivery service. Cozy couch co-op game!!

<img width="1102" height="608" alt="image" src="https://github.com/user-attachments/assets/35fc2654-2427-4852-a351-80d3046d1d87" />


Day 1   <---
- Set up player class with proper animation and 8 directions input. Add playerID(1, 2, 3, 4), character ID(determines the player skin) and walking speed as parameters.
- Set up two tile maps, one for the floor and one for furniture. Add collisions.
- Art: Create animations and sprites in aseprite

Day 2  
- Scale pixel art (640x360 base resolution) with nearest neighbour algorithm based on display size (1080p, 1440p)
- Add a way to grab items, put them on the floor or on certain tabletops, furniture, or to give to your teammate.
- Add sprinting and walking.
- Add player camera

Day 3
- each sleeper has a noise meter that rises with nearby sprinting and thrown or dropped items, and decays over time. At full, they wake up and search for you
- dog patrols between waypoints with a simple vision cone (Area2D plus a raycast). If it sees you, you fail, or you're sent back to the start.
- HideSpot nodes (furniture, fridge) that hold one player. A hidden player is invisible
- toss a small item to make noise elsewhere as a distraction??

Day 4
- Add menu ui and levels system.
- Add sfx and xmas music!
- Add timer

Day 5
- 3 to 5 playable levels

Day 6
- Add story and polish
- Add dialogue

Day 7 
- Wrap up!
