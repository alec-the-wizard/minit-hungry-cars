--- The car catalogue and the loadout picked for one run.
--
-- Only the curated models are shipped: the source project also had a bus, a
-- forklift and a joke car whose proportions do not fit a five-lane road. Each
-- run uses one player car, four enemy models and three enemy paints, all
-- chosen by the seeded stream.
local M = {}

local rng = require("main.rng")
local specs = require("main.car_specs")

--- Models copied from the source game, in their original numbering.
M.MODELS = {
    1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17,
    20, 21, 22, 23, 24, 25, 26, 27, 28, 29,
}

M.LEVELS = { "normal", "trains", "kamikaze", "ufo", "boss" }

M.LEVEL_LABEL = {
    normal = "open road",
    trains = "train level",
    kamikaze = "kamikaze level",
    ufo = "UFO level",
    boss = "boss level",
}

--- The player may be any paint.
M.PLAYER_COLORS = {
    vmath.vector4(1.0, 1.0, 1.0, 1.0),       -- white
    vmath.vector4(0.9, 0.1, 0.0, 1.0),       -- red
    vmath.vector4(1.0, 0.502, 0.0, 1.0),     -- orange
    vmath.vector4(1.0, 1.0, 0.0, 1.0),       -- yellow
    vmath.vector4(0.502, 1.0, 0.0, 1.0),     -- lime
    vmath.vector4(0.0, 1.0, 0.0, 1.0),       -- green
    vmath.vector4(0.0, 0.502, 1.0, 1.0),     -- cyan
    vmath.vector4(0.15, 0.15, 1.0, 1.0),     -- blue
    vmath.vector4(0.502, 0.0, 1.0, 1.0),     -- purple
    vmath.vector4(1.0, 0.0, 0.502, 1.0),     -- magenta
    vmath.vector4(0.553, 0.353, 0.169, 1.0), -- brown
    vmath.vector4(0.1, 0.2, 0.3, 1.0),       -- black
}

--- Enemy paints leave out red, green and lime so the body never argues with
--- the red/green shadow that actually says whether the car is edible.
M.ENEMY_COLORS = {
    vmath.vector4(1.0, 1.0, 1.0, 1.0),       -- white
    vmath.vector4(1.0, 0.502, 0.0, 1.0),     -- orange
    vmath.vector4(1.0, 1.0, 0.0, 1.0),       -- yellow
    vmath.vector4(0.0, 0.502, 1.0, 1.0),     -- cyan
    vmath.vector4(0.15, 0.15, 1.0, 1.0),     -- blue
    vmath.vector4(0.502, 0.0, 1.0, 1.0),     -- purple
    vmath.vector4(1.0, 0.0, 0.502, 1.0),     -- magenta
    vmath.vector4(0.553, 0.353, 0.169, 1.0), -- brown
    vmath.vector4(0.1, 0.2, 0.3, 1.0),       -- black
}

M.PLAYER_SHADOW = vmath.vector4(1.0, 1.0, 1.0, 0.5)
M.WEAK_SHADOW = vmath.vector4(0.15, 1.0, 0.3, 0.5)
M.STRONG_SHADOW = vmath.vector4(1.0, 0.15, 0.15, 0.5)

---@class cars.Loadout
---@field level string one of M.LEVELS
---@field player_model integer
---@field player_color vector4
---@field enemy_models integer[] four distinct models
---@field enemy_colors vector4[] three distinct paints

--- Picks `count` distinct entries from `source`, skipping entries in `exclude`.
---@param stream rng.Stream
---@param source any[]
---@param count integer
---@param exclude table<any, boolean>|nil
---@return any[]
local function pick_distinct(stream, source, count, exclude)
    local pool = {}
    for i = 1, #source do
        local value = source[i]
        if not exclude or not exclude[value] then
            pool[#pool + 1] = value
        end
    end
    for i = 1, count do
        local j = i + rng.int(stream, #pool - i + 1) - 1
        pool[i], pool[j] = pool[j], pool[i]
    end
    local picked = {}
    for i = 1, count do
        picked[i] = pool[i]
    end
    return picked
end

---@param stream rng.Stream
---@return cars.Loadout
function M.loadout(stream)
    local level = M.LEVELS[rng.int(stream, #M.LEVELS)]
    local player_model = M.MODELS[rng.int(stream, #M.MODELS)]
    local player_color = M.PLAYER_COLORS[rng.int(stream, #M.PLAYER_COLORS)]
    local enemy_models = pick_distinct(stream, M.MODELS, 4, { [player_model] = true })
    local enemy_colors = pick_distinct(stream, M.ENEMY_COLORS, 3, nil)
    return {
        level = level,
        player_model = player_model,
        player_color = player_color,
        enemy_models = enemy_models,
        enemy_colors = enemy_colors,
    }
end

---@param model integer
---@return car_specs.Spec
function M.spec(model)
    return specs.get(model)
end

return M
