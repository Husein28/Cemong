--=====================================================
-- CATRAZ HUB | AUTOMATIC ONLY (FIX FULL)
--=====================================================

-- LOAD WINDUI
local WindUI = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"
))()

--=====================================================
-- SERVICES
--=====================================================
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer

--=====================================================
-- SAFE REMOTE GETTER
--=====================================================
local function GetRemote(root, path)
    local obj = root
    for seg in string.gmatch(path, "[^/]+") do
        obj = obj and obj:FindFirstChild(seg)
    end
    return obj
end

--=====================================================
-- GAME DEPENDENCIES (FISH IT!)
--=====================================================
local RPath = ReplicatedStorage:WaitForChild("Remotes")

local RF_SellAllItems = GetRemote(RPath, "RF/SellAllItems")
local RE_FavoriteItem = GetRemote(RPath, "RE/FavoriteItem")

--=====================================================
-- REPLION / INVENTORY
--=====================================================
local function GetPlayerDataReplion()
    local replions = ReplicatedStorage:FindFirstChild("Replions")
    if not replions then return nil end
    return replions:FindFirstChild(LocalPlayer.UserId)
end

--=====================================================
-- ITEM UTILITY (SAFE)
--=====================================================
local ItemUtility, TierUtility
pcall(function()
    ItemUtility = require(ReplicatedStorage:WaitForChild("ItemUtility"))
    TierUtility = require(ReplicatedStorage:WaitForChild("TierUtility"))
end)

--=====================================================
-- HELPERS
--=====================================================
local function GetFishNameAndRarity(item)
    local name = item.Name or item.Identifier or "Unknown"
    local rarity = item.Rarity or "Common"
    return name, rarity
end

local function GetItemMutationString(item)
    return (item.Metadata and item.Metadata.Mutation) or "None"
end

local function GetFishCount()
    local replion = GetPlayerDataReplion()
    if not replion then return 0 end

    local ok, inv = pcall(function()
        return replion:GetExpect("Inventory")
    end)
    if not ok or not inv or not inv.Items then return 0 end

    local count = 0
    for _, item in ipairs(inv.Items) do
        if item.Metadata and item.Metadata.Weight then
            count += (item.Count or 1)
        end
    end
    return count
end

--=====================================================
-- UI WINDOW
--=====================================================
local Window = WindUI:CreateWindow({
    Title = "Catraz Hub | Automatic",
    Folder = "CatrazHub",
    Icon = "rbxassetid://124162045221605",
    Theme = "Dark",
    HideSearchBar = true
})

WindUI:Notify({
    Title = "Catraz Hub",
    Content = "Automatic System Loaded",
    Duration = 3
})

--=====================================================
-- CONFIG
--=====================================================
local Config = Window.ConfigManager:CreateConfig("automatic_only")
local Registry = {}

local function Reg(id, el)
    Config:Register(id, el)
    Registry[id] = el
    return el
end

--=====================================================
-- AUTOMATIC TAB
--=====================================================
local automatic = Window:Tab({
    Title = "Automatic",
    Icon = "loader"
})

--=====================================================
-- AUTO SELL SYSTEM
--=====================================================
local autoSellState = false
local autoSellMethod = "Delay"
local autoSellValue = 50
local autoSellThread

local function RunAutoSell()
    if autoSellThread then task.cancel(autoSellThread) end

    autoSellThread = task.spawn(function()
        while autoSellState do
            if not RF_SellAllItems then
                WindUI:Notify({
                    Title = "Error",
                    Content = "Sell remote not found",
                    Duration = 3
                })
                break
            end

            if autoSellMethod == "Delay" then
                RF_SellAllItems:InvokeServer()
                task.wait(math.max(autoSellValue, 1))
            else
                if GetFishCount() >= autoSellValue then
                    RF_SellAllItems:InvokeServer()
                    task.wait(2)
                end
                task.wait(1)
            end
        end
    end)
end

local sellSection = automatic:Section({
    Title = "Auto Sell Fish",
    TextSize = 18
})

sellSection:Dropdown({
    Title = "Method",
    Values = {"Delay", "Count"},
    Value = "Delay",
    Callback = function(v)
        autoSellMethod = v
        if autoSellState then RunAutoSell() end
    end
})

Reg("sell_value", sellSection:Input({
    Title = "Value (Seconds / Count)",
    Value = "50",
    Callback = function(v)
        autoSellValue = tonumber(v) or 50
    end
}))

Reg("sell_toggle", sellSection:Toggle({
    Title = "Enable Auto Sell",
    Value = false,
    Callback = function(state)
        autoSellState = state
        if state then
            RunAutoSell()
        else
            if autoSellThread then task.cancel(autoSellThread) end
        end
    end
}))

--=====================================================
-- AUTO FAVORITE / UNFAVORITE
--=====================================================
local autoFavState = false
local autoUnfavState = false
local favThread, unfavThread

local selectedRarities = {}
local selectedNames = {}
local selectedMutations = {}

local function GetItems(filterFav)
    local replion = GetPlayerDataReplion()
    if not replion then return {} end

    local ok, inv = pcall(function()
        return replion:GetExpect("Inventory")
    end)
    if not ok or not inv or not inv.Items then return {} end

    local result = {}
    for _, item in ipairs(inv.Items) do
        local fav = item.IsFavorite or item.Favorited
        if fav == filterFav then
            local name, rarity = GetFishNameAndRarity(item)
            local mut = GetItemMutationString(item)

            if (#selectedRarities == 0 or table.find(selectedRarities, rarity))
            or (#selectedNames == 0 or table.find(selectedNames, name))
            or (#selectedMutations == 0 or table.find(selectedMutations, mut)) then
                table.insert(result, item.UUID)
            end
        end
    end
    return result
end

local function RunFavorite(state)
    local list = GetItems(not state)
    for _, uuid in ipairs(list) do
        RE_FavoriteItem:FireServer(uuid)
        task.wait(0.3)
    end
end

local favSection = automatic:Section({
    Title = "Auto Favorite / Unfavorite",
    TextSize = 18
})

Reg("rarity", favSection:Dropdown({
    Title = "Rarity",
    Values = {"Common","Uncommon","Rare","Epic","Legendary","Mythic","SECRET"},
    Multi = true,
    Callback = function(v) selectedRarities = v or {} end
}))

Reg("fav_toggle", favSection:Toggle({
    Title = "Enable Auto Favorite",
    Callback = function(state)
        autoFavState = state
        if state then
            favThread = task.spawn(function()
                while autoFavState do
                    RunFavorite(true)
                    task.wait(1)
                end
            end)
        end
    end
}))

Reg("unfav_toggle", favSection:Toggle({
    Title = "Enable Auto Unfavorite",
    Callback = function(state)
        autoUnfavState = state
        if state then
            unfavThread = task.spawn(function()
                while autoUnfavState do
                    RunFavorite(false)
                    task.wait(1)
                end
            end)
        end
    end
}))

--=====================================================
-- END
--=====================================================
