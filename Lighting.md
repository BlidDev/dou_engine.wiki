# Adding Lighting
Lighting has got to be one of the most important things in any 3D game, not only it makes the scene look much more realistic, it also help the player's depth perception and their ability to navigate in the 3D environment.

Dou Engine does include a lighting engine, however, it's still in very early stages of development and leaves a lot to be desired (like shadows for example), this tutorial goes over all the things Dou has to offer at this point.


## Beautifying our scene
Continuing from [last tutorial](<Entity Hierarchy>), our scene should look like so:
![pickup](pics/pickup.gif)

Now this is pretty nice but if we want to actually introduce lighting it's time to up our game a little. <br> First of all let's register some new textures by putting them in our `res/textures` folder:

![brick](pics/brick.png) ![grass](pics/grass.png)
<br> `res/textures/brick.png`               `res/textures/grass.png`
    
Now replace you `res/test_scene.scene` file [with this](https://github.com/BlidDev/dou_engine/tree/main/tutorials/lighting/res/test_scene_unlit.scene) and you should be left off with this scene:

![unlit](screenshots/unlit_scene)


Let's go over some key changes:
- Every entity has a `TagComp` for easier navigation in the file.
- The pickable  entity is now `Lantern` (the yellow one on the back).
- We now have 2 `Brick` entities with a texture (one made purple).
- The `Floor` entity is now using a grass textures with a `(6,6)` repeat.

Ok our scene is has a lot more going on but it's still unlit, the first step to do that would be to actually use a lighting calculation shader.

## Using A Lighting Shader

The shader is where all the magic calculations happen, and shaders meant to simulate lighting are usually very long, especially when taking engine specific stuff into account. Dou attempts to make that process easier by offering a built-in lighting shader. <br>This shader isn't registered by default and needs to be initiated with this line:
```C++
// src/main.cpp
int engine::on_start(engine::SceneManager* manager) {
...
    read_project_file("res/test_project.prj", manager);
    register_default_lighting_shaders(manager); <----------------------
    make_default_ubos(manager);
...
}
```

Now if we run we should see it has been registered:
```Bash
[TIME] ENGINE: Registered shader DefaultLightingShader
```

> _**NOTE:**_ If you intend using this shader or the lighting engine in general you MUST call `make_default_ubos` before rendering anything as the shaders heavily relies on Dou `UBOS`.

Great, now if we change our objects to use `DefaultLightingShader` instead of `basic.glsl` we can see this:

![dark](screenshots/darkscene)

> _**NOTE:**_ We actually didn't change triangle entity's shader. This is because the `triangle` mesh we registered does not contain `Normal` vertex data meaning it can't be used for lighting calculations. Take a look at `cube.sff` and try to make a `triangle.sff` mesh file with the necessary data as a little exercise:)

As you can already tell, everything became dark, this is due to the fact that we have no actual light casters in the scene, meaning the only "light" is coming from the built in scene `ambient light`. This light is just a small value added to the lighting calculations so unlit areas won't be  pitch black and can be modified here:

```yaml
# res/test_scene.scene
Scene: Test
Render Data:
  Main Camera: 9598429304587937462
  Ambient: [1, 1, 1] <-----------
  Ambient Strength: 0.2 <-----------
  Clear Color: [0.5, 0.5, 0.5, 1]
```

Next step is to take advantage of 

## Light Casters
Dou, like many other engines, offers 3 types of light casters:
- Directional (sun like, not affected by distance)
- Point (Multi directional with center point, fades over distance)
- Spot (Directional, con shaped lighting area, fades over distance)

Let's go over each one.

> <span style="color:yellow">**_NOTE:_** A lot of parameters and principals from now on are very similar to [this tutorial](https://learnopengl.com/Lighting/Light-casters) made by learnopengl.com. I highly recommend taking a look at it if you aren't familiar with something.</span>


### Directional Light (DirLight)
The most basic but useful light caster is the directional one. This caster doesn't fade over distance and is global to the entire scene. It only has a direction, color and strength making it very effective for simulating sunlight. Let's add it to our `triangle` entity like so:

```yaml
- Entity: 475607211173597973
  Tag:
    Tag: Triangle
  Transform:
    Position: [0, 0, 0]
    Size: [1, 1.5, 1]
    Rotation: [0, 0, 0]
  Model:
    Mesh Name: triangle
    Layer: 0
    Immune: false
    Material:
      Shader: basic.glsl
      Ambient: [1, 0, 1]
      Diffuse: [1, 0, 1]
      Specular: [1, 1, 1]
      Shininess: 10
      Texture: UNKNOWN
      Texture Repeats: [1.0, 1.0]
      Is Textured: false
      Tag:
        Tag: Triangle
  DirLight:
    Direction: [-0.4, -1, -0.3]
    Ambient: 0.0 # Minimal value to unlit areas - let's keep it dark
    Color: [0.9692308, 0.89773935, 0.49505326]
    Strength: 0.7
```

Now if we run we can see this result:
![ohdear](screenshots/dirlight)

Much better, we can now clearly see what direction the light is coming from, this lets us tell the border of each cube face much easier.<br>
Note that the scene looks pretty gloomy right now because we chose to keep `Ambient: 0.0` meaning our `DirLight` doesn't that initial strength boost, feel free to play around with it.


### Point Light (PntLight)
A point light is, as its name suggests, a light that shines at all directions from a center point. This caster is very useful when trying to simulate stuff like candles, as a matter of fact, let's actually do that with our `Lantern` pickable entity:

```yaml
- Entity: 2106886870767928452
  Tag:
    Tag: Lantern
  Transform:
    Position: [-1, -1.0, 2]
    Size: [0.15, 0.3, 0.15]
    Rotation: [0, 0, 0]
  Model:
    Mesh Name: cube
    Layer: 0
    Immune: false
    Material:
      Shader: DefaultLightingShader
      Ambient: [1, 0.84, 0.42]
      Diffuse: [1, 0.84, 0.42]
      Specular: [1, 1, 1]
      Shininess: 10
      Texture: UNKNOWN
      Texture Repeats: [1.0, 1.0]
      Is Textured: false
  PhysicsBody:
    Gravity: 9.8
    Mass: 10
    Slipperiness: 0.01
    Velocity: [0, 0, 0]
    Is Solid: true
    Is Static: false
    Move Delta: [0, 0, 0]
  PntLight: # <----------------------------------                
    Color: [1, 0.58, 0.26] 
    Constant: 1           
    Linear: 0.9           
    Quadratic: 2.8       
```

The `PntLight` component only has 4 fields - a color and 3 floats (constant, linear and quadratic) which are in charge of determining how strong the light is and how far away it shines.

Now if we run the game we can pick up our lantern and walk around the scene with it! 

![hella cool](pics/lantern.gif)

### Spot Light (SptLight)
The last caster to talk about is spot light. This light is very similar to a `Point Light` but instead of glowing in all directions it only shines in one direction in a cone shape creating a flashlight effect.

Let's create add a spot light to our `Triangle` entity for now:
```yaml
- Entity: 475607211173597973
  Tag:
    Tag: Triangle
  Transform:
    Position: [0, 0, 0]
    Size: [1, 1.5, 1]
    Rotation: [0, 0, 0]
  Model:
    Mesh Name: triangle
    Layer: 0
    Immune: false
    Material:
      Shader: basic.glsl
      Ambient: [1, 0, 1]
      Diffuse: [1, 0, 1]
      Specular: [1, 1, 1]
      Shininess: 10
      Texture: UNKNOWN
      Texture Repeats: [1.0, 1.0]
      Is Textured: false
      Tag:
        Tag: Triangle
  DirLight:
    Direction: [-0.4, -1, -0.3]
    Ambient: 0.0 
    Color: [0.9692308, 0.89773935, 0.49505326]
    Strength: 0.7
  SptLight: # <----------------------------------------------
    Color: [0.5261538, 0.5261538, 0.5261538]
    Direction: [0, -1, 0]
    Constant: 1
    Linear: 0.05
    Quadratic: 0.021
    Cut off: 20.1
    Outer cut off: 24
```

As you can see, this is almost identical to a `PntLight` but with some additional fields:

- `Color` - Light color.
- `Direction` - The light cone's direction.
- `Constant Linear and Quadratic` - Used to calculate light fade over distance. 
- `Cut off`  - The angle (in degrees) of the cone - used to control the size of the light circle.
- `Outer cut off`: Another angle to determine the light circle border softness - must be bigger that `Cut off`.

Now our scene should cast this light:
![trianglelight](pics/trianglelight)

Excellent, let's step things up and make something practical.


### Adding a Flashlight To The Player
Now that we know about all Dou's light casters, let's try to make a bit more complicated and given the player a toggleable flashlight.

The first step would be to move the `SptLight` component from `Triangle` to `Player`:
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
        Other: [u, 2106886870767928452] 
        Pickup_distance: [f, 1.0]       
  SptLight: # <----------------------------------------------
    Color: [0.5261538, 0.5261538, 0.5261538]
    Direction: [0, -1, 0]
    Constant: 1
    Linear: 0.05
    Quadratic: 0.021
    Cut off: 20.1
    Outer cut off: 24
```

Now open our `fps_controller.lua` script and add the following:
```lua
...
local cam
local spt <---------------

local captured = true -- Mouse cursor captured flag
local light = false <-------------------
local picked = false  -- Is cube picked up flag
...

function on_init()
...
    trans = get_transform(scene, this)
    if has_spotlight(scene, this) then spt = get_spotlight(scene, this) end <----------

...
end
```
In this snippet we added a `SptLight` handle called `spt` (which we only give value to if the player entity has one) and a is-the-light-on bool flag called `light`.


With this setup we can write these lines inside `on_update`:
```lua
function on_update(dt)
    -- get input
    local f = Is_key(util.KeyboardKey.W) - Is_key(util.KeyboardKey.S)
    local r = Is_key(util.KeyboardKey.D) - Is_key(util.KeyboardKey.A)

...
    if is_key_clicked(util.KeyboardKey.R) then
        light = not light
    end

    -- we're getting the direction before the movement to simulate physical delay
    local last_dir = get_camera_dir(cam)

    -- handle input
    if captured then handle_mouse_delta(cam, mouse_delta, true) end

    local forward = get_camera_flat_forward(cam)
    local right   = get_camera_right(cam)

    -- check that spt actually exists
    if spt ~= nil then
        spt.direction = last_dir -- set direction
        -- set the color based on the flag - (0,0,0) is transparent
        spt.color = light and vec3:new(0.5261538, 0.5261538, 0.5261538) or vec3:new(0,0,0)
    end

    local move = (forward * f) + (right * r) 
    local speed = 10.0

    phys.velocity = phys.velocity +  move * speed * dt
end
```

Here are the key additions:
- `is_key_clicked(util.KeyboardKey.R)`: Toggles the flag.
- `last_dir`: We're specifically storing the camera direction before we call `handle_mouse_delta`. This is because by using this "outdated" direction we get a little delay in the flashlight rotation simulating hand-to-eye movement pretty well.
- `if spt ~= nil then`: This check if the `spt` handler is valid and sets the direction and color of the player's spot light.

With all of this combined you should get the following result:
![flashlight](pics/flashlight.gif)

### Stuck?
Here's the [full app code](https://github.com/BlidDev/dou_engine/tree/main/tutorials) in case something didn't work out.
