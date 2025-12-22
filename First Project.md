# Making your first project
This page covers how to create a minimal game in Dou using C++. While I do recommend reading this tutorial as it's really good to understand the fundamentals of Dou, it is possible make a game in Dou with C++ free Lua workflow using the [Whisk editor](https://github.com/BlidDev/Whisk) so check it out if you're interested.

---

Creating any game in Dou can be broken down into 3 steps:

1. Defining any entry point.
2. Registering our game's scenes in the global `SceneManager`.
3. Creating and manipulating entities in the scenes.


### Defining an entry point
DouEngine as a library has it's own entry point, meaning `int main()` is being handled by the Dou rather than the app itself.

So create a `game/src/main.cpp` and add the following functions:

```cpp
// src/main.cpp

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

<br>
<br>


## Registering our scenes

Dou is a scene based game engine, this means that if we want to run actual game code, we need to contain it inside one scene or another, pretty much like any other engine out there.
<br>
To create a scene we just need to define a new struct that derives from `engine::Scene` and implements these 4 functions:

```C++
// test_scene.h
#pragma once
#include <engine.h>

class TestScene : public engine::Scene {
public:
    TestScene();

    void on_create();

    void on_update(float dt);

    void on_end();

    bool should_close(); 

private:
    bool close; 
};
```

Ok, great, now let's implement them:

```C++
// test_scene.cpp

#include "test_scene.h"

TestScene::TestScene() : Scene("Test"){

}

void TestScene::on_create() {
    engine::DU_INFO("Hello!");
}

void TestScene::on_update(float dt) {
    static int i = 0;

    engine::DU_INFO("Frame {}", i);

    close = i > 3;
    i++;
}

void TestScene::on_end() {
    engine::DU_INFO("Bye!");
}

bool TestScene::should_close() {
    return close;
}
 


```

Nothing too fancy here, we're just constructing our `engine::Scene` object and implementing our runtime functions. <br>
As you can see we also added console log messages to notify ourselves when the app state changes, and to complete the loop we also added a member `bool close` that turns `true` after 5 frames.


That's pretty much everything we need to have in order to be able to successfully register and run our scene, so let's do it!

```C++
// main.cpp

...

int engine::on_start(engine::SceneManager* manager) {

    manager->register_scene<TestScene>("Test");

    manager->set_current("Test");
    return 0;
}

...
```

There are many ways to register a scene in Dou but the most "idiomatic" way would be: `manager->register<SCENE_TYPE>("SCENE NAME")`. <br>
After doing that it's just a matter of telling Dou what scene to start with, so `manager->set_current("SCENE NAME")` does the trick.



So if everything build and ran successfully we should get this output:

```bash
[TIME] ENGINE: Registered scene Test
[TIME] APP: Hello!
[TIME] APP: Frame 0
[TIME] APP: Frame 1
[TIME] APP: Frame 2
[TIME] APP: Frame 3
[TIME] APP: Frame 4
[TIME] APP: Bye!
```
<br>

Nice, Now we're ready to [add and use entities](<First Triangle>) in our game!
