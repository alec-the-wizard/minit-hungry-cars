--- All moving metal on the road: regular traffic, trains, kamikazes, UFOs and
--- the boss. The module owns spawning, movement and collision detection, and
--- reports what happened to the player as a list of events. Score, power, HUD
--- and sound stay in main/game.script.
local M = {}

local rng = require("main.rng")
local cars = require("main.cars")
local camera_state = require("main.camera_state")
local camera_view = require("main.camera_view")
local power_labels = require("main.power_labels")

local LANES = { -40, -20, 0, 20, 40 }
local PLAYER_Z = 40
local SPAWN_Z = -260
local DESPAWN_Z = 180
local CAR_SCALE = 10

local REGULAR_SPEED = 82
local TRAIN_SPEED = 68
local UFO_SPEED = 125

local MAX_CARS = 12
local TRAIN_CARS = 5
local TRAIN_GAP = 35
local ZIGZAG_CHANCE = 0.1
local ZIGZAG_SPEED = 16
local ZIGZAG_LIMIT = 40

local PLAYER_INVULNERABLE = 0.9
local BOSS_BACK_Z = -90
local BOSS_HOLD_TIME = 5.0
local BOSS_ENTER_TIME = 2.0
local BOSS_LUNGE_TIME = 5.0
local BOSS_VULNERABLE_SHARE = 0.3
local BOSS_ENTER_SPEED = (BOSS_BACK_Z - SPAWN_Z) / BOSS_ENTER_TIME
local KAMIKAZE_FALL = 2.7
local KAMIKAZE_START_Y = 80
local KAMIKAZE_LAND_Y = 0.6
local KAMIKAZE_HALF_W = 12
local KAMIKAZE_MODEL_H = 29.6
local UFO_HALF = 10
local UFO_MODEL_H = 19.5

local ENEMY_ROTATION = vmath.quat_rotation_y(math.pi)
local TARGET_SCALE = 10

---@class traffic.Car
---@field id hash|nil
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
---@field phase "hold"|"lunge"|nil boss only
---@field phase_time number|nil boss only
---@field back_z number|nil boss only
---@field weak boolean|nil true while the car is weaker than the player
---@field label_id hash|nil
---@field label_height number
---@field resolved boolean
---@field plane_id hash|nil kamikaze only
---@field target_id hash|nil kamikaze only
---@field fall number kamikaze only
---@field landed boolean kamikaze only

---@class traffic.State
---@field rng rng.Stream
---@field level string
---@field enemy_models integer[]
---@field factories url[]
---@field ufo_factory url
---@field kamikaze_factory url
---@field target_factory url
---@field label_factory url
---@field train_front_factory url
---@field train_factory url
---@field round_seconds number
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
        factories = options.factories,
        ufo_factory = options.ufo_factory,
        kamikaze_factory = options.kamikaze_factory,
        target_factory = options.target_factory,
        label_factory = options.label_factory,
        train_front_factory = options.train_front_factory,
        train_factory = options.train_factory,
        round_seconds = options.round_seconds,
        cars = {},
        spawning = false,
        collisions = false,
        speed_mul = 0.8,
        spawn_timer = 0.55,
        special_timer = 4.0,
        boss_spawned = false,
    }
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
        if car.label_id then
            go.delete(car.label_id)
        end
    end
    state.cars = {}
end

---@param state traffic.State
---@return integer
local function pick_slot(state)
    return rng.int(state.rng, #state.enemy_models)
end

---@param car traffic.Car
---@return string
local function label_text(car)
    if car.kind == "boss" then
        return "???"
    elseif car.kind == "train" or car.kind == "ufo" or car.kind == "kamikaze" then
        return "∞"
    end
    return tostring(car.power)
end

--- Adds the floating label above a car. The label is a separate game object
--- so it can face the camera and stand at a size that suits the car.
---@param state traffic.State
---@param car traffic.Car
---@param car_height number world height of the model
---@param scale number model scale used for this car
local function create_label(state, car, car_height, scale)
    local label_scale = power_labels.SCALE * (scale / CAR_SCALE)
    local label_height = power_labels.offset(car_height, label_scale)
    local position = vmath.vector3(car.x, car.y + label_height, car.z)
    local id = factory.create(state.label_factory, position,
        camera_view.billboard_rotation(position, camera_state.x), nil,
        vmath.vector3(label_scale, label_scale, label_scale))
    car.label_id = id
    car.label_height = label_height
    go.set(msg.url(nil, id, "label"), "text", label_text(car))
    go.set(msg.url(nil, id, "label"), "color", cars.STRONG_LABEL)
end

--- The comparison is live: eating one green car can turn a red car on the
--- screen green while it is still approaching. Body paint and label always
--- change together.
---@param car traffic.Car
---@param player table
local function refresh_markings(car, player)
    local weak = not car.super and car.power < player.power
    if car.weak == weak then
        return
    end
    car.weak = weak
    if car.id then
        go.set(msg.url(nil, car.id, "model"), "tint",
            weak and cars.WEAK_CAR_TINT or cars.STRONG_CAR_TINT)
    end
    if car.plane_id then
        go.set(msg.url(nil, car.plane_id, "model"), "tint",
            weak and cars.WEAK_CAR_TINT or cars.STRONG_CAR_TINT)
    end
    if car.label_id then
        go.set(msg.url(nil, car.label_id, "label"), "color",
            weak and cars.WEAK_LABEL or cars.STRONG_LABEL)
    end
end

---@param state traffic.State
---@param car traffic.Car
---@param factory_url url
---@param spec car_specs.Spec
---@param scale number
local function add_visuals(state, car, factory_url, spec, scale)
    local factor = scale / CAR_SCALE
    car.id = factory.create(factory_url,
        vmath.vector3(car.x, car.y, car.z), ENEMY_ROTATION, nil,
        vmath.vector3(scale, scale, scale))
    create_label(state, car, spec.h * factor, scale)
    return spec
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
    local power
    if rng.unit(state.rng) < 0.6 then
        power = math.max(1, math.floor(player.power * rng.range(state.rng, 0.55, 0.92)))
    else
        power = math.max(2, math.floor(player.power * rng.range(state.rng, 1.08, 1.38)))
    end

    local car = {
        kind = "car",
        x = lane,
        y = 0,
        z = SPAWN_Z,
        speed = REGULAR_SPEED * rng.range(state.rng, 0.96, 1.04),
        power = power,
        super = false,
        x_limit = ZIGZAG_LIMIT,
        age = 0,
        resolved = false,
    }
    local spec = cars.spec(state.enemy_models[slot])
    add_visuals(state, car, state.factories[slot], spec, CAR_SCALE)
    car.half_w = spec.w * 0.5
    car.half_l = spec.l * 0.5
    if rng.unit(state.rng) < ZIGZAG_CHANCE then
        car.vx = ZIGZAG_SPEED * (rng.unit(state.rng) < 0.5 and -1 or 1)
    end
    state.cars[#state.cars + 1] = car
    refresh_markings(car, player)
end

---@param state traffic.State
---@param player table
local function spawn_train(state, player)
    local lane = LANES[rng.int(state.rng, #LANES)]
    local length = TRAIN_CARS * TRAIN_GAP
    if not lane_clear(state, lane, SPAWN_Z, length) then
        return
    end

    for i = 0, TRAIN_CARS - 1 do
        local z = SPAWN_Z - i * TRAIN_GAP
        local car = {
            kind = "train",
            x = lane,
            y = 0,
            z = z,
            speed = TRAIN_SPEED,
            power = math.huge,
            super = true,
            x_limit = 40,
            age = 0,
            resolved = false,
        }
        local is_front = i == 0
        local model = is_front and 6 or 7
        local spec = cars.spec(model)
        local factory_url = is_front and state.train_front_factory or state.train_factory
        add_visuals(state, car, factory_url, spec, CAR_SCALE)
        car.half_w = spec.w * 0.5
        car.half_l = spec.l * 0.5
        state.cars[#state.cars + 1] = car
        refresh_markings(car, player)
    end
    print(("[traffic] train in lane %d"):format(lane))
end

---@param state traffic.State
---@param player table
local function spawn_ufo(state, player)
    local x = math.max(-40, math.min(40, player.x))
    local car = {
        kind = "ufo",
        x = x,
        y = 0,
        z = SPAWN_Z,
        speed = UFO_SPEED,
        power = math.huge,
        super = true,
        half_w = UFO_HALF,
        half_l = UFO_HALF,
        x_limit = 40,
        age = 0,
        resolved = false,
    }
    car.id = factory.create(state.ufo_factory,
        vmath.vector3(x, 0, SPAWN_Z), ENEMY_ROTATION, nil,
        vmath.vector3(CAR_SCALE, CAR_SCALE, CAR_SCALE))
    create_label(state, car, UFO_MODEL_H, CAR_SCALE)
    state.cars[#state.cars + 1] = car
    refresh_markings(car, player)
    print(("[traffic] UFO in lane x %.0f"):format(x))
end

---@param state traffic.State
---@param player table
local function spawn_kamikaze(state, player)
    local x = math.max(-42, math.min(42, player.x))
    local car = {
        kind = "kamikaze",
        x = x,
        y = KAMIKAZE_START_Y,
        z = PLAYER_Z,
        speed = 0,
        power = math.huge,
        super = true,
        half_w = KAMIKAZE_HALF_W,
        half_l = 12,
        x_limit = 42,
        age = 0,
        resolved = false,
        fall = 0,
        landed = false,
    }
    car.plane_id = factory.create(state.kamikaze_factory,
        vmath.vector3(x, KAMIKAZE_START_Y, PLAYER_Z), nil, nil,
        vmath.vector3(CAR_SCALE, CAR_SCALE, CAR_SCALE))
    car.target_id = factory.create(state.target_factory,
        vmath.vector3(x, 0.1, PLAYER_Z), nil, nil,
        vmath.vector3(TARGET_SCALE, TARGET_SCALE, TARGET_SCALE))
    go.set(msg.url(nil, car.target_id, "model"), "tint", cars.KAMIKAZE_TARGET)
    create_label(state, car, KAMIKAZE_MODEL_H, CAR_SCALE)
    state.cars[#state.cars + 1] = car
    refresh_markings(car, player)
    print(("[traffic] kamikaze at x %.0f"):format(x))
end

---@param state traffic.State
---@param player table
local function spawn_boss(state, player)
    local slot = pick_slot(state)
    local car = {
        kind = "boss",
        x = 0,
        y = 0,
        z = SPAWN_Z,
        speed = 0,
        power = player.power * 1.4,
        super = true,
        vx = ZIGZAG_SPEED,
        x_limit = 30,
        age = 0,
        phase = "hold",
        phase_time = 0,
        back_z = BOSS_BACK_Z,
        resolved = false,
    }
    local spec = cars.spec(state.enemy_models[slot])
    add_visuals(state, car, state.factories[slot], spec, CAR_SCALE * 2)
    car.half_w = spec.w
    car.half_l = spec.l
    state.cars[#state.cars + 1] = car
    refresh_markings(car, player)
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
    go.delete(car.label_id)
    go.animate(car.id, "scale", go.PLAYBACK_ONCE_FORWARD,
        vmath.vector3(0.01, 0.01, 0.01), go.EASING_INBACK, 0.22, 0,
        function()
            go.delete(car.id)
        end)
end

---@param car traffic.Car
local function flash_and_delete(car)
    go.delete(car.label_id)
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
    if car.label_id then
        go.delete(car.label_id)
    end
end

---@param car traffic.Car
local function update_label(car)
    if not car.label_id then
        return
    end
    local position = vmath.vector3(car.x, car.y + car.label_height, car.z)
    go.set_position(position, car.label_id)
    go.set_rotation(camera_view.billboard_rotation(position, camera_state.x),
        car.label_id)
end

--- The boss weaves in the back, then freezes its lane and lunges all the way
--- to the player and back. The lunge is one out-and-back pass that takes
--- BOSS_LUNGE_TIME in total, so the player gets time to see it launch and step
--- out of the lane. The first hold also carries the boss in from its off-screen
--- spawn point to the back position, so it never pops into view.
---@param car traffic.Car
---@param dt number
---@param player table
local function update_boss(car, dt, player)
    car.phase_time = car.phase_time + dt

    if car.phase == "hold" then
        car.x = car.x + car.vx * dt
        if car.x > car.x_limit then
            car.x = car.x_limit
            car.vx = -car.vx
        elseif car.x < -car.x_limit then
            car.x = -car.x_limit
            car.vx = -car.vx
        end
        car.z = math.min(car.back_z, car.z + BOSS_ENTER_SPEED * dt)
        if car.phase_time >= BOSS_HOLD_TIME then
            car.phase = "lunge"
            car.phase_time = car.phase_time - BOSS_HOLD_TIME
        end
        return
    end

    if car.phase_time >= BOSS_LUNGE_TIME then
        car.phase = "hold"
        car.phase_time = car.phase_time - BOSS_LUNGE_TIME
        car.z = car.back_z
        return
    end

    local t = car.phase_time / BOSS_LUNGE_TIME
    local progress = 0.5 - 0.5 * math.cos(2 * math.pi * t)
    car.z = car.back_z + (PLAYER_Z - car.back_z) * progress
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
        car.y = KAMIKAZE_LAND_Y
            + (KAMIKAZE_START_Y - KAMIKAZE_LAND_Y) * remaining * remaining
        go.set_position(vmath.vector3(car.x, car.y, car.z), car.plane_id)
        if car.fall >= 1 then
            car.landed = true
        end
        update_label(car)
        return
    end

    if car.kind == "boss" then
        update_boss(car, dt, player)
        go.set_position(vmath.vector3(car.x, car.y, car.z), car.id)
        refresh_markings(car, player)
        update_label(car)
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

    refresh_markings(car, player)
    update_label(car)
end

---@param state traffic.State
---@param dt number
---@param player table
---@param time_left number
---@return table[] events
function M.update(state, dt, player, time_left)
    local events = {}
    local boss_vulnerable = time_left <= state.round_seconds * BOSS_VULNERABLE_SHARE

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
                    spawn_train(state, player)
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
        if boss_vulnerable and car.kind == "boss" and car.super then
            car.super = false
            car.power = 1
            print("[traffic] boss is vulnerable now")
        end
        update_car(car, dt, state.speed_mul, player)

        local remove = false
        if car.kind == "kamikaze" then
            if car.landed and car.age > KAMIKAZE_FALL + 0.5 then
                delete_special(car)
                remove = true
            end
        elseif car.z > DESPAWN_Z then
            go.delete(car.id)
            if car.label_id then
                go.delete(car.label_id)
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
                    -- The boss keeps its own weave/lunge cycle; the player's
                    -- invulnerability window prevents chain hits.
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
