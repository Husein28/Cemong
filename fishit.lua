-- edited by @example
local WindUI = loadstring(game:HttpGet("https://github.com/Footagesus/WindUI/releases/latest/download/main.lua"))()
local Window = WindUI:CreateWindow({
    Title = "Mr.A_S - Fish It",
    Icon = "rbxassetid://116236936447443",
    Author = "Premium Version",
    Folder = "AutoFish",
    Size = UDim2.fromOffset(600, 360),
    MinSize = Vector2.new(560, 250),
    MaxSize = Vector2.new(950, 760),
    Transparent = true,
    Theme = "Rose",
    Resizable = true,
    SideBarWidth = 190,
    BackgroundImageTransparency = 0.42,
    HideSearchBar = true,
    ScrollBarEnabled = true,
})

local SelectedConfigName = "AutoFish" -- Default
-- [[ 1. CONFIGURATION SYSTEM SETUP ]] --
local RockHubConfig = Window.ConfigManager:CreateConfig(SelectedConfigName)

-- [BARU] Tabel untuk menyimpan semua elemen UI agar bisa dicek valuenya
local ElementRegistry = {}

-- Fungsi Helper Reg yang sudah di-upgrade
local function Reg(id, element)
    RockHubConfig:Register(id, element)
    -- Simpan elemen ke tabel lokal kita
    ElementRegistry[id] = element
    return element
end

local HttpService = game:GetService("HttpService")

-- ====================================
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = game.Players.LocalPlayer
local RepStorage = game:GetService("ReplicatedStorage") 
local ItemUtility = require(RepStorage:WaitForChild("Shared"):WaitForChild("ItemUtility", 10))
local TierUtility = require(RepStorage:WaitForChild("Shared"):WaitForChild("TierUtility", 10))

local pos_saved = nil
local look_saved = nil

local stealthMode = false
local stealthHight = 110

local RPath = {"Packages", "_Index", "sleitnick_net@0.2.0", "net"}

local PlayerDataReplion = nil

local function GetRemote(name, timeout)
    local currentInstance = RepStorage
    for _, childName in ipairs(RPath) do
        currentInstance = currentInstance:WaitForChild(childName, timeout or 0.5)
        if not currentInstance then return nil end
    end
    return currentInstance:FindFirstChild(name)
end

local function GetHumanoid()
    local Character = LocalPlayer.Character
    if not Character then
        Character = LocalPlayer.CharacterAdded:Wait()
    end
    return Character:FindFirstChildOfClass("Humanoid")
end

local function GetHRP()
    local Character = game.Players.LocalPlayer.Character
    if not Character then
        Character = game.Players.LocalPlayer.CharacterAdded:Wait()
    end
    return Character:WaitForChild("HumanoidRootPart", 5)
end

local function TeleportStealth()
    local hrp = GetHRP()
    
    if hrp and typeof(pos_saved) == "Vector3" and typeof(look_saved) == "Vector3" then
        local targetCFrame = CFrame.new(pos_saved, pos_saved + look_saved)
        hrp.CFrame = targetCFrame * CFrame.new(0, stealthHight, 0)
    end
end

local function TeleportToLookAt()
    local hrp = GetHRP()
    
    hrp.Anchored = false
    if hrp and typeof(pos_saved) == "Vector3" and typeof(look_saved) == "Vector3" then
        local targetCFrame = CFrame.new(pos_saved, pos_saved + look_saved)
        hrp.CFrame = targetCFrame * CFrame.new(0, 0.5, 0)
        
        if stealthMode then
            TeleportStealth()
            wait(0.1)
            hrp.Anchored = true
        end
        
        WindUI:Notify({ Title = "Teleport Sukses!", Duration = 3, Icon = "map-pin", })
    else
        WindUI:Notify({ Title = "Teleport Gagal", Content = "Data posisi tidak valid.", Duration = 3, Icon = "x", })
    end
end

pcall(function()
    local player = game:GetService("Players").LocalPlayer
    
    -- Cek semua koneksi yang terhubung ke event Idled pemain lokal
    for i, v in pairs(getconnections(player.Idled)) do
        if v.Disable then
            v:Disable() -- Menonaktifkan koneksi event
            print("[BloxFishHub Anti-AFK] ON")
        end
    end
end)

local function GetPlayerDataReplion()
    if PlayerDataReplion then return PlayerDataReplion end
    local ReplionModule = RepStorage:WaitForChild("Packages"):WaitForChild("Replion", 10)
    if not ReplionModule then return nil end
    local ReplionClient = require(ReplionModule).Client
    PlayerDataReplion = ReplionClient:WaitReplion("Data", 5)
    return PlayerDataReplion
end

local RF_SellAllItems = GetRemote("RF/SellAllItems", 5)

local function GetFishNameAndRarity(item)
    local name = item.Identifier or "Unknown"
    local rarity = item.Metadata and item.Metadata.Rarity or "COMMON"
    local itemID = item.Id
    
    local itemData = nil
    
    if ItemUtility and itemID then
        pcall(function()
            itemData = ItemUtility:GetItemData(itemID)
            if not itemData then
                local numericID = tonumber(item.Id) or tonumber(item.Identifier)
                if numericID then
                    itemData = ItemUtility:GetItemData(numericID)
                end
            end
        end)
    end
    
    if itemData and itemData.Data and itemData.Data.Name then
        name = itemData.Data.Name
    end
    
    if item.Metadata and item.Metadata.Rarity then
        rarity = item.Metadata.Rarity
    elseif itemData and itemData.Probability and itemData.Probability.Chance and TierUtility then
        local tierObj = nil
        pcall(function()
            tierObj = TierUtility:GetTierFromRarity(itemData.Probability.Chance)
        end)
        
        if tierObj and tierObj.Name then
            rarity = tierObj.Name
        end
    end
    
    return name, rarity
end

local function GetItemMutationString(item)
    if item.Metadata and item.Metadata.Shiny == true then return "Shiny" end
    return item.Metadata and item.Metadata.VariantId or ""
end

local function CensorName(name)
    if not name or type(name) ~= "string" or #name < 1 then
        return "N/A" 
    end
    
    if #name <= 3 then
        return name
    end
    
    local prefix = name:sub(1, 3)
    
    local censureLength = #name - 3
    
    local censorString = string.rep("*", censureLength)
    
    return prefix .. censorString
end

local FishingAreas = {
    ["Ancient Jungle"] = { cframe = Vector3.new(1896.9, 8.4, -578.7), lookup = Vector3.new(0.973, 0.000, 0.229) },
    ["Ancient Ruins"] = { cframe = Vector3.new(6081.4, -585.9, 4634.5), lookup = Vector3.new(-0.619, -0.000, 0.785) },
    ["Ancient Ruins Door "] = { cframe = Vector3.new(6051.0, -538.9, 4386.0), lookup = Vector3.new(-0.000, -0.000, -1.000) },
    ["Christmast Island"] = { cframe = Vector3.new(1175.3,23.5,1545.3), lookup = Vector3.new(-0.787,-0.000,0.616) },
    ["Christmast Cave"] = { cfrane = Vector3.new(743.5,-487.1,8863.5), lookup = Vector3.new(-0.020,-0.000,1.000) },
    ["Classic Event"] = { cframe = Vector3.new(1171.3, 4.0, 2839.4), lookup = Vector3.new(-0.994, 0.000, -0.107) },
    ["Classic Event River "] = { cframe = Vector3.new(1439.7, 46.0, 2778.1), lookup = Vector3.new(0.894, 0.000, -0.448) },
    ["Coral Reefs"] = { cframe = Vector3.new(-2935.1,4.8,2050.9), lookup = Vector3.new(-0.306,-0.000,0.952) },
    ["Crater Island "] = { cframe = Vector3.new(1077.6, 2.8, 5080.9), lookup = Vector3.new(-0.987, 0.000, -0.159) },
    ["Esoteric Deep"] = { cframe = Vector3.new(3202.2, -1302.9, 1432.7), lookup = Vector3.new(0.896, 0.000, -0.444) },
    ["Iron Cavern "] = { cframe = Vector3.new(-8794.5, -585.0, 89.0), lookup = Vector3.new(0.741, -0.000, -0.672) },
    ["Iron Cave"] = { cframe = Vector3.new(-8641.3, -547.5, 162.0), lookup = Vector3.new(1.000, 0.000, -0.016) },
    ["Kohana"] = { cframe = Vector3.new(-367.8, 6.8, 521.9), lookup = Vector3.new(0.000, -0.000, -1.000) },
    ["Kohana Volcano "] = { cframe = Vector3.new(-561.6, 21.1, 158.6), lookup = Vector3.new(-0.403, -0.000, 0.915) },
    ["Sacred Temple "] = { cframe = Vector3.new(1466.6, -22.8, -618.8), lookup = Vector3.new(-0.389, 0.000, 0.921) },
    ["Sisyphus Statue "] = { cframe = Vector3.new(-3715.1, -136.8, -1010.6), lookup = Vector3.new(-0.764, 0.000, 0.646) },
    ["Treasure Room "] = { cframe = Vector3.new(-3604.2, -283.2, -1613.7), lookup = Vector3.new(-0.557, -0.000, -0.831) },
    ["Tropical Grove "] = { cframe = Vector3.new(-2173.3,53.5,3632.3), lookup = Vector3.new(0.729,0.000,0.684) },
    ["Underground Cellar"] = { cframe = Vector3.new(2136.0, -91.2, -699.0), lookup = Vector3.new(-0.000, 0.000, -1.000) }
}
local AreaNames = {}
for name, _ in pairs(FishingAreas) do
    table.insert(AreaNames, name)
end
table.sort(AreaNames)

-- ======================================= Fishing Tab ========================
do
    local FishingTab = Window:Section({
        Title = "Fishing",
        Icon = "fish",
        Locked = false,
    })
    
    local RE_EquipToolFromHotbar = GetRemote("RE/EquipToolFromHotbar")
    local RF_ChargeFishingRod    = GetRemote("RF/ChargeFishingRod")
    local RF_RequestFishingMinigameStarted = GetRemote("RF/RequestFishingMinigameStarted")
    local RE_FishingCompleted    = GetRemote("RE/FishingCompleted")
    local RF_CancelFishingInputs = GetRemote("RF/CancelFishingInputs")
    local RF_UpdateAutoFishingState = GetRemote("RF/UpdateAutoFishingState")
    
    local instantLoopThread = nil
    local blatantFishv1LoopThread = nil
    local blatantFishv2LoopThread = nil
    
    local InstantState = nil
    local blatantV1State = nil
    local blatantV2State = nil
    
    local toggleLegit = nil
    local toggleInstant = nil
    local BlatantV1Toggle = nil
    local BlatantV2Toggle = nil
    
    local minigameDelay = nil
    local cycleDelay = nil
    
    local walkOnWaterConnection = nil
    local isWalkOnWater = false
    local waterPlatform = nil
    
    local autoERodConn = nil
    
    local isNoAnimationActive = false
    local originalAnimator = nil
    local originalAnimateScript = nil
    
    local function WoW()
        if not waterPlatform then
            waterPlatform = Instance.new("Part")
            waterPlatform.Name = "WaterPlatform"
            waterPlatform.Anchored = true
            waterPlatform.CanCollide = true
            waterPlatform.Transparency = 1 
            waterPlatform.Size = Vector3.new(15, 1, 15)
            waterPlatform.Parent = workspace
        end
        if walkOnWaterConnection then walkOnWaterConnection:Disconnect() end
        walkOnWaterConnection = game:GetService("RunService").RenderStepped:Connect(function()
            local character = LocalPlayer.Character
            if not isWalkOnWater or not character then return end
            local hrp = character:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            if not waterPlatform or not waterPlatform.Parent then
                waterPlatform = Instance.new("Part")
                waterPlatform.Name = "WaterPlatform"
                waterPlatform.Anchored = true
                waterPlatform.CanCollide = true
                waterPlatform.Transparency = 1 
                waterPlatform.Size = Vector3.new(15, 1, 15)
                waterPlatform.Parent = workspace
            end
            local rayParams = RaycastParams.new()
            rayParams.FilterDescendantsInstances = {workspace.Terrain}
            rayParams.FilterType = Enum.RaycastFilterType.Include
            rayParams.IgnoreWater = false
            local rayOrigin = hrp.Position + Vector3.new(0, 5, 0)
            local rayDirection = Vector3.new(0, -200, 0)
            local result = workspace:Raycast(rayOrigin, rayDirection, rayParams)
            if result and result.Material == Enum.Material.Water then
                local waterSurfaceHeight = result.Position.Y
                waterPlatform.Position = Vector3.new(hrp.Position.X, waterSurfaceHeight, hrp.Position.Z)
                if hrp.Position.Y < (waterSurfaceHeight + 2) and hrp.Position.Y > (waterSurfaceHeight - 5) then
                    if not UserInputService:IsKeyDown(Enum.KeyCode.Space) then
                        hrp.CFrame = CFrame.new(hrp.Position.X, waterSurfaceHeight + 3.2, hrp.Position.Z)
                    end
                end
            else
                waterPlatform.Position = Vector3.new(hrp.Position.X, -500, hrp.Position.Z)
            end
        end)
    end
    
    local function DisableAnimations()
        local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        local humanoid = GetHumanoid()
        if not humanoid then return end
        local animateScript = character:FindFirstChild("Animate")
        if animateScript and animateScript:IsA("LocalScript") and animateScript.Enabled then
            originalAnimateScript = animateScript.Enabled
            animateScript.Enabled = false
        end
        local animator = humanoid:FindFirstChildOfClass("Animator")
        if animator then
            originalAnimator = animator 
            animator:Destroy()
        end
    end
    
    local function EnableAnimations()
        local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
        local animateScript = character:FindFirstChild("Animate")
        if animateScript and originalAnimateScript ~= nil then
            animateScript.Enabled = originalAnimateScript
        end
        local humanoid = GetHumanoid()
        if not humanoid then return end
        local existingAnimator = humanoid:FindFirstChildOfClass("Animator")
        if not existingAnimator then
            if originalAnimator and not originalAnimator.Parent then
                originalAnimator.Parent = humanoid
            else
                Instance.new("Animator").Parent = humanoid
            end
        end
        originalAnimator = nil
    end
    
    local function OnCharacterAdded(newCharacter)
        if isNoAnimationActive then
            task.wait(0.2)
            DisableAnimations()
        end
    end
    
    local function instantOk()
        RF_ChargeFishingRod:InvokeServer(1, 0.999)
        RF_RequestFishingMinigameStarted:InvokeServer(1, 0.999)
        task.wait(minigameDelay)
        RE_FishingCompleted:FireServer()
        task.wait(0.3)
        RF_CancelFishingInputs:InvokeServer()
    end
    
    local function blatantFishv1()
        task.spawn(function()
            RF_CancelFishingInputs:InvokeServer(1, 0.99)
        end)
        task.spawn(function()
            RF_ChargeFishingRod:InvokeServer(1, 0.99)
        end)
        task.spawn(function()
            task.wait(0.016)
            RF_RequestFishingMinigameStarted:InvokeServer(1, 0.99)
            task.wait(minigameDelay)
            RE_FishingCompleted:FireServer()
        end)
    end
    
    local function blatantFishv2()
        task.spawn(function()
            pcall(function() RF_CancelFishingInputs:InvokeServer() end)
        end)
        task.spawn(function()
            pcall(function() RF_ChargeFishingRod:InvokeServer(1, 0.999) end)
        end)
        task.spawn(function()
            task.wait(0.016)
            pcall(function() RF_RequestFishingMinigameStarted:InvokeServer(1, 0.999) end)
        end)
        task.spawn(function()
            task.wait(minigameDelay)
            pcall(function() RE_FishingCompleted:FireServer() end)
        end)
    end
    
    _G.BloxFish_BlatantActive = false
    
    task.spawn(function()
        local S1, FishingController = pcall(function() return require(game:GetService("ReplicatedStorage").Controllers.FishingController) end)
        if S1 and FishingController then
            local Old_Charge = FishingController.RequestChargeFishingRod
            local Old_Cast = FishingController.SendFishingRequestToServer
            FishingController.RequestChargeFishingRod = function(...)
                if _G.BloxFish_BlatantActive then return end 
                return Old_Charge(...)
            end
            FishingController.SendFishingRequestToServer = function(...)
                if _G.BloxFish_BlatantActive then return false, "Blocked by BloxFishHub" end
                return Old_Cast(...)
            end
        end
    end)
    
    local mt = getrawmetatable(game)
    local old_namecall = mt.__namecall
    setreadonly(mt, false)
    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if _G.BloxFish_BlatantActive and not checkcaller() then
            if method == "InvokeServer" and (self.Name == "RequestFishingMinigameStarted" or self.Name == "ChargeFishingRod" or self.Name == "UpdateAutoFishingState") then
                return nil 
            end
            if method == "FireServer" and self.Name == "FishingCompleted" then
                return nil
            end
        end
        return old_namecall(self, ...)
    end)
    setreadonly(mt, true)
    
    local FishingController = require(RepStorage:WaitForChild("Controllers").FishingController)
    local AutoFishingController = require(RepStorage:WaitForChild("Controllers").AutoFishingController)
    
    local AutoFishState = {
        IsActive = false,
        MinigameActive = false
    }
    
    local SPEED_LEGIT = 0.05
    local legitClickThread = nil
    
    local function performClick()
        if FishingController then
            FishingController:RequestFishingMinigameClick()
            task.wait(SPEED_LEGIT)
        end
    end
    
    local originalRodStarted = FishingController.FishingRodStarted
    FishingController.FishingRodStarted = function(self, arg1, arg2)
        originalRodStarted(self, arg1, arg2)
        if AutoFishState.IsActive and not AutoFishState.MinigameActive then
            AutoFishState.MinigameActive = true
            if legitClickThread then
                task.cancel(legitClickThread)
            end
            legitClickThread = task.spawn(function()
                while AutoFishState.IsActive and AutoFishState.MinigameActive do
                    performClick()
                end
            end)
        end
    end
    
    local originalFishingStopped = FishingController.FishingStopped
    FishingController.FishingStopped = function(self, arg1)
        originalFishingStopped(self, arg1)
        if AutoFishState.MinigameActive then
            AutoFishState.MinigameActive = false
        end
    end
    
    local function ToggleAutoClick(shouldActivate)
        if not FishingController or not AutoFishingController then
            WindUI:Notify({ Title = "Error", Content = "Gagal memuat Fishing Controllers.", Duration = 4, Icon = "x" })
            return
        end
        AutoFishState.IsActive = shouldActivate
        local playerGui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
        local fishingGui = playerGui:FindFirstChild("Fishing") and playerGui.Fishing:FindFirstChild("Main")
        local chargeGui = playerGui:FindFirstChild("Charge") and playerGui.Charge:FindFirstChild("Main")
        if shouldActivate then
            pcall(function() RE_EquipToolFromHotbar:FireServer(1) end)
            pcall(function() RF_UpdateAutoFishingState:InvokeServer(true) end)
            if fishingGui then fishingGui.Visible = false end
            if chargeGui then chargeGui.Visible = false end
        else
            pcall(function() RF_UpdateAutoFishingState:InvokeServer(false) end)
            if legitClickThread then
                task.cancel(legitClickThread) legitClickThread = nil
            end
            AutoFishState.MinigameActive = false
            if fishingGui then fishingGui.Visible = true end
            if chargeGui then chargeGui.Visible = true end
        end
    end
    
    local fishSupport = FishingTab:Tab({
        Title = "Fishing Support",
        TextSize = 20,
        FontWeight = Enum.FontWeight.SemiBold,
    })
    
    local walkonwater = Reg("wlkonwtr", fishSupport:Toggle({
        Title = "Walk On Water",
        Value = false,
        Callback = function(c)
            if c then
                isWalkOnWater = true
                WoW()
            else
                isWalkOnWater = false
                if walkOnWaterConnection then walkOnWaterConnection:Disconnect() walkOnWaterConnection = nil end
                if waterPlatform then waterPlatform:Destroy() waterPlatform = nil end
            end
        end
    }))
    
    local autoERod = Reg("autoerod", fishSupport:Toggle({
        Title = "Auto Equip Rod",
        Value = false,
        Callback = function(b)
            if b then
                if autoERodConn then
                    task.cancel(autoERodConn) autoERodConn = nil
                end
                autoERodConn = task.spawn(function()
                    while b do
                        pcall(function() RE_EquipToolFromHotbar:FireServer(1) end) task.wait(1)
                    end
                end)
            else
                task.cancel(autoERodConn) autoERodConn = nil
            end
        end
    }))
    
    local disAnim = Reg("disAnim", fishSupport:Toggle({
        Title = "Disable Animation",
        Value = false,
        Callback = function(b)
            isNoAnimationActive = b
            if b then
                DisableAnimations()
            else
                EnableAnimations()
            end
        end
    }))
    
    local disNotif = Reg("disNotif", fishSupport:Toggle({
        Title = "Disable Fish Notif",
        Value = false,
        Callback = function(s)
            s = not s
            pcall(function() game:GetService("Players").LocalPlayer.PlayerGui["Small Notification"].Display.Visible = s end)
        end
    }))
    
    local stealthcc = Reg("stealthcc", fishSupport:Input({
        Title = "Stealth Hight",
        Type = "Input",
        Value = tonumber(stealthHight),
        Placeholder = "default: 110",
        Callback = function(s)
            stealthHight = tonumber(s)
        end
    }))
    
    local stealth = Reg("stealth", fishSupport:Toggle({
        Title = "Stealth Mode",
        Value = false,
        Callback = function(state)
            local hrp = GetHRP()
            pos_saved = hrp.Position
            look_saved = hrp.CFrame.LookVector
            stealthMode = state
            if state then
                TeleportToLookAt()
            else
                hrp.Anchored = state
                wait(0.1)
                TeleportToLookAt()
            end
        end
    }))
    
    local fishMethode = FishingTab:Tab({
        Title = "Fishing"
    })
    
    local autoFish = fishMethode:Section({
        Title = "Auto Fishing",
        TextSize = 20,
        FontWeight = Enum.FontWeight.SemiBold,
    })
    
    local slidlegit = Reg("klikd", autoFish:Slider({
        Title = "Legit Click Speed (Delay)",
        Step = 0.01,
        Value = { Min = 0.01, Max = 0.5, Default = SPEED_LEGIT },
        Callback = function(value)
            local newSpeed = tonumber(value)
            if newSpeed and newSpeed >= 0.01 then
                SPEED_LEGIT = newSpeed
            end
        end
    }))
    
    local toggleLegit = Reg("legit", autoFish:Toggle({
        Title = "Auto Fish (Legit)",
        Value = false,
        Callback = function(state)
            ToggleAutoClick(state)
        end
    }))
    
    local InstantFish = fishMethode:Section({
        Title = "Instant Fishing",
        TextSize = 20,
        FontWeight = Enum.FontWeight.SemiBold,
    })
    
    local InstantDelay = Reg("instdelay", InstantFish:Input({
        Title = "Complete Delay",
        Value = tostring(minigameDelay or 1),
        Type = "Input",
        Placeholder = "example : 1",
        Callback = function(s)
            minigameDelay = tonumber(s)
        end
    }))
    
    local toggleInstant = Reg("toginst", InstantFish:Toggle({
        Title = "Instant Fish",
        Value = false,
        Callback = function(state)
            InstantState = state
            _G.BloxFish_BlatantActive = state
            pcall(function() RF_UpdateAutoFishingState:InvokeServer(state) end)
            if state then
                instantLoopThread = task.spawn(function()
                    while InstantState do
                        instantOk()
                        task.wait(0.1) 
                    end
                end)
            else
                if instantLoopThread then task.cancel(instantLoopThread) instantLoopThread = nil end
            end
        end
    }))
    
    local BlatantV1 = fishMethode:Section({
        Title = "BlatantV1 Fishing",
        TextSize = 20,
        FontWeight = Enum.FontWeight.SemiBold,
    })
    
    local BlatantV1Cast = Reg("blatV1cast", BlatantV1:Input({
        Title = "Cast Delay",
        Value = "1.97",
        Type = "Input",
        Placeholder = "example : 1.97",
        Callback = function(s)
            cycleDelay = tonumber(s)
        end
    }))
    
    local BlatantV1Delay = Reg("blatV1delay", BlatantV1:Input({
        Title = "Complete Delay",
        Value = "0.97",
        Type = "Input",
        Placeholder = "example : 0.97",
        Callback = function(s)
            minigameDelay = tonumber(s)
        end
    }))
    
    local BlatantV1Toggle = Reg("togblatv1", BlatantV1:Toggle({
        Title = "BlatantV1 Fish",
        Value = false,
        Callback = function(state)
            blatantV1State = state
            _G.BloxFish_BlatantActive = state
            pcall(function() RF_UpdateAutoFishingState:InvokeServer(state) end)
            if state then
                blatantFishv1LoopThread = task.spawn(function()
                    while blatantV1State do
                        blatantFishv1()
                        task.wait(cycleDelay)
                    end
                end)
            else
                if blatantFishv1LoopThread then task.cancel(blatantFishv1LoopThread) blatantFishv1LoopThread = nil end
            end
        end
    }))
    
    local BlatantV2 = fishMethode:Section({
        Title = "BlatantV2 Fishing",
        TextSize = 20,
        FontWeight = Enum.FontWeight.SemiBold,
    })
    
    local BlatantV2Bait = Reg("blatV2bait", BlatantV2:Input({
        Title = "Bait Delay",
        Value = "0.36",
        Type = "Input",
        Placeholder = "example : 0.36",
        Callback = function(s)
            cycleDelay = tonumber(s)
        end
    }))
    
    local BlatantV2Delay = Reg("blatV2delay", BlatantV2:Input({
        Title = "Complete Delay",
        Value = "0.97",
        Type = "Input",
        Placeholder = "example : 1.265",
        Callback = function(s)
            minigameDelay = tonumber(s)
        end
    }))
    
    local BlatantV2Toggle = Reg("togblatv2", BlatantV2:Toggle({
        Title = "BlatantV2 Fish",
        Value = false,
        Callback = function(state)
            blatantV2State = state
            _G.BloxFish_BlatantActive = state
            pcall(function() RF_UpdateAutoFishingState:InvokeServer(state) end)
            if state then
                blatantFishv2LoopThread = task.spawn(function()
                    while blatantV2State do
                        blatantFishv2()
                        task.wait(cycleDelay + minigameDelay)
                    end
                end)
            else
                if blatantFishv2LoopThread then task.cancel(blatantFishv2LoopThread) blatantFishv2LoopThread = nil end
            end
        end
    }))
    
    -- ==============================
    --   GLOBAL STATE FOR AUTOTRADE
    -- ==============================
    _G.AutoTradeEnabled      = false          -- toggle from UI
    _G.AutoTradeWhitelist   = {}             -- list of allowed item IDs (numbers)
    _G.WebhookURL           = ""             -- user‑provided webhook URL
    _G.WebhookEnabled       = false          -- toggle from UI
    
    -- -------------------------------------------------
    --   UI: Add controls to the existing “Fishing Support” tab
    -- -------------------------------------------------
    do
        local fishSupportTab = nil
        for _, tab in ipairs(Window:GetChildren()) do
            if tab.Title == "Fishing Support" then
                fishSupportTab = tab
                break
            end
        end
        if not fishSupportTab then
            warn("[FinalScriptFishit] Could not locate 'Fishing Support' tab – Auto‑Trade UI not added.")
            return
        end
        
        local autoTradeToggle = Reg("autoTrade",
            fishSupportTab:Toggle({
                Title = "Auto Trade",
                Value = false,
                Callback = function(state)
                    _G.AutoTradeEnabled = state
                    if state then
                        WindUI:Notify({ Title = "Auto Trade", Content = "Enabled", Duration = 2, Icon = "check" })
                    else
                        WindUI:Notify({ Title = "Auto Trade", Content = "Disabled", Duration = 2, Icon = "x" })
                    end
                end,
            })
        )
        
        local whitelistInput = Reg("tradeWhitelist",
            fishSupportTab:Input({
                Title = "Trade Whitelist (IDs)",
                Type = "Input",
                Placeholder = "e.g. 79,76,85   (empty = accept all)",
                Callback = function(text)
                    local list = {}
                    for id in string.gmatch(text, "%d+") do
                        table.insert(list, tonumber(id))
                    end
                    _G.AutoTradeWhitelist = list
                end,
            })
        )
        
        local webhookInput = Reg("webhookURL",
            fishSupportTab:Input({
                Title = "Discord/Slack Webhook URL",
                Type = "Input",
                Placeholder = "https://discord.com/api/webhooks/...",
                Callback = function(url) _G.WebhookURL = url end,
            })
        )
        
        local webhookToggle = Reg("webhookToggle",
            fishSupportTab:Toggle({
                Title = "Enable Trade Webhook",
                Value = false,
                Callback = function(state)
                    _G.WebhookEnabled = state
                    if state and (_G.WebhookURL == "" or not _G.WebhookURL:find("discord.com")) then
                        WindUI:Notify({
                            Title = "Webhook Error",
                            Content = "Please enter a valid Discord webhook URL.",
                            Duration = 4,
                            Icon = "alert-triangle",
                        })
                        _G.WebhookEnabled = false
                    else
                        WindUI:Notify({
                            Title = "Webhook",
                            Content = state and "Enabled" or "Disabled",
                            Duration = 2,
                            Icon = state and "check" or "x",
                        })
                    end
                end,
            })
        )
    end
    
    -- -------------------------------------------------
    --   TRADE REMOTE HANDLING
    -- -------------------------------------------------
    local RE_TradeRequest = GetRemote("RE/TradeRequest")   -- incoming request
    local RE_TradeAccept  = GetRemote("RE/TradeAccept")    -- accept request
    
    if not RE_TradeRequest or not RE_TradeAccept then
        pcall(function()
            local PromptController = require(RepStorage:WaitForChild("Controllers"):WaitForChild("PromptController"))
            if PromptController and PromptController.FirePrompt then
                local oldFirePrompt = PromptController.FirePrompt
                PromptController.FirePrompt = function(self, promptText, ...)
                    if _G.AutoTradeEnabled and typeof(promptText) == "string" and promptText:find("Trade") and promptText:find("from:") then
                        local initiator = string.match(promptText, "from: ([^\n]+)") or "Someone"
                        if RE_TradeAccept then pcall(function() RE_TradeAccept:FireServer(initiator) end) end
                        if _G.WebhookEnabled and _G.WebhookURL ~= "" then
                            sendTradeWebhook(initiator, {})
                        end
                        return Promise.new(function(resolve) resolve(true) end)
                    end
                    return oldFirePrompt(self, promptText, ...)
                end
            end
        end)
    end
    
    -- -------------------------------------------------
    --   AUTO‑TRADE LOGIC
    -- -------------------------------------------------
    local function handleTradeRequest(playerName, itemIds)
        if not _G.AutoTradeEnabled then return end
        if #_G.AutoTradeWhitelist > 0 then
            for _, id in ipairs(itemIds) do
                if not table.find(_G.AutoTradeWhitelist, id) then return end
            end
        end
        if RE_TradeAccept then pcall(function() RE_TradeAccept:FireServer(playerName) end) end
        if _G.WebhookEnabled and _G.WebhookURL ~= "" then
            sendTradeWebhook(playerName, itemIds)
        end
    end
    
    if RE_TradeRequest then
        RE_TradeRequest.OnClientEvent:Connect(function(name, ids)
            handleTradeRequest(name, ids or {})
        end)
    end
    
    -- -------------------------------------------------
    --   WEBHOOK SENDER
    -- -------------------------------------------------
    local HttpService = game:GetService("HttpService")
    
    local function sendTradeWebhook(traderName, itemIds)
        local payload = {
            username = "FishIT Auto‑Trade",
            embeds = {
                {
                    title = "Trade Completed",
                    description = string.format("%s melakukan trade dengan %s", game.Players.LocalPlayer.Name, traderName),
                    color = 0x00FF00,
                    fields = {
                        { name = "Items", value = (#itemIds>0) and table.concat(itemIds, ", ") or "All", inline = true },
                    },
                    timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
                },
            },
        }
        local json = HttpService:JSONEncode(payload)
        pcall(function()
            HttpService:PostAsync(_G.WebhookURL, json, Enum.HttpContentType.ApplicationJson)
        end)
    end
    
    -- End of FinalScriptFishit.lua
