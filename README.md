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
- HideSpot nodes (furniture, fridge) that hold one player. A hidden player is invisible when dog or child comes to search.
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
