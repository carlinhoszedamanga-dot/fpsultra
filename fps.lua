-- ============================================================
--   BOOST EXTREMO DE FPS | Delta Executor
--   Mantém cores | Remove TUDO que pesa na GPU/CPU
-- ============================================================

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local Lighting     = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local LocalPlayer  = Players.LocalPlayer
local PlayerGui    = LocalPlayer:WaitForChild("PlayerGui")

-- ============================================================
-- [1] DESBLOQUEIA FPS → 120
-- ============================================================
pcall(function() setfpscap(120) end)

-- ============================================================
-- [2] QUALIDADE DE RENDERIZAÇÃO → MÍNIMO ABSOLUTO
-- ============================================================
settings().Rendering.QualityLevel        = Enum.QualityLevel.Level01
settings().Rendering.MeshPartDetailLevel = Enum.MeshPartDetailLevel.Level01

-- ============================================================
-- [3] ILUMINAÇÃO MAIS LEVE POSSÍVEL
-- ============================================================
Lighting.GlobalShadows  = false
Lighting.ShadowSoftness = 0
Lighting.FogEnd         = 100000
Lighting.FogStart       = 99999

-- Muda para modo Compatibility (mais leve, mantém cores)
pcall(function()
    Lighting.Technology = Enum.Technology.Compatibility
end)

-- Desativa TODOS os efeitos de pós-processamento
for _, v in ipairs(Lighting:GetChildren()) do
    pcall(function()
        -- Bloom, Blur, SunRays, DepthOfField, ColorCorrection: TUDO off
        if v:IsA("PostEffect") then
            v.Enabled = false
        end
        -- Atmosphere: zera densidade (mantém cor do céu)
        if v:IsA("Atmosphere") then
            v.Density      = 0
            v.Haze         = 0
            v.Glare        = 0
            v.Offset       = 0
        end
    end)
end

-- Garante que novos efeitos adicionados pelo jogo também sejam desativados
Lighting.ChildAdded:Connect(function(child)
    task.defer(function()
        pcall(function()
            if child:IsA("PostEffect") then child.Enabled = false end
            if child:IsA("Atmosphere") then
                child.Density = 0; child.Haze = 0; child.Glare = 0
            end
        end)
    end)
end)

-- ============================================================
-- [4] TERRAIN: desativa tudo decorativo
-- ============================================================
pcall(function()
    workspace.Terrain.Decoration       = false
    workspace.Terrain.WaterWaveSize    = 0
    workspace.Terrain.WaterWaveSpeed   = 0
    workspace.Terrain.WaterReflectance = 0
end)

-- ============================================================
-- [5] SOM: reduz overhead de áudio
-- ============================================================
pcall(function()
    SoundService.AmbientReverb   = Enum.ReverbType.NoReverb
    SoundService.DistanceFactor  = 1
    SoundService.DopplerScale    = 0
    SoundService.RolloffScale    = 0
end)

-- ============================================================
-- [6] OTIMIZAÇÃO EM MASSA DE TODOS OS OBJETOS
--     (o núcleo do boost — é aqui que FPS sobe de verdade)
-- ============================================================
local function otimizar(obj)
    pcall(function()

        -- ── BasePart: desativa sombra em CADA peça ──────────────
        if obj:IsA("BasePart") then
            obj.CastShadow = false
            return
        end

        -- ── SurfaceAppearance: DESTRÓI (PBR é o maior peso na GPU)
        --    A cor/BrickColor do part continua intacta!
        if obj:IsA("SurfaceAppearance") then
            obj:Destroy()
            return
        end

        -- ── Partículas / efeitos visuais ──────────────────────────
        if obj:IsA("ParticleEmitter") then
            obj.Enabled   = false
            obj.Rate      = 0
            return
        end

        if obj:IsA("Trail")    then obj.Enabled = false; return end
        if obj:IsA("Beam")     then obj.Enabled = false; return end
        if obj:IsA("Fire")     then obj.Enabled = false; return end
        if obj:IsA("Smoke")    then obj.Enabled = false; return end
        if obj:IsA("Sparkles") then obj.Enabled = false; return end

        -- ── Luzes dinâmicas: desativa (super pesadas) ─────────────
        if obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
            obj.Enabled = false
            return
        end

        -- ── Seleção visual desnecessária ──────────────────────────
        if obj:IsA("SelectionBox") or obj:IsA("SelectionSphere") then
            obj.Visible = false
            return
        end

        -- ── Billboard/SurfaceGuis: desativa os desnecessários ─────
        if obj:IsA("BillboardGui") then
            obj.Enabled = false
            return
        end

    end)
end

-- Aplica em TUDO que já existe no workspace
for _, obj in ipairs(workspace:GetDescendants()) do
    otimizar(obj)
end

-- Aplica automaticamente em qualquer objeto novo que entrar
workspace.DescendantAdded:Connect(function(obj)
    task.defer(function() otimizar(obj) end)
end)

-- ============================================================
-- [7] OTIMIZA O PERSONAGEM LOCAL (shadow + efeitos)
-- ============================================================
local function otimizarPersonagem(char)
    if not char then return end
    for _, obj in ipairs(char:GetDescendants()) do
        pcall(function()
            if obj:IsA("BasePart") then obj.CastShadow = false end
            if obj:IsA("SurfaceAppearance") then obj:Destroy() end
            if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                obj.Enabled = false
            end
        end)
    end
    -- Esconde nome/barra de vida (economiza draw calls)
    pcall(function()
        local h = char:FindFirstChild("Humanoid")
        if h then
            h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            h.HealthDisplayType   = Enum.HumanoidHealthDisplayType.AlwaysOff
        end
    end)
end

otimizarPersonagem(LocalPlayer.Character)
LocalPlayer.CharacterAdded:Connect(otimizarPersonagem)

-- ============================================================
-- [8] PAINEL FPS EM TEMPO REAL (arrastável)
-- ============================================================
local gui = PlayerGui:FindFirstChild("FPSBoostPanel")
if gui then gui:Destroy() end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name            = "FPSBoostPanel"
ScreenGui.ResetOnSpawn    = false
ScreenGui.DisplayOrder    = 999
ScreenGui.IgnoreGuiInset  = true
ScreenGui.Parent          = PlayerGui

local Frame = Instance.new("Frame")
Frame.Size                  = UDim2.new(0, 175, 0, 108)
Frame.Position              = UDim2.new(0, 10, 0, 10)
Frame.BackgroundColor3      = Color3.fromRGB(8, 8, 8)
Frame.BackgroundTransparency = 0.18
Frame.BorderSizePixel       = 0
Frame.Active                = true
Frame.Draggable             = true
Frame.Parent                = ScreenGui
Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 10)

-- Barra verde no topo
local Bar = Instance.new("Frame")
Bar.Size            = UDim2.new(1, 0, 0, 3)
Bar.BackgroundColor3 = Color3.fromRGB(0, 210, 90)
Bar.BorderSizePixel = 0
Bar.Parent          = Frame
Instance.new("UICorner", Bar).CornerRadius = UDim.new(0, 10)

local function novaLabel(y, txt, cor)
    local l = Instance.new("TextLabel")
    l.Size               = UDim2.new(1, -12, 0, 24)
    l.Position           = UDim2.new(0, 8, 0, y)
    l.BackgroundTransparency = 1
    l.Text               = txt
    l.TextColor3         = cor
    l.TextXAlignment     = Enum.TextXAlignment.Left
    l.TextSize           = 13
    l.Font               = Enum.Font.GothamBold
    l.Parent             = Frame
    return l
end

novaLabel(4, "⚡ FPS MONITOR", Color3.fromRGB(0, 210, 90)).TextSize = 11
local lFPS  = novaLabel(26, "🎮 FPS: --",     Color3.fromRGB(255,255,255))
local lGPU  = novaLabel(52, "🖥  GPU: -- fps", Color3.fromRGB(120,200,255))
local lTemp = novaLabel(78, "🌡 Temp: --",    Color3.fromRGB(255,180,60))

-- Cor por faixa de FPS
local function corFPS(f)
    if f >= 60 then return Color3.fromRGB(0,230,100)
    elseif f >= 30 then return Color3.fromRGB(255,210,0)
    else return Color3.fromRGB(255,60,60) end
end

-- Loop de atualização do FPS
local frames, ultimo = 0, tick()

RunService.RenderStepped:Connect(function(dt)
    frames += 1
    local agora = tick()
    if (agora - ultimo) >= 0.5 then
        local fps    = math.round(frames / (agora - ultimo))
        local gpuFps = math.round(1 / math.max(dt, 0.0001))

        lFPS.Text       = "🎮 FPS: " .. fps
        lFPS.TextColor3 = corFPS(fps)
        lGPU.Text       = "🖥  GPU: " .. gpuFps .. " fps"
        lGPU.TextColor3 = corFPS(gpuFps)

        frames, ultimo = 0, agora
    end
end)

-- Temperatura do dispositivo (a cada 2s)
local timerTemp = 0
RunService.Heartbeat:Connect(function(dt)
    timerTemp += dt
    if timerTemp < 2 then return end
    timerTemp = 0

    local txt, val = "N/A", nil
    pcall(function()
        if getdeviceinfo then
            local info = getdeviceinfo()
            if info and info.temperature then
                val = math.floor(info.temperature); txt = val .. "°C"
            end
        elseif thermometer then
            val = math.floor(thermometer()); txt = val .. "°C"
        end
    end)

    lTemp.Text = "🌡 Temp: " .. txt
    if val then
        if     val < 45 then lTemp.TextColor3 = Color3.fromRGB(80,255,120)
        elseif val < 65 then lTemp.TextColor3 = Color3.fromRGB(255,200,50)
        else                  lTemp.TextColor3 = Color3.fromRGB(255,70,70) end
    end
end)

print("[BOOST] ✅ Otimização extrema aplicada! FPS desbloqueado para 120.")
