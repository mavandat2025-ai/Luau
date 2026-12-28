--[[ ĐẠT ROBLOX - Blox Fruits (Luau, chạy bằng executor)
     Các giá trị trong CFG.Game phụ thuộc phiên bản game và CHƯA được xác minh. ]]

local CFG = {
    TikTok = "https://www.tiktok.com/@dat.47d?_r=1&_t=ZS-9CbbCS62b0m",
    File = "DatRoblox.json",
    LoadSeconds = 15,
    Hover = 3.57,        -- 1 m ≈ 3.57 stud, tính từ đỉnh đầu quái tới chân nhân vật
    FeetOffset = 3,
    TravelSpeed = 250,
    BringRadius = 250,
    AuraRadius = 60,
    RaidRadius = 1500,
    AttackDelay = 0.15,
    KillBelow = 0.35,    -- "diệt nhanh" khi máu dưới 35%
    Game = { -- CHƯA XÁC MINH: kiểm tra bằng Dex / nút "Học nhiệm vụ"
        RemoteFolder = "Remotes",
        Remote = "CommF_",
        EnemyFolder = "Enemies",
        QuestGui = { "Main", "Quest" },
        BossPatterns = { "boss" },
        ChestPatterns = { "chest" },
        GiftPatterns = { "gift", "present" },
        FruitPatterns = { "fruit" },
    },
}

-- 50 key đầu: 24 giờ. 50 key sau: vĩnh viễn. Chỉ lưu mã băm.
local KEY_HASHES = {
    "534258490:1480163194", "1461573471:1092577897", "652262792:1438173907", "97245759:751298764",
    "1652426424:160083626", "1032324722:1387530907", "1655313976:199838813", "1765118356:2126451588",
    "902315724:267749863", "1137218605:1640073839", "298851643:1050401975", "253164337:1879851785",
    "1159425870:336193252", "729982787:88857184", "802466553:544267004", "550595107:897235972",
    "1356168891:225535166", "94846255:1916896183", "1392378300:281479538", "1969859183:102506462",
    "1311573009:2107478784", "1003690508:742296412", "427485392:2099387256", "256367529:1435044267",
    "839173169:228307492", "370473980:1729212751", "1236941553:290656860", "70684143:1528206040",
    "648381087:316629968", "2000426430:1690627677", "1327763926:1622021869", "959736043:1253098345",
    "1462619525:2059209546", "1340736380:1000598507", "1821529977:662015599", "1993796058:1771829430",
    "703730910:1097871362", "1428488002:1208694799", "821711026:649388330", "242061271:1363655799",
    "168803186:215603871", "511354600:774954580", "710055511:1319311698", "1636861257:1897645052",
    "1084002905:744694190", "774570107:1913983234", "925036337:57320664", "447037961:726703270",
    "1219567987:914083132", "848071269:997478453", "124151911:1492474638", "1434479721:155851946",
    "1608513948:1768589343", "2126689575:966918028", "1156718273:1267711790", "2112909186:1515924917",
    "994604593:1104742741", "735289563:530316507", "134852750:809123433", "710762647:1882165188",
    "330678154:1101159291", "32282050:667230514", "1348434257:309885673", "106050392:1875357633",
    "721457914:642467474", "1365128146:2138540263", "2081271088:1039654147", "1211221292:1792790565",
    "1696649699:1242010562", "494726723:1800024257", "1138333341:139049353", "725716577:538752383",
    "529218828:1204396430", "1400697268:1949826854", "1443473849:640230101", "627199915:2050945423",
    "792012051:212875513", "131081131:1818631085", "1151961352:2107631595", "1795371435:487848519",
    "1817636494:1811917232", "248506127:97565164", "1564066807:767169103", "1584623768:87706268",
    "152682368:581382241", "1881230523:512189530", "976324803:940073529", "1261046432:398381735",
    "367135389:45187074", "410366311:1632150157", "521456681:2044206260", "263555136:509460961",
    "1887882205:588708238", "418078654:532568426", "1304215410:476346513", "717532207:557612373",
    "1094815008:517989680", "2069734862:225273732", "2029125793:492894987", "1055234984:1686105633",
}

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local VirtualUser = game:GetService("VirtualUser")
local LP = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.DatRobloxStop then env.DatRobloxStop() end

local alive, conns, instances = true, {}, {}
local function bind(signal, fn)
    local c = signal:Connect(fn)
    table.insert(conns, c)
    return c
end

---------------------------------------------------------------- Lưu trữ
local Save = { activations = {}, quests = {}, bosses = {}, key = nil, remotes = {} }
if isfile and readfile and isfile(CFG.File) then
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(CFG.File)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do Save[k] = v end
    end
end
local function persist()
    if writefile then
        pcall(function() writefile(CFG.File, HttpService:JSONEncode(Save)) end)
    end
end

---------------------------------------------------------------- Key
local function hashKey(s)
    local a, b = 7, 11
    for i = 1, #s do
        local c = string.byte(s, i)
        a = (a * 131 + c) % 2147483647
        b = (b * 137 + c) % 2147483629
    end
    return tostring(a) .. ":" .. tostring(b)
end

-- trả về ok, thời điểm hết hạn (nil = vĩnh viễn), thông báo
local function checkKey(key)
    key = string.upper((string.gsub(key or "", "%s", "")))
    local h = hashKey(key)
    for i, v in ipairs(KEY_HASHES) do
        if v == h then
            if i > 50 then return true, nil, "Key vĩnh viễn" end
            local started = Save.activations[h]
            if not started then
                started = os.time()
                Save.activations[h] = started
            end
            local expire = started + 86400
            if os.time() >= expire then
                persist()
                return false, expire, "Key đã hết hạn 24h"
            end
            return true, expire, "Key 24h"
        end
    end
    return false, nil, "Key không đúng"
end

---------------------------------------------------------------- Game
local State = {
    mode = nil,          -- level / aura / boss / chest / gift / raid
    bring = true, instakill = false,
    espPlayer = false, espFruit = false,
    speedOn = false, speed = 80,
    jumpOn = false, jump = 150,
    weapon = "Melee",
}
local goal = nil
local statusText = "Đang chờ"

local function char() return LP.Character end
local function root()
    local c = char()
    return c and c:FindFirstChild("HumanoidRootPart")
end
local function hum()
    local c = char()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function matches(name, patterns)
    local n = string.lower(name)
    for _, p in ipairs(patterns) do
        if string.find(n, string.lower(p), 1, true) then return true end
    end
    return false
end

local function getRemote()
    local f = ReplicatedStorage:FindFirstChild(CFG.Game.RemoteFolder)
    return f and f:FindFirstChild(CFG.Game.Remote)
end
local function invoke(args)
    local r = getRemote()
    if not r then statusText = "Không thấy remote: sửa CFG.Game"; return false end
    return pcall(function() return r:InvokeServer(unpack(args)) end)
end

local function enemyList(filter, radius)
    local out, me = {}, root()
    local folder = workspace:FindFirstChild(CFG.Game.EnemyFolder)
    if not (me and folder) then return out end
    for _, m in ipairs(folder:GetChildren()) do
        local h = m:FindFirstChildOfClass("Humanoid")
        local r = m:FindFirstChild("HumanoidRootPart")
        if h and r and h.Health > 0 and (not filter or filter(m)) then
            local d = (r.Position - me.Position).Magnitude
            if not radius or d <= radius then
                table.insert(out, { model = m, hum = h, root = r, dist = d })
            end
        end
    end
    table.sort(out, function(a, b) return a.dist < b.dist end)
    return out
end

local function equip()
    local c, h = char(), hum()
    if not (c and h) then return nil end
    local held = c:FindFirstChildOfClass("Tool")
    if held and held.ToolTip == State.weapon then return held end
    for _, t in ipairs(LP.Backpack:GetChildren()) do
        if t:IsA("Tool") and t.ToolTip == State.weapon then
            h:EquipTool(t)
            return t
        end
    end
    statusText = "Không thấy vũ khí loại " .. State.weapon
    return held
end

local lastAttack = 0
local function attack()
    if os.clock() - lastAttack < CFG.AttackDelay then return end
    lastAttack = os.clock()
    local tool = equip()
    if tool then
        tool:Activate()
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:Button1Down(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
            VirtualUser:Button1Up(Vector2.new(0, 0), workspace.CurrentCamera.CFrame)
        end)
    end
end

local function hoverAbove(e)
    local head = e.model:FindFirstChild("Head") or e.root
    local top = head.Position.Y + head.Size.Y / 2
    local pos = Vector3.new(e.root.Position.X, top + CFG.Hover + CFG.FeetOffset, e.root.Position.Z)
    goal = CFrame.new(pos)
end

local function fight(list)
    local target = list[1]
    hoverAbove(target)
    local me = root()
    if not me or (me.Position - goal.Position).Magnitude > 12 then return end
    for i, e in ipairs(list) do
        if State.bring and i > 1 and e.model.Name == target.model.Name
            and (e.root.Position - target.root.Position).Magnitude <= CFG.BringRadius then
            e.root.CFrame = target.root.CFrame
            e.root.CanCollide = false
            e.hum.WalkSpeed = 0
        end
        -- Chỉ có tác dụng nếu client giữ quyền sở hữu mạng của quái
        if State.instakill and e.dist < CFG.AuraRadius and e.hum.Health < e.hum.MaxHealth * CFG.KillBelow then
            e.hum.Health = 0
        end
    end
    attack()
end

---------------------------------------------------------------- Nhiệm vụ
local function myLevel()
    local d = LP:FindFirstChild("Data")
    local l = d and d:FindFirstChild("Level")
    return l and l.Value or nil
end

local function bestQuest()
    local lv, best = myLevel(), nil
    if not lv then return nil end
    for _, q in ipairs(Save.quests) do
        if q.level <= lv and (not best or q.level > best.level) then best = q end
    end
    return best
end

local function questActive()
    local g = LP:FindFirstChild("PlayerGui")
    for _, n in ipairs(CFG.Game.QuestGui) do
        g = g and g:FindFirstChild(n)
    end
    if g then return g.Visible end
    return nil
end

local lastQuest = 0
local function stepLevel()
    local q = bestQuest()
    if not q then
        statusText = myLevel() and "Chưa có nhiệm vụ: bấm 'Học nhiệm vụ'" or "Không đọc được Level"
        return
    end
    local active = questActive()
    if active == false or (active == nil and os.clock() - lastQuest > 30) then
        local npc = CFrame.new(q.x, q.y, q.z)
        goal = npc
        local me = root()
        if me and (me.Position - npc.Position).Magnitude < 10 and os.clock() - lastQuest > 2 then
            lastQuest = os.clock()
            invoke(q.args)
        end
        statusText = "Đi nhận nhiệm vụ " .. tostring(q.args[2])
        return
    end
    if not q.enemy then statusText = "Đứng gần quái của nhiệm vụ rồi bấm 'Gán quái'"; return end
    local list = enemyList(function(m) return m.Name == q.enemy end)
    if #list > 0 then
        statusText = "Đang farm " .. q.enemy
        fight(list)
    else
        statusText = "Chờ quái hồi sinh"
        if q.ex then goal = CFrame.new(q.ex, q.ey + 10, q.ez) end
    end
end

-- Ghi lại lệnh gọi remote khi bạn tự thao tác bằng tay
local recording = nil -- "quest" / "raid" / "gift"
local function onRemote(args)
    local kind = recording
    if not kind then return end
    if kind == "quest" then
        if args[1] ~= "StartQuest" then return end
        local me, lv = root(), myLevel()
        if not (me and lv) then return end
        local p = me.Position
        for i = #Save.quests, 1, -1 do
            local a = Save.quests[i].args
            if a[2] == args[2] and a[3] == args[3] then table.remove(Save.quests, i) end
        end
        table.insert(Save.quests, { args = args, level = lv, x = p.X, y = p.Y, z = p.Z })
        statusText = "Đã học " .. tostring(args[2]) .. " (cấp " .. lv .. ")"
    else
        Save.remotes[kind] = args
        statusText = "Đã ghi lệnh " .. kind
    end
    recording = nil
    persist()
end

if hookmetamethod and getnamecallmethod and not env.DatRobloxHooked then
    env.DatRobloxHooked = true
    local old
    old = hookmetamethod(game, "__namecall", function(self, ...)
        local cb = env.DatRobloxOnRemote
        if cb and getnamecallmethod() == "InvokeServer" and not (checkcaller and checkcaller())
            and typeof(self) == "Instance" and self.Name == CFG.Game.Remote then
            local args = { ... }
            task.defer(cb, args)
        end
        return old(self, ...)
    end)
end
env.DatRobloxOnRemote = onRemote

local function assignEnemy()
    local q, list = bestQuest(), enemyList()
    if q and list[1] then
        q.enemy = list[1].model.Name
        local p = list[1].root.Position
        q.ex, q.ey, q.ez = p.X, p.Y, p.Z
        persist()
        statusText = "Đã gán quái: " .. q.enemy
    else
        statusText = "Cần học nhiệm vụ và đứng gần quái"
    end
end

---------------------------------------------------------------- Rương, quà
local cache, cacheAt, visited = {}, {}, setmetatable({}, { __mode = "k" })
local function partOf(o)
    if o:IsA("BasePart") then return o end
    if o:IsA("Model") then return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart", true) end
    if o:IsA("Tool") then return o:FindFirstChild("Handle") end
    return nil
end

local function scan(name, patterns)
    if cacheAt[name] and os.clock() - cacheAt[name] < 5 then return cache[name] end
    local out = {}
    for _, o in ipairs(workspace:GetDescendants()) do
        if (o:IsA("Model") or o:IsA("BasePart") or o:IsA("Tool")) and matches(o.Name, patterns)
            and not (o.Parent and matches(o.Parent.Name, patterns))
            and not Players:GetPlayerFromCharacter(o.Parent) and partOf(o) then
            table.insert(out, o)
        end
    end
    cache[name], cacheAt[name] = out, os.clock()
    return out
end

local function ownedByOther(o)
    local owner = o:GetAttribute("Owner")
    local v = o:FindFirstChild("Owner")
    if not owner and v and v:IsA("ValueBase") then owner = v.Value end
    if not owner then return false end
    return not (owner == LP or owner == LP.Name or owner == LP.UserId)
end

local arrivedAt = 0
local current = nil
local function collect(kind, patterns)
    local me = root()
    if not me then return end
    if not (current and current.obj.Parent and current.kind == kind) then
        current = nil
        local best
        for _, o in ipairs(scan(kind, patterns)) do
            local p = o.Parent and partOf(o)
            if p and p.Transparency < 1 and not ownedByOther(o) and (visited[o] or 0) < os.clock() then
                local d = (p.Position - me.Position).Magnitude
                if not best or d < best then best, current = d, { obj = o, kind = kind } end
            end
        end
        arrivedAt = 0
    end
    if not current then statusText = "Không tìm thấy " .. kind; return end
    local part = partOf(current.obj)
    if not part then current = nil; return end
    goal = part.CFrame
    statusText = "Đang lấy " .. current.obj.Name
    if (me.Position - part.Position).Magnitude > 8 then return end
    if arrivedAt == 0 then arrivedAt = os.clock() end
    if firetouchinterest then
        firetouchinterest(me, part, 0)
        firetouchinterest(me, part, 1)
    end
    if fireproximityprompt then
        for _, d in ipairs(current.obj:GetDescendants()) do
            if d:IsA("ProximityPrompt") then fireproximityprompt(d) end
        end
    end
    if kind == "quà" then attack() end
    if os.clock() - arrivedAt > 4 then
        visited[current.obj] = os.clock() + 30
        current = nil
    end
end

---------------------------------------------------------------- Vòng lặp chính
local lastRemote = {}
local function replay(kind, every)
    local a = Save.remotes[kind]
    if a and os.clock() - (lastRemote[kind] or 0) > every then
        lastRemote[kind] = os.clock()
        task.spawn(invoke, a)
    end
end

local function step()
    local m = State.mode
    if not m then goal = nil; return end
    if m == "level" then
        stepLevel()
    elseif m == "chest" then
        collect("rương", CFG.Game.ChestPatterns)
    elseif m == "gift" then
        replay("gift", 60)
        collect("quà", CFG.Game.GiftPatterns)
    else
        local filter, radius
        if m == "aura" then radius = CFG.AuraRadius * 5 end
        if m == "raid" then radius = CFG.RaidRadius; replay("raid", 60) end
        if m == "boss" then
            filter = function(e)
                local h = e:FindFirstChildOfClass("Humanoid")
                return Save.bosses[e.Name] or matches(e.Name, CFG.Game.BossPatterns)
                    or (h and matches(h.DisplayName, CFG.Game.BossPatterns))
            end
        end
        local list = enemyList(filter, radius)
        if #list > 0 then
            statusText = "Đang đánh " .. list[1].model.Name
            fight(list)
        else
            goal = nil
            statusText = "Không có mục tiêu"
        end
    end
end

local function setMode(m)
    State.mode = m
    goal, current = nil, nil
    statusText = m and ("Bật " .. m) or "Đang chờ"
end

local wasMoving, saved = false, {}
bind(RunService.Stepped, function()
    if goal and char() then
        for _, p in ipairs(char():GetDescendants()) do
            if p:IsA("BasePart") and p.CanCollide then
                saved[p] = true
                p.CanCollide = false
            end
        end
    end
end)

bind(RunService.Heartbeat, function(dt)
    local me, h = root(), hum()
    if not (me and h) then return end
    if State.speedOn then h.WalkSpeed = State.speed end
    if State.jumpOn then h.UseJumpPower = true; h.JumpPower = State.jump end
    if goal then
        local delta = goal.Position - me.Position
        local stepLen = CFG.TravelSpeed * dt
        if delta.Magnitude <= stepLen then
            me.CFrame = goal
        else
            me.CFrame = CFrame.new(me.Position + delta.Unit * stepLen)
        end
        me.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        wasMoving = true
    elseif wasMoving then
        wasMoving = false
        for p in pairs(saved) do if p.Parent then p.CanCollide = true end end
        saved = {}
    end
end)

---------------------------------------------------------------- ESP
local espItems = {}
local function setEsp(obj, part, text, color)
    local e = espItems[obj]
    if not e then
        local hl = Instance.new("Highlight")
        hl.Adornee, hl.FillColor, hl.FillTransparency = obj, color, 0.6
        hl.Parent = obj
        local bb = Instance.new("BillboardGui")
        bb.Adornee, bb.AlwaysOnTop = part, true
        bb.Size, bb.StudsOffset = UDim2.fromOffset(200, 30), Vector3.new(0, 3, 0)
        local t = Instance.new("TextLabel", bb)
        t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
        t.TextColor3, t.TextStrokeTransparency, t.TextSize = color, 0, 13
        t.Font = Enum.Font.GothamBold
        bb.Parent = obj
        e = { hl = hl, bb = bb, label = t }
        espItems[obj] = e
    end
    e.label.Text = text
    e.seen = true
end

local function updateEsp()
    for _, e in pairs(espItems) do e.seen = false end
    local me = root()
    local function dist(p) return me and math.floor((p.Position - me.Position).Magnitude * 0.28) or 0 end
    if State.espPlayer then
        for _, pl in ipairs(Players:GetPlayers()) do
            local c = pl ~= LP and pl.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if r and h then
                setEsp(c, r, string.format("%s | %d HP | %dm", pl.Name, h.Health, dist(r)), Color3.fromRGB(255, 80, 80))
            end
        end
    end
    if State.espFruit then
        for _, o in ipairs(scan("fruit", CFG.Game.FruitPatterns)) do
            local p = o.Parent and partOf(o)
            if p then setEsp(o, p, o.Name .. " | " .. dist(p) .. "m", Color3.fromRGB(80, 255, 120)) end
        end
    end
    for obj, e in pairs(espItems) do
        if not e.seen or not obj.Parent then
            e.hl:Destroy()
            e.bb:Destroy()
            espItems[obj] = nil
        end
    end
end

---------------------------------------------------------------- Server hop
local function serverHop()
    statusText = "Đang tìm server..."
    local cursor = ""
    for _ = 1, 5 do
        local url = "https://games.roblox.com/v1/games/" .. game.PlaceId
            .. "/servers/Public?sortOrder=Asc&limit=100" .. (cursor ~= "" and "&cursor=" .. cursor or "")
        local ok, data = pcall(function() return HttpService:JSONDecode(game:HttpGet(url)) end)
        if not ok or type(data) ~= "table" or not data.data then break end
        for _, s in ipairs(data.data) do
            if s.id ~= game.JobId and s.playing < s.maxPlayers then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LP)
                return
            end
        end
        cursor = data.nextPageCursor or ""
        if cursor == "" then break end
    end
    statusText = "Không đổi được server, thử lại sau"
end

---------------------------------------------------------------- Giao diện
local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end

local gui = make("ScreenGui", { Name = "DatRoblox", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 999999 })
local ok = pcall(function() gui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
if not ok then gui.Parent = LP:WaitForChild("PlayerGui") end
table.insert(instances, gui)

local strokes = {}
local function corner(o) make("UICorner", { CornerRadius = UDim.new(0, 10) }, o) end
local function rainbow(o)
    local s = make("UIStroke", { Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(1, 1, 1) }, o)
    local keys = {}
    for i = 0, 6 do table.insert(keys, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i % 6) / 6, 1, 1))) end
    table.insert(strokes, make("UIGradient", { Color = ColorSequence.new(keys) }, s))
end

local function label(parent, text, y, h, size)
    return make("TextLabel", { Text = text, Position = UDim2.new(0, 10, 0, y), Size = UDim2.new(1, -20, 0, h),
        BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), TextSize = size or 14,
        Font = Enum.Font.GothamBold, TextWrapped = true }, parent)
end
local function button(parent, text, fn)
    local b = make("TextButton", { Text = text, Size = UDim2.new(1, -8, 0, 32), BackgroundColor3 = Color3.fromRGB(40, 40, 55),
        TextColor3 = Color3.new(1, 1, 1), TextSize = 13, Font = Enum.Font.GothamBold }, parent)
    corner(b)
    bind(b.Activated, function() fn(b) end)
    return b
end

local function draggable(handle, frame)
    local dragging, start, origin, moved = false, nil, nil, 0
    bind(handle.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging, start, origin, moved = true, i.Position, frame.Position, 0
        end
    end)
    bind(UIS.InputChanged, function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - start
            moved = math.max(moved, d.Magnitude)
            frame.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
        end
    end)
    bind(UIS.InputEnded, function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    return function() return moved end
end

local function window(w, h)
    local f = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(w, h), BackgroundColor3 = Color3.fromRGB(18, 18, 26), Visible = false, Active = true }, gui)
    corner(f)
    rainbow(f)
    return f
end

-- Màn hình tải: che kín toàn bộ trong 15 giây
local loading = make("TextButton", { Text = "", AutoButtonColor = false, Modal = true,
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 100 }, gui)
local barBack = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55),
    Size = UDim2.new(0.6, 0, 0, 16), BackgroundColor3 = Color3.fromRGB(35, 35, 35), ZIndex = 101 }, loading)
local bar = make("Frame", { Size = UDim2.fromScale(0.01, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 102 }, barBack)
local pct = make("TextLabel", { Text = "1%", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48),
    Size = UDim2.fromOffset(200, 30), BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1),
    TextSize = 22, Font = Enum.Font.GothamBold, ZIndex = 101 }, loading)

-- Màn hình key
local keyWin = window(360, 230)
label(keyWin, "ĐẠT ROBLOX", 12, 30, 24)
local keyBox = make("TextBox", { Text = "", PlaceholderText = "Key: FREE-XXXXXXXX", ClearTextOnFocus = false,
    Position = UDim2.fromOffset(30, 56), Size = UDim2.new(1, -60, 0, 38), BackgroundColor3 = Color3.fromRGB(35, 35, 48),
    TextColor3 = Color3.new(1, 1, 1), TextSize = 16, Font = Enum.Font.Code }, keyWin)
corner(keyBox)
local msg = label(keyWin, "", 168, 20, 13)
local ok1 = button(keyWin, "XÁC NHẬN KEY", function() end)
ok1.Position, ok1.Size = UDim2.fromOffset(30, 104), UDim2.new(1, -60, 0, 34)
local tk = button(keyWin, "THEO DÕI TIKTOK ĐỂ LẤY KEY", function()
    if setclipboard then
        setclipboard(CFG.TikTok)
        msg.Text = "Đã sao chép link, dán vào trình duyệt"
    else
        keyBox.Text = CFG.TikTok
        msg.Text = "Hãy sao chép link trong ô phía trên"
    end
end)
tk.Position, tk.Size = UDim2.fromOffset(30, 190), UDim2.new(1, -60, 0, 30)
draggable(keyWin, keyWin)

-- Menu chính
local main = window(360, 400)
local scale = make("UIScale", { Scale = 1 }, main)
local title = label(main, "ĐẠT ROBLOX", 4, 30, 20)
title.Active = true
draggable(title, main)
local status = label(main, "", 36, 30, 12)
local list = make("ScrollingFrame", { Position = UDim2.fromOffset(10, 70), Size = UDim2.new(1, -20, 1, -80),
    BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollBarThickness = 4 }, main)
make("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local order = 0
local function item(o) order = order + 1; o.LayoutOrder = order; return o end
local function header(t)
    item(make("TextLabel", { Text = "— " .. t .. " —", Size = UDim2.new(1, -8, 0, 24), BackgroundTransparency = 1,
        TextColor3 = Color3.fromRGB(255, 200, 80), TextSize = 14, Font = Enum.Font.GothamBold }, list))
end
local function action(t, fn) return item(button(list, t, fn)) end

local refreshers = {}
local function toggle(t, get, set)
    local b = action(t, function() set(not get()) end)
    table.insert(refreshers, function()
        local on = get()
        b.Text = t .. (on and ": BẬT" or ": TẮT")
        b.BackgroundColor3 = on and Color3.fromRGB(30, 120, 70) or Color3.fromRGB(40, 40, 55)
    end)
end
local function field(k) return function() return State[k] end, function(v) State[k] = v end end
local function farm(t, m)
    toggle(t, function() return State.mode == m end, function(v) setMode(v and m or nil) end)
end
local function number(t, k, min, max)
    local b = item(make("TextBox", { Size = UDim2.new(1, -8, 0, 30), Text = t .. ": " .. State[k], ClearTextOnFocus = true,
        BackgroundColor3 = Color3.fromRGB(35, 35, 48), TextColor3 = Color3.new(1, 1, 1), TextSize = 13,
        Font = Enum.Font.Gotham }, list))
    corner(b)
    bind(b.FocusLost, function()
        local n = tonumber(b.Text)
        if n then State[k] = math.clamp(n, min, max) end
        b.Text = t .. ": " .. State[k]
    end)
end

header("AUTO FARM")
farm("Auto farm level + nhận nhiệm vụ", "level")
action("Học nhiệm vụ (rồi tự nhận 1 lần)", function()
    if not env.DatRobloxHooked then statusText = "Executor không hỗ trợ hookmetamethod"; return end
    recording = "quest"; statusText = "Hãy nói chuyện với NPC và nhận nhiệm vụ"
end)
action("Gán quái gần nhất cho nhiệm vụ", assignEnemy)
toggle("Gom quái", field("bring"))
farm("Kill aura quái", "aura")
toggle("Diệt nhanh khi máu thấp (thử nghiệm)", field("instakill"))
action("Vũ khí: " .. State.weapon, function(b)
    local nextOf = { Melee = "Sword", Sword = "Blox Fruit", ["Blox Fruit"] = "Melee" }
    State.weapon = nextOf[State.weapon]
    b.Text = "Vũ khí: " .. State.weapon
end)
header("BOSS / RƯƠNG / RAID")
farm("Farm boss", "boss")
action("Thêm quái gần nhất vào danh sách boss", function()
    local l = enemyList()
    if l[1] then Save.bosses[l[1].model.Name] = true; persist(); statusText = "Boss: " .. l[1].model.Name end
end)
farm("Farm rương", "chest")
farm("Raid trái ác quỷ", "raid")
action("Ghi lệnh bắt đầu raid", function() recording = "raid"; statusText = "Hãy bắt đầu raid bằng tay" end)
header("GIÁNG SINH")
farm("Đánh và nhận hộp quà", "gift")
action("Ghi lệnh nhận quà", function() recording = "gift"; statusText = "Hãy nhận quà bằng tay 1 lần" end)
header("VISUAL")
toggle("ESP player", field("espPlayer"))
toggle("ESP trái ác quỷ", field("espFruit"))
header("NHÂN VẬT")
toggle("Chạy nhanh", function() return State.speedOn end, function(v)
    State.speedOn = v
    if not v and hum() then hum().WalkSpeed = 16 end
end)
number("Tốc độ", "speed", 16, 300)
toggle("Nhảy cao", function() return State.jumpOn end, function(v)
    State.jumpOn = v
    if not v and hum() then hum().JumpPower = 50 end
end)
number("Lực nhảy", "jump", 50, 500)
header("SERVER / MENU")
action("Hop server", function() task.spawn(serverHop) end)
action("Phóng to menu (+)", function() scale.Scale = math.min(scale.Scale + 0.1, 1.6) end)
action("Thu nhỏ menu (-)", function() scale.Scale = math.max(scale.Scale - 0.1, 0.6) end)
header("THÔNG TIN KEY")
local keyInfo = item(make("TextLabel", { Size = UDim2.new(1, -8, 0, 50), BackgroundTransparency = 1,
    TextColor3 = Color3.new(1, 1, 1), TextSize = 13, Font = Enum.Font.Code, Text = "" }, list))

local opener = make("TextButton", { Text = "ĐR", Position = UDim2.new(0, 20, 0.4, 0), Size = UDim2.fromOffset(52, 52),
    BackgroundColor3 = Color3.fromRGB(18, 18, 26), TextColor3 = Color3.new(1, 1, 1), TextSize = 18,
    Font = Enum.Font.GothamBold, Visible = false }, gui)
corner(opener)
rainbow(opener)
local openerMoved = draggable(opener, opener)
bind(opener.Activated, function() if openerMoved() < 6 then main.Visible = not main.Visible end end)

local unlocked, expiry, activeKey = false, nil, nil
bind(UIS.InputBegan, function(i, typed)
    if not typed and unlocked and i.KeyCode == Enum.KeyCode.RightShift then main.Visible = not main.Visible end
end)

local function lock(reason)
    unlocked = false
    setMode(nil)
    State.speedOn, State.jumpOn, State.espPlayer, State.espFruit = false, false, false, false
    updateEsp()
    main.Visible, opener.Visible, keyWin.Visible = false, false, true
    msg.Text = reason or ""
end

local function submit(key)
    local good, exp, text = checkKey(key)
    if not good then msg.Text = text; return false end
    activeKey, expiry, unlocked = string.upper((string.gsub(key, "%s", ""))), exp, true
    Save.key = activeKey
    persist()
    keyWin.Visible, main.Visible, opener.Visible = false, true, true
    return true
end
bind(ok1.Activated, function() submit(keyBox.Text) end)

function env.DatRobloxStop()
    alive = false
    env.DatRobloxOnRemote = nil
    goal = nil
    State.espPlayer, State.espFruit = false, false
    updateEsp()
    for _, c in ipairs(conns) do c:Disconnect() end
    for p in pairs(saved) do if p.Parent then p.CanCollide = true end end
    for _, o in ipairs(instances) do o:Destroy() end
end

bind(LP.Idled, function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

bind(RunService.RenderStepped, function()
    for _, g in ipairs(strokes) do g.Rotation = (os.clock() * 90) % 360 end
end)

task.spawn(function()
    local t0 = os.clock()
    while alive and os.clock() - t0 < CFG.LoadSeconds do
        local f = (os.clock() - t0) / CFG.LoadSeconds
        local p = math.clamp(math.floor(f * 100), 1, 100)
        pct.Text, bar.Size = p .. "%", UDim2.fromScale(p / 100, 1)
        task.wait()
    end
    if not alive then return end
    pct.Text, bar.Size = "100%", UDim2.fromScale(1, 1)
    task.wait(0.3)
    loading:Destroy()
    if not (Save.key and submit(Save.key)) then keyWin.Visible = true end

    local nextUi = 0
    while alive do
        if unlocked then
            if expiry and os.time() >= expiry then
                lock("Key đã hết hạn 24h")
            else
                local good, err = pcall(step)
                if not good then statusText = "Lỗi: " .. tostring(err); warn(err) end
            end
        end
        if os.clock() > nextUi then
            nextUi = os.clock() + 0.5
            if unlocked then
                pcall(updateEsp)
                for _, r in ipairs(refreshers) do r() end
                status.Text = statusText
                local left = "Vĩnh viễn"
                if expiry then
                    local s = math.max(expiry - os.time(), 0)
                    left = string.format("Còn %02d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
                end
                keyInfo.Text = "Key: " .. activeKey .. "\n" .. left
            end
        end
        task.wait(0.1)
    end
end)
