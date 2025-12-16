# Adding and using entities
After finishing the [first project](first_project.md) tutorial we're basically left with a blank canvas, so let's make something nice, like a triangle.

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

* `make_default_ubos`: Without getting too technical, this functions allocates memory in the GPU for our shaders to use later down the road.

<br>

Before we can enjoy our beautiful window we need to change our `Test Scene` code:

```C++
// test_scene.cpp

#include "tscene.h"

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
// res/basic.glsl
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
    vec3 diffuse;
    vec3 specular;
    float shininess;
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

- The `Material` struct: Every renderable object in Dou comes with a `Material` object uniform called `material`. Even though we're not using the full potential of this struct in this shader it is necessary to include it.



Ok now that we've written the shader we need to register it:

```C++
// src/main.cpp

...

int engine::on_start(engine::SceneManager* manager) {
    // Create the object
    manager->main_window = Window("Test Game", 1280, 720);
    engine::set_input_window(manager->main_window);


    // Initial setup
    set_clear_flags(manager->render_data, GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT);

--> // Shader setup
--> manager->register_shader("res/basic.glsl");
--> make_default_ubos(manager);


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
manager->register_shader("res/basic.glsl");
make_default_ubos(manager);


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
// test_scene.cpp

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
                                                                   .set_ambient({1.0f, 0.0f, 1.0f})
                                                                   );
}

```

The code is pretty self explanatory but will go over what's happening:

* First we call `create_entity` and assign the returned value to `triangle`, the scene object itself keeps the actual but we'll use `triangle` as a reference to that entity.

* Next, we add a `TransformComp` to our `triangle` entity using the `ENTITY.add_compnent<TYPE>(ARGS...)` method, we're also using `TranformBuilder` to simplify the code.

* Finally, we do the same thing but with `ModelComp` whose constructor needs a `Mesh` object (so let's call `get_mesh` in order to retrieve the cached value) and a `Material` one, which we can building using, you guessed it, the `MaterialBuilder`.

