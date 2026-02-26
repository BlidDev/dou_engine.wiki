# Adding and using entities
After finishing the [first project](<First Project>) tutorial we're left with a blank canvas, so let's make something nice, like a triangle.

> **_NOTE:_** This tutorial might seems pretty intensive but this is where we'll go over the basic principles of Dou so don't worry if it's a bit long.

In order to make something like a triangle we need to complete these steps:

1. Make a window and set up rendering.
2. Register the meshes and shaders.
3. Add a triangle entity.
4. Attach a transform and model components to the triangle entities.
5. Create another viewer entity with camera and transform components.
6. Call the OpenGL rendering system.

This sounds like a lot but it's pretty straightforward.


### Adding a window
Creating a window can be done by adding these line inside our `engine::on_start` function like so:


```C++
int engine::on_start(engine::SceneManager* manager) {
    // Create the object
    manager->main_window = Window("Test Game", 1280, 720);
    engine::set_input_window(manager->main_window);


    // Initial setup
    set_clear_flags(manager->render_data, GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    set_layer_depth(manager->render_data, 0, true);
    make_default_ubos(manager);


    manager->register_scene<TestScene>("Test");
    manager->set_current("Test");
    return 0;
}
```

Now that's a lot of new stuff so let's break it down:

* `manager->main_window = ...`, means that we basically assign the Dou's inner window variable to a new one, we can technically have multiple windows stored in the program but for most cases using `manager->main_window` with a singular window will do. 

* `engine::set_input_window`: Dou's input system is `GLFW` based so in order to use Dou's input functions we first need to set a window pointer to focus on.

* `set_clear_flags`: This get's a little be involved in how OpenGL works but it basically tell Dou which buffers to clean every frame. All of our **global** (i.e. for all scenes) rendering setting are stored in the `manager->render_data` object which we pass to the function.

* `set_layer_depth`: By default, Dou has 16 available layers to render to. We're only interested in 0 for now. Calling `set_layer_depth` tells OpenGL whether to perform 3D depth testing on that layer - this isn't really relevant now but would be helpful in later tutorials.

* `make_default_ubos`: Without getting too technical, this functions allocates memory in the GPU for our shaders to use later down the road.

<br>

Before we can enjoy our beautiful window we need to change our `Test Scene` code:

```C++
// src/test_scene.cpp

#include "test_scene.h"

TestScene::TestScene() : Scene("Test"){

}

void TestScene::on_create() {
    engine::DU_INFO("Hello!");
    s_render_data.clear_color = {0.5f, 0.5f, 0.5f, 1.0f};
}

void TestScene::on_update(float dt) {
    engine::clear_buffers(s_render_data.clear_color, manager->render_data.clear_flags);
    close = engine::is_key_pressed(GLFW_KEY_ESCAPE);


    manager->main_window.swap_and_poll();
}

void TestScene::on_end() {
    engine::DU_INFO("Bye!");
}

bool TestScene::should_close() {
    return close || glfwWindowShouldClose(manager->main_window);
}
 


```

Here you can see we're doing 4 things:

1. `s_render_data.clear_color`: `s_render_data` is short for `Scene Render Data`, like our global `RederData` object we saw before this one has the same purpose but on the scene scale. Every scene object has it by default. In this case we're setting the `clear_color` (`glm::vec4`) to be gray.

2. `clear_buffers`: This function basically is a mask for the OpenGL beginning of frame functions so we just need to pass the `clear_color` and `clear_flags` variable to it.

3. `is_key_pressed`: Now that we have an input window we can use Dou's built in input functions.

4. `swap_and_poll`: Again, this is a mask to the OpenGL buffers swap and event poll, basically syntax sugar.


After doing all of this we can finally compile and run our program and if everything works correctly you should see something like this:

![first_window](screenshots/first_window)


Nice, let's move on.


### Registering the models and shaders
When it comes to resources, Dou has a cache for all unique assets in the program that you can poll/copy from in order to save on OpenGL registration actions.

#### Registering shaders

First, let's create a basic Dou shader:
```GLSL
// res/shaders/basic.glsl
@VERTEX
#version 330 core
layout (location = 0) in vec3 aPos;

layout (std140) uniform Matrices{
    mat4 projection;
    mat4 view;
};

uniform mat4 model;
void main() {
	gl_Position = projection *  view * model * vec4(aPos, 1.0f);
}


@FRAGMENT
#version 330 core
out vec4 frag_color;


struct Material {
    vec3 ambient;
    //vec3 diffuse;
    //vec3 specular;
    //float shininess;
    //bool is_textured;
    //vec2 tex_repeat;
};


uniform Material material;

void main() {
    frag_color = vec4(material.ambient, 1.0f);
}
```

Now I bet you noticed a lot of weird things so let's go over them:

- Single file: In Dou both the vertex and the fragment shader are written in a single `.glsl` file and are divided by the `@VERTEX`/`@FRAGMENT` tags.

- `Matrices`: By default, the Dou OpenGL renderer provides us with a UBO called `Matrices` that contains the `projection` and `view` matrices.

- `model`: Not really anything special but notice that the Dou's naming convention for the object transform matrix is `model`.

- The `Material` struct: Every renderable object in Dou has a material object that can be accessed with the default `uniform Material material` uniform set by Dou. As you can see it is also necessary to define the actual struct type; You'll also notice that everything besides `ambient` is commented out - this is because we only need to declare the fields we'll be actually using, I wrote down the rest of them to show everything available.



Ok now that we've written the shader we need to register it:

```C++
// src/main.cpp

...

int engine::on_start(engine::SceneManager* manager) {
    // Create the object
    manager->main_window = Window("Test Game", 1280, 720);
    engine::set_input_window(manager->main_window);


    // Initial setup
    engine::set_clear_flags(manager->render_data, GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);
    set_layer_depth(manager->render_data, 0, true);

--> // Shader setup
--> manager->register_shader("res/shaders/basic.glsl");
--> engine::make_default_ubos(manager);


    manager->register_scene<TestScene>("Test");
    manager->set_current("Test");
    return 0;
}

...

```

So if everything ran correctly we should see this output in the console at the end of the program:
```Bash
[TIME] ENGINE: Registered shader basic.glsl
[TIME] ENGINE: Bounded 5 UBOs to 1 shaders
[TIME] ENGINE: Created default UBOs
[TIME] ENGINE: Registered scene Test
[TIME] APP: Hello!
[TIME] APP: Bye!
[TIME] ENGINE: Freed basic.glsl
```

Great, now let's get on to


### Registering a mesh

A mesh is basically a wrapper for OpenGL's VBO, VAO and EBO. So let's dive in.


```C++
// src/main.cpp -> engine::on_start
...

// Shader setup
manager->register_shader("res/shaders/basic.glsl");
engine::make_default_ubos(manager);


// Mesh setup
manager->register_mesh("triangle",engine::MeshBuilder()
                       .vertices(engine::P_TRIANGLE, engine::P_TRIANGLE_S));

...
```

As you can see this process is really similar to registering a shader, `register_mesh` take a name arg and a `Mesh` arg, instead of building the `Mesh` object on our own we can use `engine::MeshBuilder` to make our lives easier.

> **_NOTE:_** `engine::P_TRIANGLE` and `engine::P_TRIANGLE_S` are a part of a very limited built in vertex arrays, we use them for now as it simplifies stuff but we would want to use Dou's `.sff` mesh files in a "real-world" scenario.



Ok, we now have every resource registered, so all that's left is to add an entity.


### Adding an entity

Dou is an Entity Component System based engine and uses EnTT to achieve that. This means an entity is simply an id number that has varying amounts of objects associated with it. Dou provides an clean wrapper around this system but you can always use the raw EnTT functions as is.


So let's add the triangle entity:

```Cpp
// src/test_scene.cpp

void TestScene::on_create() {
    engine::DU_INFO("Hello!");
    s_render_data.clear_color = {0.5f, 0.5f, 0.5f, 1.0f};

    engine::Entity triangle = create_entity();

    // we could also leave the TransformComp constructor 
    // empty but we want to change some default stuff
    triangle.add_component<engine::TransformComp>(engine::TransformBuilder()
            .position(glm::vec3(0.0f))
            .size({1.0f, 1.5f, 1.0f})
            );

    triangle.add_component<engine::ModelComp>(get_mesh("triangle"), engine::MaterialBuilder()
                                                                   .set_color({1.0f, 0.0f, 1.0f})
                                                                   .set_shader(get_shader("basic.glsl"))
                                                                   );
}

```

The code is pretty self explanatory but will go over what's happening:

* First we call `create_entity` and assign the returned value to `triangle`, the scene object itself keeps the actual but we'll use `triangle` as a reference to that entity.

* Next, we add a `TransformComp` to our `triangle` entity using the `ENTITY.add_compnent<TYPE>(ARGS...)` method, we're also using `TranformBuilder` to simplify the code.

* Finally, we do the same thing but with `ModelComp` whose constructor needs a `Mesh` object (so let's call `get_mesh` in order to retrieve the cached value) and a `Material` one, which we can building using, you guessed it, the `MaterialBuilder`.
    > **_NOTE:_** `set_color` is a hacky function to quickly set up a material, in actual case we'd want to specify each material field (usually via `YAML`).

Ok, great, the triangle entity is pretty much set up, so the only thing left to do is


### Setting up a viewer entity

If we want to actually draw our triangle we'd need to use Dou's OpenGL renderer, and it requires us to have a viewer entity with both a `TransformComp` and a `CameraComp`. So let's do that.

First thing first let's add a member variable in our `TestScene` class so we can store the entity reference between function calls. 

```C++
// include/test_scene.h
#pragma once
class TestScene : public engine::Scene {
...
private:
    bool close; 
    engine::Entity player;
}
```

And let's create an entity for it in `test_scene.cpp`:

```C++

void TestScene::on_create() {
...
    player = create_entity();
    player.add_component<engine::TransformComp>(engine::TransformBuilder()
            .position({0.0,0.0, -1.0f})
            );
}
```

Cool, now let's add a camera component.

### The camera component
The basics of constructing a camera are pretty simple:

```C++
player.add_component<engine::CameraComp>(engine::CameraBuilder()
        .pitch(0.0f) // degrees - wraps around -180° - 180°
        .yaw(90.0f) // degrees - wraps around 0° - 360°
        .projection_mode(engine::CameraProjection::Perspective)
        .fovy(90.0f)
        .build()
        );
```

However if we'd try to run the code now we'd get the following error:
> <span style="color:red">[TIME] ENGINE: framebuffer_size not called before building CameraComp</span>

This happens because every `CameraComp` stores an inner OpenGL framebuffer+texture. So knowing that we need to tell Dou how big the texture should be, which in this case is just the window size.

``` C++
+auto size = manager->main_window.size();
 player.add_component<engine::CameraComp>(engine::CameraBuilder()
         .projection_mode(engine::CameraProjection::Perspective)
         .pitch(0.0f)
         .yaw(90.0f)
         .fovy(90.0f)
+++++++++.framebuffer_size(size.x, size.y)
         .build()
         );
```

Ok, last thing, we need to call `CameraBuilder::present_shader`. Because we're storing a texture on every camera it is also necessary to tell OpenGL _how_ we want to present it on a mesh, i.e. a shader. This is how we can do post processing but for now we'll keep things simple. 

First let's write a `res/shaders/camera_present.glsl`

```GLSL
@VERTEX
#version 330 core
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec2 aTex;

layout (std140) uniform Matrices{
    mat4 projection;
    mat4 view;
};

uniform mat4 model;
uniform float ratio;

out vec2 tex_coord;
void main() {  

    vec4 pos = model * vec4(aPos,1.0);
    pos.x /= ratio;
    gl_Position = pos;
    tex_coord = aTex;
}



@FRAGMENT
#version 330 core
out vec4 frag_color;

in vec2 tex_coord;

uniform sampler2D texture_sample;

void main() {
    frag_color = texture(texture_sample, tex_coord);
}

```

Nothing new here really besides the Dou built in `uniform ratio` representing the screen width to height ratio. We're passing this raw variable so we don't have to use the `projection` and `view` matrices which in this case are kind of an overkill. Another thing is `texture_sample` a default Dou uniform with the texture data of the object.


> **_NOTE:_** The camera shader doesn't have a `uniform Material material` as the render mesh is global and not attached to any entity.

Now let's register it:
```C++
// src/main.cpp
int engine::on_start(engine::SceneManager* manager) {
...
    // Shader setup
    manager->register_shader("res/shaders/basic.glsl");
    manager->register_shader("res/shaders/camera_present.glsl");
    engine::make_default_ubos(manager);
...
}
```

And we can finally attach it to `player`:

```C++
auto size = manager->main_window.size();
player.add_component<engine::CameraComp>(engine::CameraBuilder()
        .projection_mode(engine::CameraProjection::Perspective)
         .pitch(0.0f)
         .yaw(90.0f)
        .fovy(90.0f)
        .framebuffer_size(size.x, size.y)
------> .present_shader(get_shader("camera_present.glsl"))
        .build()
        );
```


<br>
<br>

With that done, the entities are ready to go, all that's left is to call the OpenGL renderer.


### The OpenGL renderer
As mentioned before, Dou uses OpenGL as it's rendering API at the moment. So in order to render our scene correctly we first need to change `TestScene::on_update`:

```C++
void TestScene::on_update(float dt) {
    close = engine::is_key_pressed(GLFW_KEY_ESCAPE);


    glm::vec2 view_size = manager->main_window.size();
    engine::draw_to_camera(manager->render_data, view_size, player, registry, &s_render_data);

    manager->main_window.swap_and_poll();
}
```

We basically changed 2 major things:

1. We no longer call `clear_buffers` manually, because it's handled by `draw_to_camera`

2. We're calling `draw_to_camera`, this functions draws the camera perspective to the inner camera texture, essentially updating the camera buffer.

<br>

**`draw_to_camera` takes 6 arguments while the 2 last ones are optional:**

1. A `RederData` object -> our manager's one.
2. Current viewport size - in this case the window size.


3. The viewer entity - has to have both a `CameraComp` and a `TransformComp`.

4. The scenes inner EnTT `registery`.

5. A `SceneRenderData` object (default value = `nullptr`) - our built in `s_render_data`.

6. `external_clear`: Whether we want to call `clear_buffers` outside/before this function - `false` by default.

<br>

Finally, the last thing left to do is to actually display our camera buffer:

```C++
void TestScene::on_update(float dt) {
    close = engine::is_key_pressed(GLFW_KEY_ESCAPE);


    glm::vec2 view_size = manager->main_window.size();

    // automatically change camera FB size to the window's size - only add if necessary
--->engine::rescale_camera_to_window(player.get_component<engine::CameraComp>(), manager->main_window);

    engine::draw_to_camera(manager->render_data, view_size, player, registry, &s_render_data);
--->engine::present_camera(player, CAMERA_MESH);

    manager->main_window.swap_and_poll();
}
```

Now you're probably asking what's `CAMERA_MESH`, it's the essentially the mesh we want to paint our camera texture onto, or which VAO to bind in OpenGL terms.

>**_NOTE:_** Dou also comes with a default registered 'present' rectangle called `DefaultDisplayQuad` but this tutorial will cover how to define your own.

So we need to register a new mesh for our camera:

```C++
// src/main.cpp

int engine::on_start(engine::SceneManager* manager) {
...
    // Mesh setup
    manager->register_mesh("triangle",engine::MeshBuilder()
            .vertices(engine::P_TRIANGLE, engine::P_TRIANGLE_S));

--->manager->register_mesh("quad_tex", /* TODO */);
...
}

```

As you can see we still didn't actually passed any `Mesh` data into `register_mesh`, that's because this time we want to create an `.sff` mesh file instead of using Dou's very limited built in vertex data.

So let's create a `res/meshes/quad_tex.sff` and write the data like so:

```python
@NAME
quad_tex
@FORMAT
POS TEX

@VERTICES
 0.5  0.5 0.0 1.0 1.0
 0.5 -0.5 0.0 1.0 0.0
-0.5 -0.5 0.0 0.0 0.0
-0.5  0.5 0.0 0.0 1.0

@INDICES
0 1 3    
1 2 3     
```

This file describes a super simple quad with texture coordinates. After adding that we just need to change our function calls to:

```C++
// src/main.cpp
manager->register_mesh("quad_tex", mesh_from_file("res/meshes/quad_tex.sff"));

// src/test_scene.cpp

// present_camera only takes the viewing entity and the present mesh

engine::present_camera(player, get_mesh("quad_tex"));

```

<br>

So, after doing allllll of that we can see this result being shown


![first_window](screenshots/first_triangle_final)

### Stuck?
Here's the [full app code](https://github.com/BlidDev/dou_engine/tree/main/tutorials) in case something didn't work out.

---
Nice isn't it? Well, not really, so let's ramp things up with a [FPS controller](<FPS Controller>).
