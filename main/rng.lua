--- Seeded random numbers for the run's car loadout and traffic.
--
-- The seed config lets a run be replayed: the same seed picks the same player
-- car, paint, enemy set and level type. A seed of 0 means "pick one now", so a
-- casual run feels different every time.
local M = {}

local A = 16807
local MOD = 2147483647
local Q = 127773    -- MOD / A
local R = 2836      -- MOD % A

---@class rng.Stream
---@field state integer

---@param seed integer
---@return rng.Stream
function M.new(seed)
    local state = math.abs(math.floor(seed)) % MOD
    if state == 0 then
        state = 1
    end
    return { state = state }
end

---@param stream rng.Stream
---@return integer
local function advance(stream)
    local hi = math.floor(stream.state / Q)
    local lo = stream.state - hi * Q
    local value = A * lo - R * hi
    if value <= 0 then
        value = value + MOD
    end
    stream.state = value
    return value
end

--- Uniform integer in [1, count].
---@param stream rng.Stream
---@param count integer
---@return integer
function M.int(stream, count)
    return math.floor(advance(stream) / MOD * count) + 1
end

--- Uniform number in (0, 1).
---@param stream rng.Stream
---@return number
function M.unit(stream)
    return advance(stream) / MOD
end

--- Uniform number in [low, high).
---@param stream rng.Stream
---@param low number
---@param high number
---@return number
function M.range(stream, low, high)
    return low + (high - low) * M.unit(stream)
end

return M
