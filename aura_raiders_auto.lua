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

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o) make("UICorner", {CornerRadius = UDim.new(0, 8)}, o) end

local panel = make("Frame", {Size = UDim2.fromOffset(220, 240), Position = UDim2.new(0, 12, 0.3, 0),
    BackgroundColor3 = Color3.fromRGB(18, 22, 35), Active = true}, gui)
round(panel)
make("UIStroke", {Color = Color3.fromRGB(255, 200, 80), Thickness = 2}, panel)

local header = make("TextLabel", {Size = UDim2.new(1, -40, 0, 36), Position = UDim2.fromOffset(12, 0),
    BackgroundTransparency = 1, Text = "Aura Raiders", Font = Enum.Font.GothamBold, TextSize = 15,
    TextColor3 = Color3.fromRGB(255, 200, 80), TextXAlignment = Enum.TextXAlignment.Left, Active = true}, panel)

local minBtn = make("TextButton", {Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -32, 0, 5),
    BackgroundColor3 = Color3.fromRGB(40, 48, 72), Text = "-", TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold, TextSize = 18}, panel)
round(minBtn)

local body = make("Frame", {Size = UDim2.new(1, 0, 1, -36), Position = UDim2.fromOffset(0, 36),
    BackgroundTransparency = 1}, panel)

local function toggle(label, y, callback)
    local b = make("TextButton", {Size = UDim2.new(1, -20, 0, 34), Position = UDim2.fromOffset(10, y),
        BackgroundColor3 = Color3.fromRGB(40, 48, 72), TextColor3 = Color3.new(1, 1, 1),
        Font = Enum.Font.GothamMedium, TextSize = 14, Text = label .. ": OFF"}, body)
    round(b)
    local on = false
    b.MouseButton1Click:Connect(function()
        on = not on
        b.Text = label .. (on and ": ON" or ": OFF")
        b.BackgroundColor3 = on and Color3.fromRGB(45, 140, 85) or Color3.fromRGB(40, 48, 72)
        callback(on)
    end)
end

toggle("Auto Power", 4, function(on) autoPower, pickedPower = on, false end)
toggle("Auto Play Again", 44, function(on) autoRetry, clickedRetry = on, false end)
toggle("Auto Attack", 84, function(on) autoAttack = on end)
toggle("Auto Walk", 124, function(on) autoWalk = on end)
make("TextLabel", {Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 166),
    BackgroundTransparency = 1, Text = "Right Shift: minimize", Font = Enum.Font.Gotham,
    TextSize = 12, TextColor3 = Color3.fromRGB(150, 160, 190)}, body)

local function minimize()
    body.Visible = not body.Visible
    panel.Size = UDim2.fromOffset(220, body.Visible and 240 or 36)
    minBtn.Text = body.Visible and "-" or "+"
end
minBtn.MouseButton1Click:Connect(minimize)

-- geser panel lewat judulnya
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
