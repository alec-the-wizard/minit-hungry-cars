--- All moving metal on the road: regular traffic, trains, kamikazes, UFOs and
--- the boss. The module owns spawning, movement and collision detection, and
--- reports what happened to the player as a list of events. Score, power, HUD
--- and sound stay in main/game.script.
local M = {}

local rng = require("main.rng")
local cars = require("main.cars")

local LANES = { -40, -20, 0, 20, 40 }
local PLAYER_Z = 40
local SPAWN_Z = -175
local DESPAWN_Z = 180
local CAR_SCALE = 10

local REGULAR_SPEED = 82
local TRAIN_SPEED = 68
local UFO_SPEED = 125
local BOSS_SPEED = 26

local MAX_CARS = 12
local TRAIN_CARS = 5
local TRAIN_GAP = 35
local ZIGZAG_CHANCE = 0.1
local ZIGZAG_SPEED = 16
local ZIGZAG_LIMIT = 40

local SHADOW_Y = 0.85
local SHADOW_W = 1.3
local SHADOW_L = 1.15
local SHADOW_ROTATION = vmath.quat_rotation_x(-math.pi / 2)

local PLAYER_INVULNERABLE = 0.9
local BOSS_WEAK_AFTER = 8.0
local KAMIKAZE_FALL = 2.7
local KAMIKAZE_START_Y = 80
local KAMIKAZE_LAND_Y = 0.6
local KAMIKAZE_HALF_W = 12
local UFO_HALF = 10

local ENEMY_ROTATION = vmath.quat_rotation_y(math.pi)
local UFO_TINT = vmath.vector4(0.62, 0.72, 1.0, 1.0)
local TARGET_SCALE = 10

---@class traffic.Car
---@field id hash
---@field kind "car"|"train"|"boss"|"ufo"|"kamikaze"
---@field x number
---@field y number
---@field z number
---@field speed number
---@field power number
---@field super boolean always dangerous, regardless of power
---@field half_w number
---@field half_l number
---@field vx number|nil lateral speed for zigzagging cars
---@field x_limit number
---@field age number
---@field weak_after number|nil boss only
---@field weak_shadow boolean|nil
---@field shadow_id hash|nil
---@field resolved boolean
---@field plane_id hash|nil kamikaze only
---@field target_id hash|nil kamikaze only
---@field fall number kamikaze only
---@field landed boolean kamikaze only

---@class traffic.State
---@field rng rng.Stream
---@field level string
---@field enemy_models integer[]
---@field enemy_colors vector4[]
---@field factories url[]
---@field ufo_factory url
---@field kamikaze_factory url
---@field target_factory url
---@field shadow_factory url
---@field train_slot integer
---@field cars traffic.Car[]
---@field spawning boolean
---@field collisions boolean
---@field speed_mul number
---@field spawn_timer number
---@field special_timer number
---@field boss_spawned boolean

---@param options table
---@return traffic.State
function M.new(options)
    local state = {
        rng = options.rng,
        level = options.level,
        enemy_models = options.enemy_models,
        enemy_colors = options.enemy_colors,
        factories = options.factories,
        ufo_factory = options.ufo_factory,
        kamikaze_factory = options.kamikaze_factory,
        target_factory = options.target_factory,
        shadow_factory = options.shadow_factory,
        cars = {},
        spawning = false,
        collisions = false,
        speed_mul = 0.8,
        spawn_timer = 0.55,
        special_timer = 4.0,
        boss_spawned = false,
    }

    local best_slot, best_length = 1, -1
    for slot, model in ipairs(state.enemy_models) do
        local spec = cars.spec(model)
        if spec.l > best_length then
            best_slot, best_length = slot, spec.l
        end
    end
    state.train_slot = best_slot
    return state
end

--- Open the road. The first regular car arrives shortly after the dialog is
--- dismissed; the special hazard has its own, slower, timer.
---@param state traffic.State
function M.start(state)
    state.spawning = true
    state.collisions = true
    state.speed_mul = 0.8
    state.spawn_timer = 0.55
    state.boss_spawned = false
    if state.level == "trains" then
        state.special_timer = 4.0
    elseif state.level == "kamikaze" then
        state.special_timer = 3.5
    elseif state.level == "ufo" then
        state.special_timer = 4.0
    elseif state.level == "boss" then
        state.special_timer = 4.0
    end
end

--- Stop spawning and stop handing out hits. Existing cars keep moving so the
--- last second before the result screen is still alive.
---@param state traffic.State
function M.stop(state)
    state.spawning = false
    state.collisions = false
end

---@param state traffic.State
---@param mul number
function M.set_speed(state, mul)
    state.speed_mul = mul
end

---@param state traffic.State
function M.clear(state)
    for i = 1, #state.cars do
        local car = state.cars[i]
        if car.plane_id then
            go.delete(car.plane_id)
        end
        if car.target_id then
            go.delete(car.target_id)
        end
        if car.id then
            go.delete(car.id)
        end
        if car.shadow_id then
            go.delete(car.shadow_id)
        end
    end
    state.cars = {}
end

---@param stream rng.Stream
---@param colors vector4[]
---@return vector4
local function pick_color(stream, colors)
    return colors[rng.int(stream, #colors)]
end

---@param state traffic.State
---@return integer
local function pick_slot(state)
    return rng.int(state.rng, #state.enemy_models)
end

--- Changes the rectangle under a car. The comparison is live: eating one green
--- car can turn a red car on the screen green while it is still approaching.
---@param car traffic.Car
---@param player table
local function refresh_shadow(car, player)
    -- kamikazes have no shadow component of their own
    if car.kind == "kamikaze" then
        return
    end
    local weak = not car.super and car.power < player.power
    if car.weak_shadow == weak then
        return
    end
    car.weak_shadow = weak
    go.set(msg.url(nil, car.shadow_id, "model"), "tint",
        weak and cars.WEAK_SHADOW or cars.STRONG_SHADOW)
end

---@param state traffic.State
---@param slot integer
---@param x number
---@param z number
---@param scale number
---@param color vector4
---@param y number|nil
---@return hash
---@return car_specs.Spec
---@return hash
local function create_car(state, slot, x, z, scale, color, y)
    local id = factory.create(state.factories[slot],
        vmath.vector3(x, y or 0, z), ENEMY_ROTATION, nil,
        vmath.vector3(scale, scale, scale))
    go.set(msg.url(nil, id, "model"), "tint", color)

    local spec = cars.spec(state.enemy_models[slot])
    local factor = scale / CAR_SCALE
    local shadow_id = factory.create(state.shadow_factory,
        vmath.vector3(x, SHADOW_Y, z), SHADOW_ROTATION, nil,
        vmath.vector3(spec.w * SHADOW_W * factor, spec.l * SHADOW_L * factor, 1.0))
    go.set(msg.url(nil, shadow_id, "model"), "tint", cars.STRONG_SHADOW)
    return id, spec, shadow_id
end

---@param state traffic.State
---@param lane number
---@param z number
---@param length number
---@return boolean
local function lane_clear(state, lane, z, length)
    for i = 1, #state.cars do
        local other = state.cars[i]
        if other.kind ~= "kamikaze" and math.abs(other.x - lane) < 16
            and other.z > z - length - 30 and other.z < z + 40 then
            return false
        end
    end
    return true
end

---@param state traffic.State
---@param player table
local function spawn_regular(state, player)
    local lane
    for _ = 1, 6 do
        local candidate = LANES[rng.int(state.rng, #LANES)]
        if lane_clear(state, candidate, SPAWN_Z, 0) then
            lane = candidate
            break
        end
    end
    if not lane then
        return
    end

    local slot = pick_slot(state)
    local color = pick_color(state.rng, state.enemy_colors)
    local id, spec, shadow_id = create_car(state, slot, lane, SPAWN_Z, CAR_SCALE, color)

    local power
    if rng.unit(state.rng) < 0.6 then
        power = math.max(1, math.floor(player.power * rng.range(state.rng, 0.55, 0.92)))
    else
        power = math.max(2, math.floor(player.power * rng.range(state.rng, 1.08, 1.38)))
    end

    local car = {
        id = id,
        kind = "car",
        x = lane,
        y = 0,
        z = SPAWN_Z,
        speed = REGULAR_SPEED * rng.range(state.rng, 0.96, 1.04),
        power = power,
        super = false,
        half_w = spec.w * 0.5,
        half_l = spec.l * 0.5,
        x_limit = ZIGZAG_LIMIT,
        age = 0,
        resolved = false,
        weak_shadow = false,
        shadow_id = shadow_id,
    }
    if rng.unit(state.rng) < ZIGZAG_CHANCE then
        car.vx = ZIGZAG_SPEED * (rng.unit(state.rng) < 0.5 and -1 or 1)
    end
    state.cars[#state.cars + 1] = car
    refresh_shadow(car, player)
end

---@param state traffic.State
local function spawn_train(state)
    local lane = LANES[rng.int(state.rng, #LANES)]
    local length = TRAIN_CARS * TRAIN_GAP
    if not lane_clear(state, lane, SPAWN_Z, length) then
        return
    end

    local color = pick_color(state.rng, state.enemy_colors)
    for i = 0, TRAIN_CARS - 1 do
        local z = SPAWN_Z - i * TRAIN_GAP
        local id, spec, shadow_id = create_car(state, state.train_slot, lane, z, CAR_SCALE, color)
        state.cars[#state.cars + 1] = {
            id = id,
            kind = "train",
            x = lane,
            y = 0,
            z = z,
            speed = TRAIN_SPEED,
            power = math.huge,
            super = true,
            half_w = spec.w * 0.5,
            half_l = spec.l * 0.5,
            x_limit = 40,
            age = 0,
            resolved = false,
            weak_shadow = false,
            shadow_id = shadow_id,
        }
    end
    print(("[traffic] train in lane %d"):format(lane))
end

---@param state traffic.State
---@param player table
local function spawn_ufo(state, player)
    local x = math.max(-40, math.min(40, player.x))
    local id = factory.create(state.ufo_factory,
        vmath.vector3(x, 0, -150), ENEMY_ROTATION, nil,
        vmath.vector3(CAR_SCALE, CAR_SCALE, CAR_SCALE))
    go.set(msg.url(nil, id, "model"), "tint", UFO_TINT)
    local shadow_id = factory.create(state.shadow_factory,
        vmath.vector3(x, SHADOW_Y, -150), SHADOW_ROTATION, nil,
        vmath.vector3(26.0, 26.0, 1.0))
    go.set(msg.url(nil, shadow_id, "model"), "tint", cars.STRONG_SHADOW)
    state.cars[#state.cars + 1] = {
        id = id,
        kind = "ufo",
        x = x,
        y = 0,
        z = -150,
        speed = UFO_SPEED,
        power = math.huge,
        super = true,
        half_w = UFO_HALF,
        half_l = UFO_HALF,
        x_limit = 40,
        age = 0,
        resolved = false,
        weak_shadow = false,
        shadow_id = shadow_id,
    }
    print(("[traffic] UFO in lane x %.0f"):format(x))
end

---@param state traffic.State
---@param player table
local function spawn_kamikaze(state, player)
    local x = math.max(-42, math.min(42, player.x))
    local z = PLAYER_Z
    local plane_id = factory.create(state.kamikaze_factory,
        vmath.vector3(x, KAMIKAZE_START_Y, z), nil, nil,
        vmath.vector3(CAR_SCALE, CAR_SCALE, CAR_SCALE))
    local target_id = factory.create(state.target_factory,
        vmath.vector3(x, 0.1, z), nil, nil,
        vmath.vector3(TARGET_SCALE, TARGET_SCALE, TARGET_SCALE))
    go.set(msg.url(nil, target_id, "model"), "tint", cars.STRONG_SHADOW)
    state.cars[#state.cars + 1] = {
        kind = "kamikaze",
        x = x,
        y = KAMIKAZE_START_Y,
        z = z,
        speed = 0,
        power = math.huge,
        super = true,
        half_w = KAMIKAZE_HALF_W,
        half_l = 12,
        x_limit = 42,
        age = 0,
        resolved = false,
        plane_id = plane_id,
        target_id = target_id,
        fall = 0,
        landed = false,
    }
    print(("[traffic] kamikaze at x %.0f"):format(x))
end

---@param state traffic.State
---@param player table
local function spawn_boss(state, player)
    local slot = pick_slot(state)
    local color = pick_color(state.rng, state.enemy_colors)
    local id, spec, shadow_id = create_car(state, slot, 0, -260, CAR_SCALE * 2, color)
    state.cars[#state.cars + 1] = {
        id = id,
        kind = "boss",
        x = 0,
        y = 0,
        z = -260,
        speed = BOSS_SPEED,
        power = player.power * 1.4,
        super = true,
        half_w = spec.w,
        half_l = spec.l,
        vx = ZIGZAG_SPEED,
        x_limit = 30,
        age = 0,
        weak_after = BOSS_WEAK_AFTER,
        resolved = false,
        weak_shadow = false,
        shadow_id = shadow_id,
    }
    state.boss_spawned = true
    print("[traffic] boss spawned")
end

---@param car traffic.Car
---@param player table
---@return boolean
local function overlaps(car, player)
    if car.kind == "kamikaze" then
        return car.landed
            and math.abs(car.x - player.x) < (car.half_w + player.half_w)
    end
    return math.abs(car.x - player.x) < (car.half_w + player.half_w)
        and math.abs(car.z - player.z) < (car.half_l + player.half_l)
end

---@param car traffic.Car
local function shrink_and_delete(car)
    go.delete(car.shadow_id)
    go.animate(car.id, "scale", go.PLAYBACK_ONCE_FORWARD,
        vmath.vector3(0.01, 0.01, 0.01), go.EASING_INBACK, 0.22, 0,
        function()
            go.delete(car.id)
        end)
end

---@param car traffic.Car
local function flash_and_delete(car)
    go.delete(car.shadow_id)
    local model = msg.url(nil, car.id, "model")
    go.animate(model, "tint", go.PLAYBACK_ONCE_PINGPONG,
        vmath.vector4(2.0, 2.0, 2.0, 1.0), go.EASING_LINEAR, 0.24, 0,
        function()
            go.delete(car.id)
        end)
end

---@param car traffic.Car
local function delete_special(car)
    if car.plane_id then
        go.delete(car.plane_id)
    end
    if car.target_id then
        go.delete(car.target_id)
    end
    if car.id then
        go.delete(car.id)
    end
end

---@param car traffic.Car
---@param dt number
---@param speed_mul number
---@param player table
local function update_car(car, dt, speed_mul, player)
    car.age = car.age + dt

    if car.kind == "kamikaze" then
        car.fall = math.min(1, car.fall + dt / KAMIKAZE_FALL)
        local remaining = 1 - car.fall
        local y = KAMIKAZE_LAND_Y + (KAMIKAZE_START_Y - KAMIKAZE_LAND_Y) * remaining * remaining
        go.set_position(vmath.vector3(car.x, y, car.z), car.plane_id)
        if car.fall >= 1 then
            car.landed = true
        end
        return
    end

    car.z = car.z + car.speed * speed_mul * dt
    if car.vx then
        car.x = car.x + car.vx * dt
        if car.x > car.x_limit then
            car.x = car.x_limit
            car.vx = -car.vx
        elseif car.x < -car.x_limit then
            car.x = -car.x_limit
            car.vx = -car.vx
        end
    end
    go.set_position(vmath.vector3(car.x, car.y, car.z), car.id)
    go.set_position(vmath.vector3(car.x, SHADOW_Y, car.z), car.shadow_id)

    if car.weak_after and car.age >= car.weak_after then
        car.weak_after = nil
        car.super = false
        car.power = 1
        print("[traffic] boss is weak now")
    end
    refresh_shadow(car, player)
end

---@param state traffic.State
---@param dt number
---@param player table
---@return table[] events
function M.update(state, dt, player)
    local events = {}

    if state.spawning then
        state.spawn_timer = state.spawn_timer - dt
        if state.spawn_timer <= 0 then
            if #state.cars < MAX_CARS then
                spawn_regular(state, player)
            end
            local base = state.level == "boss" and 0.95 or 0.8
            state.spawn_timer = base * rng.range(state.rng, 0.85, 1.15)
        end

        if state.level ~= "normal" then
            state.special_timer = state.special_timer - dt
            if state.special_timer <= 0 then
                if state.level == "trains" then
                    spawn_train(state)
                    state.special_timer = 9.0
                elseif state.level == "kamikaze" then
                    spawn_kamikaze(state, player)
                    state.special_timer = 6.5
                elseif state.level == "ufo" then
                    spawn_ufo(state, player)
                    state.special_timer = 6.5
                elseif state.level == "boss" and not state.boss_spawned then
                    spawn_boss(state, player)
                    state.special_timer = 45.0
                end
            end
        end
    end

    for i = #state.cars, 1, -1 do
        local car = state.cars[i]
        update_car(car, dt, state.speed_mul, player)

        local remove = false
        if car.kind == "kamikaze" then
            if car.landed and car.age > KAMIKAZE_FALL + 0.5 then
                delete_special(car)
                remove = true
            end
        elseif car.z > DESPAWN_Z then
            go.delete(car.id)
            if car.shadow_id then
                go.delete(car.shadow_id)
            end
            remove = true
        end

        if not remove and state.collisions and not car.resolved and overlaps(car, player) then
            local eatable = not car.super and car.power < player.power
            if eatable then
                events[#events + 1] = {
                    type = "eat",
                    power = car.power,
                    boss = car.kind == "boss",
                    super = false,
                }
                car.resolved = true
                shrink_and_delete(car)
                remove = true
            elseif player.invulnerable <= 0 then
                events[#events + 1] = {
                    type = "hit",
                    power = car.power,
                    boss = car.kind == "boss",
                    super = car.super,
                }
                car.resolved = true
                if car.kind == "boss" then
                    -- The boss shrugs it off and comes back for another pass.
                    car.z = car.z - 80
                    car.resolved = false
                elseif car.kind == "kamikaze" then
                    delete_special(car)
                    remove = true
                else
                    flash_and_delete(car)
                    remove = true
                end
                player.invulnerable = PLAYER_INVULNERABLE
            end
        end

        if remove then
            table.remove(state.cars, i)
        end
    end

    return events
end

return M
