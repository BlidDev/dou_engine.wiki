# Making your first project
This page covers how to create a minimal game in Dou using C++. While I do recommend reading this tutorial as it's really good to understand the fundamentals of Dou, it is possible make a game in Dou with C++ free Lua workflow using the [Whisk editor](https://github.com/BlidDev/Whisk) so check it out if you're interested.

---

Creating any game in Dou can be broken down into 3 steps:

1. Defining any entry point.
2. Adding a `SceneManager` and registering your game's scene.
3. Creating and manipulating entities in the scenes.


### Defining an entry point
DouEngine as a library has it's own entry point, meaning `int main()` is being handled by the Dou rather than the app itself.

So create a `game/src/main.cpp` and add the following functions
