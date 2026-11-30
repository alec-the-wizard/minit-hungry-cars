--- The car catalogue and the loadout picked for one run.
--
-- Only the curated models are shipped: the source project also had a bus, a
-- forklift and a joke car whose proportions do not fit a five-lane road. Each
-- run uses one player car and four enemy models, all chosen by the seeded
-- stream. Paints are not picked: every car is tinted by the power comparison
-- instead, so the body, the shadow and the floating label always agree.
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

--- The player is always cyan, so the body never argues with the red/green
--- enemy markings.
M.PLAYER_CAR_TINT = vmath.vector4(0.0, 1.0, 1.0, 1.0)

--- Enemy bodies, labels and ground shadows share the same red/green so one
--- glance is enough to know whether a car can be eaten. Shadows are 30%
--- transparent; text and paint stay fully opaque.
M.WEAK_CAR_TINT = vmath.vector4(0.15, 1.0, 0.3, 1.0)
M.STRONG_CAR_TINT = vmath.vector4(1.0, 0.15, 0.15, 1.0)
M.WEAK_LABEL = vmath.vector4(0.15, 1.0, 0.3, 1.0)
M.STRONG_LABEL = vmath.vector4(1.0, 0.15, 0.15, 1.0)
M.PLAYER_LABEL = vmath.vector4(1.0, 1.0, 1.0, 1.0)

M.PLAYER_SHADOW = vmath.vector4(1.0, 1.0, 1.0, 0.3)
M.WEAK_SHADOW = vmath.vector4(0.15, 1.0, 0.3, 0.3)
M.STRONG_SHADOW = vmath.vector4(1.0, 0.15, 0.15, 0.3)

---@class cars.Loadout
---@field level string one of M.LEVELS
---@field player_model integer
---@field enemy_models integer[] four distinct models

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
    local enemy_models = pick_distinct(stream, M.MODELS, 4, { [player_model] = true })
    return {
        level = level,
        player_model = player_model,
        enemy_models = enemy_models,
    }
end

---@param model integer
---@return car_specs.Spec
function M.spec(model)
    return specs.get(model)
end

return M
