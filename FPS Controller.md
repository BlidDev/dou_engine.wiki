# Making a FPS camera controller
With our [first triangle](<First Triangle>) being properly done and working it is time we add some complex behavior to our game. The most classic example would be player controls, so let's add a simple FPS functionality to our `player` entity.


> **_NOTE:_** This tutorial uses the `Lua` scripts method rather than native scripting as it's more idiomatic. If you're interested you can check out the [native scripting](<FPS Controller (Native)>) version of this tutorial.

<br>

### Breaking down the task
Moving from a simple rendered triangle to full on FPS camera controls might seems like a big leap but it's easier than you think; Let's lay out everything we'd need to achieve something like this:

- Some sort of a player entity with a `TransformComp` and a `CameraComp`.
- A `Lua` state.
- Write a `fps_controller.lua` script that converts player input into movement.
- Associate the script with the player entity.
- Execute the runtime (i.e `init`, `update` and `end`) functions of the script.


Looking at this list we can see that we already got the first item covered in the last tutorial. This is good because it's the hardest part. So let's move on.

### Adding a `Lua` state
Before we're able to do anything with `Lua` we first need to set up the `Lua` backends of Dou at the beginning of the program.

> **_NOTE:_** Dou `Lua` architecture is based on the `sol2` library.

This can be done like so:

```C++
int engine::on_start(engine::SceneManager* manager) {
    // Create the object
    manager->main_window = Window("Test Game", 1280, 720);
    engine::set_input_window(manager->main_window);

    // Initialize Lua backends
    engine::LuaManager::init(/* util_path */);
...
}

```

Ok nice but what's `util_path`? This is a path to a utility file that Dou then loads all the variable inside of to the global environment, making it available for all scripts. This is where we'd store our `KeyboardKey` enum for example. It's possible to write your own but for now you'd be better off saving the [default one](https://github.com/BlidDev/dou_engine/tree/main/tutorials/GLOBAL_RES/util.lua) to `res/util.lua` and change the line to:
```C++
engine::LuaManager::init("res/util.lua");
```

> <span style="color:yellow">**_NOTE:_** While it's technically possible to keep `util_path` empty I'd highly recommend loading a util file as it makes things much easier.</span>

> <span style="color:LightGreen">**_(another) NOTE:_** If you're using a Lua LSP of any kind Dou ships with a [stub file](https://github.com/BlidDev/dou_engine/tree/main/res/engine_defs.lua), putting this file in your project directory would automatically make you LSP aware of Dou's functions and structs reducing errors and enabling code suggestions.</span>

Ok great we now have a functioning `LuaManager` in our program so let's get to the interesting part.


### The FPS controller script
Begin by adding a `res/scripts/fps_controller.lua` script file

```Lua
-- res/scripts/fps_controller.lua

```

This technically works because every function is optional, but let's do something actually useful.
We first need to get our `TransformComp` and `CameraComp` object references so let's add an `on_init` function.

```Lua
-- res/scripts/fps_controller.lua
  
local trans
local cam

function on_init()
    trans = get_transform(scene, this)
    cam = get_camera(scene, this)


    -- capture mouse
    set_input_mode(scene, util.InputSbj.CURSOR, util.InputMode.CURSOR_DISABLED)
end
```

This isn't too different from the `C++` version besides a couple of things:

- No templates - At the current state of the Dou `lua` interface templates are not supported so we need to specify the component type in the function name.
- `scene` - This field this set by the Dou environment to the scene pointer of the parent scene of the entity.
- `this` - Also a field set by Dou containing the `UUID` of the calling entity.
- We're using the `util` module to access `GLFW` variables and capture the mouse.

Now it's on to the updating code:

```Lua
function on_update(dt)
    -- get input
    local f = is_key(util.KeyboardKey.W) - is_key(util.KeyboardKey.S)
    local r = is_key(util.KeyboardKey.D) - is_key(util.KeyboardKey.A)
    local u = is_key(util.KeyboardKey.E) - is_key(util.KeyboardKey.Q)

    local sensi = 4.0
    local mouse_delta = get_mouse_delta() * -dt * sensi

    -- handle input
    handle_mouse_delta(cam, mouse_delta, true)


    -- we could also just use get_forward but I prefer it flat
    local forward = get_camera_flat_forward(cam)
    local right   = get_camera_right(cam)

    local move = (forward * f) + (right * r) + (cam.up * u)
    local speed = 3.0

    trans:translate(move * speed * dt)
end

-- convert from bool to int
function is_key(key)
    return is_key_down(key) and 1 or 0
end

```

This is all pretty standard stuff, just a few notes:

- We're multiplying by `-dt` in order to invert the mouse input.
- The last `bool` flag in `handle_mouse_delta` is whether to limit the view pitch to ±90° or not.
- We're calling `trans:translate` at the moment, this is far from ideal and we'd prefer having a `PhysicsBody` but we'll do it later.


With that this is our FPS script done, only thing left to do is attaching and running it:

### Registering and attaching scripts
`Lua` scripts, just like any other resource in Dou, need to be registered before use like so:

```C++
int engine::on_start(engine::SceneManager* manager) {
...
    // Mesh setup
    manager->register_mesh("triangle",engine::MeshBuilder()
                           .vertices(engine::P_TRIANGLE, engine::P_TRIANGLE_S)
                           );
    manager->register_mesh("quad_tex", mesh_from_file("res/meshes/quad_tex.sff"));


    // Script setup
    manager->register_script("res/scripts/fps_controller.lua"); // <----------
...
}

```

Now we can attach it

```C++

void TestScene::on_create() {
...
    player.add_component<engine::LuaActionComp>(player.uuid())
        .add(this, "fps_controller.lua");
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
    engine::lua_action_init(this);
}

// ========================================

void TestScene::on_update(float dt) {
    close = engine::is_key_pressed(GLFW_KEY_ESCAPE);

    engine::lua_action_update(this, dt);
... 
}

// ========================================

void TestScene::on_end() {
    engine::lua_action_end(this);
    engine::DU_INFO("Bye!");
}

```


Now if everything compiled and ran correctly you should have a result like this:

![fps_control](pics/fps_controller.gif)


### Stuck?
Here's the [full app code](https://github.com/BlidDev/dou_engine/tree/main/tutorials) in case something didn't work out.



---
We can now control the camera and move around the scene, next thing to do it to [add physics](<Adding Physics>), see you there!
