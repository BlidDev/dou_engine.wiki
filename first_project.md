# Making your first project
This page covers how to create a minimal game in Dou using C++. While I do recommend reading this tutorial as it's really good to understand the fundamentals of Dou, it is possible make a game in Dou with C++ free Lua workflow using the [Whisk editor](https://github.com/BlidDev/Whisk) so check it out if you're interested.

---

Creating any game in Dou can be broken down into 3 steps:

1. Defining any entry point.
2. Adding a `SceneManager` and registering your game's scene.
3. Creating and manipulating entities in the scenes.


### Defining an entry point
DouEngine as a library has it's own entry point, meaning `int main()` is being handled by the Dou rather than the app itself.

So create a `game/src/main.cpp` and add the following functions:

```cpp

int engine::on_start(engine::SceneManager* manager) {

    return 0;
}

int engine::on_end(engine::SceneManager* manager) {
    return 0;
}

std::unique_ptr<engine::Scene> engine::create_runtime_scene() {
    return std::make_unique<engine::DefaultRT>();
}

```

As you can see we added 3 functions, the first 2 are pretty easy to understand, `on_start` is getting called on the (you guessed it) very beginning of the program and `on_end` is the very last function called before the program exists. The "middle" of the program (i.e. the update loop) is being handled behind the scenes by the very `SceneManager` object we're getting passed into the functions, we'll see why this is useful later.

This is good and all but what's `create_runtime_scene`? Well, this function needs to be defined on every single project we made but it only regards a more advanced level of Dou, We'll learn all about it's uses in the [Dou project file]() tutorial, but for now leave it as is.
