-- Aura Raiders: Auto Power + Auto Play Again | Katsu agreed-design build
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
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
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

local BG, SIDE, CARD = Color3.fromRGB(10, 10, 12), Color3.fromRGB(15, 15, 17), Color3.fromRGB(20, 19, 20)
local ACCENT, WHITE, GREY = Color3.fromRGB(184, 148, 91), Color3.fromRGB(235, 230, 220), Color3.fromRGB(139, 132, 121)

local function make(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function round(o, r) make("UICorner", {CornerRadius = UDim.new(0, r or 8)}, o) end
local function stroke(o, alpha, thick)
    return make("UIStroke", {Color = ACCENT, Transparency = alpha or 0, Thickness = thick or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, o)
end
local function serif(italic)
    return Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Regular,
        italic and Enum.FontStyle.Italic or Enum.FontStyle.Normal)
end
local function label(parent, text, x, y, w, h, size, color, italic)
    return make("TextLabel", {Text = text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, TextSize = size, TextColor3 = color or WHITE, FontFace = serif(italic),
        TextXAlignment = Enum.TextXAlignment.Left}, parent)
end
-- kotak / garis dekorasi, x dan y = titik tengah
local function shape(parent, x, y, w, h, rot, alpha, r)
    local o = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h), Rotation = rot or 0, BackgroundColor3 = ACCENT,
        BackgroundTransparency = alpha or 0, BorderSizePixel = 0}, parent)
    if r then round(o, r) end
    return o
end
local function flare(parent, x, y, w, rot)
    local o = shape(parent, x, y, w, 1, rot)
    make("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1)})}, o)
end
-- semua ikon digambar dari bentuk, tanpa simbol font
local function sparkle(p, x, y, size)
    shape(p, x, y, 2, size, 0, 0, 2)
    shape(p, x, y, size, 2, 0, 0, 2)
    shape(p, x, y, size / 3, size / 3, 45)
end
local function swords(p, x, y)
    for _, d in ipairs({1, -1}) do
        shape(p, x + 2 * d, y - 2, 3, 24, 45 * d, 0, 2)      -- bilah
        shape(p, x - 6 * d, y + 6, 11, 3, 45 * d, 0, 2)      -- pelindung tangan
        shape(p, x - 10 * d, y + 10, 5, 5, 0, 0, 3)          -- ujung gagang
    end
end
local function castle(p, x, y)
    shape(p, x, y + 5, 22, 10)
    for _, dx in ipairs({-9, 0, 9}) do
        local h = dx == 0 and 18 or 13
        shape(p, x + dx, y + 10 - h / 2, 6, h)
        shape(p, x + dx, y + 10 - h, 5, 5, 45)
    end
    shape(p, x, y + 7, 4, 7, 0, 0, 2).BackgroundColor3 = BG
end
local function refresh(p, x, y)
    local ring = shape(p, x, y, 20, 20, 0, 1, 10)
    stroke(ring, 0, 3)
    shape(p, x + 10, y - 4, 7, 7, 45)
    shape(p, x - 10, y + 4, 7, 7, 45)
end
local function arrows(p, x, y)
    for _, dx in ipairs({-6, 5}) do
        shape(p, x + dx, y - 4, 12, 3, 45, 0, 2)
        shape(p, x + dx, y + 4, 12, 3, -45, 0, 2)
    end
end
local function bolt(p, x, y) sparkle(p, x, y, 24) end

local panel = make("Frame", {Size = UDim2.fromOffset(600, 338), Position = UDim2.new(0.5, -300, 0.5, -169),
    BackgroundColor3 = BG, ClipsDescendants = true, Active = true}, gui)
round(panel, 8)
stroke(panel, 0.48, 1)
make("UIGradient", {
    Rotation = 0,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(17, 16, 17)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(10, 10, 12)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(17, 14, 12))
    })
}, panel)

local header = make("Frame", {Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, Active = true}, panel)
sparkle(header, 34, 21, 24)
label(header, "Katsu", 56, 0, 90, 40, 27, ACCENT, true)
shape(header, 151, 21, 1, 18, 0, 0.4)
label(header, "Aura Raiders", 168, 0, 120, 42, 12)
shape(header, 300, 41, 600, 1, 0, 0.35)
sparkle(header, 332, 41, 14)
flare(header, 425, 20, 100, -28)

local function headerButton(text, x)
    local o = make("TextButton", {Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(x, 9),
        BackgroundTransparency = 1, Text = text, TextColor3 = ACCENT, TextSize = 18, Font = Enum.Font.Gotham}, header)
    round(o, 6)
    stroke(o, 0.7)
    return o
end
local minBtn, closeBtn = headerButton("–", 528), headerButton("×", 563)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)

local body = make("Frame", {Size = UDim2.fromOffset(600, 296), Position = UDim2.fromOffset(0, 42),
    BackgroundTransparency = 1}, panel)
-- Clean geometric sidebar: no arch/window artwork.
shape(body, 132, 148, 1, 296, 0, 0.48)
shape(body, 66, 218, 1, 76, 0, 0.78)
shape(body, 66, 218, 10, 10, 45, 0.10)
shape(body, 66, 218, 4, 4, 0, 0, 1)

-- Muted diagonal accents behind the content cards.
flare(body, 430, 255, 260, -20)
flare(body, 470, 270, 190, -8)

local pages, tabs = {}, {}
local function show(name)
    for n, page in pairs(pages) do
        local active = n == name
        page.Visible = active
        tabs[n].button.BackgroundTransparency = active and 0.65 or 0.95
        tabs[n].glow.Transparency = active and 0 or 0.8
        tabs[n].glow.Thickness = active and 2 or 1
    end
end
local function addTab(name, index, icon)
    pages[name] = make("Frame", {Size = UDim2.fromOffset(468, 296), Position = UDim2.fromOffset(132, 0),
        BackgroundTransparency = 1, Visible = false}, body)
    local o = make("TextButton", {
        Size = UDim2.fromOffset(112, 37),
        Position = UDim2.fromOffset(14, 30 + (index - 1) * 48),
        BackgroundColor3 = Color3.fromRGB(25, 22, 19),
        BackgroundTransparency = 0.28,
        Text = "",
        AutoButtonColor = false
    }, body)
    round(o, 9)
    tabs[name] = {button = o, glow = stroke(o, 0.42, 1)}
    icon(o, 24, 18)
    label(o, name, 48, 0, 62, 37, 13)
    o.MouseButton1Click:Connect(function() show(name) end)
end

local function cardCorner(parent, x, y, sx, sy)
    -- Restrained Art-Deco corner detailing matching the agreed gold card reference.
    shape(parent, x + sx * 6, y, 13, 1.4, sx * -28, 0.12, 1)
    shape(parent, x, y + sy * 6, 1.4, 13, sy * -28, 0.12, 1)
    sparkle(parent, x + sx * 10, y + sy * 10, 7)
end

local function toggle(tab, title, desc, index, icon, callback)
    local card = make("TextButton", {
        Name = "Card_" .. title:gsub("%s+", ""),
        Size = UDim2.fromOffset(426, 68),
        Position = UDim2.fromOffset(24, 29 + (index - 1) * 81),
        BackgroundColor3 = Color3.fromRGB(17, 16, 17),
        BackgroundTransparency = 0.02,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true,
        ZIndex = 2
    }, pages[tab])
    round(card, 11)
    stroke(card, 0.16, 1.2)

    make("UIGradient", {
        Rotation = 0,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(25, 22, 19)),
            ColorSequenceKeypoint.new(0.5, Color3.fromRGB(14, 14, 16)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 20, 17))
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.06),
            NumberSequenceKeypoint.new(0.5, 0.01),
            NumberSequenceKeypoint.new(1, 0.06)
        })
    }, card)

    -- Fine inset line and four understated corner ornaments.
    local inset = make("Frame", {
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 1, -8),
        BackgroundTransparency = 1,
        ZIndex = 3
    }, card)
    round(inset, 9)
    stroke(inset, 0.84, 0.65)

    cardCorner(card, 10, 8, 1, 1)
    cardCorner(card, 416, 8, -1, 1)
    cardCorner(card, 10, 60, 1, -1)
    cardCorner(card, 416, 60, -1, -1)

    -- Circular medallion, as in the approved reference (not an empty diamond).
    local badge = shape(card, 45, 34, 42, 42, 0, 1, 21)
    badge.ZIndex = 5
    stroke(badge, 0.34, 1.1)
    local inner = shape(card, 45, 34, 34, 34, 0, 1, 17)
    inner.ZIndex = 5
    stroke(inner, 0.82, 0.65)

    -- Isolated icon layer with explicit global ZIndex so drawn icon pieces remain visible.
    local iconHost = make("Frame", {
        Name = "IconArtwork",
        Position = UDim2.fromOffset(21, 10),
        Size = UDim2.fromOffset(48, 48),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = false,
        ZIndex = 20
    }, card)
    icon(iconHost, 24, 24)
    iconHost.ZIndex = 20
    for _, obj in ipairs(iconHost:GetDescendants()) do
        if obj:IsA("GuiObject") then
            obj.ZIndex = 21
            obj.Visible = true
        end
    end

    local divider = shape(card, 82, 34, 1, 39, 0, 0.5)
    divider.ZIndex = 5
    local titleLabel = label(card, title, 96, 8, 238, 27, 18, WHITE)
    titleLabel.ZIndex = 8
    local descLabel = label(card, desc, 96, 38, 250, 18, 11, GREY, true)
    descLabel.ZIndex = 8

    -- Muted diagonal champagne light streak on the right, kept behind the switch.
    local streak = flare(card, 326, 37, 112, -24)
    streak.ZIndex = 4

    local track = make("Frame", {
        Size = UDim2.fromOffset(44, 22),
        Position = UDim2.fromOffset(364, 23),
        BackgroundColor3 = Color3.fromRGB(12, 12, 14),
        ZIndex = 10
    }, card)
    round(track, 11)
    stroke(track, 0.22, 1)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.fromOffset(2, 2),
        BackgroundColor3 = WHITE,
        ZIndex = 11
    }, track)
    round(knob, 9)

    local on = false
    card.MouseButton1Click:Connect(function()
        on = not on
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = UDim2.fromOffset(on and 24 or 2, 2)
        }):Play()
        TweenService:Create(track, TweenInfo.new(0.15), {
            BackgroundColor3 = on and Color3.fromRGB(164, 128, 75) or Color3.fromRGB(12, 12, 14)
        }):Play()
        callback(on)
    end)
end

addTab("Combat", 1, swords)
addTab("Dungeon", 2, castle)
toggle("Combat", "Auto Attack", "Klik kiri otomatis", 1, swords, function(on) autoAttack = on end)
toggle("Combat", "Auto Skill", "Tekan E dan R", 2, bolt, function(on) autoSkill = on end)
toggle("Combat", "Auto Walk", "Jalan ke musuh / pintu", 3, arrows, function(on) autoWalk = on end)
toggle("Dungeon", "Auto Power", "Damage > Ultimate > Hits", 1, swords, function(on) autoPower, pickedPower = on, false end)
toggle("Dungeon", "Auto Play Again", "Klik sekali saat muncul", 2, refresh, function(on) autoRetry, clickedRetry = on, false end)
show("Combat")

-- Background is built from native UI layers; the old bg.png is intentionally not loaded.
-- This removes the arch/window artwork from the previous background image.

local function minimize()
    body.Visible = not body.Visible
    panel.Size = UDim2.fromOffset(600, body.Visible and 338 or 42)
    minBtn.Text = body.Visible and "–" or "+"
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
