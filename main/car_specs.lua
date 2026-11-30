--- Generated car dimensions, in world units (model units x 10).
-- The width is across the car, the length is nose to tail. The road shadows
-- in main/traffic.lua and main/game.script are sized from the same numbers.
local M = {}

---@class car_specs.Spec
---@field w number full width across the car
---@field l number full length nose to tail

---@type table<integer, car_specs.Spec>
M.specs = {
    [1] = { w = 17.48, l = 28.15 },
    [2] = { w = 17.48, l = 28.56 },
    [3] = { w = 17.48, l = 28.15 },
    [4] = { w = 17.48, l = 28.15 },
    [5] = { w = 17.48, l = 28.15 },
    [6] = { w = 14.40, l = 33.09 },
    [7] = { w = 14.40, l = 32.00 },
    [8] = { w = 17.48, l = 28.15 },
    [9] = { w = 17.48, l = 28.50 },
    [10] = { w = 17.48, l = 29.48 },
    [11] = { w = 13.48, l = 25.94 },
    [12] = { w = 13.48, l = 25.94 },
    [13] = { w = 13.48, l = 32.39 },
    [14] = { w = 17.23, l = 31.71 },
    [15] = { w = 16.34, l = 32.60 },
    [16] = { w = 15.65, l = 26.62 },
    [17] = { w = 15.65, l = 22.97 },
    [20] = { w = 15.42, l = 20.34 },
    [21] = { w = 14.45, l = 29.40 },
    [22] = { w = 17.48, l = 30.01 },
    [23] = { w = 15.65, l = 30.52 },
    [24] = { w = 15.91, l = 28.24 },
    [25] = { w = 15.21, l = 29.56 },
    [26] = { w = 16.59, l = 27.96 },
    [27] = { w = 17.48, l = 28.84 },
    [28] = { w = 15.42, l = 24.29 },
    [29] = { w = 22.05, l = 28.50 },
}

---@param model integer
---@return car_specs.Spec
function M.get(model)
    return M.specs[model]
end

return M