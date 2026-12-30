rhythm game rhythm game rhythm game rhythm game

a rhythm game made by DCMitul, readsack and aki for larpyaki in Godot.

itch: https://definitelynotaki.itch.io/rhythm-game
for win and linux builds check releases

-- local & online 2-player multiplayer

### run instructions:
- to run debug environments locally, just extract the repo as a .zip and run it in Godot. That's it.
- if you want to run the server locally too, just run `npm install` & `npm start` in the /server directory.
  - running that makes the server listen on port 3069. to actually use it, temporarily set the url in code/nwmgr.gd to ws://localhost:3069. DO NOT use https://, as it breaks it.
  - If you want to host your own server using hosting services such as Render and Fly, feel free. Just make sure to change the url in code/nwmgr.gd, and also to use "wss://url-name-here.pls" instead of https://

### adding songs: (refer to [TOOLS.md](TOOLS.md) for instructions on how to make the charts & stems)
- add the stems & chart .json(s) to a folder in musik/
- duplicate a level in levels/ and set `song`, `charts_p1` and `charts_p2`. Make sure you add every stem.
- add a track picker card with its `scene` set to the new level's scene.
- if you want online too, add the song to `SONGS` in code/lobby.gd, and `SONG_INST` in server/server.js, then redeploy the server. 

chart files will look something like this, with time & length in ms and lanes from 0 to 3:

```json
{ "notes": [[1500, 0, 0], [1750, 2, 0]] }
```

the third value is the hold length. hold notes aren't in the game. Yet.

### Controls!

### Player one(left side) - 
a - First Button  
s - Second Button  
w - Third Button  
d - Fourth Button

### Player two(right side) -

Left Arrow - First Button  
Down Arrow - Second Button  
Up Arrow - Third Button  
Right Arrow - Fourth Button


# Sneek Peeks
The Main Menu
![MainMenu](/assets/readmeassets/TITLE.png)

The Song Picker
![SongPicker](/assets/readmeassets/picker.png)

A Song in play!
![Playing](/assets/readmeassets/playing.png)



# Known issues
- A few of the buttons will not work cus we didn't do them yet :P
- Sometimes the picker lags and takes a while to work. No idea why that is
- It's still in development so expect minor bugs


# Contributions
### Readsack
- The main game(connecting scenes and stuff) and assets

### Aki
- Multiplayer part(in development), also the main game, assets and the tracks.

### dcm
- The menu's (main menu, pause menu, picker, end screen)