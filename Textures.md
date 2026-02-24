# Registering and Using Textures
This is a mini tutorial meant to fit between [First Triangle](<First Triangle>) and [FPS Controller](<FPS Controller>). Not necessary for the progress of the tutorials but important nonetheless. So all code would derive from the end of [First Triangle](<First Triangle>).


### Registering A Texture
Registering a textures is almost identical to any other asset registration. Let's start with saving this to `res/fella.png`:

![fella](pics/fella.png)

Now all that's left to to is register it on `main.cpp`:

```C++
int engine::on_start(engine::SceneManager* manager) {
    ...

    // Texture setup                           vvvvv flip_vertically_on_load
    manager->register_texture("res/fella.png", false); <----------

    manager->register_scene<TestScene>("Test");
    manager->set_current("Test");
    return 0;
}
```

### Using a texture
Next step is to change our `triangle`'s mesh, every `Mesh` in Dou needs texture coordinates in order to support texture rendering. The current one (`triangle`) we registered and use does not have this info so we have to change it. <br>
Luckily, we already registered another mesh perfectly fit for this job `quad_tex`, if you take a look at the `quad_tex.sff` file we can see `POS TEX` under `@FORMAT`, which tells the engine to interpret the vertices with texture coordinates in mind.<br> Knowing that, let's move to `test_scene.cpp` and change our `ModelComp` code to:
```C++
triangle.add_component<engine::ModelComp>(
get_mesh("quad_tex"), engine::MaterialBuilder()
  .set_texture(get_texture("fella.png")) // no need to use real path
  .set_shader(get_shader("basic.glsl"))
  );
```

Now, if you'll try to run this now you'd only see a black square. This is because while we attached the texture to the entity we aren't telling OpenGL to use it, so the next step is changing our shader.


### Texture shader
Writing a shader in Dou is very similar to vanilla `GLSL` but there are a few predefined stuff, take a look at `res/textured.glsl`:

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

out vec2 tex_coord;
void main() {
	gl_Position = projection *  view * model * vec4(aPos, 1.0f);
    tex_coord = aTex;
}



@FRAGMENT
#version 330 core
out vec4 frag_color;

in vec2 tex_coord;

uniform sampler2D texture_sample; // <------- Default texture uniform set by Dou

void main() {
    frag_color = texture(texture_sample, tex_coord);
}
```

Now let's register and use it:
```C++
// main.cpp
manager->register_shader("res/textured.glsl");


// test_scene.cpp

triangle.add_component<engine::ModelComp>(get_mesh("quad_tex"), engine::MaterialBuilder()
                      .set_texture(get_texture("fella.png")) 
                      .set_shader(get_shader("textured.glsl")) <---------
                      );
```

And if we run the code we get something like this:

![upsidedown](screenshots/upside_down_fella)


It seems that our textured is flipped and squished. The squished part can be dealt with by changing our `triangle` entity `TransformComp`:

```C++
triangle.add_component<engine::TransformComp>(engine::TransformBuilder()
        .position(glm::vec3(0.0f))
        .size({1.0f, 1.0f, 1.0f}) // Size changed to default
        );
```

Now for the second problem, our textured is flipped because of how `stbimage` (the image loading library Dou uses) reads data from images flipped by default. To change it we can simple change our texture registration to:

```Cpp
// Texture setup                           vvvvv flip_vertically_on_load
manager->register_texture("res/fella.png", true); <----------
```

And now our app should look like this:

![upsidedown](screenshots/fella_good)

### Texture Repeat
Another nice option the OpenGL renderer provides is the ability to control the repeating of the texture on each axis. This can be controlled using the `tex_repeat` field in the `Material` class, it is set to `(1.0f,1.0f)` by default and can be changed like so:

```C++
triangle.add_component<engine::ModelComp>(get_mesh("quad_tex"), engine::MaterialBuilder()
                                          .set_texture(get_texture("fella.png")) 
                      ------------------> .set_tex_repeat({2.0f, 3.0f})
                                          .set_shader(get_shader("textured.glsl"))
```

---

The only thing left to do is to actually apply it in our shader:
```glsl
// textured.glsl
@FRAGMENT
#version 330 core
out vec4 frag_color;

in vec2 tex_coord;

struct Material {    // <--------
    vec2 tex_repeat; // <-------- Class declaration
};                   // <--------

uniform sampler2D texture_sample;
uniform Material material; // <-------- Default set by the engine

void main() {                          // Applying vvvvvvvvvvvvvvvvvvvvv
    frag_color = texture(texture_sample, tex_coord * material.tex_repeat);
}
```

Now if we run it we can see this:
![repeated](pics/repeated_fella)

### Stuck?
Here's the [full app code](../../blob/master/tutorials/) in case something didn't work out.
