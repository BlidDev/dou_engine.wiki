# Setting up Dou

This tutorial will focus on how you can download and use DouEngine in your project, if you're interested on how to write your first project [check out this tutorial](<First Project>).


In order to include Dou in your project you can do either of three options:

### Downloading the pre-built binaries
If you don't care about updating Dou or just want to keep things simpler, check out the [release page]() and download and include the correct binaries for your system.


### Building from source
If you want to build Dou from source run the following commands:
```bash
git clone https://github.com/BlidDev/dou_engine
cd dou_engine
git submodule update --init
mkdir build && cd build

# Adjust for your liking
cmake .. -DCMAKE_BUILD_TYPE=Debug/Release -G Ninja/... -DEXAMPLE_GAME=On/Off
ninja # or make
cd ../
```

After running everything successfully you should see the compiled files in the `bin` folder under the current configuration.


### Including Dou as a CMake subdirectory (recommended)
Adding Dou as a subdirectory allows you to dynamically compile Dou for your exact project configuration. It will also allow you to include and link OpenGL and GLM (also dynamically compiled) using the Dou repo, this is especially useful when creating projects specifically for Dou. 

Adding it can be done like so:
```bash
# Inside your project directory

# If you have a git repo for your project
git submodule add https://github.com/BlidDev/dou_engine vendor/dou_engine
git submodule update --init --recursive

# Or if you don't
git clone add https://github.com/BlidDev/dou_engine vendor/dou_engine
cd vendor/dou_engine
git submodule update --init 
```

After that it's just a matter of adding these lines in your `CMakeLists.txt`:
```cmake

add_subdirectory("vendor/dou_engine")

target_include_directories(${NAME} PRIVATE
    "vendor/dou_engine/engine/include"
    "vendor/dou_engine/vendor/glfw/include" # Only add if you don't have it already
    "vendor/dou_engine/vendor/glad/include" # Only add if you don't have it already
    "vendor/dou_engine/vendor/glm"          # Only add if you don't have it already
)

find_package(OpenGL REQUIRED) # Again, optional


set(HEADER_FILES PRIVATE                                   #
    "vendor/dou_engine/engine/include/engine.h"            # Quality of life, optional
)                                                          #
target_precompile_headers(${NAME} PRIVATE ${HEADER_FILES}) # 

target_link_libraries(${NAME} PRIVATE OpenGL::GL engine)
```

<br>
Here's example for a minimal project that utilizes Dou: 

```cmake
cmake_minimum_required(VERSION 3.9)
project(TestProj)


set(CMAKE_CXX_STANDARD 20)

add_subdirectory("vendor/dou_engine")
set(OpenGL_GL_PREFERENCE GLVND)
find_package(OpenGL)

set(CMAKE_RUNTIME_OUTPUT_DIRECTORY ${CMAKE_SOURCE_DIR}/bin)


file(GLOB SRC src/*.cpp)
add_executable(test_proj ${SRC})


target_include_directories(test_proj PRIVATE
    "include"
    "vendor/dou_engine/engine/include"
    "vendor/dou_engine/vendor/glfw/include" 
    "vendor/dou_engine/vendor/glad/include" 
    "vendor/dou_engine/vendor/glm"          
)

set(HEADER_FILES PRIVATE                                   
    "vendor/dou_engine/engine/include/engine.h"            
)                                                          

target_precompile_headers(test_proj PRIVATE ${HEADER_FILES}) 


target_link_libraries(test_proj PRIVATE ${OPENGL_LIBRARIES} engine)
```

### Placing your project in Dou's repo (not recommended)
While not recommended long term. Dou does support making your project directly on the on the repo's root. This becomes useful in case you don't want anything fancy and just test out stuff in a "burner project".

Here are the step to do it:
* Clone the Dou repository
* Duplicate the `template` directory and adjust everything to match you project name and configuration.
* Finally add `add_subdirectory("your_project_name")` to the root `CMakeLists.txt` and you're good to go.



---
## Next Step
Check out the [next tutorial](<First Project>) to learn how to make something interesting using Dou.
