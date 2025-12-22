# Making a FPS camera controller (Native Action version)
With our [first triangle](<First Triangle>) being properly done and working it is time we add some complex behavior to our game. The most classic example would be player controls, so let's add a simple FPS functionality to our `player` entity.


> **_NOTE:_** This tutorial is the `C++` native script version of the [`Lua` based one](<FPS Controller>), it's possible to make everything using both native and `Lua` scripts but I'd recommend using `Lua` as it doesn't require recompilation upon every change which can get annoying.

<br>

### Breaking down the task
Moving from a simple rendered triangle to full on FPS camera controls might seems like a big leap but it's easier than you think; Let's lay out everything we'd need to achieve something like this:

- Some sort of a player entity with a `TransformComp` and a `CameraComp`.
- Declare and implement a `FPSController` action struct that converts player input into movement.
- Associate the action with the player entity.
- Execute the runtime (i.e `init`, `update` and `end`) functions of the action.


Looking at this list we can see that we already got the first item covered in the last tutorial. This is good because it's the hardest part. So let's move on.

### The FPS controller action
Declaring a native action is very similar to deriving from the `Scene` class. Begin by adding a `include/fps_ctrl.h`

```C++
// include/fps_ctrl.h
#pragma once
#include <engine.h>

struct FPSController : public engine::UpdateComp {

    // optional
    void on_init(engine::Scene* scene, engine::Entity self);

    // mandatory
    void on_update(engine::Scene* scene, engine::Entity self, float dt);

    // optional
    // void on_end(engine::Scene* scene, engine::Entity self);
};
```

Pretty straightforward, now let's implement everything in `src/fps_ctrl.cpp`:

```C++
// src/fps_ctrl.cpp
#include "fps_ctrl.h"

void FPSController::on_init(engine::Scene* scene, engine::Entity self) {
    // capture the cursor
    engine::set_input_mode(scene, GLFW_CURSOR, GLFW_CURSOR_DISABLED);
}


void FPSController::on_update(engine::Scene* scene, engine::Entity self, float dt) {
    // get components
    auto& trans = self.get_component<engine::TransformComp>();
    auto& cam = self.get_component<engine::CameraComp>();

    // refresh camera target
    engine::update_camera_target(cam, trans.position());


    // get input
    float f = (float)(engine::is_key_pressed(GLFW_KEY_W) - engine::is_key_pressed(GLFW_KEY_S));
    float r = (float)(engine::is_key_pressed(GLFW_KEY_D) - engine::is_key_pressed(GLFW_KEY_A));
    float u = (float)(engine::is_key_pressed(GLFW_KEY_E) - engine::is_key_pressed(GLFW_KEY_Q));

    float sensi = 2.0f;
    glm::vec2 mouse_delta = engine::get_mouse_delta() * sensi * -dt;

    // handle input
    auto pos = trans.position();
    engine::handle_mouse_delta(&cam, pos, mouse_delta, true);

    glm::vec3 forward = engine::get_flat_forward(cam.target, pos) * 3.0f;
    glm::vec3 right   = engine::get_right(cam.target, pos, cam.up) * 3.0f;

    float speed = 3.0f;
    glm::vec3 move = (f * forward) + (r * right) + (u * cam.up);

    // apply
    trans.translate(move * speed * dt);
}
```
This is kinda standard stuff, just a few notes:

- In `on_init` we're calling `set_input_mode` in order to capture the mouse cursor.

- We're multiplying by `-dt` in order to invert the mouse input.
- The last `bool` flag in `handle_mouse_delta` is whether to lock the view at 90° or not.
- We're calling `trans.translate` at the moment, this is far from ideal and we'd prefer having a `PhysicsBody` but we'll do it later.


With that this is our FPS script done, only thing left to do is attaching and running it:

### Registering and attaching actions
`NativeAction` scripts, just like any other resource in Dou, need to be registered before use like so:

```C++
int engine::on_start(engine::SceneManager* manager) {
...
    // Mesh setup
    manager->register_mesh("triangle",engine::MeshBuilder()
                           .vertices(engine::P_TRIANGLE, engine::P_TRIANGLE_S)
                           );
    manager->register_mesh("quad_tex", mesh_from_file("res/quad_tex.sff"));


    // Action setup
    engine::ActionsComp::register_action("FPSController", new FPSController); <----------
...
}

```

Now we can attach it

```C++

void TestScene::on_create() {
...
    player.add_component<engine::ActionsComp>()
        .add("FPSController");
...
}
```

Notice how when constructing it we pass the parent entity `UUID`. After doing that we just call the `add` member function of the `LuaActionComp` object reference returned from `add_component`.

Ok, it's now just a matter of

### Calling the lua scripts runtime functions
Just like any other work with entities and components we need to call a system function that goes over all the entities matching the component requirements:

```C++
void TestScene::on_create() {
...
    engine::actions_init(this);
}

// ========================================

void TestScene::on_update(float dt) {
    close = engine::is_key_pressed(GLFW_KEY_ESCAPE);

    engine::actions_update(this, dt);
... 
}

// ========================================

void TestScene::on_end() {
    engine::actions_end(this);
    engine::DU_INFO("Bye!");
}

```


Now if everything compiled and run correctly you should have a result like this:

![fps_control](pics/fps_controller.gif)


### Stuck?
Here's the full code in case something didn't work out:

**include**\
└ [`test_scene.h`](code/first_triangle/include/test_scene.h)\
└ [`fps_ctrl.h`](code/fps_controller_native/include/fps_ctrl.h)\
**res**\
├ [`basic.glsl`](code/first_triangle/res/basic.glsl)\
├ [`camera_present.glsl`](code/first_triangle/res/camera_present.glsl)\
└ [`quad_tex.sff`](code/first_triangle/res/quad_tex.sff)\
**src**\
├ [`main.cpp`](code/fps_controller/src/main.cpp)\
└ [`test_scene.cpp`](code/fps_controller/src/test_scene.cpp)
└ [`fps_ctrl.cpp`](code/fps_controller_native/src/fps_ctrl.cpp)


---
We can now control the camera and move around the scene, next thing to do it to [add physics](<Adding Physics>), see you there!
