local RunService = game:GetService("RunService")
local OkService, TweenService = pcall(game.GetService, game, "TweenService")
local Motor = {}
Motor.Speed = 1
Motor.Lite = false
Motor.Native = OkService and TweenService ~= nil
Motor.__index = Motor
local Easing = {}
Easing.Linear = function(t) return t end
local function family(inFn, outFn, inOutFn)
    return { In = inFn, Out = outFn, InOut = inOutFn }
end
Easing.Quad = family(
    function(t) return t * t end,
    function(t) return 1 - (1 - t) * (1 - t) end,
    function(t) return t < 0.5 and 2 * t * t or 1 - ((-2 * t + 2) ^ 2) / 2 end
)
Easing.Cubic = family(
    function(t) return t ^ 3 end,
    function(t) return 1 - (1 - t) ^ 3 end,
    function(t) return t < 0.5 and 4 * t ^ 3 or 1 - ((-2 * t + 2) ^ 3) / 2 end
)
Easing.Quart = family(
    function(t) return t ^ 4 end,
    function(t) return 1 - (1 - t) ^ 4 end,
    function(t) return t < 0.5 and 8 * t ^ 4 or 1 - ((-2 * t + 2) ^ 4) / 2 end
)
Easing.Quint = family(
    function(t) return t ^ 5 end,
    function(t) return 1 - (1 - t) ^ 5 end,
    function(t) return t < 0.5 and 16 * t ^ 5 or 1 - ((-2 * t + 2) ^ 5) / 2 end
)
Easing.Sine = family(
    function(t) return 1 - math.cos(t * math.pi / 2) end,
    function(t) return math.sin(t * math.pi / 2) end,
    function(t) return -(math.cos(math.pi * t) - 1) / 2 end
)
Easing.Expo = family(
    function(t) return t == 0 and 0 or 2 ^ (10 * (t - 1)) end,
    function(t) return t == 1 and 1 or 1 - 2 ^ (-10 * t) end,
    function(t)
        if t == 0 then return 0 elseif t == 1 then return 1 end
        return t < 0.5 and (2 ^ (20 * t - 10)) / 2 or (2 - 2 ^ (-20 * t + 10)) / 2
    end
)
Easing.Back = family(
    function(t) local c = 1.70158 return (c + 1) * t ^ 3 - c * t * t end,
    function(t) local c = 1.70158 return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2 end,
    function(t)
        local c = 1.70158 * 1.525
        return t < 0.5
            and ((2 * t) ^ 2 * ((c + 1) * 2 * t - c)) / 2
            or (((2 * t - 2) ^ 2 * ((c + 1) * (2 * t - 2) + c)) + 2) / 2
    end
)
Easing.Elastic = family(
    function(t)
        if t == 0 then return 0 elseif t == 1 then return 1 end
        return -(2 ^ (10 * (t - 1))) * math.sin((t - 1 - 0.1) * (2 * math.pi) / 0.4)
    end,
    function(t)
        if t == 0 then return 0 elseif t == 1 then return 1 end
        return (2 ^ (-10 * t)) * math.sin((t - 0.1) * (2 * math.pi) / 0.4) + 1
    end,
    function(t)
        if t == 0 then return 0 elseif t == 1 then return 1 end
        return t < 0.5
            and -(2 ^ (20 * t - 10) * math.sin((20 * t - 10 - 0.1) * (2 * math.pi) / 0.4)) / 2
            or (2 ^ (-20 * t + 10) * math.sin((20 * t - 10 - 0.1) * (2 * math.pi) / 0.4)) / 2 + 1
    end
)
Easing.Bounce = family(
    function(t) return 1 - Easing.Bounce.Out(1 - t) end,
    function(t)
        local n, d = 7.5625, 2.75
        if t < 1 / d then return n * t * t
        elseif t < 2 / d then return n * (t - 1.5 / d) ^ 2 + 0.75
        elseif t < 2.5 / d then return n * (t - 2.25 / d) ^ 2 + 0.9375
        else return n * (t - 2.625 / d) ^ 2 + 0.984375 end
    end,
    function(t)
        return t < 0.5 and (1 - Easing.Bounce.Out(1 - 2 * t)) / 2
            or (1 + Easing.Bounce.Out(2 * t - 1)) / 2
    end
)
Motor.Easing = Easing
local function resolveEasing(e)
    if type(e) == "function" then return e end
    if typeof(e) == "EnumItem" then
        if e.EnumType == Enum.EasingStyle then
            local fam = Easing[e.Name]
            return type(fam) == "table" and (fam.Out or Easing.Linear) or Easing.Linear
        elseif e.EnumType == Enum.EasingDirection then
            return Easing.Quad[e.Name] or Easing.Quad.Out
        end
        return Easing.Quad.Out
    end
    if type(e) == "string" then
        local name, dir = e:match("^([%a]+)[%.%s]?([%a]*)$")
        local fam = Easing[name]
        if type(fam) == "table" then return fam[dir] or fam.Out or Easing.Linear end
        if type(fam) == "function" then return fam end
    end
    return Easing.Quad.Out
end
local STYLE_NAMES = {
    Linear = "Linear", Quad = "Quad", Cubic = "Cubic", Quart = "Quart", Quint = "Quint", Sine = "Sine",
    Expo = "Exponential", Exponential = "Exponential", Back = "Back", Elastic = "Elastic", Bounce = "Bounce",
    Circ = "Circular", Circular = "Circular",
}
local function nativeEasing(e)
    if type(e) == "function" then return nil end
    if typeof(e) == "EnumItem" then
        if e.EnumType == Enum.EasingStyle then return e, Enum.EasingDirection.Out end
        if e.EnumType == Enum.EasingDirection then return Enum.EasingStyle.Quad, e end
        return Enum.EasingStyle.Quad, Enum.EasingDirection.Out
    end
    if type(e) == "string" then
        local name, dir = e:match("^([%a]+)[%.%s]?([%a]*)$")
        local style = name and STYLE_NAMES[name]
        if not style then return Enum.EasingStyle.Quad, Enum.EasingDirection.Out end
        if dir ~= "In" and dir ~= "Out" and dir ~= "InOut" then dir = "Out" end
        return Enum.EasingStyle[style], Enum.EasingDirection[dir]
    end
    return Enum.EasingStyle.Quad, Enum.EasingDirection.Out
end
local NATIVE_TYPES = { number = true, Color3 = true, UDim2 = true, UDim = true, Vector2 = true, Vector3 = true, CFrame = true, Rect = true }
local LERPABLE = { Color3 = true, UDim2 = true, Vector2 = true, Vector3 = true, CFrame = true }
local function lerpValue(a, b, t)
    local kind = typeof(a)
    if kind == "number" and typeof(b) == "number" then
        return a + (b - a) * t
    end
    if LERPABLE[kind] and typeof(b) == kind then
        local ok, value = pcall(a.Lerp, a, b, t)
        if ok then return value end
    end
    return b
end
local function assign(target, prop, value)
    target[prop] = value
end
local function read(target, prop) return target[prop] end
local Handle = {}
Handle.__index = Handle
function Handle.new()
    return setmetatable({ _callbacks = {}, _done = false, _cancelled = false }, Handle)
end
function Handle:Then(fn)
    if type(fn) ~= "function" then return self end
    if self._done then
        if not self._cancelled then task.spawn(fn) end
    else
        table.insert(self._callbacks, fn)
    end
    return self
end
function Handle:IsPlaying()
    return not self._done
end
function Handle:_fire()
    if self._done then return end
    self._done = true
    local callbacks = self._callbacks
    self._callbacks = {}
    for _, fn in ipairs(callbacks) do task.spawn(fn) end
end
function Handle:_part(completed)
    self._pending = self._pending - (1)
    if not completed then self._lost = self._lost + (1) end
    if self._pending > 0 or self._done then return end
    if self._lost >= self._total then self:Cancel() else self:_fire() end
end
function Handle:Cancel()
    if self._done then return end
    self._cancelled = true
    self._done = true
    self._callbacks = {}
    if self._onCancel then self._onCancel() end
end
local active = {}
local Snapshot = {}
local byTarget = setmetatable({}, { __mode = "k" })
local function release(job)
    job.alive = false
    if job.kind == "native" then
        if job.conn then job.conn:Disconnect() end
    else
        for i = #active, 1, -1 do
            if active[i] == job then
                table.remove(active, i)
                break
            end
        end
    end
    local map = byTarget[job.target]
    if map then
        for prop in pairs(job.props) do
            if map[prop] == job then map[prop] = nil end
        end
    end
end
local function takeover(target, props, owner)
    local map = byTarget[target]
    if not map then return end
    for prop in pairs(props) do
        local old = map[prop]
        if old and old ~= owner then
            map[prop] = nil
            if old.kind == "native" then
                release(old)
                pcall(old.tween.Cancel, old.tween)
                old.handle:_part(false)
            else
                old.props[prop] = nil
                if old.from then old.from[prop] = nil end
                if old.state then old.state[prop] = nil end
                if next(old.props) == nil then old.handle:Cancel() end
            end
        end
    end
end
local loop
local onFrame
local function register(job)
    takeover(job.target, job.props, job)
    job.alive = true
    table.insert(active, job)
    if not loop then loop = RunService.RenderStepped:Connect(function(dt) onFrame(dt) end) end
    local map = byTarget[job.target]
    if not map then
        map = {}
        byTarget[job.target] = map
    end
    for prop in pairs(job.props) do map[prop] = job end
end
local function copyGoals(target, props, readStart)
    local goals, start = {}, {}
    for prop, goal in pairs(props) do
        local ok, value = pcall(read, target, prop)
        if ok then
            goals[prop] = goal
            if readStart then start[prop] = value end
        end
    end
    return goals, start
end
local function stepTween(job, dt)
    job.elapsed = job.elapsed + (dt)
    local t = math.clamp(job.elapsed / job.duration, 0, 1)
    local e = job.easing(t)
    local target = job.target
    for prop, goal in pairs(job.props) do
        pcall(assign, target, prop, t >= 1 and goal or lerpValue(job.from[prop], goal, e))
    end
    return t >= 1
end
local function stepSpring(job, dt)
    local steps = math.max(1, math.ceil(dt / (1 / 120)))
    local h = dt / steps
    for _ = 1, steps do
        for _, s in pairs(job.state) do
            if s.mode == "value" then
                local accel = (s.goal - s.value) * job.stiffness - s.velocity * job.damping
                s.velocity = s.velocity + (accel * h)
                s.value = s.value + (s.velocity * h)
            else
                local accel = (1 - s.alpha) * job.stiffness - s.velocity * job.damping
                s.velocity = s.velocity + (accel * h)
                s.alpha = s.alpha + (s.velocity * h)
            end
        end
    end
    local settled = true
    for prop, s in pairs(job.state) do
        if s.mode == "value" then
            if math.abs(s.goal - s.value) > 0.001 or math.abs(s.velocity) > 0.001 then
                settled = false
            else
                s.value, s.velocity = s.goal, 0
            end
            pcall(assign, job.target, prop, s.value)
        else
            if math.abs(1 - s.alpha) > 0.001 or math.abs(s.velocity) > 0.001 then
                settled = false
                pcall(assign, job.target, prop, lerpValue(s.from, s.goal, math.clamp(s.alpha, -0.6, 1.6)))
            else
                pcall(assign, job.target, prop, s.goal)
            end
        end
    end
    return settled
end
local function step(job, dt)
    if job.kind == "tween" then return stepTween(job, dt) end
    return stepSpring(job, dt)
end
onFrame = function(dt)
    dt = math.min(dt, 1 / 10) * Motor.Speed
    table.clear(Snapshot)
    for I = 1, #active do Snapshot[I] = active[I] end
    for I = 1, #Snapshot do
        local Job = Snapshot[I]
        if Job.alive then
            local ok, finished = pcall(step, Job, dt)
            if not ok or finished then
                release(Job)
                if ok then Job.handle:_fire() end
            end
        end
    end
    if #active == 0 and loop then
        loop:Disconnect()
        loop = nil
    end
end
local function runNative(handle, target, goals, from, duration, style, dir)
    local native, instant = {}, {}
    for prop, goal in pairs(goals) do
        local kind = typeof(goal)
        if kind == typeof(from[prop]) and NATIVE_TYPES[kind] then native[prop] = goal else instant[prop] = goal end
    end
    takeover(target, goals, nil)
    for prop, goal in pairs(instant) do pcall(assign, target, prop, goal) end
    local info = TweenInfo.new(duration / math.max(Motor.Speed, 0.05), style, dir)
    local map = byTarget[target]
    if not map then
        map = {}
        byTarget[target] = map
    end
    handle._jobs, handle._pending, handle._lost, handle._total = {}, 0, 0, 0
    for prop, goal in pairs(native) do
        local ok, tween = pcall(TweenService.Create, TweenService, target, info, { [prop] = goal })
        if ok and tween then
            local job = { kind = "native", target = target, props = { [prop] = goal }, handle = handle, tween = tween, alive = true }
            job.conn = tween.Completed:Connect(function(state)
                if not job.alive then return end
                release(job)
                handle:_part(state == Enum.PlaybackState.Completed)
            end)
            map[prop] = job
            handle._pending = handle._pending + (1)
            handle._total = handle._total + (1)
            table.insert(handle._jobs, job)
        else
            pcall(assign, target, prop, goal)
        end
    end
    if handle._total == 0 then handle:_fire() return handle end
    handle._onCancel = function()
        for _, job in ipairs(handle._jobs) do
            if job.alive then
                release(job)
                pcall(job.tween.Cancel, job.tween)
            end
        end
    end
    for _, job in ipairs(handle._jobs) do job.tween:Play() end
    return handle
end
function Motor.Tween(target, props, duration, easing, onComplete)
    local handle = Handle.new()
    if onComplete then handle:Then(onComplete) end
    if not target or not props then handle:_fire() return handle end
    duration = tonumber(duration) or 0.25
    if duration <= 0 then
        takeover(target, props, nil)
        for prop, goal in pairs(props) do pcall(assign, target, prop, goal) end
        handle:_fire()
        return handle
    end
    if Motor.Lite then
        takeover(target, props, nil)
        for prop, goal in pairs(props) do pcall(assign, target, prop, goal) end
        handle:_fire()
        return handle
    end
    local goals, from = copyGoals(target, props, true)
    if next(goals) == nil then handle:_fire() return handle end
    if Motor.Native and typeof(target) == "Instance" then
        local style, dir = nativeEasing(easing)
        if style then return runNative(handle, target, goals, from, duration, style, dir) end
    end
    local job = {
        kind = "tween", target = target, props = goals, from = from,
        duration = duration, easing = resolveEasing(easing), elapsed = 0, handle = handle,
    }
    handle._onCancel = function() release(job) end
    register(job)
    return handle
end
function Motor.Spring(target, props, stiffness, damping, onComplete)
    local handle = Handle.new()
    if onComplete then handle:Then(onComplete) end
    if not target or not props then handle:_fire() return handle end
    if Motor.Lite then
        takeover(target, props, nil)
        for prop, goal in pairs(props) do pcall(assign, target, prop, goal) end
        handle:_fire()
        return handle
    end
    local goals, from = copyGoals(target, props, true)
    if next(goals) == nil then handle:_fire() return handle end
    local state = {}
    for prop, goal in pairs(goals) do
        local start = from[prop]
        if type(start) == "number" and type(goal) == "number" then
            state[prop] = { mode = "value", value = start, velocity = 0, goal = goal }
        else
            state[prop] = { mode = "alpha", alpha = 0, velocity = 0, from = start, goal = goal }
        end
    end
    local job = {
        kind = "spring", target = target, props = goals, state = state,
        stiffness = tonumber(stiffness) or 170, damping = tonumber(damping) or 14, handle = handle,
    }
    handle._onCancel = function() release(job) end
    register(job)
    return handle
end
function Motor.Set(target, props)
    if not target or not props then return end
    takeover(target, props, nil)
    for prop, value in pairs(props) do pcall(assign, target, prop, value) end
end
local function finishJob(job)
    if not job.alive then return end
    for prop, goal in pairs(job.props) do pcall(assign, job.target, prop, goal) end
    release(job)
    if job.kind == "native" then
        pcall(job.tween.Cancel, job.tween)
        job.handle:_part(true)
    else
        job.handle:_fire()
    end
end
function Motor.Finish(root)
    if not root then return end
    local jobs = {}
    for target, map in pairs(byTarget) do
        local inside = target == root
        if not inside and typeof(target) == "Instance" and typeof(root) == "Instance" then
            local ok, result = pcall(target.IsDescendantOf, target, root)
            inside = ok and result == true
        end
        if inside then
            for _, job in pairs(map) do jobs[job] = true end
        end
    end
    for job in pairs(jobs) do finishJob(job) end
end
function Motor.CancelAll(target)
    local map = byTarget[target]
    if not map then return end
    local jobs = {}
    for _, job in pairs(map) do jobs[#jobs + 1] = job end
    for _, job in ipairs(jobs) do job.handle:Cancel() end
end
function Motor.IsTweening(target, prop)
    local map = byTarget[target]
    if not map then return false end
    if prop then return map[prop] ~= nil end
    return next(map) ~= nil
end
function Motor.Group()
    local handles = {}
    local group = {}
    local function track(hnd)
        if #handles >= 32 then
            for i = #handles, 1, -1 do
                if not handles[i]:IsPlaying() then table.remove(handles, i) end
            end
        end
        table.insert(handles, hnd)
        return hnd
    end
    function group:Play(target, props, duration, easing, onComplete)
        return track(Motor.Tween(target, props, duration, easing, onComplete))
    end
    function group:Spring(target, props, stiffness, damping, onComplete)
        return track(Motor.Spring(target, props, stiffness, damping, onComplete))
    end
    function group:Cancel()
        for _, hnd in ipairs(handles) do hnd:Cancel() end
        table.clear(handles)
    end
    return group
end
return Motor
