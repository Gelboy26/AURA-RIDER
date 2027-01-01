-- Aura Raiders: Auto Power + Auto Play Again
local Players = game:GetService("Players")
local VIM = game:GetService("VirtualInputManager")
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

-- Prioritas 1: damage per hit. Prioritas 2: ultimate/aura. Prioritas 3: hits. Edit kata kuncinya di sini.
local TIERS = {
    {"damage", "hit harder", "hits harder", "stronger", "crit"},
    {"ultimate", "aura"},
    {"hit", "attack", "swing", "strike"},
}
-- Kata yang bikin "damage" berarti pertahanan, bukan serangan
local DEFENSE = {"less damage", "damage taken", "take damage", "reduce damage", "block"}

local autoPower, autoRetry = false, false
local pickedPower, clickedRetry = false, false
local autoAttack, menuOpen = false, false
local autoWalk = false

local old = pg:FindFirstChild("AuraAuto")
if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.Parent = "AuraAuto", false, pg

local function visible(obj)
    local cur = obj
    while cur and cur ~= pg do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") and not cur.Enabled then return false end
        cur = cur.Parent
    end
    local pos, size = obj.AbsolutePosition, obj.AbsoluteSize
    local screen = workspace.CurrentCamera.ViewportSize
    return size.X > 0 and pos.X < screen.X and pos.Y < screen.Y
        and pos.X + size.X > 0 and pos.Y + size.Y > 0
end

local function textOf(obj)
    local t = ""
    local all = obj:GetDescendants()
    table.insert(all, obj)
    for _, d in ipairs(all) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then t = t .. " " .. d.Text end
    end
    return t:lower()
end

-- Baca layar: apakah ada menu power, kartu mana saja, dan tombol Play Again
local function scan()
    local title, cards, retry = false, {}, nil
    for _, d in ipairs(pg:GetDescendants()) do
        if d:IsA("GuiObject") and not d:IsDescendantOf(gui) then
            if d:IsA("TextLabel") or d:IsA("TextButton") then
                local text = d.Text:lower()
                if text:find("pick a power", 1, true) and visible(d) then title = true end
                local n = tonumber(text:match("press%s+([123])"))
                if n and visible(d) then cards[n] = textOf(d.Parent) end
            end
            if d:IsA("GuiButton") and textOf(d):find("play again", 1, true) and visible(d) then
                retry = d
            end
        end
    end
    return title, cards, retry
end

local function has(text, words)
    for _, w in ipairs(words) do
        if text:find(w, 1, true) then return true end
    end
    return false
end

local function bestCard(cards)
    for tier, words in ipairs(TIERS) do
        for n = 1, 3 do
            local text = cards[n]
            if text and has(text, words) and not (tier == 1 and has(text, DEFENSE)) then
                return n
            end
        end
    end
    return 1 -- tidak ada yang cocok: ambil kartu 1
end

local function pressNumber(n)
    local key = ({Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three})[n]
    VIM:SendKeyEvent(true, key, false, game)
    task.wait(0.1)
    VIM:SendKeyEvent(false, key, false, game)
end

local function click(btn)
    if not firesignal then warn("Executor kamu tidak punya firesignal") return end
    local signal = btn.MouseButton1Click
    if getconnections and #getconnections(signal) == 0 then signal = btn.Activated end
    firesignal(signal)
end

local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local autoSkill = false

local BG, SIDE, CARD = Color3.fromRGB(12, 12, 14), Color3.fromRGB(18, 18, 22), Color3.fromRGB(27, 26, 31)
local ACCENT, WHITE, GREY = Color3.fromRGB(205, 170, 105), Color3.fromRGB(240, 236, 228), Color3.fromRGB(145, 138, 128)

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r) make("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function label(parent, text, x, y, w, h, size, color, font)
    return make("TextLabel", {Text = text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, TextSize = size, TextColor3 = color, Font = font or Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left}, parent)
end

local panel = make("Frame", {Size = UDim2.fromOffset(440, 270), Position = UDim2.new(0.5, -220, 0.5, -135),
    BackgroundColor3 = BG, ClipsDescendants = true, Active = true}, gui)
round(panel, 12)
make("UIStroke", {Color = ACCENT, Thickness = 1.5, Transparency = 0.3}, panel)

local header = make("Frame", {Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = SIDE,
    BorderSizePixel = 0, Active = true}, panel)
label(header, "Katsu", 16, 0, 100, 40, 26, ACCENT, Enum.Font.Bodoni)
make("Frame", {Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BorderSizePixel = 0,
    BackgroundColor3 = ACCENT, BackgroundTransparency = 0.5}, header)
make("UIGradient", {Rotation = 45, Color = ColorSequence.new(WHITE, Color3.fromRGB(190, 180, 200))}, panel)
label(header, "Aura Raiders  |  Right Shift", 100, 0, 220, 40, 12, GREY)
local minBtn = make("TextButton", {Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -34, 0, 6),
    BackgroundColor3 = CARD, Text = "-", TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 18}, header)
round(minBtn)

local side = make("Frame", {Size = UDim2.new(0, 110, 1, -40), Position = UDim2.fromOffset(0, 40),
    BackgroundColor3 = SIDE, BorderSizePixel = 0}, panel)

local pages, tabs = {}, {}
local function show(name)
    for n, page in pairs(pages) do
        page.Visible = n == name
        tabs[n].BackgroundColor3 = n == name and ACCENT or CARD
    end
end
local function addTab(name, index)
    pages[name] = make("Frame", {Size = UDim2.new(1, -110, 1, -40), Position = UDim2.fromOffset(110, 40),
        BackgroundTransparency = 1, Visible = false}, panel)
    tabs[name] = make("TextButton", {Size = UDim2.fromOffset(94, 34), Position = UDim2.fromOffset(8, 10 + (index - 1) * 42),
        BackgroundColor3 = CARD, Text = name, TextColor3 = WHITE, Font = Enum.Font.GothamBold, TextSize = 13}, side)
    round(tabs[name])
    tabs[name].MouseButton1Click:Connect(function() show(name) end)
end

local function toggle(tab, title, desc, index, callback)
    local card = make("TextButton", {Size = UDim2.new(1, -20, 0, 60), Position = UDim2.fromOffset(10, 10 + (index - 1) * 70),
        BackgroundColor3 = CARD, Text = "", AutoButtonColor = false}, pages[tab])
    round(card, 10)
    label(card, title, 12, 10, 220, 20, 14, WHITE, Enum.Font.GothamBold)
    label(card, desc, 12, 32, 240, 18, 11, GREY)
    local track = make("Frame", {Size = UDim2.fromOffset(42, 22), Position = UDim2.new(1, -54, 0.5, -11),
        BackgroundColor3 = BG}, card)
    round(track, 11)
    local knob = make("Frame", {Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(2, 2),
        BackgroundColor3 = WHITE}, track)
    round(knob, 9)
    local on = false
    card.MouseButton1Click:Connect(function()
        on = not on
        TweenService:Create(knob, TweenInfo.new(0.15), {Position = UDim2.fromOffset(on and 22 or 2, 2)}):Play()
        TweenService:Create(track, TweenInfo.new(0.15), {BackgroundColor3 = on and ACCENT or BG}):Play()
        callback(on)
    end)
end

addTab("Combat", 1)
addTab("Dungeon", 2)
toggle("Combat", "Auto Attack", "Klik kiri otomatis", 1, function(on) autoAttack = on end)
toggle("Combat", "Auto Skill", "Tekan E dan R", 2, function(on) autoSkill = on end)
toggle("Combat", "Auto Walk", "Jalan ke musuh / pintu", 3, function(on) autoWalk = on end)
toggle("Dungeon", "Auto Power", "Damage > Ultimate > Hits", 1, function(on) autoPower, pickedPower = on, false end)
toggle("Dungeon", "Auto Play Again", "Klik sekali saat muncul", 2, function(on) autoRetry, clickedRetry = on, false end)
show("Combat")

local minimized = false
local function minimize()
    minimized = not minimized
    panel.Size = UDim2.fromOffset(440, minimized and 40 or 270)
    minBtn.Text = minimized and "+" or "-"
end
minBtn.MouseButton1Click:Connect(minimize)

local dragStart, startPos
header.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then
        dragStart, startPos = i.Position, panel.Position
    end
end)

local conns = {}
table.insert(conns, UIS.InputChanged:Connect(function(i)
    if dragStart and i.UserInputType == Enum.UserInputType.MouseMovement then
        local d = i.Position - dragStart
        panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
            startPos.Y.Scale, startPos.Y.Offset + d.Y)
    end
end))
table.insert(conns, UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 then dragStart = nil end
end))
table.insert(conns, UIS.InputBegan:Connect(function(i)
    if i.KeyCode == Enum.KeyCode.RightShift and not UIS:GetFocusedTextBox() then minimize() end
end))
gui.Destroying:Connect(function()
    for _, c in ipairs(conns) do c:Disconnect() end
end)

-- Auto skill: E lalu R, berhenti saat menu terbuka atau sedang mengetik
task.spawn(function()
    while gui.Parent do
        for _, key in ipairs({Enum.KeyCode.E, Enum.KeyCode.R}) do
            if autoSkill and not menuOpen and not UIS:GetFocusedTextBox() then
                VIM:SendKeyEvent(true, key, false, game)
                task.wait(0.1)
                VIM:SendKeyEvent(false, key, false, game)
            end
            task.wait(0.4)
        end
    end
end)

task.spawn(function()
    while gui.Parent do
        local title, cards, retry = scan()
        menuOpen = title or retry ~= nil

        -- reset kunci hanya setelah menunya hilang
        if not title then pickedPower = false end
        if not retry then clickedRetry = false end

        if autoPower and title and not pickedPower and next(cards) then
            task.wait(0.8) -- tunggu animasi kartu selesai
            local stillOpen, now = scan()
            if stillOpen and next(now) then
                pickedPower = true
                local pick = bestCard(now)
                print("[Aura] pilih kartu " .. pick .. ":", now[1], "|", now[2], "|", now[3])
                pressNumber(pick)
            end
        end

        if autoRetry and retry and not clickedRetry then
            task.wait(1.5)
            local _, _, now = scan()
            if now then
                clickedRetry = true
                click(now)
            end
        end

        task.wait(0.5)
    end
end)

-- Auto attack: klik kiri di tengah layar, berhenti saat menu terbuka
task.spawn(function()
    while gui.Parent do
        if autoAttack and not menuOpen then
            local c = workspace.CurrentCamera.ViewportSize / 2
            VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
            task.wait(0.05)
            VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
        end
        task.wait(0.3)
    end
end)

-- Auto walk: jalan ke musuh terdekat, kalau sudah habis jalan ke pintu/portal
local PathfindingService = game:GetService("PathfindingService")
local EXIT_WORDS = {"portal", "door", "gate", "exit"} -- tebakan nama, edit kalau perlu

local function nearestTarget(root)
    local enemy, exit, enemyDist, exitDist = nil, nil, math.huge, math.huge
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("Humanoid") and d.Health > 0 then
            local model = d.Parent
            local part = model:FindFirstChild("HumanoidRootPart")
            if part and not Players:GetPlayerFromCharacter(model) then
                local dist = (part.Position - root.Position).Magnitude
                if dist < enemyDist then enemy, enemyDist = part, dist end
            end
        elseif d:IsA("BasePart") and has(d.Name:lower(), EXIT_WORDS) then
            local dist = (d.Position - root.Position).Magnitude
            if dist < exitDist then exit, exitDist = d, dist end
        end
    end
    return enemy, exit
end

task.spawn(function()
    while gui.Parent do
        local char = Players.LocalPlayer.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if autoWalk and not menuOpen and root and hum and hum.Health > 0 then
            local enemy, exit = nearestTarget(root)
            local target = enemy or exit
            if target then
                local path = PathfindingService:CreatePath()
                local ok = pcall(function() path:ComputeAsync(root.Position, target.Position) end)
                local points = ok and path:GetWaypoints() or {}
                local nextPoint = points[2] and points[2].Position or target.Position
                if points[2] and points[2].Action == Enum.PathWaypointAction.Jump then hum.Jump = true end
                hum:MoveTo(nextPoint)
            end
        end
        task.wait(0.25)
    end
end)

-- Auto skip: selalu aktif, tekan F saat tombol "Skip [F]" terlihat
local function skipShown()
    for _, d in ipairs(pg:GetDescendants()) do
        if (d:IsA("TextLabel") or d:IsA("TextButton")) and not d:IsDescendantOf(gui) then
            local text = d.Text:lower()
            if text:find("skip", 1, true) and textOf(d.Parent):find("%f[%a]f%f[%A]") and visible(d) then
                return true
            end
        end
    end
    return false
end

task.spawn(function()
    while gui.Parent do
        if skipShown() and not UIS:GetFocusedTextBox() then
            task.wait(0.3)
            VIM:SendKeyEvent(true, Enum.KeyCode.F, false, game)
            task.wait(0.05)
            VIM:SendKeyEvent(false, Enum.KeyCode.F, false, game)
            task.wait(1) -- kalau tombolnya masih ada, baru tekan lagi
        end
        task.wait(0.2)
    end
end)
