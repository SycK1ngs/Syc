local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ========== TEMA ROXO ==========
WindUI:AddTheme({
    Name = "Dark",
    Accent = Color3.fromHex("#7C3AED"),
    Background = Color3.fromHex("#2E1065"),
    Outline = Color3.fromHex("#A78BFA"),
    Text = Color3.fromHex("#FFFFFF"),
    Placeholder = Color3.fromHex("#C4B5FD"),
    Button = Color3.fromHex("#8B5CF6"),
    Icon = Color3.fromHex("#DDD6FE"),
})

local Window = WindUI:CreateWindow({
    Title = "SYC K1NGS",
    Author = "Joker & Carioca",
    Folder = "myhub",
    Icon = "paint-bucket",
    Theme = "Dark",
    Acrylic = true,
    Transparent = true,
    Background = "rbxassetid://84152360484913",
    Size = UDim2.fromOffset(680, 460),
    MinSize = Vector2.new(560, 350),
    MaxSize = Vector2.new(850, 560),
    ToggleKey = Enum.KeyCode.RightShift,
    Resizable = true,
    AutoScale = true,
    NewElements = true,
    BackgroundImageTransparency = 0.65,
    HideSearchBar = false,
    ScrollBarEnabled = false,
    SideBarWidth = 200,
    Topbar = { Height = 44, ButtonsType = "Default" },
    OpenButton = {
        Title = "SYC K1NGS", Icon = "zap",
        CornerRadius = UDim.new(1, 0), StrokeThickness = 3,
        Enabled = true, Draggable = true, OnlyMobile = false, Scale = 1,
        Color = ColorSequence.new(Color3.fromHex("#7C3AED"), Color3.fromHex("#2E1065")),
    },
    User = { Enabled = true, Anonymous = false, Callback = function() end },
})

-- ========== CORES ==========
local PURPLE = Color3.fromRGB(124, 58, 237)

-- ========== ESTADO ==========
local State = {
    Aimbot = false,
    AimPart = "Head",
    AimSmooth = 0.85, -- aimbot mais grudado (alto = trava rápido)
    FOV = 200,
    ShowFOV = false, -- FOV só aparece se o toggle estiver ligado
    Wallcheck = false,
    CheckTeam = false,
    ESP = false,
    ESPLines = false,
    Assist = false,
    AssistSmooth = 0.08, -- assistência mais suave
}

-- ========== FOV CIRCLE ==========
local fovCircle = Drawing.new("Circle")
fovCircle.Thickness = 1.5
fovCircle.NumSides = 64
fovCircle.Transparency = 0.9
fovCircle.Visible = false
fovCircle.Color = PURPLE

-- ========== UTIL ==========
local function IsSameTeam(player)
    if not State.CheckTeam then return false end
    if player.Team and LocalPlayer.Team then
        return player.Team == LocalPlayer.Team
    end
    local char = player.Character
    if char then
        local teamAttr = char:GetAttribute("Team")
        local myTeam = LocalPlayer.Character and LocalPlayer.Character:GetAttribute("Team")
        if teamAttr and myTeam then return teamAttr == myTeam end
    end
    return false
end

local function IsAlive(player)
    if not player or player == LocalPlayer then return false end
    if IsSameTeam(player) then return false end
    local char = player.Character
    if not char or not char:IsDescendantOf(workspace) then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local part = char:FindFirstChild(State.AimPart)
    if not hum or not part then return false end
    return hum.Health > 0
end

local RayParams = RaycastParams.new()
RayParams.FilterType = Enum.RaycastFilterType.Exclude
RayParams.IgnoreWater = true

local function IsVisible(char)
    local part = char:FindFirstChild(State.AimPart)
    if not part then return false end
    local localChar = LocalPlayer.Character
    if not localChar or not localChar:FindFirstChild("Head") then return false end
    RayParams.FilterDescendantsInstances = { char, localChar }
    local origin = localChar.Head.Position
    local direction = part.Position - origin
    local result = workspace:Raycast(origin, direction, RayParams)
    if result and result.Instance then
        local inst = result.Instance
        if inst.Transparency < 1 and inst.CanCollide then return false end
    end
    return true
end

local function GetAimTarget(fovRadius, wallcheck)
    local bestPart = nil
    local bestDist = fovRadius
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    for _, player in ipairs(Players:GetPlayers()) do
        if IsAlive(player) then
            local char = player.Character
            local part = char:FindFirstChild(State.AimPart)
            if part then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local dist = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if dist < bestDist then
                        if not wallcheck or IsVisible(char) then
                            bestDist = dist
                            bestPart = part
                        end
                    end
                end
            end
        end
    end
    return bestPart
end

-- ========== LOOPS ==========
RunService.RenderStepped:Connect(function()
    Camera = workspace.CurrentCamera or Camera

    -- AIMBOT: trava firme no alvo (grudado)
    if State.Aimbot then
        local target = GetAimTarget(State.FOV, State.Wallcheck)
        if target then
            local targetCF = CFrame.new(Camera.CFrame.Position, target.Position)
            -- Lerp alto = trava rápido e não solta fácil
            Camera.CFrame = Camera.CFrame:Lerp(targetCF, math.clamp(State.AimSmooth, 0.5, 1))
        end
    end

    -- ASSISTÊNCIA: puxa suave, solta fácil
    if State.Assist then
        local target = GetAimTarget(State.FOV, false)
        if target then
            local targetCF = CFrame.new(Camera.CFrame.Position, target.Position)
            Camera.CFrame = Camera.CFrame:Lerp(targetCF, math.clamp(State.AssistSmooth, 0.02, 0.15))
        end
    end

    -- FOV: só aparece se o toggle estiver ligado
    if State.ShowFOV then
        fovCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        fovCircle.Radius = State.FOV
        fovCircle.Color = PURPLE
        fovCircle.Visible = true
    else
        fovCircle.Visible = false
    end
end)

-- ========== ESP ==========
local espCache = {}

local function createESP(player)
    if player == LocalPlayer then return end
    if espCache[player] then return end
    local box = Drawing.new("Square")
    box.Thickness = 1
    box.Filled = false
    box.Color = PURPLE
    box.Visible = false
    local line = Drawing.new("Line")
    line.Thickness = 1
    line.Color = PURPLE
    line.Visible = false
    espCache[player] = { box = box, line = line }
end

local function removeESP(player)
    if espCache[player] then
        espCache[player].box:Remove()
        espCache[player].line:Remove()
        espCache[player] = nil
    end
end

Players.PlayerAdded:Connect(createESP)
Players.PlayerRemoving:Connect(removeESP)
for _, p in ipairs(Players:GetPlayers()) do createESP(p) end

RunService.RenderStepped:Connect(function()
    for player, data in pairs(espCache) do
        if not State.ESP then
            data.box.Visible = false
            data.line.Visible = false
            continue
        end
        local char = player.Character
        if char and char:FindFirstChild("Head") and char:FindFirstChild("HumanoidRootPart") then
            local screenHead, onScreenHead = Camera:WorldToViewportPoint(char.Head.Position + Vector3.new(0, 2, 0))
            local screenRoot, onScreenRoot = Camera:WorldToViewportPoint(char.HumanoidRootPart.Position - Vector3.new(0, 3, 0))
            if onScreenHead and onScreenRoot then
                local height = math.abs(screenHead.Y - screenRoot.Y)
                local width = height * 0.6
                data.box.Size = Vector2.new(width, height)
                data.box.Position = Vector2.new(screenHead.X - width / 2, screenHead.Y)
                data.box.Color = PURPLE
                data.box.Visible = true
                if State.ESPLines then
                    data.line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
                    data.line.To = Vector2.new(screenRoot.X, screenRoot.Y)
                    data.line.Color = PURPLE
                    data.line.Visible = true
                else
                    data.line.Visible = false
                end
            else
                data.box.Visible = false
                data.line.Visible = false
            end
        else
            data.box.Visible = false
            data.line.Visible = false
        end
    end
end)

-- ========== ABA WELCOME (PERFIL) ==========
local WelcomeTab = Window:Tab({ Title = "Welcome", Icon = "home" })
local DISCORD_LINK = "https://discord.gg/ZG4dg4fdvM"

pcall(function()
    WelcomeTab:Paragraph({
        Title = "👤 " .. LocalPlayer.DisplayName .. " (@" .. LocalPlayer.Name .. ")",
        Desc = "ID: " .. tostring(LocalPlayer.UserId) .. "\nConta com " .. tostring(LocalPlayer.AccountAge) .. " dias",
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150",
        ImageSize = UDim2.fromOffset(60, 60),
    })
end)

WelcomeTab:Button({
    Title = "💬 Copiar Link do Discord",
    Desc = DISCORD_LINK,
    Callback = function()
        local copied = false
        if setclipboard then
            copied = pcall(setclipboard, DISCORD_LINK)
        elseif toclipboard then
            copied = pcall(toclipboard, DISCORD_LINK)
        end
        WindUI:Notify({
            Title = "SYC K1NGS",
            Content = copied and "Link do Discord copiado!" or DISCORD_LINK,
            Duration = 4,
        })
    end,
})

-- ========== ABA AIMBOT ==========
local AimbotTab = Window:Tab({ Title = "Aimbot", Icon = "crosshair" })
AimbotTab:Toggle({ Title = "Ativar Aimbot", Desc = "Trava firme no alvo mais próximo do centro", Value = false, Callback = function(v) State.Aimbot = v end })
AimbotTab:Dropdown({ Title = "Parte do Corpo", Values = { "Head", "Torso", "HumanoidRootPart", "UpperTorso", "LowerTorso" }, Value = "Head", Callback = function(v) State.AimPart = v end })
AimbotTab:Slider({ Title = "Força do Aimbot (maior = mais grudado)", Value = { Min = 0.5, Max = 1, Default = 0.85 }, Callback = function(v) State.AimSmooth = v end })
AimbotTab:Toggle({ Title = "Wallcheck", Desc = "Só mira se o alvo estiver visível", Value = false, Callback = function(v) State.Wallcheck = v end })
AimbotTab:Toggle({ Title = "Check Team", Desc = "Ignora jogadores do mesmo time", Value = false, Callback = function(v) State.CheckTeam = v end })

-- ========== ABA FOV ==========
local FOVTab = Window:Tab({ Title = "FOV", Icon = "circle" })
FOVTab:Toggle({ Title = "Mostrar FOV", Value = false, Callback = function(v) State.ShowFOV = v end })
FOVTab:Slider({ Title = "Tamanho do FOV", Value = { Min = 50, Max = 500, Default = 200 }, Callback = function(v) State.FOV = v end })

-- ========== ABA ESP ==========
local ESPTab = Window:Tab({ Title = "ESP", Icon = "eye" })
ESPTab:Toggle({ Title = "Ativar ESP", Value = false, Callback = function(v) State.ESP = v end })
ESPTab:Toggle({ Title = "Mostrar Linhas (direção)", Value = false, Callback = function(v) State.ESPLines = v end })

-- ========== ABA FPS BOOSTER ==========
local FPSTab = Window:Tab({ Title = "FPS Booster", Icon = "zap" })
FPSTab:Toggle({
    Title = "Fullbright",
    Value = false,
    Callback = function(v)
        if v then
            Lighting.Brightness = 5
            Lighting.FogEnd = math.huge
            Lighting.FogStart = math.huge
            Lighting.Ambient = Color3.fromRGB(255, 255, 255)
            Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        else
            Lighting.Brightness = 1
            Lighting.FogEnd = 100000
            Lighting.FogStart = 0
            Lighting.Ambient = Color3.fromRGB(0, 0, 0)
            Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        end
    end,
})
FPSTab:Toggle({
    Title = "Remover Texturas",
    Value = false,
    Callback = function(v)
        for _, obj in ipairs(workspace:GetDescendants()) do
            if obj:IsA("Decal") or obj:IsA("Texture") then
                obj.Transparency = v and 1 or 0
            end
        end
    end,
})
FPSTab:Toggle({
    Title = "Otimizar Jogo",
    Value = false,
    Callback = function(v)
        if v then
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
            for _, effect in ipairs(Lighting:GetChildren()) do
                if effect:IsA("BlurEffect") or effect:IsA("BloomEffect")
                or effect:IsA("ColorCorrectionEffect") or effect:IsA("DepthOfFieldEffect")
                or effect:IsA("SunRaysEffect") then
                    effect.Enabled = false
                end
            end
        else
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level21
        end
    end,
})

-- ========== ABA ASSISTÊNCIA ==========
local AssistTab = Window:Tab({ Title = "Assistência", Icon = "target" })
AssistTab:Toggle({ Title = "Ativar Assistência", Desc = "Puxa a mira suavemente (solta fácil)", Value = false, Callback = function(v) State.Assist = v end })
AssistTab:Slider({ Title = "Suavidade (menor = mais suave)", Value = { Min = 0.02, Max = 0.15, Default = 0.08 }, Callback = function(v) State.AssistSmooth = v end })

-- ========== NOTIFICAÇÃO ==========
WindUI:Notify({ Title = "SYC K1NGS", Content = "Hub carregado!" })
WindUI:SetNotificationLower(true)