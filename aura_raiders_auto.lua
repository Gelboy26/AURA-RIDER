-- Aura Raiders: Katsu UI + Auto Power / Auto Play Again / Combat helpers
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
local BUILD_ID = "KATSU-STAR-BODONI-20270101"
gui:SetAttribute("BuildID", BUILD_ID)
print("[Katsu] Loaded build: " .. BUILD_ID)

local function visible(obj)
    local cur = obj
    while cur and cur ~= pg do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") and not cur.Enabled then return false end
        cur = cur.Parent
    end
    local camera = workspace.CurrentCamera
    if not camera then return false end
    local pos, size = obj.AbsolutePosition, obj.AbsoluteSize
    local screen = camera.ViewportSize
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
    if not btn or not btn:IsA("GuiButton") then return false end

    if typeof(firesignal) == "function" then
        local signal = btn.Activated
        if typeof(getconnections) == "function" then
            local ok, connections = pcall(getconnections, btn.Activated)
            if ok and type(connections) == "table" and #connections == 0 then
                signal = btn.MouseButton1Click
            end
        end

        local ok = pcall(firesignal, signal)
        if ok then return true end
    end

    -- Roblox's built-in activation is a safe fallback when the executor
    -- does not expose firesignal.
    local ok = pcall(function() btn:Activate() end)
    if not ok then warn("[Aura] Tombol Play Again tidak bisa diaktifkan.") end
    return ok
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
    local parentZ = parent:IsA("GuiObject") and parent.ZIndex or 1
    return make("TextLabel", {Text = text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
        BackgroundTransparency = 1, TextSize = size, TextColor3 = color or WHITE, FontFace = serif(italic),
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = math.min(parentZ + 1, 20)}, parent)
end
-- kotak / garis dekorasi, x dan y = titik tengah
local function shape(parent, x, y, w, h, rot, alpha, r)
    local requestedZ = parent:GetAttribute("KatsuDrawZIndex")
    local parentZ = parent:IsA("GuiObject") and parent.ZIndex or 1
    local drawZ = (type(requestedZ) == "number") and requestedZ or math.min(parentZ + 1, 20)
    local o = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, h), Rotation = rot or 0, BackgroundColor3 = ACCENT,
        BackgroundTransparency = alpha or 0, BorderSizePixel = 0, ZIndex = drawZ}, parent)
    if r then round(o, r) end
    return o
end
local function flare(parent, x, y, w, rot)
    local o = shape(parent, x, y, w, 1, rot)
    make("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1)})}, o)
end
-- Thin geometric outline used for the Art-Deco hexagonal feature medallions.
local function polygonOutline(parent, cx, cy, radius, sides, rotation, thickness, transparency)
    local points = {}
    for i = 0, sides - 1 do
        local angle = math.rad(rotation + i * (360 / sides))
        points[#points + 1] = {x = cx + math.cos(angle) * radius, y = cy + math.sin(angle) * radius}
    end
    for i = 1, sides do
        local a = points[i]
        local b = points[(i % sides) + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local length = math.sqrt(dx * dx + dy * dy)
        local angle = math.deg(math.atan2(dy, dx))
        shape(parent, (a.x + b.x) / 2, (a.y + b.y) / 2,
            length, thickness or 1.3, angle, transparency or 0.2, 1)
    end
end
-- semua ikon digambar dari bentuk, tanpa simbol font
-- Four-point Art-Deco star silhouette (not a plus sign).
-- Built from eight connected strokes so it does not depend on font glyph support.
local function sparkle(p, x, y, size)
    local outer = size / 2
    local inner = size * 0.145
    local points = {}
    for i = 0, 7 do
        local angle = math.rad(-90 + i * 45)
        local radius = (i % 2 == 0) and outer or inner
        points[#points + 1] = {
            x = x + math.cos(angle) * radius,
            y = y + math.sin(angle) * radius
        }
    end
    for i = 1, 8 do
        local a = points[i]
        local b = points[(i % 8) + 1]
        local dx, dy = b.x - a.x, b.y - a.y
        local length = math.sqrt(dx * dx + dy * dy)
        local angle = math.deg(math.atan2(dy, dx))
        shape(p, (a.x + b.x) / 2, (a.y + b.y) / 2,
            length, math.max(1.5, size * 0.075), angle, 0.02, 1)
    end
    -- Small central diamond gives the star a refined, jewel-like center.
    shape(p, x, y, size * 0.13, size * 0.13, 45, 0.02, 1)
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
local katsuLabel = label(header, "Katsu", 56, 0, 96, 40, 29, Color3.fromRGB(231, 201, 151), true)
katsuLabel.FontFace = Font.new("rbxasset://fonts/families/Bodoni.json", Enum.FontWeight.Medium, Enum.FontStyle.Italic)
katsuLabel.TextStrokeColor3 = Color3.fromRGB(122, 91, 52)
katsuLabel.TextStrokeTransparency = 0.82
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
-- Sidebar divider and restrained vertical Art-Deco ornament from the master reference.
shape(body, 132, 148, 1, 296, 0, 0.48)
shape(body, 66, 226, 1, 112, 0, 0.48)
shape(body, 66, 226, 9, 9, 45, 0.06, 1)
shape(body, 66, 226, 4, 4, 45, 0.02, 1)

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
    o:SetAttribute("KatsuDrawZIndex", 3)
    icon(o, 24, 18)
    o:SetAttribute("KatsuDrawZIndex", nil)
    local tabLabel = label(o, name, 48, 0, 62, 37, 13)
    tabLabel.ZIndex = 3
    o.MouseButton1Click:Connect(function() show(name) end)
end

local function cardCorner(parent, x, y, sx, sy)
    -- Restrained stepped Art-Deco corner: two long strokes, two short inner cuts,
    -- and a tiny diamond. It keeps the existing card silhouette and dimensions.
    shape(parent, x + sx * 8, y + sy * 2, 14, 1.35, -sx * sy * 18, 0.10, 1)
    shape(parent, x + sx * 2, y + sy * 8, 1.35, 14, sx * sy * 18, 0.10, 1)
    shape(parent, x + sx * 15, y + sy * 5, 7, 1.1, -sx * sy * 34, 0.18, 1)
    shape(parent, x + sx * 5, y + sy * 15, 1.1, 7, sx * sy * 34, 0.18, 1)
    shape(parent, x + sx * 15, y + sy * 15, 3, 3, 45, 0.06, 1)
end

local function toggle(tab, title, desc, index, icon, callback)
    local card = make("TextButton", {
        Name = "Card_" .. title:gsub("%s+", ""),
        Size = UDim2.fromOffset(426, 68),
        Position = UDim2.fromOffset(24, 29 + (index - 1) * 81),
        BackgroundColor3 = Color3.fromRGB(19, 18, 18),
        BackgroundTransparency = 0.02,
        Text = "",
        AutoButtonColor = false,
        ClipsDescendants = true
    }, pages[tab])
    round(card, 11)
    stroke(card, 0.12, 1.25)

    make("UIGradient", {
        Rotation = 0,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(29, 24, 19)),
            ColorSequenceKeypoint.new(0.46, Color3.fromRGB(17, 16, 17)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 21, 17))
        }),
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.05),
            NumberSequenceKeypoint.new(0.5, 0.01),
            NumberSequenceKeypoint.new(1, 0.05)
        })
    }, card)

    local inset = make("Frame", {
        Position = UDim2.fromOffset(4, 4),
        Size = UDim2.new(1, -8, 1, -8),
        BackgroundTransparency = 1,
        ZIndex = 2
    }, card)
    round(inset, 9)
    stroke(inset, 0.78, 0.65)

    cardCorner(card, 10, 8, 1, 1)
    cardCorner(card, 416, 8, -1, 1)
    cardCorner(card, 10, 60, 1, -1)
    cardCorner(card, 416, 60, -1, -1)

    -- Hexagonal Art-Deco medallion from the approved master reference.
    -- Keep the same center/footprint so text, divider, and toggle positions do not move.
    local badge = make("Frame", {
        Name = "FeatureMedallion",
        Position = UDim2.fromOffset(22, 11),
        Size = UDim2.fromOffset(46, 46),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 5
    }, card)
    badge:SetAttribute("KatsuDrawZIndex", 6)
    polygonOutline(badge, 23, 23, 21, 6, -90, 1.35, 0.20)
    polygonOutline(badge, 23, 23, 18.5, 6, -90, 0.75, 0.72)

    -- Icon strokes are drawn above the hexagon, without changing the card layout.
    badge:SetAttribute("KatsuDrawZIndex", 7)
    icon(badge, 23, 23)
    badge:SetAttribute("KatsuDrawZIndex", nil)

    local divider = shape(card, 82, 34, 1, 39, 0, 0.48)
    divider.ZIndex = 3

    local titleLabel = label(card, title, 96, 8, 238, 27, 18, WHITE)
    titleLabel.ZIndex = 4
    local descLabel = label(card, desc, 96, 38, 250, 18, 11, GREY, true)
    descLabel.ZIndex = 4

    -- Subtle diagonal champagne streak on the right side.
    flare(card, 326, 37, 142, -24)

    local track = make("Frame", {
        Size = UDim2.fromOffset(44, 22),
        Position = UDim2.fromOffset(364, 23),
        BackgroundColor3 = Color3.fromRGB(12, 12, 14),
        ZIndex = 5
    }, card)
    round(track, 11)
    stroke(track, 0.20, 1)
    local knob = make("Frame", {
        Size = UDim2.fromOffset(18, 18),
        Position = UDim2.fromOffset(2, 2),
        BackgroundColor3 = WHITE,
        ZIndex = 6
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

-- Background is rendered by the native UI. No external bg.png is required.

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
            -- Workspace descendant scans and path computation are intentionally
            -- rate-limited to avoid repeatedly restarting MoveTo every 0.25 sec.
            local enemy, exit = nearestTarget(root)
            local target = enemy or exit
            if target then
                local ok, points = pcall(function()
                    local path = PathfindingService:CreatePath()
                    path:ComputeAsync(root.Position, target.Position)
                    if path.Status == Enum.PathStatus.Success then
                        return path:GetWaypoints()
                    end
                    return {}
                end)
                if not ok or type(points) ~= "table" then points = {} end
                local nextPoint = points[2] and points[2].Position or target.Position
                if points[2] and points[2].Action == Enum.PathWaypointAction.Jump then
                    hum.Jump = true
                end
                hum:MoveTo(nextPoint)
            end
        end
        task.wait(0.9)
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
-- Tema Emerald Dark
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local function key(c) return c:ToHex() end
local MAP = {}
for _, p in ipairs({
    {rgb(10,10,12), rgb(6,11,10)},     {rgb(15,15,17), rgb(9,16,14)},
    {rgb(20,19,20), rgb(12,20,18)},    {rgb(25,22,19), rgb(13,34,28)},
    {rgb(19,18,18), rgb(10,18,16)},    {rgb(12,12,14), rgb(5,10,9)},
    {rgb(17,16,17), rgb(9,18,16)},     {rgb(17,14,12), rgb(6,20,24)},
    {rgb(29,24,19), rgb(12,36,27)},    {rgb(25,21,17), rgb(10,28,34)},
    {rgb(184,148,91), rgb(45,200,135)},{rgb(164,128,75), rgb(30,190,145)},
    {rgb(231,201,151), rgb(130,255,205)},{rgb(122,91,52), rgb(20,130,140)},
    {rgb(235,230,220), rgb(228,244,238)},{rgb(139,132,121), rgb(120,160,165)},
}) do MAP[key(p[1])] = p[2] end

local function paint(o, prop)
    local new = MAP[key(o[prop])]
    if new then o[prop] = new end
end

for _, o in ipairs(gui:GetDescendants()) do
    if o:IsA("GuiObject") then
        paint(o, "BackgroundColor3")
        o:GetPropertyChangedSignal("BackgroundColor3"):Connect(function() paint(o, "BackgroundColor3") end)
        if o:IsA("TextLabel") or o:IsA("TextButton") then
            paint(o, "TextColor3")
            paint(o, "TextStrokeColor3")
        end
    elseif o:IsA("UIStroke") then
        -- bingkai kartu dan panel pakai cyan
        if o.Thickness >= 1 and o.Thickness < 2 then o.Color = rgb(55,190,200) else paint(o, "Color") end
    elseif o:IsA("UIGradient") then
        local points = {}
        for _, k in ipairs(o.Color.Keypoints) do
            table.insert(points, ColorSequenceKeypoint.new(k.Time, MAP[key(k.Value)] or k.Value))
        end
        o.Color = ColorSequence.new(points)
    end
end
