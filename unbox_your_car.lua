local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local teleportEnabled = false
local teleportCoroutine = nil
local waitTime = 1.0
local heightOffset = 2.0
local isRunning = false

local function findMyPlot()
    local plots = game.Workspace:FindFirstChild("Plots")
    if not plots then
        warn("Plots folder not found!")
        return nil
    end
    
    local playerName = LocalPlayer.Name
    
    for _, plot in ipairs(plots:GetChildren()) do
        if plot:IsA("Model") and string.find(plot.Name, playerName) then
            return plot
        end
    end
    
    for _, plot in ipairs(plots:GetChildren()) do
        if plot:IsA("Model") and string.find(plot.Name, "Plot") then
            return plot
        end
    end
    
    warn("No plot found for " .. playerName)
    return nil
end

local function getTargetPaths()
    local myPlot = findMyPlot()
    if not myPlot then return {} end
    
    local floorParts = myPlot:FindFirstChild("PodiumFloorParts")
    if not floorParts then
        warn("PodiumFloorParts not found in plot!")
        return {}
    end
    
    local paths = {}
    local numbers = {8, 7, 6, 5, 4, 3, 2, 1}
    
    for _, num in ipairs(numbers) do
        local part = floorParts:FindFirstChild(tostring(num))
        if part then
            local button = part:FindFirstChild("CollectButton")
            if button and button:IsA("BasePart") then
                table.insert(paths, {
                    plotName = myPlot.Name,
                    partNumber = num,
                    button = button
                })
            end
        end
    end
    
    if #paths == 0 then
        warn("No CollectButtons found in PodiumFloorParts!")
    end
    
    return paths
end

local cachedPaths = nil
local function getCachedPaths()
    if not cachedPaths or #cachedPaths == 0 then
        cachedPaths = getTargetPaths()
    end
    return cachedPaths
end

local function refreshPaths()
    cachedPaths = nil
    return getTargetPaths()
end

local function startTeleportLoop()
    if teleportCoroutine then
        task.cancel(teleportCoroutine)
        teleportCoroutine = nil
    end
    
    local paths = refreshPaths()
    if #paths == 0 then
        showNotification("No targets found!", "Unbox Your Car", 3)
        teleportEnabled = false
        UI.SetValue("teleport_enable", false)
        isRunning = false
        return
    end
    
    isRunning = true
    teleportCoroutine = task.spawn(function()
        while teleportEnabled and isRunning do
            for _, target in ipairs(paths) do
                if not teleportEnabled or not isRunning then 
                    break 
                end
                
                local button = target.button
                local character = LocalPlayer.Character
                local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
                
                if button and button.Parent and humanoidRootPart then
                    local targetPos = button.Position + Vector3.new(0, heightOffset, 0)
                    humanoidRootPart.CFrame = CFrame.new(targetPos.X, targetPos.Y, targetPos.Z)
                    task.wait(waitTime)
                else
                    paths = refreshPaths()
                    if #paths == 0 then
                        break
                    end
                    task.wait(0.5)
                end
            end
            task.wait(0.1)
        end
        isRunning = false
    end)
end

local function stopTeleportLoop()
    teleportEnabled = false
    isRunning = false
    if teleportCoroutine then
        task.cancel(teleportCoroutine)
        teleportCoroutine = nil
    end
end

local function showNotification(message, title, duration)
    if notify then
        notify(message, title or "Unbox Your Car", duration or 2)
    else
        print("[Unbox Your Car] " .. message)
    end
end

UI.AddTab("Unbox Your Car", function(tab)
    local mainSection = tab:Section("Controls", "Left")
    
    mainSection:Toggle("teleport_enable", "Enable Teleport", false, function(state)
        teleportEnabled = state
        if state then
            local testPlot = findMyPlot()
            if not testPlot then
                showNotification("Plot not found!", "Unbox Your Car", 3)
                UI.SetValue("teleport_enable", false)
                teleportEnabled = false
                isRunning = false
                return
            end
            
            showNotification("Teleport Enabled", "Unbox Your Car", 2)
            
            local character = LocalPlayer.Character
            if not character then
                LocalPlayer.CharacterAdded:Wait()
            end
            startTeleportLoop()
        else
            showNotification("Teleport Disabled", "Unbox Your Car", 2)
            stopTeleportLoop()
        end
    end)
    
    local infoSection = tab:Section("Information", "Right")
    
    infoSection:Text("Toggle on/off via checkbox")
    infoSection:Text(" ")
    
    local currentPlot = findMyPlot()
    if currentPlot then
        infoSection:Text("Plot: " .. currentPlot.Name)
    else
        infoSection:Text("Plot: Not found")
    end
    
    infoSection:Spacing()
    infoSection:Text("Speed: 1 second delay")
    infoSection:Spacing()
    infoSection:Text("Game: Unbox Your Car")
    infoSection:Spacing()
    infoSection:Text("by og_ten")
end)

task.wait(0.2)
UI.SetValue("teleport_enable", false)
teleportEnabled = false
isRunning = false

showNotification("Script Loaded Successfully!", "Unbox Your Car", 2)

task.wait(0.5)
local plot = findMyPlot()
if plot then
    showNotification("Found plot: " .. plot.Name, "Unbox Your Car", 2)
else
    showNotification("Plot not found. Check your position.", "Unbox Your Car", 2)
end

local function cleanup()
    stopTeleportLoop()
    isRunning = false
    teleportEnabled = false
    if teleportCoroutine then
        task.cancel(teleportCoroutine)
        teleportCoroutine = nil
    end
    showNotification("Cleanup Complete", "Unbox Your Car", 2)
end

task.spawn(function()
    while true do
        task.wait(2)
        if not teleportEnabled and teleportCoroutine then
            task.cancel(teleportCoroutine)
            teleportCoroutine = nil
            isRunning = false
        end
        if not teleportEnabled and UI.GetValue then
            local currentValue = UI.GetValue("teleport_enable")
            if currentValue == true then
                UI.SetValue("teleport_enable", false)
            end
        end
    end
end)
