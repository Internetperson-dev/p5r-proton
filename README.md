# p5r-proton

## To do

- Fix issues with NVAPI which causes P5R Enhanced and Luma-Framework to crash without `PROTON_DISABLE_NVAPI=1`  (In Luma-Framework's case it seems to be linked to a unimplemented HDR procedure in Wine. This is with [msvcrt40 and vcrun2022](https://github.com/Filoppi/Luma-Framework/releases/tag/latest-840#:~:text=%28Linux%20only%29%20install%20msvcrt40%20and%20vcrun2022%20using%20protontricks) installed using Protontricks.


- This may also be the cause of the black screen on 3D elements when upscaling using the Luma-Framework (Alt + Tabbing can show one frame.)


- Dig further into the high CPU usage when playing the game (Part of it is the port of the game, the other part seems to be linked to a Proton regression past Proton 7. The performance does seem to be fixed in this fork compared to standard Proton Experimental) 



- See if fixing Alt + Tabbing with P5R Enhanced is possible. 


Maybe see if running the game in [Raven](https://github.com/mirkobrombin/raven) improves things? Either by running Steam and P5R in Raven, or building a bridge between Linux Steam and and Raven in compatibility tools. 




See:
- https://github.com/ValveSoftware/Proton/issues/8687#:~:text=Though%2C%20reverting%20to%20Proton%207%2E0%2D6%20seems%20to%20make%20the%20game%20playable%20for%20me%2C%20unlike%20%40a%2Dwip0
- https://github.com/ValveSoftware/Proton/issues/8617#:~:text=The%20menu%20and%20game%20runs%20at%20%7E25%2D30%20FPS%20using%20Proton%2D8%2E0%2D5%20and%20Proton%20Experimental%2E%20I%20didn%27t%20try%20Proton%209%2E0%2D4%2E%20It%20runs%20at%20%7E60%20FPS%20using%20Proton%207%2E0%2D6%20using%20the%20same%20configuration

An attempt to try and solve an issue with Persona 5 Royal in versions past Proton 7 which have much higher CPU usage and a lower framerate.

Right now performance is about equal to Proton 7, but the CPU usage is still much higher. it may be due to changes in Wine's CPU code, or DXVK updates. 

I think the best way to solve it would be to have a Reloaded-II modification that profiles the game, and find what is different between Proton 7 and the latest version of Proton.

Even on Windows it seems the way Persona 5 Royal's PC port uses CPU is inefficient. 

[The AI performance monitoring source code is here](https://github.com/Internetperson-dev/p5r-proton/tree/p5r-perfprobe-source)

