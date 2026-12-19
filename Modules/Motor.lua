return function(Dependencies)
    local RunService = game:GetService("RunService")
    local ServiceAvailable, TweenService = pcall(game.GetService, game, "TweenService")
    local motor = {}
    motor.Speed = 1
    motor.Lite = false
    motor.Native = ServiceAvailable and TweenService ~= nil
    motor.__index = motor
    local Easing = {}
    Easing.Linear = function(t) return t end
    local function Family(infn, outfn, InOutFn)
        return { In = infn, Out = outfn, InOut = InOutFn }
    end
    Easing.Quad = Family(
        function(t) return t * t end,
        function(t) return 1 - (1 - t) * (1 - t) end,
        function(t) return t < 0.5 and 2 * t * t or 1 - ((-2 * t + 2) ^ 2) / 2 end
    )
    Easing.Cubic = Family(
        function(t) return t ^ 3 end,
        function(t) return 1 - (1 - t) ^ 3 end,
        function(t) return t < 0.5 and 4 * t ^ 3 or 1 - ((-2 * t + 2) ^ 3) / 2 end
    )
    Easing.Quart = Family(
        function(t) return t ^ 4 end,
        function(t) return 1 - (1 - t) ^ 4 end,
        function(t) return t < 0.5 and 8 * t ^ 4 or 1 - ((-2 * t + 2) ^ 4) / 2 end
    )
    Easing.Quint = Family(
        function(t) return t ^ 5 end,
        function(t) return 1 - (1 - t) ^ 5 end,
        function(t) return t < 0.5 and 16 * t ^ 5 or 1 - ((-2 * t + 2) ^ 5) / 2 end
    )
    Easing.Sine = Family(
        function(t) return 1 - math.cos(t * math.pi / 2) end,
        function(t) return math.sin(t * math.pi / 2) end,
        function(t) return -(math.cos(math.pi * t) - 1) / 2 end
    )
    Easing.Expo = Family(
        function(t) return t == 0 and 0 or 2 ^ (10 * (t - 1)) end,
        function(t) return t == 1 and 1 or 1 - 2 ^ (-10 * t) end,
        function(t)
            if t == 0 then return 0 elseif t == 1 then return 1 end
            return t < 0.5 and (2 ^ (20 * t - 10)) / 2 or (2 - 2 ^ (-20 * t + 10)) / 2
        end
    )
    Easing.Back = Family(
        function(t) local c = 1.70158 return (c + 1) * t ^ 3 - c * t * t end,
        function(t) local c = 1.70158 return 1 + (c + 1) * (t - 1) ^ 3 + c * (t - 1) ^ 2 end,
        function(t)
            local c = 1.70158 * 1.525
            return t < 0.5 and ((2 * t) ^ 2 * ((c + 1) * 2 * t - c)) / 2 or (((2 * t - 2) ^ 2 * ((c + 1) * (2 * t - 2) + c)) + 2) / 2
        end
    )
    Easing.Elastic = Family(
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
            return t < 0.5 and -(2 ^ (20 * t - 10) * math.sin((20 * t - 10 - 0.1) * (2 * math.pi) / 0.4)) / 2 or (2 ^ (-20 * t + 10) * math.sin((20 * t - 10 - 0.1) * (2 * math.pi) / 0.4)) / 2 + 1
        end
    )
    Easing.Bounce = Family(
        function(t) return 1 - Easing.Bounce.Out(1 - t) end,
        function(t)
            local n, d = 7.5625, 2.75
            if t < 1 / d then return n * t * t
            elseif t < 2 / d then return n * (t - 1.5 / d) ^ 2 + 0.75
            elseif t < 2.5 / d then return n * (t - 2.25 / d) ^ 2 + 0.9375
            else return n * (t - 2.625 / d) ^ 2 + 0.984375 end
        end,
        function(t)
            return t < 0.5 and (1 - Easing.Bounce.Out(1 - 2 * t)) / 2 or (1 + Easing.Bounce.Out(2 * t - 1)) / 2
        end
    )
    motor.Easing = Easing
    local function ResolveEasing(e)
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
    local function NativeEasing(e)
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
    local function LerpValue(a, b, t)
        local kind = typeof(a)
        if kind == "number" and typeof(b) == "number" then
            return a + (b - a) * t
        end
        if LERPABLE[kind] and typeof(b) == kind then
            local NoException, value = pcall(a.Lerp, a, b, t)
            if NoException then return value end
        end
        return b
    end
    local function Assign(Target, prop, value) Target[prop] = value end
    local function read(Target, prop) return Target[prop] end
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
        local Callbacks = self._callbacks
        self._callbacks = {}
        for _,f in ipairs(Callbacks) do task.spawn(f) end
    end
    function Handle:_part(Completed1)
        self._pending = self._pending - (1)
        if not Completed1 then self._lost = self._lost + (1) end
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
    local Active = {}
    local ByTarget = setmetatable({}, { __mode = "k" })
    local function Release(job)
        job.alive = false
        if job.kind == "native" then
            if job.conn then job.conn:Disconnect() end
        else
            for i = #Active, 1, -1 do
                if Active[i] == job then
                    table.remove(Active, i)
                    break
                end
            end
        end
        local map = ByTarget[job.target]
        if map then
            for p in pairs(job.props) do
                if map[p] == job then map[p] = nil end
            end
        end
    end
    local function Takeover(Target, props, owner)
        local map = ByTarget[Target]
        if not map then return end
        for p in pairs(props) do
            local old = map[p]
            if old and old ~= owner then
                map[p] = nil
                if old.kind == "native" then
                    Release(old)
                    pcall(old.tween.Cancel, old.tween)
                    old.handle:_part(false)
                else
                    old.props[p] = nil
                    if old.from then old.from[p] = nil end
                    if old.state then old.state[p] = nil end
                    if next(old.props) == nil then old.handle:Cancel() end
                end
            end
        end
    end
    local loop
    local OnFrame
    local function Register(job)
        Takeover(job.target, job.props, job)
        job.alive = true
        table.insert(Active, job)
        if not loop then loop = RunService.RenderStepped:Connect(function(dt) OnFrame(dt) end) end
        local map = ByTarget[job.target]
        if not map then
            map = {}
            ByTarget[job.target] = map
        end
        for p in pairs(job.props) do map[p] = job end
    end
    local function CopyGoals(Target, props, ReadStart)
        local goals, start = {}, {}
        for p,g in pairs(props) do
            local NoException, value = pcall(read, Target, p)
            if NoException then
                goals[p] = g
                if ReadStart then start[p] = value end
            end
        end
        return goals, start
    end
    local function StepTween(job, dt)
        job.elapsed = job.elapsed + (dt)
        local t = math.clamp(job.elapsed / job.duration, 0, 1)
        local e = job.easing(t)
        local Target = job.target
        for p,g in pairs(job.props) do
            pcall(Assign, Target, p, t >= 1 and g or LerpValue(job.from[p], g, e))
        end
        return t >= 1
    end
    local function StepSpring(job, dt)
        local steps = math.max(1, math.ceil(dt / (1 / 240)))
        local h = dt / steps
        for _ = 1, steps do
            for _,s in pairs(job.state) do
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
        local Settled = true
        for p,s in pairs(job.state) do
            if s.mode == "value" then
                if math.abs(s.goal - s.value) > 0.001 or math.abs(s.velocity) > 0.001 then
                    Settled = false
                else
                    s.value, s.velocity = s.goal, 0
                end
                pcall(Assign, job.target, p, s.value)
            else
                if math.abs(1 - s.alpha) > 0.001 or math.abs(s.velocity) > 0.001 then
                    Settled = false
                    pcall(Assign, job.target, p, LerpValue(s.from, s.goal, math.clamp(s.alpha, -0.6, 1.6)))
                else
                    pcall(Assign, job.target, p, s.goal)
                end
            end
        end
        return Settled
    end
    local function step(job, dt)
        if job.kind == "tween" then return StepTween(job, dt) end
        return StepSpring(job, dt)
    end
    OnFrame = function(dt)
        dt = math.min(dt, 1 / 10) * motor.Speed
        local Snapshot = table.clone(Active)
        for _,j in ipairs(Snapshot) do
            if j.alive then
                local NoException, Finished = pcall(step, j, dt)
                if not NoException or Finished then
                    Release(j)
                    if NoException then j.handle:_fire() end
                end
            end
        end
        if #Active == 0 and loop then
            loop:Disconnect()
            loop = nil
        end
    end
    local decor = {
        BackgroundColor3 = true, BackgroundTransparency = true, TextColor3 = true, TextTransparency = true,
        ImageColor3 = true, ImageTransparency = true, Color = true, Transparency = true, BorderColor3 = true,
        GroupTransparency = true, ScrollBarImageColor3 = true, ScrollBarImageTransparency = true,
        PlaceholderColor3 = true,
    }
    local function DecorOnly(props)
        for p in pairs(props) do
            if not decor[p] then return false end
        end
        return true
    end
    local function RunNative(Handle1, Target, goals, from, Duration, style, dir)
        local Native1, Instant = {}, {}
        for p,g in pairs(goals) do
            local kind = typeof(g)
            if kind == typeof(from[p]) and NATIVE_TYPES[kind] then Native1[p] = g else Instant[p] = g end
        end
        Takeover(Target, goals, nil)
        for p,g in pairs(Instant) do pcall(Assign, Target, p, g) end
        local info = TweenInfo.new(Duration / math.max(motor.Speed, 0.05), style, dir)
        local map = ByTarget[Target]
        if not map then
            map = {}
            ByTarget[Target] = map
        end
        Handle1._jobs, Handle1._pending, Handle1._lost, Handle1._total = {}, 0, 0, 0
        for p,g in pairs(Native1) do
            local NoException, tween = pcall(TweenService.Create, TweenService, Target, info, { [p] = g })
            if NoException and tween then
                local job = { kind = "native", Target = Target, props = { [p] = g }, Handle = Handle1, tween = tween, alive = true }
                job.conn = tween.Completed:Connect(function(state)
                    if not job.alive then return end
                    Release(job)
                    Handle1:_part(state == Enum.PlaybackState.Completed)
                end)
                map[p] = job
                Handle1._pending = Handle1._pending + (1)
                Handle1._total = Handle1._total + (1)
                table.insert(Handle1._jobs, job)
            else
                pcall(Assign, Target, p, g)
            end
        end
        if Handle1._total == 0 then Handle1:_fire() return Handle1 end
        Handle1._onCancel = function()
            for _,j in ipairs(Handle1._jobs) do
                if j.alive then
                    Release(j)
                    pcall(j.tween.Cancel, j.tween)
                end
            end
        end
        for _,j in ipairs(Handle1._jobs) do j.tween:Play() end
        return Handle1
    end
    function motor.Tween(Target, props, Duration, Easing1, OnComplete)
        local Handle1 = Handle.new()
        if OnComplete then Handle1:Then(OnComplete) end
        if not Target or not props then Handle1:_fire() return Handle1 end
        Duration = tonumber(Duration) or 0.25
        if Duration <= 0 then
            Takeover(Target, props, nil)
            for p,g in pairs(props) do pcall(Assign, Target, p, g) end
            Handle1:_fire()
            return Handle1
        end
        if motor.Lite and Duration <= 0.35 and typeof(Target) == "Instance" and DecorOnly(props) then
            Takeover(Target, props, nil)
            for p,g in pairs(props) do pcall(Assign, Target, p, g) end
            Handle1:_fire()
            return Handle1
        end
        local goals, from = CopyGoals(Target, props, true)
        if next(goals) == nil then Handle1:_fire() return Handle1 end
        if motor.Native and typeof(Target) == "Instance" then
            local style, dir = NativeEasing(Easing1)
            if style then return RunNative(Handle1, Target, goals, from, Duration, style, dir) end
        end
        local job = {
            kind = "tween", Target = Target, props = goals, from = from,
            Duration = Duration, Easing = ResolveEasing(Easing1), elapsed = 0, Handle = Handle1,
        }
        Handle1._onCancel = function() Release(job) end
        Register(job)
        return Handle1
    end
    function motor.Spring(Target, props, Stiffness, Damping, OnComplete)
        local Handle1 = Handle.new()
        if OnComplete then Handle1:Then(OnComplete) end
        if not Target or not props then Handle1:_fire() return Handle1 end
        local goals, from = CopyGoals(Target, props, true)
        if next(goals) == nil then Handle1:_fire() return Handle1 end
        local state = {}
        for p,g in pairs(goals) do
            local start = from[p]
            if type(start) == "number" and type(g) == "number" then
                state[p] = { mode = "value", value = start, velocity = 0, goal = g }
            else
                state[p] = { mode = "alpha", alpha = 0, velocity = 0, from = start, goal = g }
            end
        end
        local job = {
            kind = "spring", Target = Target, props = goals, state = state,
            Stiffness = tonumber(Stiffness) or 170, Damping = tonumber(Damping) or 14, Handle = Handle1,
        }
        Handle1._onCancel = function() Release(job) end
        Register(job)
        return Handle1
    end
    function motor.Set(Target, props)
        if not Target or not props then return end
        Takeover(Target, props, nil)
        for p,v in pairs(props) do pcall(Assign, Target, p, v) end
    end
    local function FinishJob(job)
        if not job.alive then return end
        for p,g in pairs(job.props) do pcall(Assign, job.target, p, g) end
        Release(job)
        if job.kind == "native" then
            pcall(job.tween.Cancel, job.tween)
            job.handle:_part(true)
        else
            job.handle:_fire()
        end
    end
    function motor.Finish(root)
        if not root then return end
        local jobs = {}
        for t,m in pairs(ByTarget) do
            local Inside = t == root
            if not Inside and typeof(t) == "Instance" and typeof(root) == "Instance" then
                local NoException, Result = pcall(t.IsDescendantOf, t, root)
                Inside = NoException and Result == true
            end
            if Inside then
                for _,j in pairs(m) do jobs[j] = true end
            end
        end
        for j in pairs(jobs) do FinishJob(j) end
    end
    function motor.CancelAll(Target)
        local map = ByTarget[Target]
        if not map then return end
        local jobs = {}
        for _,j in pairs(map) do jobs[#jobs + 1] = j end
        for _,j in ipairs(jobs) do j.handle:Cancel() end
    end
    function motor.IsTweening(Target, prop)
        local map = ByTarget[Target]
        if not map then return false end
        if prop then return map[prop] ~= nil end
        return next(map) ~= nil
    end
    function motor.Group()
        local Handles = {}
        local group = {}
        local function track(hnd)
            if #Handles >= 32 then
                for i = #Handles, 1, -1 do
                    if not Handles[i]:IsPlaying() then table.remove(Handles, i) end
                end
            end
            table.insert(Handles, hnd)
            return hnd
        end
        function group:Play(Target, props, Duration, Easing1, OnComplete)
            return track(motor.Tween(Target, props, Duration, Easing1, OnComplete))
        end
        function group:Spring(Target, props, Stiffness, Damping, OnComplete)
            return track(motor.Spring(Target, props, Stiffness, Damping, OnComplete))
        end
        function group:Cancel()
            for _,h in ipairs(Handles) do h:Cancel() end
            table.clear(Handles)
        end
        return group
    end
    return motor
end
