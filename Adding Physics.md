
# Making a FPS camera controller
In the [last tutorial](<FPS Controller>), we used `transform.translate` in order to move our player around the scene. While this was valid for that simple demo in a real game we'd want some sort of gravity/physics simulation. In this tutorial we're going to go over how to implement basic gravity and AABB collision detection.


> **Disclaimer:** At the time of writing this tutorial Dou's physics system is extremely basic so don't expected a whole lot. The physics modules is next on the roadmap however and will hopefully get updated soon.


### Getting things ready

In order to properly check if physics work we first need a playground, and this triangle won't do. Let's add floor slab we can stand on.

1. Copy the contents of [this file](code/adding_physics/cube.sff) as `res/cube.sff`.

2. Register it:
    ```C++

    int engine::on_start(engine::SceneManager* manager) {
        ...
        // Mesh setup
        manager->register_mesh("triangle",engine::MeshBuilder()
                               .vertices(engine::P_TRIANGLE, engine::P_TRIANGLE_S)
                               );
        manager->register_mesh("quad_tex", mesh_from_file("res/quad_tex.sff"));
        manager->register_mesh("cube", mesh_from_file("res/cube.sff"));
        ...
    }
    ```

3. And add a slab entity:
    ```C++

    void TestScene::on_create() {
        ...
        engine::Entity slab = create_entity();
        slab.add_component<engine::TransformComp>(engine::TransformBuilder()
                .position({0.0f, -1.5f, 0.0f})
                .size({6.5f, 0.5f, 6.5f})
                );

        slab.add_component<engine::ModelComp>(get_mesh("cube"), 
                                              engine::MaterialBuilder()
                                                      .set_color({0.6f, 0.7f, 0.6f})
                                                      .set_shader(get_shader("basic.glsl"))
                                                      );
        ...
    }
    ```

4. Finally, let's add a small cube on top of our floor:
    ```C++
    ...
    engine::Entity cube = create_entity();
    cube.add_component<engine::TransformComp>(engine::TransformBuilder()
            .position({-1.0f, 1.0f, 0.0f})
            .size({0.5f, 0.5f, 0.5f})
            );

    cube.add_component<engine::ModelComp>(get_mesh("cube"), 
                                          engine::MaterialBuilder()
                                                  .set_color({0.4f, 0.7f, 0.9f})
                                                  .set_shader(get_shader("basic.glsl"))
   ...
    ```

With that our scene should look like this:

![mmmmm_playground](pics/physics_playground)


Great, now let's do actual work.


### Adding Physics

In order to simulate physics in Dou we need to utilize the `PhysicBody` component, this is want the `physics` ECS system will use to run its calculations.
<br> We can begin small with our slab object which just needs to be an immoveable object used as a floor.

```C++
...
slab.add_component<engine::TransformComp>(engine::TransformBuilder()
        .position({0.0f, -1.5f, 0.0f})
        .size({6.5f, 0.5f, 6.5f})
        );

slab.add_component<engine::PhysicsBodyComp>(engine::PhysicsBodyBuilder()
        .gravity(0.0f)
        .is_solid(true)
        .is_static(true)
        );
...
```
Everything is pretty straightforward except one thing, what does `is_static` mean? This flag determines whether the given object can be pushed by other physical objects, we want our floor to stay put so we'll leave it at `false`.

> _**NOTE:**_ A static object does not mean it's immovable - setting `is_static` to be true means the object can move and push but can't be pushed.

Now onto the cube entity:

```C++
cube.add_component<engine::PhysicsBodyComp>(engine::PhysicsBodyBuilder()
        .gravity(5.0f)
        .is_solid(true)
        .is_static(false)
        //.slipperiness(0.3f) optional - this will cause the object to retain about 30% speed 
        // when simulating friction (less resistance in air)
        );
```

Same process but this time we want to apply gravity and make it react to other objects.

With that, we should be able to start simulating physics:

```C++
void TestScene::on_update(float dt) {
...
    engine::lua_action_update(this, dt);
    engine::fixed_physics(this, 50, dt); // <----------
...
}

```

While a simple `physics(scene, dt)` is possible we're calling the fixed version in order to run our simulation in a constant update rate environment (in this case 50 FPS). Doing this ensures more stability across different machines.


Now if we run the program we can see our cube dropping onto the floor!


### Changing our FPS script to use physics

Next step is to make our player obey physics too, so first thing first let's add a `PhysicsBodyComp` to the player entity:

```C++
player.add_component<engine::PhysicsBodyComp>(engine::PhysicsBodyBuilder()
        .gravity(9.8f)
        .mass(20.0f)
        .is_solid(true)
        .is_static(false)
        );
```

Nothing too different here, just notice how we added a `mass` factor, mass becomes important when objects push each other (more mass + gravity => harder to push). This means we'd also probably want to change the mass of `cube` but we'll leave it at the default `10.0f` for now.


Doing this only does half of the trick, we still need to change our `fps_controller.lua` script to accommodate for physics too.
<br>
The main thing we need to change is working with `physicsbody.velocity` instead of `transform.position`. Like in a lot of engines, changing the position directly would override the collision detection effects on velocity and position.

So as of the last tutorial the script should look like something like this:

```Lua
-- res/fps_controller.lua
  
local trans
local cam

local captured = true

function on_init()
    trans = get_transform(scene, this)
    cam = get_camera(scene, this)


    -- capture mouse
    if captured then set_input_mode(scene, util.InputSbj.CURSOR, util.InputMode.CURSOR_DISABLED) end
end



function on_update(dt)
    -- get input
    local f = is_key(util.KeyboardKey.W) - is_key(util.KeyboardKey.S)
    local r = is_key(util.KeyboardKey.D) - is_key(util.KeyboardKey.A)
    local u = is_key(util.KeyboardKey.E) - is_key(util.KeyboardKey.Q)

    local sensi = 4.0
    local mouse_delta = get_mouse_delta() * -dt * sensi


    if is_key_clicked(util.KeyboardKey.G) then
        mode = captured and util.InputMode.CURSOR_NORMAL or util.InputMode.CURSOR_DISABLED;

        set_input_mode(scene, util.InputSbj.CURSOR, mode)
        captured = not captured
    end


    -- handle input
    if captured then handle_mouse_delta(cam, mouse_delta, true) end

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

Migrating this code to use physics is pretty easy, let's do it step by step

1. We no longer need our `TransformComp`, change it to `PhysicsBodyComp` instead
    ```Lua
    ---local trans
    local phys
    local cam
    ...
    function on_init()
    ----trans = get_transform(scene, this)
    ++++phys = get_physicsbody(scene, this)
        cam = get_camera(scene, this)
        ...
    end

    ```

2. Change `:translate()` to `velocity`:
    ```Lua
    ---trans:translate(move * speed * dt)
    phys.velocity = phys.velocity +  move * speed * dt
    ```
3. And as a bonus let's add jumping:
    ```Lua
    ---local u = is_key(util.KeyboardKey.E) - is_key(util.KeyboardKey.Q)

    if is_key_down(util.KeyboardKey.SPACE) and phys.move_delta.y == 0.0 then
        -- jump only when not moving vertically (i.e. grounded)
        -- we might want to add `and phys.gravity != 0.0` but let's keep it short
        local jump_force = 5.0
        phys.velocity.y = jump_force
    end

    ...
    local move = (forward * f) + (right * r) ---+ (cam.up * u)
    ```

With all of this combined we should get this result:
![fps_jumping](pics/fps_physics_demo.gif)

<br>

Pretty cool huh? But wait, there's more!


### Native and Lua intersection callback
Dou's physics system also allows us to run complex `on_intersection` event scripts using both Lua or native scripting. So naturally the next step is to add a cube that yells at you if you collide with it.

First add the entity:

```C++
engine::Entity cube2 = create_entity();
cube2.add_component<engine::TransformComp>(engine::TransformBuilder()
        .position({-1.0f, 0.0f, 3.0f})
        .size({0.35f, 0.35f, 0.35f})
        );
cube2.add_component<engine::PhysicsBodyComp>(engine::PhysicsBodyBuilder()
        .gravity(0.0f)
        .is_solid(false)
        );
cube2.add_component<engine::ModelComp>(get_mesh("cube"), engine::MaterialBuilder()
                                                       .set_color({0.2f, 0.2f, 0.2f})
                                                       .set_shader(get_shader("basic.glsl"))
```

#### Native script
`PhysicsbodyComp` expects a C style function pointer as its native callback, it must return an `int` and accept `Scene&, Entity, Entity` as its arguments:

```C++
auto on_enter = [](engine::Scene& a, engine::Entity self, engine::Entity other) {
    if(!other.has_component<engine::TagComp>()) return 0;

    engine::DU_CRITICAL("HOW DARE YOU {}", other.get_component<engine::TagComp>().tag);
    return 0;
};
```

And to add this it's as simple as:
```C++
cube2.add_component<engine::PhysicsBodyComp>(engine::PhysicsBodyBuilder()
        .gravity(0.0f)
        .is_solid(false)
        .intersects_callback(on_enter) // <----------
        );
```

Now if we run the game we can see the critical message being printed upon collision.

#### Lua script
Doing this in lua is really similar to the native method. The only difference here is that instead of a function pointer we specify a script name and a function name to be called.

Begin by writing a new script `res/trigger.lua`:
```Lua
-- Keep in mind that e and o are UUIDs rather than Entity
function inter(e,o)
    if not has_tag(scene, o) then return 0 end

    log_critical("HOW DARE YOU {}", 
        get_tag(scene,o).tag) -- scene is already set by Dou
    return 0
end
```

Now it's a matter of registering and attaching everything:
```C++
// src/main.cp
manager->register_script("res/trigger.lua"); 

// src/test_scene.cpp

cube2.add_component<engine::LuaActionComp>(cube2.uuid()) // <----------
    .add(this, "trigger.lua"); // <----------

cube2.add_component<engine::PhysicsBodyComp>(engine::PhysicsBodyBuilder()
        .gravity(0.0f)
        .is_solid(false)
        .bind_intersects_callback("trigger.lua", "inter") // <----------
        );
```

And we get the same behaviour as the native method.

### Stuck?
Here's the full code in case something didn't work out:

**include**\
└ [`test_scene.h`](code/first_triangle/include/test_scene.h)\
**res**\
├ [`basic.glsl`](code/first_triangle/res/basic.glsl)\
├ [`camera_present.glsl`](code/first_triangle/res/camera_present.glsl)\
└ [`quad_tex.sff`](code/first_triangle/res/quad_tex.sff)\
└ [`cube.sff`](code/adding_physics/cube.sff)\
└ [`fps_controller.lua`](code/adding_physics/fps_controller.lua)\
└ [`util.lua`](code/fps_controller/res/util.lua)\
**src**\
├ [`main.cpp`](code/adding_physics/main.cpp)\
└ [`test_scene.cpp`](code/adding_physics/test_scene.cpp)

## What's next?

With most of the core features covered we can begin thinking about making a actual playable game using Dou. But before we do that it's best if we set up our [scene and project files](<Scene and Project Files>) properly first.
