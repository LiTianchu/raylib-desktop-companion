# NUS GameCraft 2026

**Submission to NUS GameCraft! 2026**

**Game Title: Tiny Wasteland Chronicler**  
**Theme: Bang!**

<img src="demo/gif_demo.gif" width="640" />
<img src="demo/1.png" width="640" />

A narrative desktop companion set in a post-apocalyptic world where the old world vanished in a big "Bang" of civilization-ending weapon.

The game displays a infinite side scrolling scene at the bottom of your computer screen, with procedurally generated cozy scenery.

"The chronicler" and her vehicle is running at the center. Keyboard presses, mouse clicks, and scrolling add fuel to her vehicle.

When the vehicle is running, "The chronicler" will write the records about the world while you focus on other things with your PC.

Story progress will increase overtime.
Player's happiness, nutrition and hydration will produce a "Productivity" value, each property has a weightage in the computation (happiness 50%, nutrition: 30%, hydration: 20%).

The productivity will affect the speed of story_progress increasing.

The game restores player stats, currency, story progress, and elapsed play time automatically on launch. It saves every 30 seconds and on exit to `%LOCALAPPDATA%\Tiny Wasteland Chronicler\saves\autosave.json`, keeping the previous valid save as a recovery backup. Progress advances while the game is running.

<img src="demo/full.gif" width="640" />

### Tools

- Programming Language: Zig 0.17
- Rendering Library: Raylib 6.2

### Build

```
zig build
```

### Build & Run

```
zig build run
```
