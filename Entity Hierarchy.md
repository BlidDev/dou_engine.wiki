# Utilizing Entity Hierarchy
Like many other engines, Dou is capable of arranging entities in a tree hierarchy; This lets us to many perform complex operations with entities such as making our player able to "pick up" other entities.


### Setup

This tutorial assumes you just finished reading the [scene and project files](<Scene And Project Files>) guide. <br> 
To clear things up, in order to follow this tutorial your setup should look like something like this:

```Yaml
# Project file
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

```C++
// main.cpp
int engine::on_start(engine::SceneManager* manager) {
    ...
    read_project_file("res/test_project.prj", manager);
    make_default_ubos(manager);


    manager->register_scene<TestScene>("Test");
    manager->set_current("Test");
    engine::LuaManager::init("res/util.lua");
    return 0;
}


// test_scene.cpp
void TestScene::on_create() {
    engine::DU_INFO("Hello!");

    add_from_file("res/test_scene.scene");

    player = uuid_to_entity(main_camera); 
    engine::lua_action_init(this);
}
```

And finally you should have a  [`test_scene.scene`](https://github.com/BlidDev/dou_engine/tree/main/tutorials/scene_files/res/)file to read from.

### Implementing hierarchy 
Take a look at our scene:
![fps_jumping](pics/fps_physics_demo.gif)

Let's make the cyan cube a child of our `player`. There are many ways to make one entity a parent of another but the easiest one would be going to `player` in the `.scene` file and adding this:

```Yaml
- Entity: 9598429304587937462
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
        this: [u, 9598429304587937462]
  Children:               <---------------------------- Children list
    - 1411203356397518233 <---------------------------- UUID of the cube
```

Now if we hit run we can see that the cyan cube sticks to the player's movement. However, you'd also notice that the cube is no longer solid. This is because Dou's physics system is based on dominance; This means it'll only calculate physics and collisions for the top most entity in the tree that has a `PhysicsBody` component, the rest will only check for on-intersect events. 

To get a better understanding, take a look at this scene hierarchy tree example, this diagram demonstrate how the physics engine prioritize its calculations:

```
✔️: Entity has a PhysicsBody
✖️: Entity does not have a PhysicsBody
↔️: Entity will perform physics calculations
🚩: Entity will check for on-intersect events


<Scene Root>
├── A ✔️ - ↔️🚩
│
├── B ✔️ - ↔️🚩
│   ├── C ✔️ - 🚩
│   ├── D ✖️
│   └── E ✔️ - 🚩
│
└── Alice ✖️
    ├── Bob ✔️ - ↔️🚩
    └── Conor ✔️ - ↔️🚩
        ├── David - 🚩
        └── Ethan ✖️
```

Now that we understand how hierarchy works, it's time implement something useful using it.


### Hierarchy in practice
Ok, time to ramp things up with something a bit more complex. Let's upgrade our scene code so our player could be able to pick the cyan block up. 

First of all let's change our player entity in the YAML file:
```yaml
- Entity: 9598429304587937462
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
        this: [u, 9598429304587937462]
        Other: [u, 1411203356397518233] # <---------- UUID of the cyan block
        Pickup_distance: [f, 1.0]       # <---------- Pickup distance
 #Children:               <--- No longer necessary
 #  - 1411203356397518233 <--- No longer necessary
```

Excellent, now add the following to our `fps_control.lua`

```Lua
local captured = true -- Mouse cursor captured flag
local picked = false  -- Is cube picked up flag <----------------------

Other = nil -- <-------------
Pickup_distance = nil -- <------------
```

As you can see we add a couple of variables; The most interesting thing about this code is how we set the variables set to `nil`, this allows us to make sure that the value was read set by Dou from a `.scene` file - if the value is `nil` at the actual time of execution this means something went wrong earlier on the chain of actions. We would set `Pickup_distance` to an actual value giving us a fallback option but it isn't really relevant in this case.

Next step would be to make a function that "picks up" the cube:

```lua
function Try_pick_up()
    if picked then
       remove_child(scene, this, Other)
       picked = false
    else
       local Other_pos = get_transform(scene, Other):position()
       local self_pos = get_transform(scene, this):position()
       if v3_distance(Other_pos, self_pos) < Pickup_distance then
           make_child_of(scene, Other, this)
           picked = true
       end
    end
end
```

Looking at the code we can see that it's a simple flip flop statement that removes/adds `Other` as a child to `this` creating the attach-detach effect. Notice how we're also using `v3_distance` to limit the pickup distance in order to make things a bit more realistic.

Last thing left to do is to actually call it:
```Lua
function on_update(dt)
    ...

    if is_key_clicked(util.KeyboardKey.F) then
        Try_pick_up()
    end

    ...
end
```

And now if we run we can see this behavior:

![pickup](pics/pickup.gif)

### Stuck?
Here's the [full app code](https://github.com/BlidDev/dou_engine/tree/main/tutorials) in case something didn't work out.

---
I hope this little example showed you just how powerful hierarchy can get. In the next chapters we're gonna beautify our scene and start experimenting with [lighting](<Lighting>), hope you're exited:)
