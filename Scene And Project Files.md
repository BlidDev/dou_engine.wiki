# Setting up scene and project files

Up until now every time we wanted to register, add or change anything in our project we'd need to change the C++  code and recompile, this is both slow and annoying. The best solution would be outsourcing our scene representation to another format, such as a 3rd party YAML file, giving us the ease of editing in a more readable format without the need to recompile upon every change.

### Migrating to YAML
Let's start by translating our scene data to the `.scene` format. Instead of actually writing everything manually inside a file we can simply add the following line to our code:

```C++

// src/main.cpp
void TestScene::on_create() {
    ...
    manager->write_scene_to_file("res/test_scene.scene", this);
    engine::lua_action_init(this);
}

```

Now run the program and you should see that the `.scene` file was created.
Here's our player entity in YAML for example:

```Yaml
#res/test_scene.scene
- Entity: 3345430133458640895
  Tag:
    Tag: Player
  Transform:
    Position: [0, 0, -1]
    Size: [0.1, 1, 0.1]
    Rotation: [0, 0, 0]
  PhysicsBody:
    Gravity: 9.8
    Mass: 20
    Slipperiness: 0.01
    Velocity: [0, 0, 0]
    Is Solid: true
    Is Static: false
    Move Delta: [0, 0, 0]
  Camera:
    Pitch: 0
    Yaw: 90
    Up: [0, 1, 0]
    FovY: 90
    Projection: Perspective
    Max Distance: 30
    Present Shader: camera_present.glsl
  Lua Actions:
    - Path: fps_controller.lua
      Fields:
        this: [u, 3345430133458640895]
```

As you can see, everything here is pretty much the same as the `C++` side but in a different format. The only thing special you might've already noticed is the `Fileds` section under `Lua Actions`. By default, every non `local` variable in a lua script attached to an entity will be serialized with the current value of the time of the `write_scene_to_file` call.<br> This also includes the built in `this` UUID variable. If we where to add this line `test = vec3.new(0,1,1)` to our `fps_controller.lua` script we would see the following change in our `.scene` file:

```Yaml
Lua Actions:
  - Path: fps_controller.lua
    Fields:
      test: [v3, [0, 1, 1]] # <-----
      this: [u, 3345430133458640895]
```

It's also good to mention that every serialized variable must follow the `NAME: [TYPE, CONTENT]` format. Here's the table of all the supported formats:

| Type | Identifier | Example |
| ---- | ---------- | ------- |
| `UUID`|   `u`| `foo: [u, [1234]]`|
| `int`| `i`| `foo: [i, 123]`|
| `float` | `f`| `foo: [f, 12.34]`|
| `bool`| `b`| `foo: [b, true]`|
| `vec2`| `v2`| `foo: [v2, [1,2]]`|
| `vec3`| `v3`| `foo: [v3, [1,2,3]]`|
| `vec4`| `v4`| `foo: [v4, [1,2,3,4]]`|


> **_IMPORTANT NOTE:_** This goes both ways, if we manually add fields to an entity's `Lua Actions` section it would technically be possible to use them inside the script.

--- 
Ok, now that have a valid `.scene` file, it's time to actually read from it, to do this we'd need to "reverse" the operation of `TestScene::on_create()`.

First step would be to remove the entity creation section and the `write_scene_to_file` statement and then tell the engine to read from our file: 

```C++
void TestScene::on_create() {
    engine::DU_INFO("Hello!");
    engine::LuaManager::init("res/util.lua");
    s_render_data.clear_color = {0.5f, 0.5f, 0.5f, 1.0f};

    
    add_from_file("res/test_scene.scene");
    engine::lua_action_init(this);
}
```

Notice that we added the `add_from_file` function, this is a built in member function of the `engine::Scene` class that simply reads the data from a given file and **appends** it to the current scene instance. In this case it's the same as creating in from the file.

Now if we'll run our program will get a crash with the following message

> <span style="color:red">[TIME] ENGINE: Entity being used before initializing</span>

While this might not be obvious at first it has actually nothing to do with our `on_create` function. Let's take a second look at the `on_update` function:

```C++
void TestScene::on_update(float dt) {
    close = engine::is_key_pressed(GLFW_KEY_ESCAPE);


    engine::lua_action_update(this, dt);
    engine::fixed_physics(this, 50, dt);

    glm::vec2 view_size = manager->main_window.size();

    engine::rescale_camera_to_window(player.get_component<engine::CameraComp>(), manager->main_window);
    engine::draw_to_camera(manager->render_data, view_size, player, registry, &s_render_data);
    engine::present_camera(player, get_mesh("quad_tex"));

    manager->main_window.swap_and_poll();
}
```

As you can see we're still using our `player` member entity object but we no longer have an actual implementation for it. Unfortunately, there isn't a very clear solution for this problem; However, Dou does provide a workaround.


#### Global Scene Data

If we where to look at the very top of our `.scene` file we would see this section:
```yaml
Scene: Test
Render Data:
  Main Camera: 0
  Ambient: [1, 1, 1]
  Ambient Strength: 0.1
  Clear Color: [0.5, 0.5, 0.5, 1]
```

The top of `.scene` files are reserved for global scene data, and most importantly in this case the `Main Camera` field. This field is a `UUID` variable that points at the entity that should be considered the "viewer" of the given scene, allowing us to define our "player" on the YAML side.

While not the most clean, changing that variable to the `UUID` number of the player entity like for example:

```yaml
Render Data:
  Main Camera: 9598429304587937462
  Ambient: [1, 1, 1]
  Ambient Strength: 0.1
  Clear Color: [0.5, 0.5, 0.5, 1]
Entities:
  - Entity: 9598429304587937462
    Tag:
      Tag: Player
...
```

Should do the trick. The only thing left to do is to change our `on_create` function a bit again:
```C++
void TestScene::on_create() {
    engine::DU_INFO("Hello!");
    engine::LuaManager::init("res/util.lua");
    //s_render_data.clear_color = {0.5f, 0.5f, 0.5f, 1.0f}; <---- no longer necessary, read by yaml

    add_from_file("res/test_scene.scene");

    player = uuid_to_entity(main_camera); // remember we need to convert it from UUID to an actual Entity
    
    engine::lua_action_init(this);
}
```

Now if we run the program we can see the same results but now everything is read from the `.scece` file! Try editing it and playing around to get a feel of the YAML format.


Understanding how to represent our scenes in a file format helps a lot but there's still one more thing Dou has to offer to make our life a little easier, this being a project file.

### Project files

A project file is basically the same as a `.scene` file but for representing our whole project, think of it like how a `.scene` file replaces the process in the `on_create` scene function a `.prj` file is meant to do the same but for the `engine::on_start` one.


#### Writing a basic project file
Let's start by creating a new file called `res/test_project.prj` and write them following inside:

```yaml
Project Name: TestProject
Paths:
  Shaders:
    - res/shaders
  Textures:
    - res/textures
  Meshes:
    - res/meshes
  Scripts:
    - res/scripts
Layers:
  Layer 0:
    Depth Test: true
    Wireframe Mode: false
```

Reading the file we can determine a few things it does:
- Defining a project name.
- Telling the engine the paths to look for assets in (in this case everything is in `res`).
- Defining the attributes of each rendering layer (16 layers in total), we're only interested in `0` right now so it's the only one written.


> **_NOTE:_**  Project files are very modular, you only need to put in the data necessary for the project. Everything missing would be set to default.

With this file we can change our `on_start` from this:
```C++
int engine::on_start(engine::SceneManager* manager) {
    // Create the object
    manager->main_window = Window("Test Game", 1280, 720);
    engine::set_input_window(manager->main_window);

    // Initial setup
    set_clear_flags(manager->render_data, GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    set_layer_depth(manager->render_data, 0, true);

    // Shader setup
    manager->register_shader("res/shaders/basic.glsl");
    manager->register_shader("res/shaders/camera_present.glsl");
    make_default_ubos(manager);


    // Mesh setup
    manager->register_mesh("triangle",engine::MeshBuilder()
                           .vertices(engine::P_TRIANGLE, engine::P_TRIANGLE_S)
                           );
    manager->register_mesh("quad_tex", mesh_from_file("res/meshes/quad_tex.sff"));
    manager->register_mesh("cube", mesh_from_file("res/meshes/cube.sff"));

    // Script setup
    manager->register_script("res/scripts/fps_controller.lua"); 
    manager->register_script("res/scripts/trigger.lua"); 

    manager->register_scene<TestScene>("Test");
    manager->set_current("Test");
    return 0;
}
```


To this:
```C++
int engine::on_start(engine::SceneManager* manager) {
    // Create the object
    manager->main_window = Window("Test Game", 1280, 720);
    engine::set_input_window(manager->main_window);

    // Initial setup
    set_clear_flags(manager->render_data, GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    set_layer_depth(manager->render_data, 0, true);

    // Mesh setup
    manager->register_mesh("triangle",engine::MeshBuilder()
                           .vertices(engine::P_TRIANGLE, engine::P_TRIANGLE_S)
                           ); // Not moved to .sff for the sake of the tutorial 

    read_project_file("res/test_project.prj", manager); // <---------
    make_default_ubos(manager); // Moved to after the shader creation

    manager->register_scene<TestScene>("Test");
    manager->set_current("Test");
    return 0;
}
```

In this version we added `read_project_file` and moved all the asset registration to the YAML side; Thus making the process of registering an asset as simple as adding  the file to the correct path. But we can do better.


### Registering and running scenes using `.prj` files
As the title suggest, you can declare and run scenes directly from a `.prj` file, but this comes with one important limitation. Normally, each scene is implemented as its own C++ class derived from `engine::Scene` (for example, `TestScene`). This lets you write scene specific logic and keep everything strongly typed.

When loading scenes from project files, however, the engine has no way of knowing which concrete scene class to associate data read from `.scene` file with. To handle this, we must use a generic "one size fits all" scene class that can load and run any scene described in YAML. This allows scenes to be created and managed entirely through the project file, at the cost of giving up scene specific logic.

> <span style="color:lightgreen"> **_NOTE:_** You can freely mix both approaches. Use the “traditional” way (custom `engine::Scene` classes) for scenes with specific or complex logic, and the automatic `.prj` loading system for the easier to handle scenes.
>
><span style="color:lightgreen"> Just make sure that custom scene files are not placed in the directory scanned by the project file, otherwise they'll be picked up by the generic loader. </span>

> (another) **_NOTE:_** This tutorial shows how to use the generic scene implementation but for ease of learning we'll continue using our custom `TestScene` class for next tutorials.

<br>

Now, Dou already comes with a built in scene implementation built for this exact purpose called `engine::DefaultRT`, but if you feel like implementing your own generic class for whatever reason the process is as simple as implementing a scene class and changing this part

```C++
// main.cpp
std::unique_ptr<engine::Scene> engine::create_runtime_scene() {
    return std::make_unique<engine::DefaultRT>();
}
```
To this:
```Cpp
std::unique_ptr<engine::Scene> engine::create_runtime_scene() {
    return std::make_unique<MySceneClass>();
                            ^^^^^^^^^^^^
}
```
Finally, in order to make this work we need to:

1. Remove the line `manager->register_scene<TestScene>("Test");`
2. Add the following to our `.prj` file
    ```yaml 
    Project Name: TestProject
    Paths:
     Scenes: # <--------
       - res # <--------
     Shaders:
       - res/shaders
     Textures:
       - res/textures
     Meshes:
       - res/meshes
     Scripts:
       - res/scripts
    Layers:
      Layer 0:
        Depth Test: true
        Wireframe Mode: false
    ```

Now if everything ran correctly we should be able to play our game the exact same way.

#### `Startup Scene`

It's also possible to allow your project file to determine which scene should be played first like so:
```yaml
Project Name: TestProject
Startup Scene: Test # <-----------

Paths:
...
```

This has to be allowed on the C++ side with:
```C++
read_project_file("res/test_project.prj", manager, true, true);
                                                   ^^^^^^^^^^ 
```

And with the removal of:
```C++
manager->set_current("Test");
```

#### `Root Path`

The final node to talk about is `Root Path`, this node tells Dou what path to attach to the beginning of the asset paths. So writing:

```yaml
Project Name: TestProject
Root Path: res # <-------
Paths:
  Shaders:
    - shaders
  Textures:
    - textures
  Meshes:
    - meshes
  Scripts:
    - scripts
Layers:
  Layer 0:
    Depth Test: true
    Wireframe Mode: false
```

Would be the same as:
```yaml
Project Name: TestProject
Paths:
  Shaders:
    - res/shaders
  Textures:
    - res/textures
  Meshes:
    - res/meshes
  Scripts:
    - res/scripts
Layers:
  Layer 0:
    Depth Test: true
    Wireframe Mode: false
```

### Stuck?
Here's the [full app code](https://github.com/BlidDev/dou_engine/tree/main/tutorials) in case something didn't work out.



---
Now that we can edit and manage and edit our scene and project much more easily, it's time to dive deeper into [entity hierarchy](<Entity Hierarchy>) and do some really cool stuff:)

