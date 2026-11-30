--- Shared sizing for the power labels floating over every car.
-- assets/fonts/game.font is baked at 48 px, so the game object scale is the
-- only thing that changes the text size.
--
-- main/materials/label3d.material is tagged "shadow" on purpose: that is the
-- render script's 3D transparent pass, which is where a billboarded label
-- belongs alongside the ground shadows.
local M = {}

M.SCALE = 0.12
M.MARGIN = 5.0

local FONT_SIZE = 48

--- Centre height for a label above a car of `car_height` world units.
---@param car_height number
---@param scale number label game object scale
---@return number
function M.offset(car_height, scale)
    return car_height + M.MARGIN + FONT_SIZE * scale * 0.5
end

return M
