--- Generated car dimensions, in world units (model units x 10).
-- The width is across the car, the length is nose to tail and the height is
-- used to float a power label above the roof. The road shadows in
-- main/traffic.lua and main/game.script are sized from the same numbers.
local M = {}

---@class car_specs.Spec
---@field w number full width across the car
---@field l number full length nose to tail
---@field h number full height, ground to roof

---@type table<integer, car_specs.Spec>
M.specs = {
    [1] = { w = 17.48, l = 28.15, h = 16.0 },
    [2] = { w = 17.48, l = 28.56, h = 15.0 },
    [3] = { w = 17.48, l = 28.15, h = 16.0 },
    [4] = { w = 17.48, l = 28.15, h = 19.0 },
    [5] = { w = 17.48, l = 28.15, h = 17.2 },
    [6] = { w = 14.40, l = 33.09, h = 21.0 },
    [7] = { w = 14.40, l = 32.00, h = 21.0 },
    [8] = { w = 17.48, l = 28.15, h = 19.5 },
    [9] = { w = 17.48, l = 28.50, h = 19.5 },
    [10] = { w = 17.48, l = 29.48, h = 20.3 },
    [11] = { w = 13.48, l = 25.94, h = 17.9 },
    [12] = { w = 13.48, l = 25.94, h = 19.2 },
    [13] = { w = 13.48, l = 32.39, h = 17.9 },
    [14] = { w = 17.23, l = 31.71, h = 17.8 },
    [15] = { w = 16.34, l = 32.60, h = 18.9 },
    [16] = { w = 15.65, l = 26.62, h = 8.5 },
    [17] = { w = 15.65, l = 22.97, h = 9.4 },
    [20] = { w = 15.42, l = 20.34, h = 17.0 },
    [21] = { w = 14.45, l = 29.40, h = 12.1 },
    [22] = { w = 17.48, l = 30.01, h = 10.5 },
    [23] = { w = 15.65, l = 30.52, h = 10.1 },
    [24] = { w = 15.91, l = 28.24, h = 17.1 },
    [25] = { w = 15.21, l = 29.56, h = 9.8 },
    [26] = { w = 16.59, l = 27.96, h = 13.2 },
    [27] = { w = 17.48, l = 28.84, h = 18.0 },
    [28] = { w = 15.42, l = 24.29, h = 23.9 },
    [29] = { w = 22.05, l = 28.50, h = 19.5 },
}

---@param model integer
---@return car_specs.Spec
function M.get(model)
    return M.specs[model]
end

return M