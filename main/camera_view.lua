--- The perspective camera as seen by gameplay code.
--
-- minit_platform/minit.render_script owns the view and projection. Anything
-- that needs to line up with what the player sees (turning a power label to
-- face the camera, converting a finger position to a road position) reads the
-- same numbers here. Keep these values in sync with CAMERA_Y, CAMERA_Z,
-- CAMERA_LOOK_Z and CAMERA_FOV in the render script.
local M = {}

M.EYE_Y = 150
M.EYE_Z = 143
M.LOOK_Z = 17
M.FOV = math.rad(55)

local UP = vmath.vector3(0, 1, 0)

---@param cam_x number camera horizontal offset
---@return vector3
function M.eye(cam_x)
    return vmath.vector3(cam_x, M.EYE_Y, M.EYE_Z)
end

--- A rotation that turns a label's local +Z towards the camera, so the text
--- stays readable as a car moves up or down the road.
---@param position vector3
---@param cam_x number
---@return quat
function M.billboard_rotation(position, cam_x)
    local to_eye = M.eye(cam_x) - position
    -- A label directly above the camera has no stable right vector. It is not
    -- visible from there, so identity is as good as anything else.
    if math.abs(to_eye.x) < 0.001 and math.abs(to_eye.z) < 0.001 then
        return vmath.quat()
    end
    local forward = vmath.normalize(to_eye)
    local right = vmath.normalize(vmath.cross(UP, forward))
    local up = vmath.cross(forward, right)
    return vmath.quat_basis(right, up, forward)
end

--- The car x that puts the car under a touch at `screen_x` once the camera has
--- followed it. The camera slides at half the car's x, so the car only moves
--- half as far on screen as it does in the world; solving for that makes the
--- car finish under the finger instead of stopping halfway there.
---@param screen_x number touch x in backbuffer pixels
---@param width number backbuffer width in pixels
---@param height number backbuffer height in pixels
---@param z number world z to intersect
---@return number
function M.screen_x_to_world(screen_x, width, height, z)
    if width <= 0 or height <= 0 then
        return 0
    end
    local forward = vmath.normalize(
        vmath.vector3(0, -M.EYE_Y, M.LOOK_Z - M.EYE_Z))
    local to_point = vmath.vector3(0, -M.EYE_Y, z - M.EYE_Z)
    local depth = vmath.dot(to_point, forward)
    if depth <= 0 then
        return 0
    end
    local half_width = math.tan(M.FOV * 0.5) * (width / height) * depth
    local fraction = (screen_x - width * 0.5) / (width * 0.5)
    return 2.0 * fraction * half_width
end

return M
