-- res/fps_controller.lua
  
local trans
local cam

local captured = true

function on_init()
    trans = get_transform(scene, this)
    cam = get_camera(scene, this)


    -- capture mouse
    set_input_mode(scene, util.InputSbj.CURSOR, util.InputMode.CURSOR_DISABLED)
end



function on_update(dt)
    -- refresh target
    update_camera_target(cam, trans:position());

    -- get input
    local f = is_key(util.KeyboardKey.W) - is_key(util.KeyboardKey.S)
    local r = is_key(util.KeyboardKey.D) - is_key(util.KeyboardKey.A)
    local u = is_key(util.KeyboardKey.E) - is_key(util.KeyboardKey.Q)

    local sensi = 2.0
    local mouse_delta = get_mouse_delta() * -dt * sensi


    if is_key_clicked(util.KeyboardKey.G) then
        mode = captured and util.InputMode.CURSOR_NORMAL or util.InputMode.CURSOR_DISABLED;

        set_input_mode(scene, util.InputSbj.CURSOR, mode)
        captured = not captured
    end


    -- handle input
    if captured then handle_mouse_delta(cam, trans:position(), mouse_delta, true) end


    -- we could also just use get_forward but I prefer it flat
    local forward = get_flat_forward(cam.target, trans:position())
    local right   = get_right(cam.target, trans:position(), cam.up)

    local move = (forward * f) + (right * r) + (cam.up * u)
    local speed = 3.0

    trans:translate(move * speed * dt)
end


-- convert from bool to int
function is_key(key)
    return is_key_down(key) and 1 or 0
end
