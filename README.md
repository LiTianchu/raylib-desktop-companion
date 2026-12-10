# NUS GameCraft 2026

**Submission to NUS GameCraft! 2026**

**Game Title: Tiny Wasteland Chronicler**  
**Theme: Bang!**

A cozy desktop companion set in a world where the civilization have ended in a big "Bang".  
The game displays a infinite side scrolling scene at the bottom of your computer screen, with procedurally generated cozy post-apocalytic scenery. A girl with her vehicle will be at the center of the scene.  
Keyboard presses, mouse clicks, and vertical or horizontal scrolling add fuel even while another application is focused. Holding a key or mouse button adds fuel every 150 ms at 40% of the reward for a fresh press. Continuous scrolling is also limited to one fuel gain every 150 ms.
As the girl move forward, the scene will start scrolling, along the way, random items can be picked up automatically which can replenish the girl's wellbeing status.  
When the girl's status is maintained above a certain threshold, the girl will start writing her journal about the world.  
A cozy Lo-Fi background music will be playing when the game is launched. The player can cycle through the available tracks.

Story progress will increase overtime.
Player's happiness, nutrition and hydration will produce a "Productivity" value, each property has a weightage in the computation (happiness 50%, nutrition: 30%, hydration: 20%).
The productivity will affect the speed of story_progress increasing.

The game restores player stats, currency, story progress, and elapsed play time automatically on launch. It saves every 30 seconds and on exit to `%LOCALAPPDATA%\Tiny Wasteland Chronicler\saves\autosave.json`, keeping the previous valid save as a recovery backup. Progress advances while the game is running.
