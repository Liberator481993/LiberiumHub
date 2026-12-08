-- LIBERIUM HUB | v91.70 | NEON GLASS BRAND REFRESH
pcall(function() warn("[Liberium][BOOT] BOOT_0_ENTRY") end)
local Players = game:GetService("Players")
pcall(function() warn("[Liberium][BOOT] BOOT_1_PLAYERS_SERVICE") end)
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local TextService = game:GetService("TextService")
local TeleportService = game:GetService("TeleportService")
local Stats = game:GetService("Stats")
local Debris = game:GetService("Debris")
pcall(function() warn("[Liberium][BOOT] BOOT_2_SERVICES_READY") end)


pcall(function() warn("[Liberium][BOOT] BOOT_3_DIAGNOSTICS_INIT") end)
-- TEMPORARY V92 BOOT DIAGNOSTICS (remove after final runtime validation).
local BootDiag = {
    Stage = "ENTRY",
    Started = os.clock(),
    Errors = {},
    Gui = nil,
    Status = nil,
    ReportBox = nil,
    LogConnection = nil,
}
local function diagGlobal(name)
    local ok, env = pcall(function()
        if type(getgenv) == "function" then return getgenv() end
        return getfenv()
    end)
    if not ok or type(env) ~= "table" then return nil end
    return env[name]
end
local function diagMark(stage)
    BootDiag.Stage = tostring(stage)
    pcall(function() warn("[Liberium][BOOT] " .. BootDiag.Stage) end)
    if BootDiag.Status then
        pcall(function() BootDiag.Status.Text = "BOOT: " .. BootDiag.Stage end)
    end
end
local function diagCapture(message, messageType)
    if messageType ~= Enum.MessageType.MessageError then return end
    local line = tostring(message)
    if not line:find("Liberium", 1, true) and #BootDiag.Errors >= 8 then
        table.remove(BootDiag.Errors, 1)
    end
    table.insert(BootDiag.Errors, line:sub(1, 420))
    while #BootDiag.Errors > 8 do table.remove(BootDiag.Errors, 1) end
end
local function diagBuildReport()
    local executor = "unknown"
    local identify = diagGlobal("identifyexecutor") or diagGlobal("getexecutorname")
    if type(identify) == "function" then
        local ok, name = pcall(identify)
        if ok and name then executor = tostring(name) end
    end
    local function available(name)
        local value = diagGlobal(name)
        return type(value) == "function" or (name == "Drawing" and type(value) == "table")
    end
    local player = Players and Players.LocalPlayer
    local gui = player and player:FindFirstChildOfClass("PlayerGui")
    local screenGuis = 0
    if gui then
        for _, child in ipairs(gui:GetChildren()) do
            if child:IsA("ScreenGui") then screenGuis += 1 end
        end
    end
    local lines = {
        "LIBERIUM HUB v92 — BOOT REPORT",
        "Stage: " .. tostring(BootDiag.Stage),
        "Elapsed: " .. string.format("%.2f sec", os.clock() - BootDiag.Started),
        "Executor: " .. executor,
        "Platform: " .. (UserInputService.TouchEnabled and "Touch/Mobile" or "Desktop"),
        "PlaceId: " .. tostring(game.PlaceId),
        "Player: " .. (player and player.Name or "nil"),
        "PlayerGui: " .. (gui and "available" or "nil"),
        "ScreenGuis in PlayerGui: " .. tostring(screenGuis),
        "Capabilities:",
        "  getgenv=" .. tostring(type(diagGlobal("getgenv")) == "function"),
        "  setclipboard=" .. tostring(available("setclipboard") or available("toclipboard")),
        "  gethui=" .. tostring(available("gethui")),
        "  request=" .. tostring(available("request") or available("http_request")),
        "  Drawing=" .. tostring(available("Drawing")),
        "  hookmetamethod=" .. tostring(available("hookmetamethod")),
        "  newcclosure=" .. tostring(available("newcclosure")),
        "Errors (" .. tostring(#BootDiag.Errors) .. "):",
    }
    if #BootDiag.Errors == 0 then
        table.insert(lines, "  none captured by LogService")
    else
        for index, message in ipairs(BootDiag.Errors) do
            table.insert(lines, "  " .. tostring(index) .. ". " .. message)
        end
    end
    return table.concat(lines, "\n")
end
local function diagInstall(playerGui)
    if BootDiag.Gui and BootDiag.Gui.Parent then return end

    local screenOk, screen = pcall(function()
        return Instance.new("ScreenGui")
    end)
    if not screenOk or not screen then
        table.insert(BootDiag.Errors, "ScreenGui creation failed: " .. tostring(screen))
        return
    end

    pcall(function() screen.Name = "LiberiumBootDiagnostics" end)
    pcall(function() screen.ResetOnSpawn = false end)
    pcall(function() screen.IgnoreGuiInset = true end)
    pcall(function() screen.DisplayOrder = 10000 end)

    local hosts = {}
    if playerGui then table.insert(hosts, playerGui) end
    local hiddenGui = diagGlobal("gethui")
    if type(hiddenGui) == "function" then
        local hiddenOk, hidden = pcall(hiddenGui)
        if hiddenOk and hidden then table.insert(hosts, hidden) end
    end
    local coreOk, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if coreOk and coreGui then table.insert(hosts, coreGui) end

    local mounted = false
    local mountErrors = {}
    for _, host in ipairs(hosts) do
        local parentOk, parentErr = pcall(function()
            screen.Parent = host
        end)
        if parentOk and screen.Parent == host then
            mounted = true
            break
        end
        table.insert(mountErrors, tostring(parentErr or "parent rejected"))
    end
    if not mounted then
        pcall(function() screen:Destroy() end)
        table.insert(BootDiag.Errors, "GUI mount failed: " .. table.concat(mountErrors, " | "))
        pcall(function() warn("[Liberium][BOOT] GUI mount failed: " .. table.concat(mountErrors, " | ")) end)
        return
    end
    BootDiag.Gui = screen

    -- Build each visual independently: an unsupported optional property must not remove the root GUI.
    local frameOk, frame = pcall(function()
        local item = Instance.new("Frame")
        item.Name = "DiagnosticPanel"
        item.AnchorPoint = Vector2.new(0.5, 1)
        item.Position = UDim2.new(0.5, 0, 1, -12)
        item.Size = UDim2.fromOffset(326, 78)
        item.BackgroundColor3 = Color3.fromRGB(12, 16, 29)
        item.BackgroundTransparency = 0.06
        item.BorderSizePixel = 0
        item.Parent = screen
        return item
    end)
    if not frameOk or not frame then
        diagMark("GUI_MOUNTED_FRAME_FAILED")
        return
    end

    local statusOk, status = pcall(function()
        local item = Instance.new("TextLabel")
        item.Name = "BootStatus"
        item.BackgroundTransparency = 1
        item.Position = UDim2.fromOffset(10, 5)
        item.Size = UDim2.new(1, -20, 0, 24)
        item.Font = Enum.Font.GothamMedium
        item.TextSize = 11
        item.TextColor3 = Color3.fromRGB(240, 242, 255)
        item.TextXAlignment = Enum.TextXAlignment.Left
        item.Text = "LIBERIUM BOOT: " .. BootDiag.Stage
        item.Parent = frame
        return item
    end)
    if statusOk then BootDiag.Status = status end

    local buttonOk, button = pcall(function()
        local item = Instance.new("TextButton")
        item.Name = "CopyReport"
        item.Position = UDim2.fromOffset(10, 39)
        item.Size = UDim2.new(1, -20, 0, 29)
        item.BackgroundColor3 = Color3.fromRGB(155, 104, 255)
        item.BorderSizePixel = 0
        item.Font = Enum.Font.GothamBold
        item.TextSize = 11
        item.TextColor3 = Color3.new(1, 1, 1)
        item.Text = "COPY REPORT"
        item.Parent = frame
        return item
    end)
    if buttonOk and button then
        pcall(function()
            button.Activated:Connect(function()
                local report = diagBuildReport()
                local clipboard = diagGlobal("setclipboard") or diagGlobal("toclipboard")
                local copied = false
                if type(clipboard) == "function" then
                    copied = pcall(clipboard, report)
                end
                if copied then
                    if BootDiag.Status then BootDiag.Status.Text = "REPORT COPIED • SEND IT HERE" end
                    button.Text = "COPY AGAIN"
                    return
                end

                -- Fallback uses a plain TextLabel, not TextBox, for executor compatibility.
                pcall(function()
                    local old = frame:FindFirstChild("ReportText")
                    if old then old:Destroy() end
                    local reportLabel = Instance.new("TextLabel")
                    reportLabel.Name = "ReportText"
                    reportLabel.BackgroundColor3 = Color3.fromRGB(7, 9, 18)
                    reportLabel.TextColor3 = Color3.fromRGB(240, 242, 255)
                    reportLabel.TextXAlignment = Enum.TextXAlignment.Left
                    reportLabel.TextYAlignment = Enum.TextYAlignment.Top
                    reportLabel.TextWrapped = true
                    reportLabel.Font = Enum.Font.Code
                    reportLabel.TextSize = 10
                    reportLabel.Text = report
                    reportLabel.Position = UDim2.fromOffset(10, 73)
                    reportLabel.Size = UDim2.new(1, -20, 0, 190)
                    reportLabel.Parent = frame
                    frame.Size = UDim2.fromOffset(326, 282)
                end)
                if BootDiag.Status then BootDiag.Status.Text = "REPORT SHOWN BELOW • SEND SCREENSHOT" end
                button.Text = "REFRESH REPORT"
            end)
        end)
    end
end

pcall(function() warn("[Liberium][BOOT] BOOT_4_DIAGNOSTIC_FUNCTIONS_READY") end)
pcall(function()
    local logService = game:GetService("LogService")
    BootDiag.LogConnection = logService.MessageOut:Connect(diagCapture)
end)


-- Mount diagnostics before waiting for LocalPlayer/PlayerGui; prefer executor UI roots.
pcall(function() diagInstall(nil) end)
pcall(function() warn("[Liberium][BOOT] BOOT_5_BEFORE_LOCAL_PLAYER") end)
-- Delta can execute during the first moments of client startup.
-- Wait briefly for the local player and PlayerGui instead of indexing nil or yielding forever.
local LocalPlayer = Players.LocalPlayer
local playerWaitDeadline = os.clock() + 15
while not LocalPlayer and os.clock() < playerWaitDeadline do
    task.wait(0.1)
    LocalPlayer = Players.LocalPlayer
end
if not LocalPlayer then
    warn("[Liberium] Startup stopped: LocalPlayer was not available.")
    return
end
diagMark("LOCAL_PLAYER_READY")
pcall(function() warn("[Liberium][BOOT] BOOT_6_LOCAL_PLAYER_READY") end)

local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
if not PlayerGui then
    PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 15)
end
if not PlayerGui then
    warn("[Liberium] Startup stopped: PlayerGui was not available.")
    return
end
diagMark("PLAYER_GUI_READY")
pcall(function() warn("[Liberium][BOOT] BOOT_7_PLAYER_GUI_READY") end)
diagInstall(PlayerGui)
pcall(function() warn("[Liberium][BOOT] BOOT_8_DIAGNOSTIC_GUI_INSTALL_RETURNED") end)

local THEME = { Background = Color3.fromRGB(7, 9, 18), Element = Color3.fromRGB(17, 21, 37), Accent = Color3.fromRGB(155, 104, 255), Accent2 = Color3.fromRGB(70, 222, 255), Text = Color3.fromRGB(247, 248, 255), SubText = Color3.fromRGB(147, 160, 189), Stroke = Color3.fromRGB(112, 117, 178), Surface = Color3.fromRGB(12, 16, 29), Good = Color3.fromRGB(92, 239, 183) }
local FAST = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SLOW = TweenInfo.new(0.3, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
local function create(c, p, ch) local i = Instance.new(c) for k, v in pairs(p or {}) do i[k]=v end for _, x in ipairs(ch or {}) do x.Parent=i end return i end
local function tween(i, inf, p) local t = TweenService:Create(i, inf, p) t:Play() return t end
local function corner(r) return create("UICorner", {CornerRadius=UDim.new(0,r)}) end
local function stroke(t, tr) return create("UIStroke", {Color=THEME.Stroke,Thickness=t,Transparency=tr,ApplyStrokeMode=Enum.ApplyStrokeMode.Border}) end
local function pad(p) return create("UIPadding", {PaddingTop=UDim.new(0,p),PaddingBottom=UDim.new(0,p),PaddingLeft=UDim.new(0,p),PaddingRight=UDim.new(0,p)}) end
local function label(p) p.BackgroundTransparency=1 p.Font=p.Font or Enum.Font.GothamMedium p.TextSize=p.TextSize or 13 p.TextColor3=p.TextColor3 or THEME.Text p.TextXAlignment=p.TextXAlignment or Enum.TextXAlignment.Left return create("TextLabel", p) end
local function hover(b, t, id, ov) b.MouseEnter:Connect(function() tween(t,FAST,{BackgroundTransparency=ov}) end) b.MouseLeave:Connect(function() tween(t,FAST,{BackgroundTransparency=id}) end) end

-- Stop the previous hub before acquiring shared Lighting effects.
if getgenv().LiberiumCleanup then pcall(getgenv().LiberiumCleanup) getgenv().LiberiumCleanup = nil end

local blur = Lighting:FindFirstChild("LiberiumBlur")
if not blur then blur = Instance.new("BlurEffect", Lighting) blur.Name = "LiberiumBlur" end
blur.Size = 10 blur.Enabled = true

local uiToggle, NotificationManager, UIToggle, overheadTracker, aimMarker, roleHUD, win, characterAddedConnection
local Hotkeys, coinTracker, farmHudGui, farmHudLabel
local currentSession, canFarmNow
local VisualOptimizer, Crosshair, crosshairObj, SessionManager, AestheticsManager, StatsTracker, statsObj, eventLogger, logGui, TargetHUD, targetHUD, Stabilizer
local MovementUtility, movementObj, MovementPlus, movementPlus, AntiCoin, antiCoinObj, BoxFarm, boxFarm, ESPManager, advancedESP, LootTracker, lootObj, FOVCircle, fovObj, TracerEffect, SkeletonVisualizer, skeletonObj, weaponTracker
local getTouchPart
local Dropdown
local stopTracerHooks
local colorFromName

local staleRoleFolder = Workspace:FindFirstChild("LibHUD") if staleRoleFolder then pcall(function() staleRoleFolder:Destroy() end) end
local isRunning = true
getgenv().LiberiumCleanup = function()
    isRunning = false
    if BootDiag.LogConnection then pcall(function() BootDiag.LogConnection:Disconnect() end) end
    if BootDiag.Gui then pcall(function() BootDiag.Gui:Destroy() end) BootDiag.Gui = nil end
    if characterAddedConnection then pcall(function() characterAddedConnection:Disconnect() end) characterAddedConnection = nil end
    if Hotkeys then pcall(function() Hotkeys.Destroy() end) end
    if currentSession then
        currentSession.destroyed = true
        for _, connection in ipairs(currentSession.connections or {}) do pcall(function() connection:Disconnect() end) end
        currentSession = nil
    end
    if coinTracker then pcall(function() coinTracker:Destroy() end) end
    if farmHudGui then pcall(function() farmHudGui:Destroy() end) farmHudGui = nil farmHudLabel = nil end
    if blur then pcall(function() blur:Destroy() end) end
    if uiToggle then pcall(function() uiToggle:Destroy() end) end
    if NotificationManager then pcall(function() NotificationManager.Destroy() end) end
    if overheadTracker then pcall(function() overheadTracker:Destroy() end) end
    if aimMarker then pcall(function() aimMarker:Destroy() end) end
    if boxFarm then pcall(function() boxFarm:Destroy() end) end
    if antiCoinObj then pcall(function() antiCoinObj:Destroy() end) end
    if advancedESP then pcall(function() advancedESP:Destroy() end) end
    if roleHUD then pcall(function() roleHUD:Destroy() end) end
    if eventLogger then pcall(function() eventLogger:Destroy() end) end
    if logGui then pcall(function() logGui:Destroy() end) end
    if VisualOptimizer then pcall(function() VisualOptimizer.OptimizeVisuals(false) end) end
    if crosshairObj then pcall(function() crosshairObj:Destroy() end) end
    if SessionManager then pcall(function() SessionManager.StopAntiAFK() end) pcall(function() if SessionManager.Destroy then SessionManager.Destroy() end end) end
    if Stabilizer then pcall(function() Stabilizer.Stop() end) end
    if AestheticsManager then pcall(function() AestheticsManager.Destroy() end) end
    if statsObj then pcall(function() statsObj:Destroy() end) end
    if targetHUD then pcall(function() targetHUD:Destroy() end) end
    if movementPlus then pcall(function() movementPlus:Destroy() end) end
    if movementObj then pcall(function() movementObj:Destroy() end) end
    if lootObj then pcall(function() lootObj:Destroy() end) end
    if fovObj then pcall(function() fovObj:Destroy() end) end
    if stopTracerHooks then pcall(stopTracerHooks) end
    if TracerEffect then pcall(function() TracerEffect.DestroyAll() end) end
    if skeletonObj then pcall(function() skeletonObj:Destroy() end) end
    if weaponTracker then pcall(function() weaponTracker:Destroy() end) end
    if win then pcall(function() win:Destroy() end) end
end

local CFG = {
    MaxSpeed = 62, AutoFarm = false, AutoFling = false,
    ESP_Outline = false, ESP_Fill = false, ESP_Name = false, ESP_Distance = false, LootESP = false,
    AntiFling = true, PredictionStyle = "Classic", Prediction = false, ProjSpeed = 100,
    OptimizeFPS = false, Crosshair = false, AntiAFK = false, ShowStats = true,
    WalkSpeed = 16, JumpPower = 50, Noclip = false,
    InfiniteJump = false, Fly = false, FlySpeed = 60, Spin = false, SpinSpeed = 12, CustomGravity = false, GravityValue = 196.2,
    CameraNoclip = false, Bhop = false, BhopPower = 5, AntiCoin = false,
    GlitchEnabled = false, GlitchMax = 120, GlitchAcceleration = 60,
    BoxESP = false, ChamsESP = false, TracersESP = false, RadarESP = false, ESPMaxDistance = 250,
    FOVCircle = false, FOVRadius = 150, FOVColor = "Purple",
    SkeletonESP = false, SkeletonColor = "Purple", ShaderPreset = "Default", LocalAura = "None",
    Tracers = false, TracerColor = "Yellow",
    AutoPickup = false, PickupRange = 300, BoxName = "", BoxCurrency = "Auto", BoxDelay = 1, BoxAuto = false, BoxAnimation = false, MinServerPlayers = 10, UITheme = "Midnight", UIAccent = "Violet", ConfigSchemaVersion = 2
}
local roles = {} currentSession = nil canFarmNow = false
local KILLER_ROLES = { murderer = true, zombie = true, killer = true }
local function normalizeRoleName(role)
    if type(role) == "table" then
        role = role.Role or role.role or role.RoleName or role.roleName or role.PlayerRole or role.playerRole or role.Name or role.name or role.Value or role.value
    end
    if typeof(role) == "Instance" then role = role.Name end
    if type(role) ~= "string" then return nil end
    local key = string.lower(role):gsub("[%s_%-]", "")
    if key:find("murderer", 1, true) or key == "murder" then return "murderer" end
    if key:find("sheriff", 1, true) then return "sheriff" end
    if key:find("hero", 1, true) then return "hero" end
    if key:find("innocent", 1, true) then return "innocent" end
    if key:find("survivor", 1, true) then return "survivor" end
    if key:find("zombie", 1, true) then return "zombie" end
    if key:find("killer", 1, true) then return "killer" end
    return nil
end
local function getPlayerRoleData(tbl, player)
    if type(tbl) ~= "table" or not player then return nil end
    local uid = player.UserId
    local uidText = tostring(uid)
    local data = tbl[uid] or tbl[uidText] or tbl[player.Name] or tbl[player] 
    if data ~= nil then return data end
    local wantedName = string.lower(player.Name)
    for key, value in pairs(tbl) do
        if string.lower(tostring(key)) == wantedName or tostring(key) == uidText then return value end
        if type(value) == "table" then
            local valueId = value.UserId or value.userId or value.UserID or value.userID
            local valueName = value.Name or value.name or value.PlayerName or value.playerName
            if (valueId ~= nil and tostring(valueId) == uidText) or (type(valueName) == "string" and string.lower(valueName) == wantedName) then
                return value
            end
        end
    end
    return nil
end
local function readExplicitRole(container)
    if not container then return nil end
    local fieldRole = nil
    local attributeNames = {"Role", "role", "RoleName", "roleName", "PlayerRole", "playerRole", "MM2Role", "CurrentRole"}
    for _, attributeName in ipairs(attributeNames) do
        local ok, attributeValue = pcall(function() return container:GetAttribute(attributeName) end)
        if ok then
            local role = normalizeRoleName(attributeValue)
            if role and role ~= "innocent" then return role end
            if role then fieldRole = role end
        end
    end
    -- Specific role flags must beat a generic/default Innocent value. Hero is a real
    -- MM2 round role and must retain its own yellow ESP instead of inheriting green.
    local priorityGroups = {
        {"murderer", {"IsMurderer", "isMurderer", "Murderer", "murderer", "IsKiller", "isKiller", "Killer", "killer"}},
        {"sheriff", {"IsSheriff", "isSheriff", "Sheriff", "sheriff"}},
        {"hero", {"IsHero", "isHero", "Hero", "hero"}},
        {"zombie", {"IsZombie", "isZombie", "Zombie", "zombie"}},
        {"survivor", {"IsSurvivor", "isSurvivor", "Survivor", "survivor"}},
        {"innocent", {"IsInnocent", "isInnocent", "Innocent", "innocent"}}
    }
    local fallbackFlag = nil
    for _, group in ipairs(priorityGroups) do
        local roleName, flags = group[1], group[2]
        for _, flagName in ipairs(flags) do
            local ok, flagValue = pcall(function() return container:GetAttribute(flagName) end)
            if ok and flagValue == true then
                if roleName ~= "innocent" then return roleName end
                fallbackFlag = fallbackFlag or roleName
            end
        end
    end
    local childRole = nil
    for _, child in ipairs(container:GetChildren()) do
        if child:IsA("BoolValue") and child.Value == true then
            for _, group in ipairs(priorityGroups) do
                for _, flagName in ipairs(group[2]) do
                    if child.Name == flagName then
                        if group[1] ~= "innocent" then return group[1] end
                        fallbackFlag = fallbackFlag or group[1]
                    end
                end
            end
        end
        local childName = string.lower(child.Name)
        if childName == "role" or childName == "rolename" or childName == "playerrole" or childName == "mm2role" then
            local value
            if child:IsA("StringValue") then value = child.Value
            elseif child:IsA("ObjectValue") and child.Value then value = child.Value.Name end
            local role = normalizeRoleName(value)
            if role and role ~= "innocent" then return role end
            if role then childRole = role end
        end
    end
    return childRole or fieldRole or fallbackFlag
end
local ROLE_FLAG_GROUPS = {
    { role = "murderer", flags = {"IsMurderer", "isMurderer", "Murderer", "murderer", "IsKiller", "isKiller", "Killer", "killer"} },
    { role = "sheriff", flags = {"IsSheriff", "isSheriff", "Sheriff", "sheriff"} },
    { role = "hero", flags = {"IsHero", "isHero", "Hero", "hero"} },
    { role = "innocent", flags = {"IsInnocent", "isInnocent", "Innocent", "innocent"} },
    { role = "survivor", flags = {"IsSurvivor", "isSurvivor", "Survivor", "survivor"} },
    { role = "zombie", flags = {"IsZombie", "isZombie", "Zombie", "zombie"} },
}
local ROLE_FIELDS = {"Role", "role", "RoleName", "roleName", "PlayerRole", "playerRole", "CurrentRole", "currentRole", "TeamRole", "teamRole"}
local ROLE_NESTED_FIELDS = {"Data", "data", "PlayerData", "playerData", "State", "state"}
local function roleFromFlags(data)
    if type(data) ~= "table" then return nil end
    for _, group in ipairs(ROLE_FLAG_GROUPS) do
        for _, flag in ipairs(group.flags) do
            if data[flag] == true then return group.role end
        end
    end
    for _, nestedKey in ipairs(ROLE_NESTED_FIELDS) do
        local nested = data[nestedKey]
        if type(nested) == "table" then
            for _, group in ipairs(ROLE_FLAG_GROUPS) do
                for _, flag in ipairs(group.flags) do
                    if nested[flag] == true then return group.role end
                end
            end
        end
    end
    return nil
end
local function roleFromFields(data)
    if type(data) ~= "table" then return normalizeRoleName(data) end
    local fallback = nil
    for _, field in ipairs(ROLE_FIELDS) do
        local role = normalizeRoleName(data[field])
        if role and role ~= "innocent" then return role end
        if role then fallback = fallback or role end
    end
    for _, nestedKey in ipairs(ROLE_NESTED_FIELDS) do
        local nested = data[nestedKey]
        if type(nested) == "table" then
            for _, field in ipairs(ROLE_FIELDS) do
                local role = normalizeRoleName(nested[field])
                if role and role ~= "innocent" then return role end
                if role then fallback = fallback or role end
            end
        end
    end
    return fallback
end
local function resolvePlayerRole(tbl, player)
    if not player then return nil, nil end
    local data = getPlayerRoleData(tbl, player)
    local fieldRole = roleFromFields(data)
    local flaggedRole = roleFromFlags(data)
    local explicitRole = readExplicitRole(player)
    local characterRole = player.Character and readExplicitRole(player.Character) or nil
    -- Use a specific role over a generic Innocent marker, since Hero can inherit
    -- Innocent metadata from the round payload while retaining its own role flag.
    if fieldRole and fieldRole ~= "innocent" then return fieldRole, data end
    if flaggedRole and flaggedRole ~= "innocent" then return flaggedRole, data end
    if explicitRole and explicitRole ~= "innocent" then return explicitRole, data end
    if characterRole and characterRole ~= "innocent" then return characterRole, data end
    return fieldRole or flaggedRole or explicitRole or characterRole, data
end
local function isKillerRole(role) return KILLER_ROLES[normalizeRoleName(role)] == true end

Hotkeys = (function() local HK = {} HK._binds = {} HK._connection = nil local function onInputBegan(input, gameProcessed) if gameProcessed then return end if input.UserInputType ~= Enum.UserInputType.Keyboard then return end local callbacks = HK._binds[input.KeyCode] if not callbacks then return end for _, callback in ipairs(callbacks) do task.spawn(function() pcall(callback) end) end end function HK.Bind(keyCode, callback) local list = HK._binds[keyCode] if not list then list = {} HK._binds[keyCode] = list end table.insert(list, callback) if not HK._connection then HK._connection = UserInputService.InputBegan:Connect(onInputBegan) end return function() local idx = table.find(list, callback) if idx then table.remove(list, idx) end end end function HK.Destroy() if HK._connection then HK._connection:Disconnect() HK._connection = nil end table.clear(HK._binds) end return HK end)()

local ConfigManager = (function() local DEFAULT_FOLDER = "DashboardConfig" local DEFAULT_FILE = "settings" local CM = {} CM.__index = CM local function hasFunction(name) local ok, v = pcall(function() return getfenv()[name] end) return ok and typeof(v) == "function" end local function callGlobal(name, ...) return getfenv()[name](...) end local function isFiniteNumber(n) return n == n and n ~= math.huge and n ~= -math.huge end local function isArray(t) local count = 0 for key in pairs(t) do if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then return false end count += 1 end return count == #t end local function sanitize(value, depth, seen) local vType = typeof(value) if vType == "string" or vType == "boolean" then return value elseif vType == "number" then return isFiniteNumber(value) and value or nil elseif vType == "Color3" then return { __type = "Color3", R = value.R, G = value.G, B = value.B } elseif vType == "Vector2" then return { __type = "Vector2", X = value.X, Y = value.Y } elseif vType == "table" then if depth >= 32 or seen[value] then return nil end seen[value] = true local res = {} if isArray(value) then for i = 1, #value do res[i] = sanitize(value[i], depth + 1, seen) or false end else for k, v in pairs(value) do if type(k) == "string" or type(k) == "number" then local c = sanitize(v, depth + 1, seen) if c ~= nil then res[tostring(k)] = c end end end end seen[value] = nil return res end return nil end local function restore(value, depth) if type(value) ~= "table" or depth >= 32 then return value end if value.__type == "Color3" then return Color3.new(value.R, value.G, value.B) elseif value.__type == "Vector2" then return Vector2.new(value.X, value.Y) end local res = {} for k, v in pairs(value) do res[k] = restore(v, depth + 1) end return res end function CM.new() local self = setmetatable({}, CM) self._folder = DEFAULT_FOLDER self._memory = {} self._canWrite = hasFunction("writefile") self._canRead = hasFunction("readfile") self._canMakeFolder = hasFunction("makefolder") self._canCheckFolder = hasFunction("isfolder") return self end function CM:_normalizeName(fileName) local name = type(fileName) == "string" and fileName or DEFAULT_FILE name = name:gsub("[^%w_%-%.]", "_") if name == "" or name == "." or name == ".." then name = DEFAULT_FILE end if name:sub(-5):lower() ~= ".json" then name ..= ".json" end return name end function CM:_path(name) return self._folder .. "/" .. name end function CM:_ensureFolder() if not self._canMakeFolder then return end pcall(function() if not (hasFunction("isfolder") and callGlobal("isfolder", self._folder)) then callGlobal("makefolder", self._folder) end end) end function CM:Save(tbl, fileName) local clean = sanitize(tbl, 0, {}) if not clean then return false end local ok, json = pcall(HttpService.JSONEncode, HttpService, clean) if not ok then return false end local name = self:_normalizeName(fileName) self._memory[name] = json if not self._canWrite then return false end self:_ensureFolder() local okW = pcall(function() callGlobal("writefile", self:_path(name), json) end) return okW end function CM:Load(fileName) local name = self:_normalizeName(fileName) if self._canRead then local ok, contents = pcall(function() local p = self:_path(name) if hasFunction("isfile") and not callGlobal("isfile", p) then return nil end return callGlobal("readfile", p) end) if ok and type(contents) == "string" and contents ~= "" then local okD, dec = pcall(HttpService.JSONDecode, HttpService, contents) if okD and type(dec) == "table" then local okR, rest = pcall(restore, dec, 0) if okR and type(rest) == "table" then self._memory[name] = contents return rest end end end end local cached = self._memory[name] if cached then local okD, dec = pcall(HttpService.JSONDecode, HttpService, cached) if okD then return restore(dec, 0) end end return {} end return CM end)()

local InterceptSolver = (function() local API = {} function API.solve(targetPos, targetVel, originPos, speed) if type(speed) ~= "number" or speed <= 0 then return nil, nil end local speedSq = speed * speed local velSq = targetVel:Dot(targetVel) local D = targetPos - originPos local a = velSq - speedSq local h = D:Dot(targetVel) local c = D:Dot(D) if c < 1e-6 then return targetPos, 0 end local t if math.abs(a) < 1e-6 then if math.abs(h) < 1e-6 or h >= 0 then return nil, nil end t = -c / (2 * h) else local disc = h * h - a * c if disc < 0 then return nil, nil end local root = math.sqrt(disc) local t1 = (-h + root) / a local t2 = (-h - root) / a local best = math.huge if t1 > 0 and t1 < best then best = t1 end if t2 > 0 and t2 < best then best = t2 end if best == math.huge then return nil, nil end t = best end if not t or t ~= t or t <= 0 or t == math.huge then return nil, nil end return targetPos + targetVel * t, t end return API end)()

local RoleHUD = (function()
    local API = {}; API.__index = API
    local COLORS = {
        murderer = Color3.fromRGB(255, 50, 50), killer = Color3.fromRGB(255, 50, 50), zombie = Color3.fromRGB(255, 50, 50),
        sheriff = Color3.fromRGB(50, 120, 255), hero = Color3.fromRGB(255, 230, 0),
        innocent = Color3.fromRGB(65, 220, 105), survivor = Color3.fromRGB(65, 220, 105)
    }
    function API.new(provider)
        return setmetatable({ _provider = provider, _hl = {}, _state = {}, _conns = {}, _running = false, _container = nil, _runToken = 0 }, API)
    end
    function API:_update(player, tbl)
        local role, data = resolvePlayerRole(tbl, player)
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local dead = (type(data) == "table" and (data.Dead == true or data.IsDead == true or data.isDead == true)) or not hum or hum.Health <= 0
        local color = role and COLORS[role]
        local hl = self._hl[player]
        if not color or dead or not char or not char.Parent then
            if hl then hl.Enabled = false end
            self._state[player] = nil
            return
        end
        if not hl or not hl.Parent or self._state[player] ~= color then
            if hl then pcall(function() hl:Destroy() end) end
            hl = Instance.new("Highlight")
            hl.Name = "LiberiumRoleHighlight"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Parent = self._container
            self._hl[player] = hl
            self._state[player] = color
        end
        if not CFG.ESP_Fill and not CFG.ESP_Outline then
            if hl then hl.Enabled = false end
            return
        end
        -- Re-apply both colors on every refresh; fill and outline must never drift apart.
        hl.Adornee = char
        hl.FillColor = color
        hl.OutlineColor = color
        hl.FillTransparency = CFG.ESP_Fill and 0.42 or 1
        hl.OutlineTransparency = CFG.ESP_Outline and 0 or 1
        hl.Enabled = CFG.ESP_Fill or CFG.ESP_Outline
    end
    function API:_step()
        local ok, tbl = pcall(self._provider)
        if not ok or type(tbl) ~= "table" then return end
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then self:_update(player, tbl) end
        end
    end
    function API:Start()
        if self._running then return end
        self._running = true
        self._runToken += 1
        local token = self._runToken
        if not self._container or not self._container.Parent then
            local stale = Workspace:FindFirstChild("LibHUD")
            if stale then pcall(function() stale:Destroy() end) end
            self._container = Instance.new("Folder")
            self._container.Name = "LibHUD"
            self._container.Parent = Workspace
        end
        table.insert(self._conns, Players.PlayerRemoving:Connect(function(player)
            if self._hl[player] then pcall(function() self._hl[player]:Destroy() end) end
            self._hl[player] = nil; self._state[player] = nil
        end))
        task.spawn(function()
            while self._running and self._runToken == token and isRunning do
                self:_step()
                task.wait(0.25)
            end
        end)
    end
    function API:Stop()
        self._running = false
        self._runToken += 1
        for _, connection in ipairs(self._conns) do pcall(function() connection:Disconnect() end) end
        table.clear(self._conns)
        for player, hl in pairs(self._hl) do
            if hl then pcall(function() hl:Destroy() end) end
            self._hl[player] = nil
            self._state[player] = nil
        end
    end
    function API:Destroy()
        self:Stop()
        for player, hl in pairs(self._hl) do pcall(function() hl:Destroy() end); self._hl[player] = nil end
        table.clear(self._state)
        if self._container then pcall(function() self._container:Destroy() end); self._container = nil end
    end
    function API:Refresh()
        local ok, roleData = pcall(self._provider)
        if ok and type(roleData) == "table" then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer then self:_update(player, roleData) end
            end
        else
            for player, hl in pairs(self._hl) do
                local color = self._state[player]
                if hl and color then
                    hl.FillColor = color; hl.OutlineColor = color
                    hl.FillTransparency = CFG.ESP_Fill and 0.42 or 1
                    hl.OutlineTransparency = CFG.ESP_Outline and 0 or 1
                    hl.Enabled = CFG.ESP_Fill or CFG.ESP_Outline
                end
            end
        end
    end
    return API
end)()

local OverheadTracker = (function() local OT = {} OT.__index = OT local DEFAULT_ROLE_COLORS = { murderer = Color3.fromRGB(255, 70, 70), killer = Color3.fromRGB(255, 70, 70), zombie = Color3.fromRGB(255, 70, 70), sheriff = Color3.fromRGB(70, 140, 255), hero = Color3.fromRGB(255, 230, 0), innocent = Color3.fromRGB(65, 220, 105), survivor = Color3.fromRGB(70, 220, 110) } local STUDS_PER_METER = 3.571 local ROLE_LABELS = { murderer = "Murderer", sheriff = "Sheriff", hero = "Hero", innocent = "Innocent", survivor = "Survivor", zombie = "Zombie", killer = "Killer" } local DEFAULTS = { MaxDistance = 150, UpdateInterval = 0.2, AlwaysOnTop = true, AutoStart = true, LabelSize = Vector2.new(130, 24), HeadOffset = Vector3.new(0, 2.5, 0), TextSize = 14, Font = Enum.Font.GothamBold, DistanceUnit = "m" } local function byDepth(a, b) return a.Depth < b.Depth end local function setShown(entry, shown) if entry.Shown ~= shown then entry.Shown = shown entry.Gui.Enabled = shown end end local function applyLevel(entry, level) if entry.Level ~= level then entry.Level = level entry.Gui.SizeOffset = Vector2.new(0, level * 1) end end local function createEntry(head, opts) local gui = Instance.new("BillboardGui") gui.Name = "OverheadTracker" gui.Adornee = head gui.AlwaysOnTop = opts.AlwaysOnTop gui.Size = UDim2.fromOffset(opts.LabelSize.X, opts.LabelSize.Y) gui.StudsOffset = opts.HeadOffset gui.LightInfluence = 0 gui.ResetOnSpawn = false gui.ClipsDescendants = false gui.Active = false gui.Enabled = false gui.Parent = head local label = Instance.new("TextLabel") label.Name = "Label" label.Size = UDim2.fromScale(1,1) label.BackgroundColor3 = Color3.fromRGB(15,15,22) label.BackgroundTransparency = 0.45 label.BorderSizePixel = 0 label.Font = opts.Font label.TextSize = opts.TextSize label.TextColor3 = Color3.fromRGB(200,200,210) label.TextXAlignment = Enum.TextXAlignment.Center label.TextYAlignment = Enum.TextYAlignment.Center label.Text = "" label.Parent = gui local stroke = Instance.new("UIStroke") stroke.Color = Color3.fromRGB(200,200,210) stroke.Thickness = 1.5 stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border stroke.Parent = label return { Gui = gui, Label = label, Stroke = stroke, Head = head, Shown = false, Level = 0, LastText = nil, Color = nil, ScreenX = 0, ScreenY = 0, AdjY = 0, Depth = 0 } end function OT.new(getRoleFunction, options) local opts = table.clone(DEFAULTS) for key, value in pairs(options or {}) do opts[key] = value end local self = setmetatable({ _getRoles = getRoleFunction, _options = opts, _roleColors = DEFAULT_ROLE_COLORS, _colorCache = {}, _records = {}, _connections = {}, _heartbeat = nil, _elapsed = 0, _visible = false, _destroyed = false, _lastRoles = {}, _scratch = {} }, OT) table.insert(self._connections, Players.PlayerAdded:Connect(function(player) self:_trackPlayer(player) end)) table.insert(self._connections, Players.PlayerRemoving:Connect(function(player) self:_untrackPlayer(player) end)) for _, player in ipairs(Players:GetPlayers()) do self:_trackPlayer(player) end return self end function OT:_isCurrent(record, generation) return not self._destroyed and self._records[record.Player] == record and record.Generation == generation end function OT:_clearCharacter(record) record.Generation += 1 for _, connection in ipairs(record.CharConnections) do connection:Disconnect() end table.clear(record.CharConnections) local entry = record.Entry if entry then record.Entry = nil entry.Gui:Destroy() end end function OT:_setupCharacter(record, character) if self._destroyed or not self._visible or not character or record.Player.Character ~= character then return end self:_clearCharacter(record) local generation = record.Generation task.spawn(function() local ok, err = pcall(function() local head = character:WaitForChild("Head", 10) if not head or not self:_isCurrent(record, generation) or record.Player.Character ~= character then return end local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 5) if not self:_isCurrent(record, generation) or record.Player.Character ~= character then return end if humanoid and humanoid.Health <= 0 then return end record.Entry = createEntry(head, self._options) if humanoid then table.insert(record.CharConnections, humanoid.Died:Once(function() if self:_isCurrent(record, generation) then self:_clearCharacter(record) end end)) end end) end) end function OT:_trackPlayer(player) if player == LocalPlayer or self._records[player] or self._destroyed then return end local record = { Player = player, Entry = nil, Generation = 0, PlayerConnections = {}, CharConnections = {} } self._records[player] = record table.insert(record.PlayerConnections, player.CharacterAdded:Connect(function(character) self:_setupCharacter(record, character) end)) table.insert(record.PlayerConnections, player.CharacterRemoving:Connect(function() self:_clearCharacter(record) end)) if player.Character then self:_setupCharacter(record, player.Character) end end function OT:_untrackPlayer(player) local record = self._records[player] if not record then return end self._records[player] = nil self:_clearCharacter(record) for _, connection in ipairs(record.PlayerConnections) do connection:Disconnect() end table.clear(record.PlayerConnections) end function OT:_fetchRoles() local ok, result = pcall(self._getRoles) if ok and type(result) == "table" then self._lastRoles = result return result end return self._lastRoles end function OT:_colorFor(roleText) local color = self._colorCache[roleText] if not color then color = self._roleColors[string.lower(roleText)] or Color3.fromRGB(200,200,210) self._colorCache[roleText] = color end return color end function OT:_update() local opts = self._options local camera = workspace.CurrentCamera if not camera then return end local character = LocalPlayer.Character local root = character and character:FindFirstChild("HumanoidRootPart") local origin = root and root.Position or camera.CFrame.Position local roles = self:_fetchRoles() local maxDistance = opts.MaxDistance local onScreenEntries = self._scratch table.clear(onScreenEntries) for _, record in pairs(self._records) do local entry = record.Entry if entry then local head = entry.Head if not head.Parent then self:_clearCharacter(record) continue end local position = head.Position local distance = (position - origin).Magnitude local role = resolvePlayerRole(roles, record.Player) if distance > maxDistance then setShown(entry, false) applyLevel(entry, 0) continue end local showName = CFG.ESP_Name local showDist = CFG.ESP_Distance local playerName = record.Player.DisplayName ~= record.Player.Name and record.Player.DisplayName or record.Player.Name local distText = math.floor(distance / STUDS_PER_METER + 0.5) .. "m" if not showName and not showDist then setShown(entry, false) applyLevel(entry, 0) continue end local finalText = "" if showName and showDist then finalText = playerName .. " [" .. distText .. "]" elseif showName then finalText = playerName elseif showDist then finalText = distText end if entry.LastText ~= finalText then entry.LastText = finalText entry.Label.Text = finalText end local color = role and self:_colorFor(ROLE_LABELS[role] or role) or Color3.fromRGB(200,200,210) if entry.Color ~= color then entry.Color = color entry.Label.TextColor3 = color entry.Stroke.Color = color end setShown(entry, true) local screen, onScreen = camera:WorldToViewportPoint(position) if onScreen then entry.ScreenX = screen.X entry.ScreenY = screen.Y entry.Depth = screen.Z table.insert(onScreenEntries, entry) else applyLevel(entry, 0) end end end local count = #onScreenEntries if count == 0 then return end table.sort(onScreenEntries, byDepth) local width, height = opts.LabelSize.X, opts.LabelSize.Y local maxLevels = 4 for i = 1, count do local entry = onScreenEntries[i] local level = 0 while level < maxLevels do local y = entry.ScreenY - level * height local blocked = false for j = 1, i - 1 do local other = onScreenEntries[j] if math.abs(entry.ScreenX - other.ScreenX) < width and math.abs(y - other.AdjY) < height then blocked = true break end end if not blocked then break end level += 1 end entry.AdjY = entry.ScreenY - level * height applyLevel(entry, level) end end function OT:_onHeartbeat(dt) self._elapsed += dt if self._elapsed < self._options.UpdateInterval then return end self._elapsed = 0 if not self._visible then return end pcall(self._update, self) end function OT:_hideAll() for _, record in pairs(self._records) do local entry = record.Entry if entry then setShown(entry, false) end end end function OT:Start()
    if self._destroyed or self._heartbeat then return end
    self._elapsed = self._options.UpdateInterval
    self._visible = true
    for _, record in pairs(self._records) do
        local character = record.Player.Character
        if character then self:_setupCharacter(record, character) end
    end
    self._heartbeat = RunService.Heartbeat:Connect(function(dt) self:_onHeartbeat(dt) end)
end function OT:Stop()
    if self._heartbeat then self._heartbeat:Disconnect() self._heartbeat = nil end
    if not self._visible then return end
    self._visible = false
    for _, record in pairs(self._records) do self:_clearCharacter(record) end
end function OT:Destroy() if self._destroyed then return end self._destroyed = true if self._heartbeat then self._heartbeat:Disconnect() self._heartbeat = nil end for _, connection in ipairs(self._connections) do connection:Disconnect() end table.clear(self._connections) for player in pairs(table.clone(self._records)) do self:_untrackPlayer(player) end table.clear(self._scratch) table.clear(self._colorCache) self._lastRoles = {} self._getRoles = function() return {} end end return OT end)()

Stabilizer = (function() local CONFIG = { LinearThreshold = 1000, LinearSafe = 250, AngularThreshold = 1000, AngularSafe = 50, DampRate = 14, IgnoreVerticalInFreefall = true } local ignored = setmetatable({}, {__mode = "k"}) local damping = setmetatable({}, {__mode = "k"}) local API = {} local function damp(v, thr, sf, al, st, k, igY) local y = igY and v.Y or 0 local f = igY and Vector3.new(v.X,0,v.Z) or v local m = f.Magnitude if not st[k] then if m <= thr then return nil end st[k] = true end if m <= sf * 1.05 then st[k] = false return nil end local nm = m + (sf - m) * al local d = f.Unit * nm return igY and Vector3.new(d.X, y, d.Z) or d end local function step(dt) local char = LocalPlayer.Character if not char then return end local root = char:FindFirstChild("HumanoidRootPart") if not root or ignored[char] then return end local st = damping[root] or {linear=false, angular=false} damping[root] = st local al = 1 - math.exp(-CONFIG.DampRate * dt) local hum = char:FindFirstChildOfClass("Humanoid") local ff = CONFIG.IgnoreVerticalInFreefall and hum and hum:GetState() == Enum.HumanoidStateType.Freefall local l = damp(root.AssemblyLinearVelocity, CONFIG.LinearThreshold, CONFIG.LinearSafe, al, st, "linear", ff) if l then root.AssemblyLinearVelocity = l end local a = damp(root.AssemblyAngularVelocity, CONFIG.AngularThreshold, CONFIG.AngularSafe, al, st, "angular", false) if a then root.AssemblyAngularVelocity = a end end function API.Start() if not API._conn then API._conn = RunService.Heartbeat:Connect(step) end end function API.Stop() if API._conn then API._conn:Disconnect() API._conn = nil end end return API end)()

NotificationManager = (function() local NM = {} local CONFIG = { Width = 200, MinHeight = 36, MaxHeight = 100, VerticalPadding = 8, Padding = 6, MarginRight = 12, MarginTop = 12, MaxVisible = 6, DefaultDuration = 4, DisplayOrder = 1000, SlideDistance = 40, Font = Enum.Font.GothamMedium, TextSize = 12, TextInsetLeft = 14, TextInsetRight = 10, BackgroundColor = Color3.fromRGB(18, 18, 28), TextColor = Color3.fromRGB(240, 240, 250), BackgroundTransparency = 0.2, StrokeTransparency = 0.35, TweenIn = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), TweenOut = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), Reflow = TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out) } local TYPES = { Info = Color3.fromRGB(140, 90, 255), Success = Color3.fromRGB(70, 210, 120), Error = Color3.fromRGB(240, 75, 90) } local TYPE_LOOKUP = { info = "Info", success = "Success", error = "Error" } local screenGui = nil local stack = {} local function getGui() if screenGui and screenGui.Parent then return screenGui end local pg = PlayerGui local gui = Instance.new("ScreenGui") gui.Name = "NotificationManager" gui.ResetOnSpawn = false gui.IgnoreGuiInset = false gui.DisplayOrder = CONFIG.DisplayOrder gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling gui.Parent = pg screenGui = gui return gui end local function measureHeight(text) local ok, size = pcall(TextService.GetTextSize, TextService, text, CONFIG.TextSize, CONFIG.Font, Vector2.new(CONFIG.Width - CONFIG.TextInsetLeft - CONFIG.TextInsetRight, 10000)) if not ok then return CONFIG.MinHeight end return math.clamp(math.ceil(size.Y) + CONFIG.VerticalPadding * 2, CONFIG.MinHeight, CONFIG.MaxHeight) end local function play(entry, instance, info, goal) if entry.Destroyed then return nil end local tween = TweenService:Create(instance, info, goal) entry.Tweens[tween] = true tween.Completed:Once(function() entry.Tweens[tween] = nil end) tween:Play() return tween end local function cancelTweens(entry) for tween in pairs(table.clone(entry.Tweens)) do pcall(function() tween:Cancel() end) end table.clear(entry.Tweens) entry.ReflowTween = nil end local function cancelTimer(entry) if entry.Timer then pcall(task.cancel, entry.Timer) entry.Timer = nil end end local function destroyEntry(entry) if entry.Destroyed then return end entry.Destroyed = true cancelTimer(entry) cancelTweens(entry) for _, c in ipairs(entry.Connections) do c:Disconnect() end table.clear(entry.Connections) local i = table.find(stack, entry) if i then table.remove(stack, i) end if entry.Slot then entry.Slot:Destroy() end end local function reflow() local y = CONFIG.MarginTop for _, entry in ipairs(stack) do local target = UDim2.new(1, -CONFIG.MarginRight, 0, y) if not entry.Placed then entry.Placed = true entry.Slot.Position = target else if entry.ReflowTween then entry.ReflowTween:Cancel() end entry.ReflowTween = play(entry, entry.Slot, CONFIG.Reflow, { Position = target }) end y += entry.Height + CONFIG.Padding end end local function fade(entry, show) local info = show and CONFIG.TweenIn or CONFIG.TweenOut for _, t in ipairs(entry.Targets) do play(entry, t[1], info, { [t[2]] = show and t[3] or 1 }) end end local function dismiss(entry) if entry.Destroyed or entry.Dismissing then return end entry.Dismissing = true cancelTimer(entry) cancelTweens(entry) play(entry, entry.Toast, CONFIG.TweenOut, { Position = UDim2.fromOffset(CONFIG.SlideDistance / 2, 0) }) fade(entry, false) task.delay(CONFIG.TweenOut.Time + 0.05, function() if entry.Destroyed then return end destroyEntry(entry) reflow() end) end local function createEntry(gui, text, typeName) local accent = TYPES[typeName] local height = measureHeight(text) local slot = Instance.new("Frame") slot.Name = "NotificationSlot" slot.AnchorPoint = Vector2.new(1, 0) slot.Size = UDim2.fromOffset(CONFIG.Width, height) slot.BackgroundTransparency = 1 slot.BorderSizePixel = 0 slot.Parent = gui local toast = Instance.new("Frame") toast.Name = "Toast" toast.Size = UDim2.fromScale(1, 1) toast.Position = UDim2.fromOffset(CONFIG.SlideDistance, 0) toast.BackgroundColor3 = CONFIG.BackgroundColor toast.BackgroundTransparency = 1 toast.BorderSizePixel = 0 toast.Active = false toast.Parent = slot create("UICorner", {CornerRadius=UDim.new(0,8),Parent=toast}) local stroke = create("UIStroke",{Color=accent,Thickness=1.5,Transparency=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Parent=toast}) local bar = create("Frame",{Name="Accent",AnchorPoint=Vector2.new(0,0.5),Position=UDim2.new(0,6,0.5,0),Size=UDim2.new(0,3,1,-12),BackgroundColor3=accent,BackgroundTransparency=1,BorderSizePixel=0,Parent=toast}) create("UICorner",{CornerRadius=UDim.new(1,0),Parent=bar}) local label = create("TextLabel",{Name="Message",BackgroundTransparency=1,Position=UDim2.fromOffset(CONFIG.TextInsetLeft,0),Size=UDim2.new(1,-(CONFIG.TextInsetLeft+CONFIG.TextInsetRight),1,0),Font=CONFIG.Font,TextSize=CONFIG.TextSize,TextColor3=CONFIG.TextColor,TextTransparency=1,TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Center,TextWrapped=true,TextTruncate=Enum.TextTruncate.AtEnd,Text=text,Parent=toast}) return { Slot = slot, Toast = toast, Height = height, Placed = false, Dismissing = false, Destroyed = false, Timer = nil, ReflowTween = nil, Tweens = {}, Connections = {}, Targets = { { toast, "BackgroundTransparency", CONFIG.BackgroundTransparency }, { stroke, "Transparency", CONFIG.StrokeTransparency }, { bar, "BackgroundTransparency", 0 }, { label, "TextTransparency", 0 } } } end function NM.Notify(text, notifType, duration) local ok, result = pcall(function() local message = tostring(text or "") local typeName = TYPE_LOOKUP[string.lower(tostring(notifType or "info"))] or "Info" local lifetime = math.max(0.5, tonumber(duration) or CONFIG.DefaultDuration) local gui = getGui() local entry = createEntry(gui, message, typeName) table.insert(stack, 1, entry) local active = 0 for _, other in ipairs(stack) do if not other.Dismissing then active += 1 end end if active > CONFIG.MaxVisible then for i = #stack, 1, -1 do if not stack[i].Dismissing then dismiss(stack[i]) break end end end reflow() play(entry, entry.Toast, CONFIG.TweenIn, { Position = UDim2.fromOffset(0, 0) }) fade(entry, true) table.insert(entry.Connections, entry.Toast.InputBegan:Connect(function(input) local it = input.UserInputType if it == Enum.UserInputType.MouseButton1 or it == Enum.UserInputType.Touch then dismiss(entry) end end)) entry.Timer = task.delay(lifetime, function() entry.Timer = nil dismiss(entry) end) return { Dismiss = function() dismiss(entry) end } end) if not ok then warn("[NotificationManager] " .. tostring(result)) return nil end return result end function NM.Clear() for i = #stack, 1, -1 do destroyEntry(stack[i]) end end function NM.Destroy() NM.Clear() if screenGui then screenGui:Destroy() screenGui = nil end end return NM end)()

UIToggle = (function() local UT = {} UT.__index = UT local DEFAULTS = { Keybind = Enum.KeyCode.RightShift, ButtonSize = 56, DragThreshold = 8, DisplayOrder = 2001, ZIndex = 1000, AlwaysShowButton = false, AccentColor = Color3.fromRGB(140, 90, 255), Parent = nil, OnToggle = nil } local PRESS_TWEEN = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) function UT:_connect(signal, callback) local c = signal:Connect(function(...) local ok, err = pcall(callback, ...) if not ok then warn("[UIToggle] " .. tostring(err)) end end) table.insert(self._connections, c) return c end function UT:_tweenScale(target) if not self._scale then return end if self._scaleTween then self._scaleTween:Cancel() end local t = TweenService:Create(self._scale, PRESS_TWEEN, { Scale = target }) self._scaleTween = t t:Play() end function UT:_setButtonPosition(position) local gui, button = self._gui, self._button if not (gui and button) then return end local width, height = button.AbsoluteSize.X, button.AbsoluteSize.Y local right = math.clamp(position.X + width, width, math.max(width, gui.AbsoluteSize.X)) local bottom = math.clamp(position.Y + height, height, math.max(height, gui.AbsoluteSize.Y)) button.Position = UDim2.fromOffset(right, bottom) end function UT:_refreshIcon() if self._slash then self._slash.Visible = not self._mainGui.Enabled end if self._stroke then self._stroke.Transparency = self._mainGui.Enabled and 0.12 or 0.48 end if self._button then self._button.BackgroundColor3 = self._mainGui.Enabled and Color3.fromRGB(37,27,61) or Color3.fromRGB(15,28,43); self._button.BackgroundTransparency = self._mainGui.Enabled and 0.08 or 0.18 end end function UT:_buildButton() local opts = self._options local size = opts.ButtonSize local z = opts.ZIndex local parent = opts.Parent or PlayerGui local gui = Instance.new("ScreenGui") gui.Name = "UIToggleButton" gui.ResetOnSpawn = false gui.IgnoreGuiInset = false gui.DisplayOrder = opts.DisplayOrder gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling gui.Enabled = UserInputService.TouchEnabled or opts.AlwaysShowButton gui.Parent = parent self._gui = gui local button = Instance.new("TextButton") button.Name = "ToggleButton" button.AutoButtonColor = false button.Text = "" button.AnchorPoint = Vector2.new(1, 1) button.Position = UDim2.new(1, -16, 1, -16) button.Size = UDim2.fromOffset(size, size) button.BackgroundColor3 = Color3.fromRGB(37,27,61) button.BackgroundTransparency = 0.08 button.BorderSizePixel = 0 button.ZIndex = z button.Parent = gui self._button = button create("UICorner", {CornerRadius=UDim.new(1,0),Parent=button}) create("UIGradient", {Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(58,38,91)),ColorSequenceKeypoint.new(0.55,Color3.fromRGB(28,42,72)),ColorSequenceKeypoint.new(1,Color3.fromRGB(16,61,72))}),Rotation=42,Parent=button}) local stroke = create("UIStroke",{Color=opts.AccentColor,Thickness=2.2,Transparency=0.12,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Parent=button}) self._stroke = stroke local scale = Instance.new("UIScale") scale.Parent = button self._scale = scale local eye = create("Frame",{Name="Eye",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(26,16),BackgroundTransparency=1,Active=false,ZIndex=z+1,Parent=button}) create("UICorner",{CornerRadius=UDim.new(1,0),Parent=eye}) create("UIStroke",{Color=opts.AccentColor,Thickness=2,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Parent=eye}) create("Frame",{Name="Pupil",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(8,8),BackgroundColor3=Color3.fromRGB(239,248,255),BorderSizePixel=0,Active=false,ZIndex=z+2,Parent=eye}) local pupil = eye:FindFirstChild("Pupil") create("UICorner",{CornerRadius=UDim.new(1,0),Parent=pupil}) local slash = create("Frame",{Name="Slash",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(3,34),Rotation=-45,BackgroundColor3=THEME.Accent2,BorderSizePixel=0,Active=false,ZIndex=z+3,Parent=button}) create("UICorner",{CornerRadius=UDim.new(1,0),Parent=slash}) self._slash = slash self:_refreshIcon() self:_bindButtonInput() self:_connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function() self:_setButtonPosition(button.AbsolutePosition) end) self:_connect(UserInputService:GetPropertyChangedSignal("TouchEnabled"), function() gui.Enabled = UserInputService.TouchEnabled or opts.AlwaysShowButton end) end function UT:_bindButtonInput() local button = self._button local threshold = self._options.DragThreshold local activeInput = nil local dragStart = Vector3.zero local buttonStart = Vector2.zero local moved = false self:_connect(button.InputBegan, function(input) if activeInput then return end local it = input.UserInputType if it ~= Enum.UserInputType.MouseButton1 and it ~= Enum.UserInputType.Touch then return end activeInput = input dragStart = input.Position buttonStart = button.AbsolutePosition moved = false self:_tweenScale(0.9) end) self:_connect(UserInputService.InputChanged, function(input) if not activeInput then return end local isTouch = input == activeInput local isMouseDrag = activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement if not (isTouch or isMouseDrag) then return end local delta = input.Position - dragStart if not moved and delta.Magnitude >= threshold then moved = true end if moved then self:_setButtonPosition(buttonStart + Vector2.new(delta.X, delta.Y)) end end) self:_connect(UserInputService.InputEnded, function(input) if not activeInput then return end local isTouch = input == activeInput local isMouseUp = activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1 if not (isTouch or isMouseUp) then return end local wasTap = not moved activeInput = nil moved = false self:_tweenScale(1) if wasTap then self:Toggle() end end) end function UT.new(mainGui, options) local opts = table.clone(DEFAULTS) for k, v in pairs(options or {}) do opts[k] = v end local self = setmetatable({ _mainGui = mainGui, _options = opts, _connections = {}, _destroyed = false, _gui = nil, _button = nil, _stroke = nil, _slash = nil, _scale = nil, _scaleTween = nil }, UT) self:_connect(UserInputService.InputBegan, function(input, gameProcessed) if gameProcessed then return end if input.KeyCode == opts.Keybind then self:Toggle() end end) self:_connect(mainGui:GetPropertyChangedSignal("Enabled"), function() self:_refreshIcon() if typeof(opts.OnToggle) == "function" then opts.OnToggle(mainGui.Enabled) end end) self:_connect(mainGui.Destroying, function() self:Destroy() end) local ok, err = pcall(self._buildButton, self) if not ok then warn("[UIToggle] button build failed: " .. tostring(err)) end return self end function UT:SetVisible(visible) if self._destroyed then return end pcall(function() self._mainGui.Enabled = visible end) end function UT:Toggle() if self._destroyed then return end self:SetVisible(not self._mainGui.Enabled) end function UT:Destroy() if self._destroyed then return end self._destroyed = true for _, c in ipairs(self._connections) do c:Disconnect() end table.clear(self._connections) if self._scaleTween then self._scaleTween:Cancel() self._scaleTween = nil end if self._gui then self._gui:Destroy() end self._gui, self._button, self._stroke, self._slash, self._scale = nil, nil, nil, nil, nil self._options.OnToggle = nil end return UT end)()

VisualOptimizer = (function() local VO = {} local EFFECT_CLASSES = { "ParticleEmitter", "Smoke", "Fire", "Sparkles" } local OPTIMIZED = { GlobalShadows = false, EnvironmentDiffuseScale = 0, WaterWaveSize = 0 } local BATCH_SIZE = 500 local isEnabled = false local runToken = 0 local effectCache = setmetatable({}, { __mode = "k" }) local settingsCache = nil local addedConnection = nil local function isEffect(inst) for _, className in ipairs(EFFECT_CLASSES) do if inst:IsA(className) then return true end end return false end local function disableEffect(inst) pcall(function() if effectCache[inst] == nil then effectCache[inst] = inst.Enabled end inst.Enabled = false end) end local function getTerrain() return Workspace:FindFirstChildOfClass("Terrain") end local function applyOptimized() runToken += 1 local myToken = runToken if not settingsCache then settingsCache = {} pcall(function() settingsCache.GlobalShadows = Lighting.GlobalShadows settingsCache.EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale end) pcall(function() local terrain = getTerrain() if terrain then settingsCache.WaterWaveSize = terrain.WaterWaveSize end end) end pcall(function() Lighting.GlobalShadows = OPTIMIZED.GlobalShadows Lighting.EnvironmentDiffuseScale = OPTIMIZED.EnvironmentDiffuseScale end) pcall(function() local terrain = getTerrain() if terrain then terrain.WaterWaveSize = OPTIMIZED.WaterWaveSize end end) addedConnection = Workspace.DescendantAdded:Connect(function(inst) if isEffect(inst) then disableEffect(inst) end end) task.spawn(function() local count = 0 for _, inst in ipairs(Workspace:GetDescendants()) do if runToken ~= myToken then return end if isEffect(inst) then disableEffect(inst) end count += 1 if count % BATCH_SIZE == 0 then task.wait() end end end) end local function restoreOriginal() runToken += 1 if addedConnection then addedConnection:Disconnect() addedConnection = nil end for inst, original in pairs(effectCache) do pcall(function() if inst.Parent then inst.Enabled = original end end) effectCache[inst] = nil end if settingsCache then pcall(function() if settingsCache.GlobalShadows ~= nil then Lighting.GlobalShadows = settingsCache.GlobalShadows end if settingsCache.EnvironmentDiffuseScale ~= nil then Lighting.EnvironmentDiffuseScale = settingsCache.EnvironmentDiffuseScale end end) pcall(function() local terrain = getTerrain() if terrain and settingsCache.WaterWaveSize ~= nil then terrain.WaterWaveSize = settingsCache.WaterWaveSize end end) settingsCache = nil end end function VO.OptimizeVisuals(enable) enable = enable == true if enable == isEnabled then return end isEnabled = enable if enable then applyOptimized() else restoreOriginal() end end function VO.IsEnabled() return isEnabled end return VO end)()

Crosshair = (function() local CH = {} CH.__index = CH local DEFAULT_COLOR = Color3.fromRGB(255, 255, 255) local HIT_COLOR = Color3.fromRGB(255, 50, 50) local DEFAULT_SIZE = 20 local THICKNESS = 2 local DOT_SIZE = 3 local HIT_SPREAD = 4 local FLASH_TIME = 0.1 local FLASH_INFO = TweenInfo.new(FLASH_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) local function createLine(name, parent) local line = Instance.new("Frame") line.Name = name line.Active = false line.Selectable = false line.AnchorPoint = Vector2.new(0.5, 0.5) line.BorderSizePixel = 0 line.BackgroundColor3 = DEFAULT_COLOR line.ZIndex = 2 local stroke = Instance.new("UIStroke") stroke.Thickness = 1 stroke.Color = Color3.fromRGB(0, 0, 0) stroke.Transparency = 0.5 stroke.Parent = line line.Parent = parent return line end function CH.new(parentGui, options) options = options or {} local self = setmetatable({}, CH) self._color = options.Color or DEFAULT_COLOR self._visible = true self._hideCursor = false self._flashToken = 0 self._tweens = {} self._connections = {} self._destroyed = false self._previousCursorState = UserInputService.MouseIconEnabled local gui = Instance.new("ScreenGui") gui.Name = "Crosshair" gui.IgnoreGuiInset = true gui.ResetOnSpawn = false gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling gui.DisplayOrder = 50 gui.Enabled = false gui.Parent = parentGui self._gui = gui local root = Instance.new("Frame") root.Name = "Root" root.AnchorPoint = Vector2.new(0.5, 0.5) root.Position = UDim2.fromScale(0.5, 0.5) root.Size = UDim2.fromOffset(0, 0) root.BackgroundTransparency = 1 root.Active = false root.Selectable = false root.Parent = gui self._root = root self._lines = { Top = createLine("Top", root), Bottom = createLine("Bottom", root), Left = createLine("Left", root), Right = createLine("Right", root) } local dot = createLine("Dot", root) dot.Size = UDim2.fromOffset(DOT_SIZE, DOT_SIZE) dot.Position = UDim2.fromOffset(0, 0) dot.Visible = options.ShowDot ~= false self._dot = dot self:SetSize(options.Size or DEFAULT_SIZE) self:SetColor(self._color) self:SetVisible(false) return self end function CH:_targets(spread) local gap = self._gap + spread local length = self._length local offset = gap + length / 2 return { Top = { Position = UDim2.fromOffset(0, -offset), Size = UDim2.fromOffset(THICKNESS, length) }, Bottom = { Position = UDim2.fromOffset(0, offset),  Size = UDim2.fromOffset(THICKNESS, length) }, Left   = { Position = UDim2.fromOffset(-offset, 0), Size = UDim2.fromOffset(length, THICKNESS) }, Right  = { Position = UDim2.fromOffset(offset, 0),  Size = UDim2.fromOffset(length, THICKNESS) } } end function CH:_applyLayout() local targets = self:_targets(0) for name, line in pairs(self._lines) do line.Position = targets[name].Position line.Size = targets[name].Size end end function CH:_cancelTweens() for _, tween in ipairs(self._tweens) do pcall(function() tween:Cancel() end) end table.clear(self._tweens) for _, conn in ipairs(self._connections) do pcall(function() conn:Disconnect() end) end table.clear(self._connections) end function CH:_tweenTo(color, spread) local targets = self:_targets(spread) local first for name, line in pairs(self._lines) do local tween = TweenService:Create(line, FLASH_INFO, { BackgroundColor3 = color, Position = targets[name].Position }) table.insert(self._tweens, tween) tween:Play() first = first or tween end local dotTween = TweenService:Create(self._dot, FLASH_INFO, { BackgroundColor3 = color }) table.insert(self._tweens, dotTween) dotTween:Play() return first end function CH:SetColor(color) if self._destroyed then return end self._color = color if self._flashing then return end for _, line in pairs(self._lines) do line.BackgroundColor3 = color end self._dot.BackgroundColor3 = color end function CH:SetSize(pixels) if self._destroyed then return end pixels = math.max(pixels, 2) self._size = pixels self._gap = math.floor(pixels * 0.4) self._length = math.max(math.floor(pixels * 0.6), 2) if not self._flashing then self:_applyLayout() end end function CH:SetVisible(visible) if self._destroyed then return end self._visible = visible == true self._root.Visible = self._visible self._gui.Enabled = self._visible end function CH:FlashHit() if self._destroyed or not self._visible then return end self._flashToken += 1 local token = self._flashToken self:_cancelTweens() self._flashing = true local outTween = self:_tweenTo(HIT_COLOR, HIT_SPREAD) local conn conn = outTween.Completed:Connect(function() if conn then conn:Disconnect() end if self._destroyed or self._flashToken ~= token then return end self:_cancelTweens() local backTween = self:_tweenTo(self._color, 0) local backConn backConn = backTween.Completed:Connect(function() if backConn then backConn:Disconnect() end if self._destroyed or self._flashToken ~= token then return end self._flashing = false self:SetColor(self._color) self:_applyLayout() end) table.insert(self._connections, backConn) end) table.insert(self._connections, conn) end function CH:Destroy() if self._destroyed then return end self._destroyed = true self._flashToken += 1 self:_cancelTweens() pcall(function() self._gui:Destroy() end) end return CH end)()

SessionManager = (function() local SM = {} local AFK_INTERVAL = 60 local SERVER_LIST_URL = "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Desc&limit=100" local afkToken = 0 local afkRunning = false local isTeleporting = false local teleportFailedConnection SM.Notify = function(msg) if NotificationManager then NotificationManager.Notify(msg, "Error", 4) end end local function getLocalPlayer() return Players.LocalPlayer end local function getHumanoid() local player = getLocalPlayer() local character = player and player.Character if not character or not character.Parent then return nil end local humanoid = character:FindFirstChildOfClass("Humanoid") if humanoid and humanoid.Health > 0 then return humanoid end return nil end local function doAfkAction() local ok = pcall(function() local VirtualUser = game:GetService("VirtualUser") VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.new(0, 0)) end) if ok then return end pcall(function() local humanoid = getHumanoid() if humanoid then humanoid.Jump = true end end) end function SM.StartAntiAFK() if afkRunning then return end afkRunning = true afkToken += 1 local myToken = afkToken task.spawn(function() while afkRunning and afkToken == myToken do for _ = 1, AFK_INTERVAL do if not afkRunning or afkToken ~= myToken then return end task.wait(1) end if afkRunning and afkToken == myToken then doAfkAction() end end end) end function SM.StopAntiAFK() afkRunning = false afkToken += 1 end function SM.IsAntiAFKRunning() return afkRunning end teleportFailedConnection = TeleportService.TeleportInitFailed:Connect(function(player, result, errorMessage) if player == getLocalPlayer() then isTeleporting = false SM.Notify(("Не удалось телепортироваться: %s"):format(tostring(errorMessage))) end end) function SM.Destroy() SM.StopAntiAFK() if teleportFailedConnection then teleportFailedConnection:Disconnect() teleportFailedConnection = nil end end function SM.RejoinServer() if isTeleporting then return end local player = getLocalPlayer() if not player then return end isTeleporting = true local ok, err = pcall(function() if #Players:GetPlayers() <= 1 then TeleportService:Teleport(game.PlaceId, player) else TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) end end) if not ok then isTeleporting = false SM.Notify("Не удалось перезайти: " .. tostring(err)) end end function SM.ServerHop() if isTeleporting then return end isTeleporting = true local ok, err = pcall(function() local url = SERVER_LIST_URL:format(game.PlaceId) local data local requestFunction pcall(function() local env = getgenv and getgenv() or getfenv() requestFunction = env.request or env.http_request or (env.syn and env.syn.request) end) if type(requestFunction) == "function" then local response = requestFunction({Url = url, Method = "GET"}) local body = response and (response.Body or response.body) if type(body) ~= "string" then error("HTTP request returned no body") end local status = tonumber(response.StatusCode or response.Status or 200) if status >= 400 then error("HTTP " .. tostring(status)) end data = HttpService:JSONDecode(body) else local response = HttpService:RequestAsync({Url = url, Method = "GET"}) if not response.Success then error("HTTP " .. tostring(response.StatusCode)) end data = HttpService:JSONDecode(response.Body) end local minPlayers = math.clamp(math.floor(tonumber(CFG.MinServerPlayers) or 10), 9, 30) local candidates = {} for _, server in ipairs(data.data or {}) do local playing = tonumber(server.playing) local maximum = tonumber(server.maxPlayers) if type(server.id) == "string" and server.id ~= game.JobId and playing and maximum and playing >= minPlayers and playing < maximum then table.insert(candidates, server.id) end end if #candidates == 0 then error(("не найдено неполных серверов минимум с %d игроками"):format(minPlayers)) end local jobId = candidates[math.random(1, #candidates)] TeleportService:TeleportToPlaceInstance(game.PlaceId, jobId, getLocalPlayer()) end) if not ok then isTeleporting = false SM.Notify("Не удалось сменить сервер: " .. tostring(err)) end end return SM end)()

AestheticsManager = (function() local AM = {} local TRANSITION = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) local MAX_EMITTER_RATE = 25 local PRESETS = { Neon = { ColorCorrection = { Enabled = true, Saturation = 1.5, Contrast = 0.15, Brightness = -0.05, TintColor = Color3.fromRGB(185, 175, 235) }, Bloom = { Enabled = true, Intensity = 1.5, Size = 40, Threshold = 0.8 }, DepthOfField = { Enabled = false } }, Cinematic = { ColorCorrection = { Enabled = true, Saturation = 0.1, Contrast = 0.2, Brightness = 0, TintColor = Color3.fromRGB(255, 240, 220) }, Bloom = { Enabled = true, Intensity = 0.5, Size = 24, Threshold = 1.0 }, DepthOfField = { Enabled = true, FarIntensity = 0.15, NearIntensity = 0, FocusDistance = 40, InFocusRadius = 30 } }, Default = { ColorCorrection = { Enabled = true, Saturation = 0, Contrast = 0, Brightness = 0, TintColor = Color3.new(1, 1, 1) }, Bloom = { Enabled = false, Intensity = 0, Size = 24, Threshold = 2 }, DepthOfField = { Enabled = false, FarIntensity = 0, NearIntensity = 0 } } } local EFFECT_DEFS = {
    ColorCorrection = { class = "ColorCorrectionEffect", name = "AestheticsColorCorrection" },
    Bloom = { class = "BloomEffect", name = "AestheticsBloom" },
    DepthOfField = { class = "DepthOfFieldEffect", name = "AestheticsDepthOfField" }
}
local EFFECT_PROPERTIES = {
    ColorCorrection = {"Enabled","Saturation","Contrast","Brightness","TintColor"},
    Bloom = {"Enabled","Intensity","Size","Threshold"},
    DepthOfField = {"Enabled","FarIntensity","NearIntensity","FocusDistance","InFocusRadius"}
}
local originalEffectValues = setmetatable({}, {__mode = "k"})
local createdEffects = setmetatable({}, {__mode = "k"})
local activeEffectTweens = setmetatable({}, {__mode = "k"})
local effectByKey = {}

local function getEffect(key)
    local def = EFFECT_DEFS[key]
    local existing = Lighting:FindFirstChild(def.name)
    if existing and existing:IsA(def.class) then
        if not originalEffectValues[existing] and not createdEffects[existing] then
            local snapshot = {}
            for _, property in ipairs(EFFECT_PROPERTIES[key]) do
                local ok, value = pcall(function() return existing[property] end)
                if ok then snapshot[property] = value end
            end
            originalEffectValues[existing] = snapshot
        end
        effectByKey[key] = existing
        return existing
    end

    local effect = Instance.new(def.class)
    effect.Name = def.name
    effect.Parent = Lighting
    createdEffects[effect] = true
    effectByKey[key] = effect
    return effect
end

local function applyToEffect(effect, values)
    local previousTween = activeEffectTweens[effect]
    if previousTween then
        activeEffectTweens[effect] = nil
        pcall(function() previousTween:Cancel() end)
    end

    local tweenGoals = {}
    for property, value in pairs(values) do
        if property == "Enabled" then
            if value then effect.Enabled = true end
        else
            tweenGoals[property] = value
        end
    end

    local activeTween = TweenService:Create(effect, TRANSITION, tweenGoals)
    activeEffectTweens[effect] = activeTween
    activeTween.Completed:Connect(function(playbackState)
        if activeEffectTweens[effect] ~= activeTween then return end
        activeEffectTweens[effect] = nil
        if values.Enabled == false and playbackState == Enum.PlaybackState.Completed then
            pcall(function() effect.Enabled = false end)
        end
    end)
    activeTween:Play()
end

function AM.ApplyShaderPreset(presetName)
    local preset = PRESETS[presetName]
    if not preset then return false end
    for key, values in pairs(preset) do
        pcall(function() applyToEffect(getEffect(key), values) end)
    end
    return true
end

function AM.CleanupShaders()
    for key, effect in pairs(effectByKey) do
        local activeTween = activeEffectTweens[effect]
        if activeTween then
            activeEffectTweens[effect] = nil
            pcall(function() activeTween:Cancel() end)
        end

        if effect and effect.Parent then
            if createdEffects[effect] then
                pcall(function() effect:Destroy() end)
            else
                local snapshot = originalEffectValues[effect]
                if snapshot then
                    for property, value in pairs(snapshot) do
                        pcall(function() effect[property] = value end)
                    end
                end
            end
        end

        effectByKey[key] = nil
    end
    table.clear(originalEffectValues)
    table.clear(createdEffects)
    table.clear(activeEffectTweens)
end local function seq(...) return NumberSequence.new({ ... }) end local AURAS = { Fire = { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 190, 60)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 90, 20)), ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 10, 0)) }), Size = seq(NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 0)), Transparency = seq(NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.7, 0.6), NumberSequenceKeypoint.new(1, 1)), Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(3, 5), Rate = 22, SpreadAngle = Vector2.new(20, 20), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), Acceleration = Vector3.new(0, 4, 0), LightEmission = 1, LightColor = Color3.fromRGB(255, 120, 30), LightBrightness = 1.5 }, Ice = { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 235, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 190, 255)) }), Size = seq(NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 0.1)), Transparency = seq(NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.3), NumberSequenceKeypoint.new(1, 1)), Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(0.5, 1.5), Rate = 14, SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Acceleration = Vector3.new(0, 0.6, 0), LightEmission = 0.6, LightColor = Color3.fromRGB(140, 225, 255), LightBrightness = 1 } } local EMITTER_NAME = "AestheticsAuraEmitter" local LIGHT_NAME = "AestheticsAuraLight" local auraState = {} local playerRemovingConnection local managerDestroyed = false local function destroyAuraInstances(character) if not character then return end pcall(function() local root = character:FindFirstChild("HumanoidRootPart") if not root then return end local emitter = root:FindFirstChild(EMITTER_NAME) if emitter then emitter:Destroy() end local light = root:FindFirstChild(LIGHT_NAME) if light then light:Destroy() end end) end local function isAuraRequestCurrent(character, auraType, player, state)
    if managerDestroyed then return false end
    if player and (auraState[player] ~= state or player.Character ~= character) then return false end
    if state and state.type ~= auraType then return false end
    return true
end
local function buildAura(character, auraType, player, state)
    if not isAuraRequestCurrent(character, auraType, player, state) then return end
    local config = AURAS[auraType]
    if not config then return end
    local root = character:WaitForChild("HumanoidRootPart", 5)
    if not root or not root.Parent or not isAuraRequestCurrent(character, auraType, player, state) then return end
    destroyAuraInstances(character)
    pcall(function() local emitter = Instance.new("ParticleEmitter") emitter.Name = EMITTER_NAME emitter.Color = config.Color emitter.Size = config.Size emitter.Transparency = config.Transparency emitter.Lifetime = config.Lifetime emitter.Speed = config.Speed emitter.Rate = math.min(config.Rate, MAX_EMITTER_RATE) emitter.SpreadAngle = config.SpreadAngle emitter.Rotation = config.Rotation emitter.RotSpeed = config.RotSpeed emitter.Acceleration = config.Acceleration emitter.LightEmission = config.LightEmission emitter.EmissionDirection = Enum.NormalId.Top emitter.Shape = Enum.ParticleEmitterShape.Box emitter.LockedToPart = false emitter.Parent = root local light = Instance.new("PointLight") light.Name = LIGHT_NAME light.Color = config.LightColor light.Brightness = config.LightBrightness light.Range = 10 light.Shadows = false light.Parent = root end) end function AM.SetAura(player, auraType)
    if managerDestroyed or not player or not AURAS[auraType] then return false end
    local state = auraState[player]
    if not state then
        state = { character = player.Character }
        auraState[player] = state
        state.charConn = player.CharacterAdded:Connect(function(character)
            state.character = character
            task.spawn(buildAura, character, state.type, player, state)
        end)
        state.removeConn = player.CharacterRemoving:Connect(function(character)
            if state.character == character then
                destroyAuraInstances(character)
                state.character = nil
            end
        end)
    end
    state.type = auraType
    if player.Character then
        state.character = player.Character
        task.spawn(buildAura, player.Character, auraType, player, state)
    end
    return true
end
function AM.RemoveAura(player)
    local state = auraState[player]
    if state then
        if state.charConn then pcall(function() state.charConn:Disconnect() end) end
        if state.removeConn then pcall(function() state.removeConn:Disconnect() end) end
        destroyAuraInstances(state.character)
        auraState[player] = nil
    end
    destroyAuraInstances(player and player.Character)
end
function AM.ClearAllAuras() local players = {} for player in pairs(auraState) do table.insert(players, player) end for _, player in ipairs(players) do AM.RemoveAura(player) end end playerRemovingConnection = Players.PlayerRemoving:Connect(function(player)
    local state = auraState[player]
    if state then
        if state.charConn then pcall(function() state.charConn:Disconnect() end) end
        if state.removeConn then pcall(function() state.removeConn:Disconnect() end) end
        destroyAuraInstances(state.character)
        auraState[player] = nil
    end
    destroyAuraInstances(player.Character)
end)
    function AM.Destroy()
        if managerDestroyed then return end
        managerDestroyed = true
        if playerRemovingConnection then pcall(function() playerRemovingConnection:Disconnect() end); playerRemovingConnection = nil end
        AM.ClearAllAuras()
        AM.CleanupShaders()
    end
    return AM
end)()

StatsTracker = (function() local ST = {} ST.__index = ST local UPDATE_INTERVAL = 1 local COLORS = { Text = Color3.fromRGB(255, 255, 255), Good = Color3.fromRGB(120, 255, 160), Warn = Color3.fromRGB(255, 210, 90), Bad = Color3.fromRGB(255, 100, 100), Muted = Color3.fromRGB(170, 170, 180) } local function readPing() local ok, value = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end) if ok and type(value) == "number" then return value end return nil end local function readMemory() local ok, value = pcall(function() return Stats:GetTotalMemoryUsageMb() end) if ok and type(value) == "number" then return value end return nil end local function formatUptime(seconds) seconds = math.floor(seconds) return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60) end local function fpsColor(fps) if fps >= 50 then return COLORS.Good end if fps >= 30 then return COLORS.Warn end return COLORS.Bad end local function pingColor(ping) if ping <= 100 then return COLORS.Good end if ping <= 200 then return COLORS.Warn end return COLORS.Bad end local function createRow(parent, order, title) local row = Instance.new("Frame") row.Name = title row.LayoutOrder = order row.Size = UDim2.new(1, 0, 0, 18) row.BackgroundTransparency = 1 row.Parent = parent local label = Instance.new("TextLabel") label.Name = "Title" label.Size = UDim2.new(0.45, 0, 1, 0) label.BackgroundTransparency = 1 label.Text = title label.TextColor3 = COLORS.Muted label.Font = Enum.Font.GothamMedium label.TextSize = 13 label.TextXAlignment = Enum.TextXAlignment.Left label.Parent = row local value = Instance.new("TextLabel") value.Name = "Value" value.AnchorPoint = Vector2.new(1, 0) value.Position = UDim2.new(1, 0, 0, 0) value.Size = UDim2.new(0.55, 0, 1, 0) value.BackgroundTransparency = 1 value.Text = "--" value.TextColor3 = COLORS.Text value.TextTransparency = 0 value.Font = Enum.Font.GothamMedium value.TextSize = 13 value.TextXAlignment = Enum.TextXAlignment.Right value.Parent = row return value end function ST.new(parentGui, options) options = options or {} local self = setmetatable({}, ST) self._destroyed = false
    local gui = Instance.new("ScreenGui")
    gui.Name = "LiberiumStatsOverlay"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 35
    local staleGui = parentGui:FindFirstChild(gui.Name)
    if staleGui then staleGui:Destroy() end
    gui.Parent = parentGui
    self._gui = gui
    self._startTime = os.clock() self._frames = 0 self._elapsed = 0 local panel = Instance.new("Frame") panel.Name = "StatsTracker" panel.AnchorPoint = Vector2.new(0, 0) panel.Position = options.Position or UDim2.new(0, 10, 0, 10) panel.Size = UDim2.new(0, 150, 0, 0) panel.AutomaticSize = Enum.AutomaticSize.Y panel.BackgroundColor3 = Color3.fromRGB(20, 20, 28) panel.BackgroundTransparency = 0.35 panel.BorderSizePixel = 0 panel.ZIndex = 30 panel.Parent = gui self._panel = panel local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 10) corner.Parent = panel local stroke = Instance.new("UIStroke") stroke.Color = Color3.fromRGB(255, 255, 255) stroke.Transparency = 0.8 stroke.Thickness = 1 stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border stroke.Parent = panel local padding = Instance.new("UIPadding") padding.PaddingTop = UDim.new(0, 8) padding.PaddingBottom = UDim.new(0, 8) padding.PaddingLeft = UDim.new(0, 10) padding.PaddingRight = UDim.new(0, 10) padding.Parent = panel local layout = Instance.new("UIListLayout") layout.SortOrder = Enum.SortOrder.LayoutOrder layout.Padding = UDim.new(0, 3) layout.Parent = panel self._fpsLabel = createRow(panel, 1, "FPS") self._pingLabel = createRow(panel, 2, "Ping") self._uptimeLabel = createRow(panel, 3, "Uptime") self._uptimeLabel.Text = formatUptime(0) self._memoryLabel = createRow(panel, 4, "Memory") self._connection = nil return self end function ST:_onFrame(dt) if self._destroyed then return end self._frames += 1 self._elapsed += dt if self._elapsed < UPDATE_INTERVAL then return end local fps = math.floor(self._frames / self._elapsed + 0.5) self._frames = 0 self._elapsed = 0 pcall(function() self._fpsLabel.Text = tostring(fps) self._fpsLabel.TextColor3 = fpsColor(fps) local ping = readPing() if ping then self._pingLabel.Text = string.format("%d ms", math.floor(ping + 0.5)) self._pingLabel.TextColor3 = pingColor(ping) else self._pingLabel.Text = "N/A" self._pingLabel.TextColor3 = COLORS.Muted end self._uptimeLabel.Text = formatUptime(os.clock() - self._startTime) local memory = readMemory() if memory then self._memoryLabel.Text = string.format("%d MB", math.floor(memory + 0.5)) self._memoryLabel.TextColor3 = COLORS.Text else self._memoryLabel.Text = "N/A" self._memoryLabel.TextColor3 = COLORS.Muted end end) end function ST:SetVisible(visible)
    if self._destroyed then return end
    visible = visible == true
    self._panel.Visible = visible
    if visible then
        if not self._connection then
            self._frames = 0
            self._elapsed = 0
            self._connection = RunService.RenderStepped:Connect(function(dt)
                self:_onFrame(dt)
            end)
        end
    elseif self._connection then
        self._connection:Disconnect()
        self._connection = nil
        self._frames = 0
        self._elapsed = 0
    end
end function ST:Destroy() if self._destroyed then return end self._destroyed = true if self._connection then self._connection:Disconnect() self._connection = nil end pcall(function() self._panel:Destroy() end)
    if self._gui then pcall(function() self._gui:Destroy() end); self._gui = nil end
end
return ST
end)()

EventLogger = (function() local EL = {} EL.__index = EL local DISPLAY_TIME = 5 local FADE_TIME = 0.5 local MAX_MESSAGES = 30 local ROW_HEIGHT = 22 local FADE_INFO = TweenInfo.new(FADE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In) function EL.new(parentGui) local self = setmetatable({}, EL) self._order = 0 self._connections = {} self._playerConnections = {} self._characterConnections = {} self._destroyed = false local scroll = Instance.new("ScrollingFrame") scroll.Name = "EventLog" scroll.AnchorPoint = Vector2.new(0, 0) scroll.Position = UDim2.new(0, 10, 0, 10) scroll.Size = UDim2.new(0, 260, 0, 160) scroll.BackgroundTransparency = 1 scroll.BorderSizePixel = 0 scroll.ScrollBarThickness = 3 scroll.ScrollBarImageColor3 = Color3.fromRGB(150, 50, 255) scroll.CanvasSize = UDim2.new(0, 0, 0, 0) scroll.AutomaticCanvasSize = Enum.AutomaticSize.None scroll.ZIndex = 20 scroll.Parent = parentGui local layout = Instance.new("UIListLayout") layout.SortOrder = Enum.SortOrder.LayoutOrder layout.Padding = UDim.new(0, 3) layout.Parent = scroll self._scroll = scroll self._layout = layout table.insert(self._connections, layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() local contentHeight = layout.AbsoluteContentSize.Y scroll.CanvasSize = UDim2.new(0, 0, 0, contentHeight) scroll.CanvasPosition = Vector2.new(0, math.max(0, contentHeight - scroll.AbsoluteSize.Y)) end)) self:_start() return self end function EL:Log(text, color) if self._destroyed then return end local ok, err = pcall(function() local rows = {} for _, child in ipairs(self._scroll:GetChildren()) do if child:IsA("TextLabel") then table.insert(rows, child) end end if #rows >= MAX_MESSAGES then table.sort(rows, function(a, b) return a.LayoutOrder < b.LayoutOrder end) rows[1]:Destroy() end self._order += 1 local label = Instance.new("TextLabel") label.Name = "Entry" label.LayoutOrder = self._order label.Size = UDim2.new(1, -6, 0, ROW_HEIGHT) label.BackgroundColor3 = Color3.fromRGB(15, 15, 20) label.BackgroundTransparency = 0.35 label.BorderSizePixel = 0 label.Text = text label.TextColor3 = color or Color3.fromRGB(255, 255, 255) label.TextTransparency = 0 label.TextStrokeTransparency = 0.8 label.Font = Enum.Font.GothamMedium label.TextSize = 14 label.TextXAlignment = Enum.TextXAlignment.Left label.TextTruncate = Enum.TextTruncate.AtEnd label.ZIndex = 21 local pad = Instance.new("UIPadding") pad.PaddingLeft = UDim.new(0, 8) pad.Parent = label local corner = Instance.new("UICorner") corner.CornerRadius = UDim.new(0, 4) corner.Parent = label label.Parent = self._scroll task.delay(DISPLAY_TIME, function() if self._destroyed or not label.Parent then return end pcall(function() local tween = TweenService:Create(label, FADE_INFO, { TextTransparency = 1, TextStrokeTransparency = 1, BackgroundTransparency = 1 }) tween.Completed:Once(function() pcall(function() label:Destroy() end) end) tween:Play() end) end) end) if not ok then warn("[EventLogger] Log failed:", err) end end function EL:_watchCharacter(player, character) local humanoid = character:WaitForChild("Humanoid", 10) if not humanoid or self._destroyed or player.Character ~= character then return end local previous = self._characterConnections[player]
    local list = self._playerConnections[player]
    if previous then
        pcall(function() previous:Disconnect() end)
        if list then local oldIndex = table.find(list, previous); if oldIndex then table.remove(list, oldIndex) end end
        self._characterConnections[player] = nil
    end
    local name = player.Name
    local conn
    conn = humanoid.Died:Connect(function()
        self:Log(("%s was eliminated"):format(name), Color3.fromRGB(255, 90, 90))
        if conn then conn:Disconnect() end
        if self._characterConnections[player] == conn then self._characterConnections[player] = nil end
        local currentList = self._playerConnections[player]
        if currentList then local index = table.find(currentList, conn); if index then table.remove(currentList, index) end end
    end)
    if list then
        table.insert(list, conn)
        self._characterConnections[player] = conn
    else
        conn:Disconnect()
    end end function EL:_watchPlayer(player) if self._playerConnections[player] then return end local list = {} self._playerConnections[player] = list table.insert(list, player.CharacterAdded:Connect(function(character) self:_watchCharacter(player, character) end)) if player.Character then task.spawn(self._watchCharacter, self, player, player.Character) end end function EL:_unwatchPlayer(player) local list = self._playerConnections[player] if not list then return end self._playerConnections[player] = nil
    local characterConnection = self._characterConnections[player]
    self._characterConnections[player] = nil
    if characterConnection then pcall(function() characterConnection:Disconnect() end) end
    for _, conn in ipairs(list) do pcall(function() conn:Disconnect() end) end
end function EL:_start() for _, player in ipairs(Players:GetPlayers()) do self:_watchPlayer(player) end table.insert(self._connections, Players.PlayerAdded:Connect(function(player) self:_watchPlayer(player) end)) table.insert(self._connections, Players.PlayerRemoving:Connect(function(player) self:Log(("%s left the game"):format(player.Name), Color3.fromRGB(180, 180, 190)) self:_unwatchPlayer(player) end)) end function EL:Destroy() self._destroyed = true for _, conn in ipairs(self._connections) do pcall(function() conn:Disconnect() end) end for player in pairs(self._playerConnections) do self:_unwatchPlayer(player) end pcall(function() self._scroll:Destroy() end) end return EL end)()

Dropdown = (function() local D = {} D.__index = D local Theme = { Surface = THEME.Surface, SurfaceHover = THEME.Element, Accent = THEME.Accent, Stroke = THEME.Stroke, Text = THEME.Text, SubText = THEME.SubText, Font = Enum.Font.GothamMedium, TextSize = 13 } local OP = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) function D.new(parent, name, opts, def, cb) local s = setmetatable({}, D) s.Name=name s.Callback=cb s.Value=nil s.IsOpen=false s._opts={} s._btns={} s._selIdx=nil s._targetHeight=0 s._displayHeight=0 s._openAbove=false s._tween=nil s._destroyed=false s.Frame = create("Frame", {Name="DD_"..name, Size=UDim2.new(1,0,0,44), BackgroundTransparency=1, Parent=parent}) s.Label = create("TextLabel", {Name="Label", Size=UDim2.new(0.42,-8,1,0), BackgroundTransparency=1, Font=Enum.Font.GothamSemibold, TextSize=11, TextColor3=Theme.Text, TextXAlignment=Enum.TextXAlignment.Left, Text=name, Parent=s.Frame}) s.Header = create("TextButton", {Name="Header", AnchorPoint=Vector2.new(1,0), Position=UDim2.fromScale(1,0), Size=UDim2.new(0.58,0,1,0), BackgroundColor3=THEME.Element, BackgroundTransparency=0.12, BorderSizePixel=0, AutoButtonColor=false, Text="Select...", TextColor3=Theme.Text, TextTransparency=0, Font=Theme.Font, TextSize=Theme.TextSize, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=15, Parent=s.Frame}) create("UICorner", {CornerRadius=UDim.new(0,9),Parent=s.Header}) create("UIPadding", {PaddingLeft=UDim.new(0,11),PaddingRight=UDim.new(0,25),Parent=s.Header}) s._stroke = create("UIStroke",{Color=Theme.Stroke,Thickness=1,Transparency=0.58,Parent=s.Header}) s.Chevron = create("TextLabel", {Name="Chevron",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-9,0.5,0),Size=UDim2.fromOffset(14,18),BackgroundTransparency=1,Text="⌄",Font=Enum.Font.GothamBold,TextSize=16,TextColor3=Theme.Accent2,ZIndex=16,Parent=s.Header}) s.List = create("Frame", {Name="List", Position=UDim2.new(0,0,1,4), Size=UDim2.new(1,0,0,0), BackgroundColor3=THEME.Surface, BackgroundTransparency=0.025, BorderSizePixel=0, ClipsDescendants=true, Visible=false, ZIndex=20, Parent=s.Frame}) create("UICorner", {CornerRadius=UDim.new(0,9),Parent=s.List}) create("UIStroke",{Color=Theme.Stroke,Thickness=1,Transparency=0.4,Parent=s.List}) s.Scroll = create("ScrollingFrame", {Name="Scroll", Size=UDim2.new(1,0,1,0), BackgroundTransparency=1, BorderSizePixel=0, ScrollBarThickness=3, ScrollBarImageColor3=Theme.Accent2, CanvasSize=UDim2.new(), ZIndex=22, Parent=s.List}) create("UIListLayout", {SortOrder=Enum.SortOrder.LayoutOrder, Parent=s.Scroll}) create("UIPadding", {PaddingTop=UDim.new(0,4),PaddingBottom=UDim.new(0,4),Parent=s.Scroll}) s.Header.Activated:Connect(function() if s.IsOpen then s:Close() else s:Open() end end) s:SetOptions(opts or {}) if def ~= nil then s:Set(def, true) end return s end function D:_enforceStyle() self.List.ZIndex = 20 self.List.BackgroundColor3 = THEME.Surface self.List.BackgroundTransparency = 0.025 for _, inst in ipairs(self.List:GetDescendants()) do if inst:IsA("UIGradient") then inst:Destroy() end end self.Scroll.ZIndex = 22 for _, child in ipairs(self.Scroll:GetChildren()) do if child:IsA("TextButton") then child.ZIndex = 23 child.TextColor3 = Theme.Text child.TextTransparency = 0 end end end function D:_select(idx) self._selIdx=idx self.Value=self._opts[idx] self.Header.Text=tostring(self.Value) self.Header.TextColor3=Theme.Text for optionIndex, button in pairs(self._btns) do local selected=optionIndex==idx button.BackgroundColor3=selected and Theme.Accent or Theme.SurfaceHover button.BackgroundTransparency=selected and 0.32 or 1 end end function D:_fire(val) if typeof(self.Callback)~="function" then return end task.spawn(function() local ok, err = pcall(self.Callback, val) if not ok then warn("Dropdown err:", err) end end) end function D:Set(val, sil) local idx = table.find(self._opts, val) if not idx then return false end self:_select(idx) if not sil then self:_fire(self.Value) end return true end function D:SetOptions(opts, keep) if self.IsOpen then self:Close() end for _, b in self._btns do b:Destroy() end table.clear(self._btns) self._opts = table.clone(opts or {}) for i, o in self._opts do local b = create("TextButton", {Name="O_"..i, LayoutOrder=i, Size=UDim2.new(1,0,0,42), BackgroundColor3=Theme.SurfaceHover, BackgroundTransparency=1, Text=tostring(o), TextColor3=Theme.Text, TextTransparency=0, Font=Theme.Font, TextSize=15, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=15, Parent=self.Scroll}) create("UICorner", {CornerRadius=UDim.new(0,5),Parent=b}) create("UIPadding", {PaddingLeft=UDim.new(0,10),Parent=b}) b.MouseEnter:Connect(function() if self.Value ~= o then b.BackgroundTransparency=0.4 end end) b.MouseLeave:Connect(function() if self.Value ~= o then b.BackgroundTransparency=1 end end) b.Activated:Connect(function() self:_select(i) self:Close() self:_fire(self.Value) end) self._btns[i] = b end self._selIdx = (keep~=false and self.Value~=nil) and table.find(self._opts, self.Value) or nil if not self._selIdx then self.Value=nil; self.Header.Text="Select..." end if self.Value then self.Header.Text = tostring(self.Value) end local contentHeight = #self._opts * 42 + 8 self.Scroll.CanvasSize = UDim2.fromOffset(0, contentHeight) self._targetHeight = math.min(contentHeight, UserInputService.TouchEnabled and 236 or 220)
    if self.IsOpen then self:Close() end if self._selIdx then self:_select(self._selIdx) end end function D:Open() if self.IsOpen or self._destroyed then return end if self._tween then pcall(function() self._tween:Cancel() end); self._tween = nil end self.IsOpen = true self:_enforceStyle()
    if self.Chevron then self.Chevron.Text = "⌃" end

    local clip = self.Frame.Parent
    while clip and not clip:IsA("ScrollingFrame") do clip = clip.Parent end
    local desired = self._targetHeight
    local availableAbove, availableBelow = desired, desired

    if clip then
        local clipTop = clip.AbsolutePosition.Y
        local clipBottom = clipTop + clip.AbsoluteSize.Y
        local rowTop = self.Frame.AbsolutePosition.Y
        local rowBottom = rowTop + self.Frame.AbsoluteSize.Y
        availableAbove = math.max(0,rowTop - clipTop - 5)
        availableBelow = math.max(0,clipBottom - rowBottom - 5)
    end

    self._openAbove = availableBelow < math.min(desired,72) and availableAbove > availableBelow
    local available = self._openAbove and availableAbove or availableBelow
    self._displayHeight = math.max(0,math.min(desired,available))
    self.List.Position = self._openAbove
        and UDim2.new(0,0,0,-self._displayHeight-4)
        or UDim2.new(0,0,1,4)
    self.Scroll.CanvasPosition = Vector2.zero
    self.List.Size = UDim2.new(1,0,0,0)
    self.List.Visible = self._displayHeight > 0
    self._tween = TweenService:Create(self.List, OP, {Size = UDim2.new(1,0,0,self._displayHeight)}) self._tween:Play() end function D:Close() if not self.IsOpen or self._destroyed then return end self.IsOpen = false if self.Chevron then self.Chevron.Text = "⌄" end if self._tween then self._tween:Cancel() end self._tween = TweenService:Create(self.List, OP, {Size = UDim2.new(1,0,0,0)}) self._tween.Completed:Once(function(state) if state == Enum.PlaybackState.Completed and not self.IsOpen then self.List.Visible = false end end) self._tween:Play() end function D:Destroy()
    if self._destroyed then return end
    self._destroyed = true
    self.IsOpen = false
    if self._tween then pcall(function() self._tween:Cancel() end); self._tween = nil end
    pcall(function() self.Frame:Destroy() end)
    table.clear(self._btns)
end return D end)()

MovementUtility = (function() local MU = {} MU.__index = MU local DEFAULT_WALKSPEED = 16 local DEFAULT_JUMPPOWER = 50 local SAFE_RECORD_INTERVAL = 0.5 local SUPPRESSED_STATES = { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll } local function getCharacterParts(player) local character = player.Character if not character or not character.Parent then return nil end local humanoid = character:FindFirstChildOfClass("Humanoid") local root = character:FindFirstChild("HumanoidRootPart") return character, humanoid, root end function MU.new() local self = setmetatable({}, MU) self._player = Players.LocalPlayer self._destroyed = false self._walkSpeed = nil self._jumpPower = nil self._collisionEnabled = true self._originalCollide = setmetatable({}, { __mode = "k" }) self._suppressedHumanoid = nil self._originalStateEnabled = {} self._lastSafeCFrame = nil self._safeTimer = 0 self._steppedConn = nil self._descendantConn = nil self._noclipCharacter = nil self._heartbeatConn = nil self._charConn = self._player.CharacterAdded:Connect(function(character) task.spawn(function() self:_onCharacterAdded(character) end) end) self._heartbeatConn = RunService.Heartbeat:Connect(function(dt) self._safeTimer += dt if self._safeTimer < SAFE_RECORD_INTERVAL then return end self._safeTimer = 0 if self._collisionEnabled then pcall(function() local _, humanoid, root = getCharacterParts(self._player) if root and humanoid and humanoid.Health > 0 then self._lastSafeCFrame = root.CFrame end end) end end) if self._player.Character then task.spawn(function() self:_onCharacterAdded(self._player.Character) end) end return self end function MU:_applyStats(humanoid) pcall(function() if self._walkSpeed ~= nil then humanoid.WalkSpeed = self._walkSpeed end if self._jumpPower ~= nil then humanoid.UseJumpPower = true humanoid.JumpPower = self._jumpPower end end) end function MU:_onCharacterAdded(character) local humanoid = character:WaitForChild("Humanoid", 5) if not humanoid or self._destroyed or self._player.Character ~= character then return end self:_applyStats(humanoid) table.clear(self._originalCollide) if not self._collisionEnabled then character:WaitForChild("HumanoidRootPart", 5) self:_startNoclip(character) end end function MU:SetWalkSpeed(speed) if self._destroyed or type(speed) ~= "number" then return end self._walkSpeed = math.max(speed, 0) local _, humanoid = getCharacterParts(self._player) if humanoid then self:_applyStats(humanoid) end end function MU:SetJumpPower(power) if self._destroyed or type(power) ~= "number" then return end self._jumpPower = math.max(power, 0) local _, humanoid = getCharacterParts(self._player) if humanoid then self:_applyStats(humanoid) end end function MU:_noclipPart(part) if self._originalCollide[part] == nil then self._originalCollide[part] = part.CanCollide end part.CanCollide = false end function MU:_setStatesSuppressed(humanoid, suppressed)
    if not humanoid then return end
    if suppressed then
        if self._suppressedHumanoid ~= humanoid then
            self._suppressedHumanoid = humanoid
            table.clear(self._originalStateEnabled)
            for _, state in ipairs(SUPPRESSED_STATES) do
                local ok, enabled = pcall(function() return humanoid:GetStateEnabled(state) end)
                local original = true
                if ok then original = enabled end
                self._originalStateEnabled[state] = original
            end
        end
        for _, state in ipairs(SUPPRESSED_STATES) do
            pcall(function() humanoid:SetStateEnabled(state, false) end)
        end
    else
        local sameHumanoid = self._suppressedHumanoid == humanoid
        for _, state in ipairs(SUPPRESSED_STATES) do
            local original = sameHumanoid and self._originalStateEnabled[state]
            if original == nil then original = true end
            pcall(function() humanoid:SetStateEnabled(state, original) end)
        end
        if sameHumanoid then
            table.clear(self._originalStateEnabled)
            self._suppressedHumanoid = nil
        end
    end
end function MU:_startNoclip(character)
    if self._destroyed or not character or not character.Parent then return end
    if self._noclipCharacter ~= character then
        if self._descendantConn then pcall(function() self._descendantConn:Disconnect() end); self._descendantConn = nil end
        self._noclipCharacter = character
        self._descendantConn = character.DescendantAdded:Connect(function(inst)
            if self._destroyed or self._collisionEnabled or self._noclipCharacter ~= character then return end
            if inst:IsA("BasePart") then pcall(function() self:_noclipPart(inst) end) end
        end)
    end
    for _, inst in ipairs(character:GetDescendants()) do if inst:IsA("BasePart") then pcall(function() self:_noclipPart(inst) end) end end
    local humanoid = character:FindFirstChildOfClass("Humanoid") if humanoid then self:_setStatesSuppressed(humanoid, true) end if not self._steppedConn then self._steppedConn = RunService.Stepped:Connect(function() pcall(function() local char = self._player.Character if not char then return end for _, child in ipairs(char:GetChildren()) do if child:IsA("BasePart") then self:_noclipPart(child) elseif child:IsA("Tool") then for _, toolPart in ipairs(child:GetDescendants()) do if toolPart:IsA("BasePart") then self:_noclipPart(toolPart) end end end end end) end) end end function MU:_isOverlappingWorld(character) local ok, result = pcall(function() local cf, size = character:GetBoundingBox() local params = OverlapParams.new() params.FilterType = Enum.RaycastFilterType.Exclude params.FilterDescendantsInstances = { character } local parts = Workspace:GetPartBoundsInBox(cf, size - Vector3.new(0.6, 0.6, 0.6), params) for _, part in ipairs(parts) do if part.CanCollide then return true end end return false end) return ok and result == true end function MU:_stopNoclip(character)
    if self._steppedConn then self._steppedConn:Disconnect() self._steppedConn = nil end
    if self._descendantConn then pcall(function() self._descendantConn:Disconnect() end); self._descendantConn = nil end
    self._noclipCharacter = nil
    local humanoid, root = nil, nil if character then humanoid = character:FindFirstChildOfClass("Humanoid") root = character:FindFirstChild("HumanoidRootPart") end if character and root and self._lastSafeCFrame and self:_isOverlappingWorld(character) then pcall(function() root.AssemblyLinearVelocity = Vector3.zero character:PivotTo(self._lastSafeCFrame) end) end for part, original in pairs(self._originalCollide) do pcall(function() if part.Parent then part.CanCollide = original end end) end table.clear(self._originalCollide) if humanoid then self:_setStatesSuppressed(humanoid, false) pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.GettingUp) end) end end function MU:SetCollision(enabled) if self._destroyed then return end enabled = enabled == true if enabled == self._collisionEnabled then return end local character, _, root = getCharacterParts(self._player) if not enabled then if root then self._lastSafeCFrame = root.CFrame end self._collisionEnabled = false if character then self:_startNoclip(character) end else self._collisionEnabled = true self:_stopNoclip(character) end end function MU:Reset() if self._destroyed then return end self:SetCollision(true) self._walkSpeed = nil self._jumpPower = nil local _, humanoid = getCharacterParts(self._player) if humanoid then pcall(function() humanoid.WalkSpeed = DEFAULT_WALKSPEED humanoid.UseJumpPower = true humanoid.JumpPower = DEFAULT_JUMPPOWER end) end end function MU:Destroy() if self._destroyed then return end self:Reset() self._destroyed = true if self._charConn then self._charConn:Disconnect() end if self._heartbeatConn then self._heartbeatConn:Disconnect() end if self._steppedConn then self._steppedConn:Disconnect() end if self._descendantConn then self._descendantConn:Disconnect() self._descendantConn = nil end self._noclipCharacter = nil end return MU end)()

LootTracker = (function()
    local LT = {}; LT.__index = LT
    local UPDATE_INTERVAL, SCAN_BATCH_SIZE, MAX_TRACKED = 0.2, 500, 150
    local STUDS_PER_METER = 3.571
    -- Loot ESP is intentionally candy-only. AutoFarm keeps its separate coin target logic.
    local TRACKED = {
        Candy = Color3.fromRGB(255, 110, 220)
    }
    local function getTrackedColor(inst)
        if not inst or not (inst:IsA("BasePart") or inst:IsA("Model")) then return nil end
        local n = string.lower(inst.Name)
        -- Never highlight container/group models, even if their names contain "candy".
        if n:find("container", 1, true) or n == "loot" or n == "collectibles" then return nil end
        -- Accept candy-named pickups only; coins, gems, cash, weapons and knives are excluded.
        if n == "candy" or n == "candies" or n:find("candy", 1, true) then
            return TRACKED.Candy
        end
        return nil
    end
    local function hasTrackedAncestor(inst)
        local ancestor = inst.Parent
        while ancestor and ancestor ~= Workspace do
            if getTrackedColor(ancestor) then return true end
            ancestor = ancestor.Parent
        end
        return false
    end
    local function getPosition(item)
        local part = getTouchPart(item)
        return part and part.Parent and part.Position or nil
    end
    function LT.new(parentGui)
        local self = setmetatable({}, LT)
        self._parentGui, self._running, self._destroyed = parentGui, false, false
        self._cache, self._count, self._connections, self._scanToken = {}, 0, {}, 0
        self._pending, self._promoting = {}, false
        self._highlightFolder = Instance.new("Folder")
        self._highlightFolder.Name = "LootTrackerHighlights"
        self._highlightFolder.Parent = Workspace
        return self
    end
    function LT:_track(item)
        if self._cache[item] or self._destroyed or not item or not item.Parent or hasTrackedAncestor(item) then return end
        local color = getTrackedColor(item)
        if not color or not getTouchPart(item) then return end
        if self._count >= MAX_TRACKED then self._pending[item] = true; return end
        self._pending[item] = nil
        local highlight, billboard
        local ok, entry = pcall(function()
            highlight = Instance.new("Highlight")
            highlight.Name = "LootHighlight"
            highlight.Adornee = item
            highlight.FillColor = color
            highlight.FillTransparency = 0.62
            highlight.OutlineColor = color
            highlight.OutlineTransparency = 0
            highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            highlight.Parent = self._highlightFolder

            billboard = Instance.new("BillboardGui")
            billboard.Name = "LootBillboard"
            billboard.Adornee = getTouchPart(item)
            billboard.AlwaysOnTop = true
            billboard.Size = UDim2.new(0, 132, 0, 38)
            billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.7, 0)
            billboard.MaxDistance = 300
            billboard.ResetOnSpawn = false
            billboard.Active = false
            billboard.Parent = self._parentGui
            local textLabel = Instance.new("TextLabel")
            textLabel.Size = UDim2.new(1, 0, 1, 0)
            textLabel.BackgroundColor3 = THEME.Surface
            textLabel.BackgroundTransparency = 0.16
            textLabel.BorderSizePixel = 0
            textLabel.Active = false
            textLabel.Text = item.Name
            textLabel.TextColor3 = color
            textLabel.TextStrokeTransparency = 1
            textLabel.Font = Enum.Font.GothamBold
            textLabel.TextSize = 12
            textLabel.TextWrapped = true
            textLabel.Parent = billboard
            create("UICorner", {CornerRadius = UDim.new(0, 8), Parent = textLabel})
            create("UIStroke", {Color = color, Thickness = 1, Transparency = 0.28, Parent = textLabel})
            create("UIGradient", {Color = ColorSequence.new(Color3.fromRGB(28, 22, 44), Color3.fromRGB(13, 19, 32)), Rotation = 0, Parent = textLabel})
            create("UIPadding", {PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5), Parent = textLabel})
            return { highlight = highlight, billboard = billboard, label = textLabel, name = item.Name, lastText = "" }
        end)
        if ok and entry then
            self._cache[item] = entry
            self._count += 1
        else
            if highlight then pcall(function() highlight:Destroy() end) end
            if billboard then pcall(function() billboard:Destroy() end) end
        end
    end
    function LT:_promotePending()
        if self._promoting or not self._running or self._destroyed or self._count >= MAX_TRACKED then return end
        self._promoting = true
        task.defer(function()
            self._promoting = false
            if not self._running or self._destroyed then return end
            for item in pairs(self._pending) do
                if not item or not item.Parent or not item:IsDescendantOf(Workspace) then
                    self._pending[item] = nil
                elseif self._count < MAX_TRACKED then
                    self._pending[item] = nil
                    self:_track(item)
                else
                    break
                end
            end
        end)
    end
    function LT:_untrack(item)
        local entry = self._cache[item]
        if not entry then self._pending[item] = nil; return end
        self._cache[item] = nil
        self._count = math.max(0, self._count - 1)
        pcall(function() entry.highlight:Destroy() end)
        pcall(function() entry.billboard:Destroy() end)
        self:_promotePending()
    end
    function LT:_onRemoving(inst)
        self._pending[inst] = nil
        if self._cache[inst] then self:_untrack(inst); return end
        if inst:IsA("Model") or inst:IsA("Folder") then
            local remove = {}
            for item in pairs(self._cache) do
                if item:IsDescendantOf(inst) then table.insert(remove, item) end
            end
            for item in pairs(self._pending) do
                if item == inst or item:IsDescendantOf(inst) then self._pending[item] = nil end
            end
            for _, item in ipairs(remove) do self:_untrack(item) end
        end
    end
    function LT:_refresh()
        local player = Players.LocalPlayer
        local character = player and player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then return end
        for item, entry in pairs(self._cache) do
            if not item.Parent or not item:IsDescendantOf(Workspace) then
                self:_untrack(item)
            else
                local position = getPosition(item)
                local part = getTouchPart(item)
                if position and part and part.Parent then
                    if entry.billboard.Adornee ~= part then entry.billboard.Adornee = part end
                    local text = string.format("%s\n%.0f m", entry.name, (position - root.Position).Magnitude / STUDS_PER_METER)
                    if text ~= entry.lastText then entry.lastText = text; entry.label.Text = text end
                end
            end
        end
    end
    function LT:Start()
        if self._running or self._destroyed then return end
        self._running = true
        self._scanToken += 1
        local token = self._scanToken
        table.insert(self._connections, Workspace.DescendantAdded:Connect(function(inst)
            task.defer(function()
                if not self._running or self._scanToken ~= token then return end
                local current = inst
                while current and current ~= Workspace do
                    if getTrackedColor(current) then self:_track(current) end
                    current = current.Parent
                end
            end)
        end))
        table.insert(self._connections, Workspace.DescendantRemoving:Connect(function(inst) self:_onRemoving(inst) end))
        local elapsed = 0
        table.insert(self._connections, RunService.Heartbeat:Connect(function(dt)
            elapsed += dt
            if elapsed < UPDATE_INTERVAL then return end
            elapsed = 0
            pcall(function() self:_refresh() end)
        end))
        task.spawn(function()
            local processed = 0
            for _, inst in ipairs(Workspace:GetDescendants()) do
                if not self._running or self._scanToken ~= token then return end
                if getTrackedColor(inst) then self:_track(inst) end
                processed += 1
                if processed % SCAN_BATCH_SIZE == 0 then task.wait() end
            end
        end)
    end
    function LT:Stop()
        if not self._running then return end
        self._running = false
        self._scanToken += 1
        for _, conn in ipairs(self._connections) do pcall(function() conn:Disconnect() end) end
        table.clear(self._connections)
        local items = {}
        for item in pairs(self._cache) do table.insert(items, item) end
        for _, item in ipairs(items) do self:_untrack(item) end
        table.clear(self._pending)
    end
    function LT:Destroy()
        if self._destroyed then return end
        self:Stop()
        self._destroyed = true
        pcall(function() self._highlightFolder:Destroy() end)
    end
    return LT
end)()

local function getActiveMap()
    local spawnFallback = nil
    for _, candidate in ipairs(Workspace:GetChildren()) do
        if candidate:IsA("Model") or candidate:IsA("Folder") then
            -- CoinContainer is the strongest signal that this is the active round map.
            if candidate:FindFirstChild("CoinContainer") then
                return candidate
            end
            -- Some lobby/map states expose Spawns before the round container appears.
            if not spawnFallback and candidate:FindFirstChild("Spawns") then
                spawnFallback = candidate
            end
        end
    end
    return spawnFallback
end

local function getActiveCoinContainer()
    local map = getActiveMap()
    return map and map:FindFirstChild("CoinContainer") or nil
end

weaponTracker = (function()
    local API = {}
    local skipped = setmetatable({}, { __mode = "k" })
    local running = false

    local function findTouchPart(drop)
        if not drop or not drop.Parent or not drop:IsDescendantOf(Workspace) then return nil end
        -- MM2's actual dropped sheriff weapon is Map.GunDrop and carries a TouchTransmitter.
        -- Its parent BasePart is the true pickup hitbox; visual gun skins are ignored.
        local transmitter = drop:FindFirstChildWhichIsA("TouchTransmitter", true)
        local part = transmitter and transmitter.Parent
        if not part or not part:IsA("BasePart") or not part.Parent then return nil end
        if not part.CanTouch or part.Size.Magnitude <= 0 then return nil end
        return part
    end

    local function findDroppedGun()
        local map = getActiveMap()
        if not map or not map.Parent or not map:IsDescendantOf(Workspace) then return nil, nil end
        local drop = map:FindFirstChild("GunDrop")
        if not drop then return nil, nil end
        local part = findTouchPart(drop)
        if not part then return nil, nil end
        return drop, part
    end

    function API:Start()
        running = true
    end

    function API:Stop()
        running = false
        table.clear(skipped)
    end

    function API:IsValid(obj)
        if not running or not obj then return false end
        local drop, part = findDroppedGun()
        return drop == obj and part ~= nil
    end

    function API:GetTouchPart(obj)
        if not running or not obj then return nil end
        local drop, part = findDroppedGun()
        if drop == obj then return part end
        return nil
    end

    function API:GetClosest(origin, maxDist)
        if not running then return nil, nil end
        local drop, part = findDroppedGun()
        if not drop or not part then return nil, nil end
        local now = os.clock()
        if (skipped[drop] or 0) > now then return nil, nil end
        local offset = part.Position - origin
        local distance = offset.Magnitude
        if maxDist and distance > maxDist then return nil, distance end
        return drop, distance
    end

    function API:GetStatus(origin, maxDist)
        if not running then return "OFF" end
        local drop, part = findDroppedGun()
        if not drop or not part then return "NO DROP" end
        if origin then
            local distance = (part.Position - origin).Magnitude
            if maxDist and distance > maxDist then return "OUT OF RANGE" end
        end
        return "READY"
    end

    function API:Skip(obj, seconds)
        if not running or not obj then return end
        skipped[obj] = os.clock() + math.clamp(tonumber(seconds) or 2, 0.25, 15)
    end

    function API:Destroy()
        self:Stop()
    end
    return API
end)()

TargetHUD = (function() local TH = {} TH.__index = TH local DISTANCE_INTERVAL = 0.5 local FADE_INFO = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) local BAR_INFO = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) local STUDS_PER_METER = 3.571 local COLORS = { Text = Color3.fromRGB(255, 255, 255), Muted = Color3.fromRGB(190, 190, 200), BarBack = Color3.fromRGB(10, 10, 14), High = Color3.fromRGB(90, 230, 130), Mid = Color3.fromRGB(255, 205, 80), Low = Color3.fromRGB(255, 90, 90) } local function healthColor(fraction) if fraction > 0.6 then return COLORS.High end if fraction > 0.3 then return COLORS.Mid end return COLORS.Low end local function getCharacterParts(player) local character = player.Character if not character or not character.Parent then return nil end local humanoid = character:FindFirstChildOfClass("Humanoid") local root = character:FindFirstChild("HumanoidRootPart") return character, humanoid, root end function TH.new(parentGui) local self = setmetatable({}, TH) self._destroyed = false
    local gui = Instance.new("ScreenGui")
    gui.Name = "LiberiumTargetOverlay"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.DisplayOrder = 70
    local staleGui = parentGui:FindFirstChild(gui.Name)
    if staleGui then staleGui:Destroy() end
    gui.Parent = parentGui
    self._gui = gui
    self._target = nil self._targetToken = 0 self._connections = {} self._humanoidConnections = {} self._fadeTween = nil self._fadeTweens = {} self._barTween = nil self._healthFraction = 1 local panel = create("Frame", {Name="TargetHUD",AnchorPoint=Vector2.new(0.5,0),Position=UDim2.new(0.5,0,0,12),Size=UDim2.new(0,260,0,64),BackgroundColor3=Color3.fromRGB(20,20,28),BackgroundTransparency=1,BorderSizePixel=0,Visible=false,ZIndex=30,Parent=self._gui}) self._panel = panel create("UICorner", {CornerRadius=UDim.new(0,12),Parent=panel}) self._stroke = create("UIStroke",{Color=Color3.fromRGB(255,255,255),Transparency=1,Thickness=1,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Parent=panel}) create("UIPadding", {PaddingTop=UDim.new(0,8),PaddingBottom=UDim.new(0,8),PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12),Parent=panel}) self._nameLabel = create("TextLabel", {Name="PlayerName",Size=UDim2.new(0.65,0,0,20),BackgroundTransparency=1,Text="",TextColor3=COLORS.Text,TextTransparency=1,Font=Enum.Font.GothamBold,TextSize=16,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,ZIndex=31,Parent=panel}) self._distanceLabel = create("TextLabel", {Name="Distance",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,0,0,0),Size=UDim2.new(0.35,0,0,20),BackgroundTransparency=1,Text="",TextColor3=COLORS.Muted,TextTransparency=1,Font=Enum.Font.GothamMedium,TextSize=14,TextXAlignment=Enum.TextXAlignment.Right,ZIndex=31,Parent=panel}) local barBack = create("Frame", {Name="BarBack",AnchorPoint=Vector2.new(0,1),Position=UDim2.new(0,0,1,0),Size=UDim2.new(1,0,0,12),BackgroundColor3=COLORS.BarBack,BackgroundTransparency=1,BorderSizePixel=0,ClipsDescendants=true,ZIndex=31,Parent=panel}) create("UICorner", {CornerRadius=UDim.new(0,6),Parent=barBack}) self._barBack = barBack self._barFill = create("Frame", {Name="BarFill",Size=UDim2.new(1,0,1,0),BackgroundColor3=COLORS.High,BackgroundTransparency=1,BorderSizePixel=0,ZIndex=32,Parent=barBack}) create("UICorner", {CornerRadius=UDim.new(0,6),Parent=self._barFill}) return self end function TH:_cancelFadeTweens()
    for _, activeTween in ipairs(self._fadeTweens or {}) do
        pcall(function() activeTween:Cancel() end)
    end
    table.clear(self._fadeTweens or {})
    self._fadeTween = nil
end
function TH:_fade(visible)
    self:_cancelFadeTweens()
    if visible then self._panel.Visible = true end
    local tweens = {
        TweenService:Create(self._panel, FADE_INFO, { BackgroundTransparency = visible and 0.35 or 1 }),
        TweenService:Create(self._stroke, FADE_INFO, { Transparency = visible and 0.8 or 1 }),
        TweenService:Create(self._nameLabel, FADE_INFO, { TextTransparency = visible and 0 or 1 }),
        TweenService:Create(self._distanceLabel, FADE_INFO, { TextTransparency = visible and 0 or 1 }),
        TweenService:Create(self._barBack, FADE_INFO, { BackgroundTransparency = visible and 0.2 or 1 }),
        TweenService:Create(self._barFill, FADE_INFO, { BackgroundTransparency = visible and 0 or 1 }),
    }
    self._fadeTweens = tweens
    for _, activeTween in ipairs(tweens) do activeTween:Play() end
    self._fadeTween = tweens[1]
    if not visible then
        local token = self._targetToken
        tweens[1].Completed:Once(function(state)
            if state == Enum.PlaybackState.Completed and self._targetToken == token and not self._destroyed then
                self._panel.Visible = false
            end
        end)
    end
end function TH:_setHealth(humanoid, instant) local maxHealth = math.max(humanoid.MaxHealth, 1) local fraction = math.clamp(humanoid.Health / maxHealth, 0, 1) self._healthFraction = fraction if self._barTween then self._barTween:Cancel() end local goal = { Size = UDim2.new(fraction, 0, 1, 0), BackgroundColor3 = healthColor(fraction) } if instant then self._barFill.Size = goal.Size self._barFill.BackgroundColor3 = goal.BackgroundColor3 else self._barTween = TweenService:Create(self._barFill, BAR_INFO, goal) self._barTween:Play() end end function TH:_updateDistance() local target = self._target local localPlayer = Players.LocalPlayer if not target or not localPlayer then return end local _, _, targetRoot = getCharacterParts(target) local _, _, myRoot = getCharacterParts(localPlayer) if targetRoot and myRoot then self._distanceLabel.Text = string.format("%.0f m", (targetRoot.Position - myRoot.Position).Magnitude / STUDS_PER_METER) else self._distanceLabel.Text = "-- m" end end function TH:_disconnectHumanoid() for _, conn in ipairs(self._humanoidConnections) do pcall(function() conn:Disconnect() end) end table.clear(self._humanoidConnections) end
function TH:_disconnectTarget() for _, conn in ipairs(self._connections) do pcall(function() conn:Disconnect() end) end table.clear(self._connections) self:_disconnectHumanoid() end
function TH:_bindHumanoid(humanoid, token) self:_disconnectHumanoid() self:_setHealth(humanoid, true) table.insert(self._humanoidConnections, humanoid.HealthChanged:Connect(function() if self._targetToken == token then self:_setHealth(humanoid) end end)) table.insert(self._humanoidConnections, humanoid:GetPropertyChangedSignal("MaxHealth"):Connect(function() if self._targetToken == token then self:_setHealth(humanoid) end end)) end function TH:SetTarget(player) if self._destroyed then return end if self._target == player then return end self._targetToken += 1 local token = self._targetToken self:_disconnectTarget() if self._barTween then self._barTween:Cancel() self._barTween = nil end self._target = player self._healthFraction = 1 self._barFill.Size = UDim2.new(0, 0, 1, 0) self._barFill.BackgroundColor3 = COLORS.High if not player then self:_fade(false) return end self._nameLabel.Text = player.DisplayName ~= player.Name and player.DisplayName or player.Name self._distanceLabel.Text = "-- m" local function bindCharacter(character) if self._targetToken ~= token or not character then return end local humanoid = character:WaitForChild("Humanoid", 5) if humanoid and self._targetToken == token and player.Character == character then self:_bindHumanoid(humanoid, token) end end table.insert(self._connections, player.CharacterAdded:Connect(function(character) task.spawn(bindCharacter, character) end)) if player.Character then task.spawn(bindCharacter, player.Character) else self._barFill.Size = UDim2.new(0, 0, 1, 0) end table.insert(self._connections, Players.PlayerRemoving:Connect(function(leaving) if leaving == player and self._targetToken == token then self:SetTarget(nil) end end)) self:_updateDistance() task.spawn(function() while self._targetToken == token and not self._destroyed do task.wait(DISTANCE_INTERVAL) if self._targetToken ~= token or self._destroyed then break end pcall(function() self:_updateDistance() end) end end) self:_fade(true) end function TH:Destroy() if self._destroyed then return end self._destroyed = true self._targetToken += 1 self:_disconnectTarget() self:_cancelFadeTweens() if self._barTween then self._barTween:Cancel() end pcall(function() self._panel:Destroy() end)
    if self._gui then pcall(function() self._gui:Destroy() end); self._gui = nil end
end
return TH
end)()

FOVCircle = (function() local FOV = {} FOV.__index = FOV local DEFAULT_RADIUS = 150 local DEFAULT_COLOR = Color3.fromRGB(255, 255, 255) local STROKE_THICKNESS = 1.5 local MIN_RADIUS = 4 function FOV.new(parentGui, radius) local self = setmetatable({}, FOV) self._destroyed = false self._connections = {} self._radius = math.max(tonumber(radius) or DEFAULT_RADIUS, MIN_RADIUS) local gui = Instance.new("ScreenGui") gui.Name = "FOVCircle" gui.IgnoreGuiInset = true gui.ResetOnSpawn = false gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling gui.DisplayOrder = 90 gui.Parent = parentGui self._gui = gui local circle = Instance.new("Frame") circle.Name = "Circle" circle.AnchorPoint = Vector2.new(0.5, 0.5) circle.Position = UDim2.fromScale(0.5, 0.5) circle.BackgroundTransparency = 1 circle.BorderSizePixel = 0 circle.Active = false circle.Selectable = false circle.Parent = gui self._circle = circle create("UICorner", {CornerRadius=UDim.new(0.5,0),Parent=circle}) local stroke = create("UIStroke",{Color=DEFAULT_COLOR,Thickness=STROKE_THICKNESS,ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Parent=circle}) self._stroke = stroke self:_applySize() return self end function FOV:_applySize() if self._destroyed then return end local diameter = math.max(self._radius, MIN_RADIUS) * 2 self._circle.Size = UDim2.fromOffset(diameter, diameter) end function FOV:SetRadius(pixels) if self._destroyed or type(pixels) ~= "number" or pixels ~= pixels then return end self._radius = math.clamp(pixels, MIN_RADIUS, 1000) self:_applySize() end function FOV:GetRadius() return self._radius end function FOV:SetColor(color) if self._destroyed then return end self._stroke.Color = color end function FOV:Destroy() if self._destroyed then return end self._destroyed = true for _, conn in ipairs(self._connections) do pcall(function() conn:Disconnect() end) end table.clear(self._connections) pcall(function() self._gui:Destroy() end) end return FOV end)()

TracerEffect = (function() local TE = {} local FADE_TIME = 0.3 local THICKNESS = 0.15 local MAX_ACTIVE = 100 local MIN_LENGTH = 0.05 local DEFAULT_COLOR = Color3.fromRGB(255, 220, 120) local FADE_INFO = TweenInfo.new(FADE_TIME, Enum.EasingStyle.Linear) local active = {} local activeCount = 0 local nextId = 0 local folder = nil local function getFolder() if folder and folder.Parent then return folder end folder = Instance.new("Folder") folder.Name = "Tracers" folder.Parent = Workspace return folder end local function cleanup(part) local entry = active[part] if not entry then return end active[part] = nil activeCount -= 1 pcall(function() entry.tween:Cancel() end) pcall(function() part:Destroy() end) end local function evictOldest() local oldestPart, oldestId = nil, math.huge for part, entry in pairs(active) do if entry.id < oldestId then oldestPart, oldestId = part, entry.id end end if oldestPart then cleanup(oldestPart) end end function TE.Create(startPosition, endPosition, color) if typeof(startPosition) ~= "Vector3" or typeof(endPosition) ~= "Vector3" then return nil end local length = (endPosition - startPosition).Magnitude if length < MIN_LENGTH then return nil end if activeCount >= MAX_ACTIVE then evictOldest() end local ok, part = pcall(function() local p = Instance.new("Part") p.Name = "Tracer" p.Anchored = true p.CanCollide = false p.CanQuery = false p.CanTouch = false p.CastShadow = false p.Massless = true p.Material = Enum.Material.Neon p.Color = color or DEFAULT_COLOR p.Transparency = 0 p.Size = Vector3.new(THICKNESS, THICKNESS, length) p.CFrame = CFrame.lookAt(startPosition, endPosition) * CFrame.new(0, 0, -length / 2) p.Parent = getFolder() return p end) if not ok or not part then return nil end nextId += 1 local tween = TweenService:Create(part, FADE_INFO, { Transparency = 1 }) active[part] = { tween = tween, id = nextId } activeCount += 1 tween.Completed:Once(function() cleanup(part) end) tween:Play() Debris:AddItem(part, FADE_TIME + 1) return part end function TE.DestroyAll() local parts = {} for part in pairs(active) do table.insert(parts, part) end for _, part in ipairs(parts) do cleanup(part) end if folder then pcall(function() folder:Destroy() end) folder = nil end end function TE.GetActiveCount() return activeCount end return TE end)()

local tracerToolConnections = setmetatable({}, { __mode = "k" })
local tracerWatchConnections = {}
local function startTracerHooks()
    if #tracerWatchConnections > 0 then return end

    local watchedContainers = setmetatable({}, { __mode = "k" })

    local function bindTool(tool)
        if not tool or not tool:IsA("Tool") or tracerToolConnections[tool] then return end
        local name = string.lower(tool.Name)
        if not (name:find("gun", 1, true) or name:find("pistol", 1, true) or name:find("revolver", 1, true)) then return end

        local activatedConnection = tool.Activated:Connect(function()
            if not CFG.Tracers or not isRunning then return end
            local camera = Workspace.CurrentCamera
            if not camera then return end

            local viewport = camera.ViewportSize
            local ray = camera:ViewportPointToRay(viewport.X * 0.5, viewport.Y * 0.5)
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            local excluded = {}
            if LocalPlayer.Character then table.insert(excluded, LocalPlayer.Character) end
            if aimMarker then table.insert(excluded, aimMarker) end
            params.FilterDescendantsInstances = excluded

            local hit = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
            local endpoint = hit and hit.Position or (ray.Origin + ray.Direction * 250)
            local handle = tool:FindFirstChild("Handle")
            local origin = handle and handle:IsA("BasePart") and handle.Position or ray.Origin
            TracerEffect.Create(origin, endpoint, colorFromName and colorFromName(CFG.TracerColor) or Color3.fromRGB(255,220,48))
        end)

        local ancestryConnection
        ancestryConnection = tool.AncestryChanged:Connect(function(_, parent)
            if parent ~= nil then return end
            pcall(function() activatedConnection:Disconnect() end)
            if ancestryConnection then pcall(function() ancestryConnection:Disconnect() end) end
            tracerToolConnections[tool] = nil
        end)
        tracerToolConnections[tool] = {
            Activated = activatedConnection,
            Ancestry = ancestryConnection
        }
    end

    local function trackConnection(connection)
        table.insert(tracerWatchConnections, connection)
        return connection
    end

    local function watch(container)
        if not container or watchedContainers[container] then return end
        watchedContainers[container] = true

        for _, child in ipairs(container:GetChildren()) do bindTool(child) end

        local added
        local removing
        local function detach()
            if not watchedContainers[container] then return end
            watchedContainers[container] = nil

            if added then pcall(function() added:Disconnect() end) end
            if removing then pcall(function() removing:Disconnect() end) end

            for index = #tracerWatchConnections, 1, -1 do
                local connection = tracerWatchConnections[index]
                if connection == added or connection == removing then
                    table.remove(tracerWatchConnections, index)
                end
            end
        end

        added = trackConnection(container.ChildAdded:Connect(bindTool))
        removing = trackConnection(container.AncestryChanged:Connect(function(_, parent)
            if parent == nil then detach() end
        end))
    end

    local function watchCurrentBackpack()
        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        if backpack then watch(backpack) end
    end

    watchCurrentBackpack()
    if LocalPlayer.Character then watch(LocalPlayer.Character) end

    trackConnection(LocalPlayer.ChildAdded:Connect(function(child)
        if child:IsA("Backpack") then watch(child) end
    end))
    trackConnection(LocalPlayer.CharacterAdded:Connect(function(character)
        watch(character)
        watchCurrentBackpack()
    end))
end

stopTracerHooks = function()
    for _, connection in ipairs(tracerWatchConnections) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(tracerWatchConnections)

    -- Disconnect both the firing callback and the destruction watcher for every tool.
    for tool, connections in pairs(tracerToolConnections) do
        if connections then
            if connections.Activated then pcall(function() connections.Activated:Disconnect() end) end
            if connections.Ancestry then pcall(function() connections.Ancestry:Disconnect() end) end
        end
        tracerToolConnections[tool] = nil
    end

    if TracerEffect then pcall(function() TracerEffect.DestroyAll() end) end
end

SkeletonVisualizer = (function() local SV = {} SV.__index = SV local MAX_PLAYERS = 20 local DEFAULT_COLOR = Color3.fromRGB(255, 255, 255) local BEAM_WIDTH = 0.12 local BEAM_ZOFFSET = 1 local PART_WAIT = 5 local FOLDER_NAME = "SkeletonVisualizer" local JOINTS = { Head = { R15 = "Head", R6 = "Head" }, UpperTorso = { R15 = "UpperTorso", R6 = "Torso" }, LowerTorso = { R15 = "LowerTorso", R6 = "Torso" }, LeftArm = { R15 = "LeftUpperArm", R6 = "Left Arm" }, RightArm = { R15 = "RightUpperArm", R6 = "Right Arm" }, LeftLeg = { R15 = "LeftUpperLeg", R6 = "Left Leg" }, RightLeg = { R15 = "RightUpperLeg", R6 = "Right Leg" } } local BONES = { { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" }, { "UpperTorso", "LeftArm" }, { "UpperTorso", "RightArm" }, { "LowerTorso", "LeftLeg" }, { "LowerTorso", "RightLeg" } } function SV.new(parentGui) local self = setmetatable({}, SV) self._destroyed = false self._visible = false self._color = DEFAULT_COLOR self._players = {} self._count = 0 self._connections = {} local localPlayer = Players.LocalPlayer for _, player in ipairs(Players:GetPlayers()) do if player ~= localPlayer then self:_addPlayer(player) end end table.insert(self._connections, Players.PlayerAdded:Connect(function(player) self:_addPlayer(player) end)) table.insert(self._connections, Players.PlayerRemoving:Connect(function(player) self:_removePlayer(player) self:_fillSlots() end)) return self end function SV:_clear(player) local state = self._players[player] if not state then return end if state.folder then pcall(function() state.folder:Destroy() end) state.folder = nil end for _, attachment in ipairs(state.attachments) do pcall(function() attachment:Destroy() end) end table.clear(state.attachments) table.clear(state.beams) end function SV:_build(player, character)
    local state = self._players[player]
    if not state or self._destroyed or not self._visible then return end

    state.token += 1
    local token = state.token
    self:_clear(player)

    local function stale()
        return self._destroyed
            or self._players[player] ~= state
            or state.token ~= token
            or player.Character ~= character
            or not character.Parent
            or not self._visible
    end

    local ok, err = pcall(function()
        local humanoid = character:WaitForChild("Humanoid", PART_WAIT)
        if not humanoid or stale() then return end

        local rig = humanoid.RigType == Enum.HumanoidRigType.R15 and "R15" or "R6"
        local partByJoint = {}

        for jointName, rigNames in pairs(JOINTS) do
            local part = character:WaitForChild(rigNames[rig], PART_WAIT)
            if stale() then return end
            if part and part:IsA("BasePart") then
                partByJoint[jointName] = part
            end
        end

        local motors = {}
        for _, descendant in ipairs(character:GetDescendants()) do
            if descendant:IsA("Motor6D") and descendant.Part0 and descendant.Part1 then
                table.insert(motors, descendant)
            end
        end

        local function edgeOffset(part, worldDirection)
            local localDirection = part.CFrame:VectorToObjectSpace(worldDirection)
            local half = part.Size * 0.5
            local ratio = math.max(
                math.abs(localDirection.X) / math.max(half.X, 0.05),
                math.abs(localDirection.Y) / math.max(half.Y, 0.05),
                math.abs(localDirection.Z) / math.max(half.Z, 0.05)
            )
            if ratio <= 0 then return Vector3.zero end
            return localDirection / ratio
        end

        local function getJointOffsets(partA, partB)
            for _, motor in ipairs(motors) do
                if motor.Part0 == partA and motor.Part1 == partB then
                    return motor.C0.Position, motor.C1.Position
                elseif motor.Part0 == partB and motor.Part1 == partA then
                    return motor.C1.Position, motor.C0.Position
                end
            end

            -- Fallback for custom rigs without a direct Motor6D between the expected parts.
            local delta = partB.Position - partA.Position
            if delta.Magnitude < 0.001 then
                return Vector3.zero, Vector3.zero
            end
            local direction = delta.Unit
            return edgeOffset(partA, direction), edgeOffset(partB, -direction)
        end

        local folder = Instance.new("Folder")
        folder.Name = FOLDER_NAME

        for _, bone in ipairs(BONES) do
            if stale() then
                folder:Destroy()
                if self._players[player] == state and state.token == token then
                    self:_clear(player)
                end
                return
            end

            local nameA, nameB = bone[1], bone[2]
            local partA, partB = partByJoint[nameA], partByJoint[nameB]

            if partA and partB and partA ~= partB then
                local offsetA, offsetB = getJointOffsets(partA, partB)

                local attachmentA = Instance.new("Attachment")
                attachmentA.Name = "SkeletonAttachment_" .. nameA .. "_" .. nameB .. "_A"
                attachmentA.Position = offsetA
                attachmentA.Parent = partA
                table.insert(state.attachments, attachmentA)

                local attachmentB = Instance.new("Attachment")
                attachmentB.Name = "SkeletonAttachment_" .. nameA .. "_" .. nameB .. "_B"
                attachmentB.Position = offsetB
                attachmentB.Parent = partB
                table.insert(state.attachments, attachmentB)

                local beam = Instance.new("Beam")
                beam.Name = nameA .. "_" .. nameB
                beam.Attachment0 = attachmentA
                beam.Attachment1 = attachmentB
                beam.Color = ColorSequence.new(self._color)
                beam.Width0 = BEAM_WIDTH
                beam.Width1 = BEAM_WIDTH
                beam.FaceCamera = true
                beam.LightEmission = 1
                beam.LightInfluence = 0
                beam.Transparency = NumberSequence.new(0)
                beam.Segments = 1
                beam.ZOffset = BEAM_ZOFFSET
                beam.Enabled = self._visible
                beam.Parent = folder
                table.insert(state.beams, beam)
            end
        end

        if stale() then
            folder:Destroy()
            if self._players[player] == state and state.token == token then
                self:_clear(player)
            end
            return
        end

        folder.Parent = character
        state.folder = folder
    end)

    if not ok then
        warn("[SkeletonVisualizer] build failed for " .. player.Name .. ": " .. tostring(err))
        if self._players[player] == state and state.token == token then
            self:_clear(player)
        end
    end
end
function SV:_addPlayer(player) if self._destroyed or player == Players.LocalPlayer then return end if self._players[player] then return end if self._count >= MAX_PLAYERS then return end local state = { token = 0, folder = nil, attachments = {}, beams = {}, connections = {} } self._players[player] = state self._count += 1 table.insert(state.connections, player.CharacterAdded:Connect(function(character) task.spawn(function() self:_build(player, character) end) end)) table.insert(state.connections, player.CharacterRemoving:Connect(function() state.token += 1 self:_clear(player) end)) if player.Character then task.spawn(function() self:_build(player, player.Character) end) end end function SV:_removePlayer(player) local state = self._players[player] if not state then return end state.token += 1 for _, conn in ipairs(state.connections) do pcall(function() conn:Disconnect() end) end self:_clear(player) self._players[player] = nil self._count -= 1 end function SV:_fillSlots() if self._destroyed then return end for _, player in ipairs(Players:GetPlayers()) do if self._count >= MAX_PLAYERS then break end self:_addPlayer(player) end end function SV:SetVisible(visible)
    if self._destroyed then return end
    visible = visible == true
    if self._visible == visible then return end
    self._visible = visible
    if not visible then
        for player, state in pairs(self._players) do
            state.token += 1
            self:_clear(player)
        end
        return
    end
    for player in pairs(self._players) do
        local character = player.Character
        if character then
            task.spawn(function() self:_build(player, character) end)
        end
    end
end function SV:SetColor(color) if self._destroyed or typeof(color) ~= "Color3" then return end self._color = color local sequence = ColorSequence.new(color) for _, state in pairs(self._players) do for _, beam in ipairs(state.beams) do beam.Color = sequence end end end function SV:Destroy() if self._destroyed then return end self._destroyed = true for _, conn in ipairs(self._connections) do pcall(function() conn:Disconnect() end) end table.clear(self._connections) local players = {} for player in pairs(self._players) do table.insert(players, player) end for _, player in ipairs(players) do self:_removePlayer(player) end end return SV end)()

local Win, Tab, Sub, Sec = {}, {}, {}, {}
Win.__index, Tab.__index, Sub.__index, Sec.__index = Win, Tab, Sub, Sec
local Lib = {}
function Lib.new(title)
    local s = setmetatable({Tabs={}, Conns={}}, Win)
    local old = PlayerGui:FindFirstChild("GlassUI") if old then old:Destroy() end
    s.Gui = create("ScreenGui", {Name="GlassUI",ResetOnSpawn=false,IgnoreGuiInset=false,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,DisplayOrder=2000,Parent=PlayerGui})
    s.Scale = create("UIScale", {Parent=s.Gui})
    local cameraConnection
    local function upd()
        local cam = workspace.CurrentCamera
        if cam then
            -- Portrait-first layout on touch devices: preserve readable controls instead of
            -- shrinking the desktop panel until every tap target becomes tiny.
            local mobile = UserInputService.TouchEnabled and cam.ViewportSize.X < 700
            local portrait = cam.ViewportSize.Y >= cam.ViewportSize.X
            local compactPortrait = mobile and portrait
            local baseWidth = compactPortrait and 480 or 620
            local baseHeight = compactPortrait and 620 or 460
            local sideWidth = compactPortrait and 128 or 158
            s.MobileLayout = mobile
            s.PortraitLayout = compactPortrait
            s.SideWidth = sideWidth
            local verticalMargin = UserInputService.TouchEnabled and 52 or 18
            local availableWidth = math.max(1, cam.ViewportSize.X - 12)
            local availableHeight = math.max(1, cam.ViewportSize.Y - verticalMargin)
            local fitScale = math.min(availableWidth / baseWidth, availableHeight / baseHeight)
            s.Scale.Scale = math.clamp(fitScale, 0.35, 1)
            if s.Main then s.Main.Size = UDim2.fromOffset(baseWidth, baseHeight) end
            if s.Side then s.Side.Size = UDim2.new(0, sideWidth, 1, -54) end
            if s.Content then
                s.Content.Position = UDim2.fromOffset(sideWidth, 54)
                s.Content.Size = UDim2.new(1, -sideWidth, 1, -54)
            end
        end
    end
    local function bindCamera()
        if cameraConnection then cameraConnection:Disconnect() cameraConnection = nil end
        local cam = workspace.CurrentCamera
        if cam then cameraConnection = cam:GetPropertyChangedSignal("ViewportSize"):Connect(upd) end
        s.CameraConnection = cameraConnection
        upd()
    end
    bindCamera()
    table.insert(s.Conns, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera))
    s.Main = create("Frame", {Name="Main",AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),Size=UDim2.fromOffset(620,460),BackgroundColor3=THEME.Background,BackgroundTransparency=0.025,Parent=s.Gui}, {corner(18), stroke(1.35,0.22)})
    create("UIGradient", {Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(31,22,56)),ColorSequenceKeypoint.new(0.46,Color3.fromRGB(10,14,27)),ColorSequenceKeypoint.new(1,Color3.fromRGB(8,25,38))}),Rotation=32,Parent=s.Main})
    s.Inner = create("Frame", {Name="Inner",Position=UDim2.fromOffset(5,5),Size=UDim2.new(1,-10,1,-10),BackgroundColor3=THEME.Background,BackgroundTransparency=0.105,ClipsDescendants=true,Parent=s.Main}, {corner(14), stroke(1,0.68)})
    s.Title = create("Frame", {Name="TopBar",Size=UDim2.new(1,0,0,54),BackgroundColor3=Color3.fromRGB(16,18,32),BackgroundTransparency=0.025,Active=true,Parent=s.Inner}, {create("UIGradient", {Color=ColorSequence.new({ColorSequenceKeypoint.new(0,Color3.fromRGB(56,35,91)),ColorSequenceKeypoint.new(0.52,Color3.fromRGB(24,30,52)),ColorSequenceKeypoint.new(1,Color3.fromRGB(14,48,61))}),Rotation=0}), create("Frame", {Name="AccentLine",Position=UDim2.new(0,0,1,-2),Size=UDim2.new(1,0,0,2),BackgroundColor3=THEME.Accent,BorderSizePixel=0}, {create("UIGradient", {Color=ColorSequence.new(THEME.Accent,THEME.Accent2),Rotation=0})})})
    local logo = create("Frame", {Name="BrandMark",Position=UDim2.fromOffset(13,8),Size=UDim2.fromOffset(31,31),BackgroundColor3=THEME.Accent,Parent=s.Title}, {corner(9),stroke(1,0.34),create("UIGradient", {Color=ColorSequence.new(THEME.Accent,THEME.Accent2),Rotation=35})})
    label({Text="L",Font=Enum.Font.GothamBlack,TextSize=20,TextColor3=Color3.new(1,1,1),TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromScale(0,0),Size=UDim2.fromScale(1,1),Parent=logo})
    label({Text="LIBERIUM HUB",Font=Enum.Font.GothamBlack,TextSize=17,TextColor3=THEME.Text,Position=UDim2.fromOffset(53,5),Size=UDim2.new(0,160,0,24),Parent=s.Title})
    label({Text=title or "NEON CONTROL CENTER  /  MM2",Font=Enum.Font.GothamMedium,TextSize=9,TextColor3=THEME.SubText,Position=UDim2.fromOffset(54,29),Size=UDim2.new(1,-200,0,16),Parent=s.Title})
    local status = create("Frame", {Name="StatusPill",AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-14,0.5,0),Size=UDim2.fromOffset(132,27),BackgroundColor3=Color3.fromRGB(19,43,53),BackgroundTransparency=0.06,Parent=s.Title}, {corner(13),stroke(1,0.48),create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(25,55,62),Color3.fromRGB(22,30,51)),Rotation=90})})
    create("Frame", {Position=UDim2.fromOffset(10,10),Size=UDim2.fromOffset(7,7),BackgroundColor3=Color3.fromRGB(90,240,174),BorderSizePixel=0,Parent=status}, {corner(4),stroke(1,0.25)})
    label({Text="MM2  /  NEON GLASS  /  v91.70",Font=Enum.Font.GothamBold,TextSize=8,TextColor3=Color3.fromRGB(170,246,220),Position=UDim2.fromOffset(23,0),Size=UDim2.new(1,-27,1,0),Parent=status})
    s.Side = create("ScrollingFrame", {Position=UDim2.fromOffset(0,54),Size=UDim2.new(0,158,1,-54),BackgroundColor3=THEME.Surface,BackgroundTransparency=0.005,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=THEME.Accent2,AutomaticCanvasSize=Enum.AutomaticSize.Y,Parent=s.Inner}, {pad(9),create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(19,21,39),Color3.fromRGB(10,16,29)),Rotation=90}),create("UIListLayout", {Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})})
    s.NavHeader = create("Frame", {Name="NavHeader",Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,LayoutOrder=-10,Parent=s.Side})
    label({Text="WORKSPACE  /  NAVIGATION",Font=Enum.Font.GothamBold,TextSize=9,TextColor3=THEME.SubText,Position=UDim2.fromOffset(4,2),Size=UDim2.new(1,-8,0,14),Parent=s.NavHeader})
    create("Frame", {Position=UDim2.new(0,4,1,-3),Size=UDim2.new(1,-8,0,1),BackgroundColor3=THEME.Stroke,BackgroundTransparency=0.52,BorderSizePixel=0,Parent=s.NavHeader}, {create("UIGradient", {Color=ColorSequence.new(THEME.Accent,THEME.Accent2),Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.05),NumberSequenceKeypoint.new(1,0.72)})})})
    s.NavFooter = create("Frame", {Name="NavFooter",Size=UDim2.new(1,0,0,37),BackgroundColor3=THEME.Element,BackgroundTransparency=0.42,LayoutOrder=9999,Parent=s.Side}, {corner(9),stroke(1,0.72)})
    label({Text="DELTA  •  ANDROID",Font=Enum.Font.GothamBold,TextSize=9,TextColor3=THEME.Text,Position=UDim2.fromOffset(8,4),Size=UDim2.new(1,-16,0,13),Parent=s.NavFooter})
    label({Text="LIBERIUM HUB  /  v91.70",Font=Enum.Font.GothamMedium,TextSize=8,TextColor3=THEME.SubText,Position=UDim2.fromOffset(8,18),Size=UDim2.new(1,-16,0,12),Parent=s.NavFooter})
    s.Content = create("Frame", {Position=UDim2.fromOffset(158,54),Size=UDim2.new(1,-158,1,-54),BackgroundColor3=THEME.Background,BackgroundTransparency=0.74,ClipsDescendants=true,Parent=s.Inner}, {create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(18,20,38),Color3.fromRGB(8,19,31)),Rotation=35})})
    upd()
    local dragInput, dragStart, dragPosition
    table.insert(s.Conns, s.Title.InputBegan:Connect(function(input)
        if dragInput then return end
        local inputType = input.UserInputType
        if inputType ~= Enum.UserInputType.MouseButton1 and inputType ~= Enum.UserInputType.Touch then return end
        dragInput, dragStart, dragPosition = input, input.Position, s.Main.Position
    end))
    table.insert(s.Conns, UserInputService.InputChanged:Connect(function(input)
        if not dragInput then return end
        local isTouchDrag = input == dragInput
        local isMouseDrag = dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement
        if not (isTouchDrag or isMouseDrag) then return end
        local delta = (input.Position - dragStart) / s.Scale.Scale
        s.Main.Position = UDim2.new(dragPosition.X.Scale, dragPosition.X.Offset + delta.X, dragPosition.Y.Scale, dragPosition.Y.Offset + delta.Y)
    end))
    table.insert(s.Conns, UserInputService.InputEnded:Connect(function(input)
        if not dragInput then return end
        local isTouchEnd = input == dragInput
        local isMouseEnd = dragInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1
        if isTouchEnd or isMouseEnd then dragInput, dragStart, dragPosition = nil, nil, nil end
    end))
    return s
end
function Win:_Select(t)
    if self.Active==t then return end
    self.Active=t
    for _, v in ipairs(self.Tabs) do
        local active = v==t
        tween(v.Btn, FAST, {BackgroundTransparency=active and 0.69 or 1})
        tween(v.Lbl, FAST, {TextColor3=active and THEME.Text or THEME.SubText})
        tween(v.Icon, FAST, {TextColor3=active and THEME.Accent2 or THEME.SubText})
        if v.BtnStroke then v.BtnStroke.Transparency = active and 0.48 or 0.94 end
        v.ActiveMark.Visible = active
        if not active then v.Cont.Visible=false v.Cont.BackgroundTransparency=1 end
    end
    t.Cont.Position=UDim2.fromOffset(0,7) t.Cont.Visible=true
    tween(t.Cont,SLOW,{BackgroundTransparency=1,Position=UDim2.fromOffset(0,0)})
end
function Win:AddTab(name, icon)
    local t = setmetatable({Win=self,Name=name,Subs={}}, Tab)
    t.Btn = create("TextButton", {Size=UDim2.new(1,0,0,43),BackgroundTransparency=1,BackgroundColor3=THEME.Accent,Text="",AutoButtonColor=false,Parent=self.Side}, {corner(10),stroke(1,0.94),create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(76,52,126),Color3.fromRGB(28,66,82)),Rotation=0,Transparency=NumberSequence.new(0.56)})})
    t.BtnStroke = t.Btn:FindFirstChildOfClass("UIStroke")
    t.ActiveMark = create("Frame", {Name="ActiveMark",Position=UDim2.fromOffset(0,8),Size=UDim2.fromOffset(4,27),BackgroundColor3=THEME.Accent2,BorderSizePixel=0,Visible=false,Parent=t.Btn}, {corner(3),create("UIGradient", {Color=ColorSequence.new(THEME.Accent2,THEME.Accent),Rotation=90})})
    t.Icon = label({Text=icon or "•",TextSize=15,TextColor3=THEME.SubText,TextXAlignment=Enum.TextXAlignment.Center,Position=UDim2.fromOffset(8,0),Size=UDim2.new(0,22,1,0),Parent=t.Btn})
    t.Lbl = label({Text=name,TextColor3=THEME.SubText,Position=UDim2.fromOffset(38,0),Size=UDim2.new(1,-44,1,0),Parent=t.Btn})
    t.Btn.LayoutOrder = #self.Tabs + 1
    t.Btn.MouseEnter:Connect(function() if self.Active~=t then tween(t.Btn,FAST,{BackgroundTransparency=0.88}) end end)
    t.Btn.MouseLeave:Connect(function() if self.Active~=t then tween(t.Btn,FAST,{BackgroundTransparency=1}) end end)
    t.Btn.Activated:Connect(function() self:_Select(t) end)
    t.Cont = create("Frame", {Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,Parent=self.Content})
    t.SubBar = create("ScrollingFrame", {Size=UDim2.new(1,0,0,40),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=2,ScrollBarImageColor3=THEME.Accent,ScrollingDirection=Enum.ScrollingDirection.X,AutomaticCanvasSize=Enum.AutomaticSize.X,CanvasSize=UDim2.new(0,0,0,0),Parent=t.Cont}, {pad(4), create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal,Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder})})
    t.PageHolder = create("Frame", {Position=UDim2.fromOffset(0,44),Size=UDim2.new(1,0,1,-44),BackgroundTransparency=1,Parent=t.Cont})
    table.insert(self.Tabs, t) if #self.Tabs==1 then self:_Select(t) end return t
end
function Win:Destroy()
    if self.CameraConnection then pcall(function() self.CameraConnection:Disconnect() end) self.CameraConnection = nil end
    for _, connection in ipairs(self.Conns or {}) do
        pcall(function() connection:Disconnect() end)
    end
    table.clear(self.Conns or {})
    if self.Gui then
        pcall(function() self.Gui:Destroy() end)
        self.Gui = nil
    end
end

function Tab:_SelectSub(s) if self.ActiveSub==s then return end self.ActiveSub=s for _, v in ipairs(self.Subs) do local a = v==s tween(v.Btn,FAST,{BackgroundTransparency=a and 0.7 or 0.96,TextColor3=a and THEME.Text or THEME.SubText}) if v.Mark then v.Mark.Visible=a end if v.BtnStroke then v.BtnStroke.Transparency=a and 0.48 or 0.96 end if not a then v.Page.Visible=false end end s.Page.Visible=true if s.Scroll then s.Scroll.CanvasPosition=Vector2.zero end end
function Tab:AddSubTab(name)
    local s = setmetatable({Tab=self,Name=name}, Sub)
    s.Btn = create("TextButton", {Text=name,Font=Enum.Font.GothamBold,TextSize=11,TextColor3=THEME.SubText,BackgroundColor3=THEME.Accent,BackgroundTransparency=0.96,AutoButtonColor=false,AutomaticSize=Enum.AutomaticSize.X,Size=UDim2.new(0,0,1,0),Parent=self.SubBar}, {corner(9),stroke(1,0.95),create("UIPadding", {PaddingLeft=UDim.new(0,14),PaddingRight=UDim.new(0,14)})})
    s.BtnStroke = s.Btn:FindFirstChildOfClass("UIStroke")
    s.Mark = create("Frame", {Name="ActiveMark",AnchorPoint=Vector2.new(0.5,1),Position=UDim2.new(0.5,0,1,-2),Size=UDim2.new(1,-22,0,2),BackgroundColor3=THEME.Accent2,BorderSizePixel=0,Visible=false,Parent=s.Btn}, {corner(2),create("UIGradient", {Color=ColorSequence.new(THEME.Accent,THEME.Accent2)})})
    s.Page = create("Frame", {Size=UDim2.fromScale(1,1),BackgroundTransparency=1,Visible=false,Parent=self.PageHolder})
    s.Scroll = create("ScrollingFrame", {Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ScrollBarThickness=3,ScrollBarImageColor3=THEME.Accent,AutomaticCanvasSize=Enum.AutomaticSize.Y,Parent=s.Page}, {pad(8), create("UIListLayout", {Padding=UDim.new(0,8)})})
    s.Btn.Activated:Connect(function() self:_SelectSub(s) end) table.insert(self.Subs, s) if #self.Subs==1 then self:_SelectSub(s) end return s
end
function Sub:AddSection(name)
    local s = setmetatable({Sub=self,Win=self.Tab.Win}, Sec)
    s.Frame = create("Frame", {Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,BackgroundColor3=THEME.Element,BackgroundTransparency=0.075,Parent=self.Scroll}, {corner(14),stroke(1,0.56),create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(27,29,52),Color3.fromRGB(13,20,35)),Rotation=90}),pad(12),create("UIListLayout", {Padding=UDim.new(0,8)})})
    local heading = create("Frame", {Size=UDim2.new(1,0,0,23),BackgroundTransparency=1,Parent=s.Frame})
    create("Frame", {Position=UDim2.fromOffset(0,2),Size=UDim2.fromOffset(3,17),BackgroundColor3=THEME.Accent2,BorderSizePixel=0,Parent=heading}, {corner(2),create("UIGradient", {Color=ColorSequence.new(THEME.Accent2,THEME.Accent),Rotation=90})})
    label({Text=string.upper(name),Font=Enum.Font.GothamBlack,TextSize=11,TextColor3=THEME.Text,Position=UDim2.fromOffset(10,0),Size=UDim2.new(1,-12,0,18),Parent=heading})
    create("Frame", {Position=UDim2.new(0,10,1,-1),Size=UDim2.new(1,-10,0,1),BackgroundColor3=THEME.Stroke,BackgroundTransparency=0.68,BorderSizePixel=0,Parent=heading})
    return s
end
function Sec:AddToggle(name, def, cb)
    local st = def==true
    local r = create("TextButton", {Size=UDim2.new(1,0,0,52),Text="",AutoButtonColor=false,BackgroundColor3=THEME.Element,BackgroundTransparency=0.2,Parent=self.Frame}, {corner(11),stroke(1,0.82),create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(24,29,48),Color3.fromRGB(17,21,36)),Rotation=0})})
    local rail = create("Frame", {Position=UDim2.fromOffset(0,10),Size=UDim2.fromOffset(3,32),BackgroundColor3=st and THEME.Accent2 or THEME.Stroke,BackgroundTransparency=st and 0.08 or 0.72,BorderSizePixel=0,Parent=r}, {corner(2)})
    label({Text=name,Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-82,1,0),Font=Enum.Font.GothamSemibold,TextSize=12,Parent=r})
    local t = create("Frame", {AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,-10,0.5,0),Size=UDim2.fromOffset(42,23),BackgroundColor3=st and THEME.Accent or Color3.fromRGB(38,43,61),Parent=r}, {corner(12),stroke(1,st and 0.48 or 0.84),create("UIGradient", {Color=ColorSequence.new(st and Color3.fromRGB(119,83,204) or Color3.fromRGB(54,61,80),st and Color3.fromRGB(49,166,191) or Color3.fromRGB(31,37,54)),Rotation=0})})
    local k = create("Frame", {AnchorPoint=Vector2.new(0,0.5),Position=st and UDim2.new(1,-19,0.5,0) or UDim2.new(0,3,0.5,0),Size=UDim2.fromOffset(16,16),BackgroundColor3=Color3.fromRGB(245,248,255),Parent=t}, {corner(8),stroke(1,0.58)})
    hover(r,r,0.28,0.13)
    local obj = {}
    function obj:Set(v, silent)
        st = v and true or false
        tween(t,FAST,{BackgroundColor3=st and THEME.Accent or Color3.fromRGB(38,43,61)})
        tween(k,FAST,{Position=st and UDim2.new(1,-19,0.5,0) or UDim2.new(0,3,0.5,0)})
        tween(rail,FAST,{BackgroundColor3=st and THEME.Accent2 or THEME.Stroke,BackgroundTransparency=st and 0.08 or 0.72})
        if not silent and cb then task.spawn(cb,st) end
    end
    r.Activated:Connect(function() obj:Set(not st) end)
    return obj
end
function Sec:AddSlider(name, mn, mx, def, cb, inc)
    inc = inc or 1
    local val = math.clamp(def or mn, mn, mx)
    local r = create("Frame", {Size=UDim2.new(1,0,0,62),BackgroundColor3=THEME.Element,BackgroundTransparency=0.22,Parent=self.Frame}, {corner(11),stroke(1,0.82),create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(25,30,51),Color3.fromRGB(15,20,35)),Rotation=0})})
    label({Text=name,Position=UDim2.fromOffset(11,5),Size=UDim2.new(1,-82,0,18),Parent=r,Font=Enum.Font.GothamSemibold,TextSize=12})
    local vl = label({Text=tostring(val),TextColor3=THEME.Accent2,Font=Enum.Font.GothamBold,TextSize=11,TextXAlignment=Enum.TextXAlignment.Right,Position=UDim2.new(1,-70,0,5),Size=UDim2.fromOffset(58,18),Parent=r})
    local t = create("TextButton", {Position=UDim2.new(0,11,1,-29),Size=UDim2.new(1,-22,0,18),Text="",AutoButtonColor=false,BackgroundColor3=Color3.fromRGB(40,47,66),Parent=r}, {corner(9),stroke(1,0.86)})
    local alpha0=(val-mn)/(mx-mn)
    local f = create("Frame", {Size=UDim2.fromScale(alpha0,1),BackgroundColor3=THEME.Accent,Parent=t}, {corner(9),create("UIGradient", {Color=ColorSequence.new(THEME.Accent,THEME.Accent2),Rotation=0})})
    local knob = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(alpha0,0.5),Size=UDim2.fromOffset(15,15),BackgroundColor3=Color3.fromRGB(246,249,255),Parent=t}, {corner(8),stroke(1,0.42)})
    hover(r,r,0.3,0.16)
    local obj = {}
    function obj:Set(v, silent)
        v=tonumber(v) or val
        v=math.clamp(math.floor(v/inc+0.5)*inc,mn,mx)
        val=v
        local alpha=(v-mn)/(mx-mn)
        vl.Text=tostring(math.round(v*1000)/1000)
        tween(f,TweenInfo.new(0.08),{Size=UDim2.fromScale(alpha,1)})
        tween(knob,TweenInfo.new(0.08),{Position=UDim2.fromScale(alpha,0.5)})
        if not silent and cb then task.spawn(cb,v) end
    end
    local activeInput=nil
    local function fromX(x)
        local width=t.AbsoluteSize.X
        if width<=0 then return end
        local alpha=math.clamp((x-t.AbsolutePosition.X)/width,0,1)
        obj:Set(mn+(mx-mn)*alpha)
    end
    t.InputBegan:Connect(function(input)
        if activeInput then return end
        local inputType=input.UserInputType
        if inputType~=Enum.UserInputType.MouseButton1 and inputType~=Enum.UserInputType.Touch then return end
        activeInput=input
        fromX(input.Position.X)
    end)
    table.insert(self.Win.Conns,UserInputService.InputChanged:Connect(function(input)
        if not activeInput then return end
        local touchMove=input==activeInput
        local mouseMove=activeInput.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement
        if touchMove or mouseMove then fromX(input.Position.X) end
    end))
    table.insert(self.Win.Conns,UserInputService.InputEnded:Connect(function(input)
        if not activeInput then return end
        local touchEnd=input==activeInput
        local mouseEnd=activeInput.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1
        if touchEnd or mouseEnd then activeInput=nil end
    end))
    return obj
end
function Sec:AddButton(name, cb)
    local b = create("TextButton", {Text=name,Font=Enum.Font.GothamSemibold,TextSize=13,TextColor3=THEME.Text,BackgroundColor3=THEME.Accent,BackgroundTransparency=0.68,Size=UDim2.new(1,0,0,46),Parent=self.Frame}, {corner(10), stroke(1,0.62), create("UIGradient", {Color=ColorSequence.new(Color3.fromRGB(87,59,143),Color3.fromRGB(36,72,91)),Rotation=0})})
    hover(b,b,0.75,0.55) b.MouseButton1Down:Connect(function() tween(b,FAST,{BackgroundTransparency=0.35}) end) b.MouseButton1Up:Connect(function() tween(b,FAST,{BackgroundTransparency=0.55}) end)
    b.Activated:Connect(function() if cb then task.spawn(cb) end end) return b
end
function Sec:AddDropdown(name, opts, def, cb) return Dropdown.new(self.Frame, name, opts, def, cb) end

local Config = ConfigManager.new() local SavedData = Config:Load("settings")
local savedSchemaVersion = tonumber(SavedData.ConfigSchemaVersion) or 0
for k, v in pairs(SavedData) do if CFG[k] ~= nil then CFG[k] = v end end
-- Migrate only old schemas: a user-selected 100-stud range in a new config must remain 100.
if savedSchemaVersion < 2 and CFG.PickupRange == 100 then CFG.PickupRange = 300 end
CFG.ConfigSchemaVersion = 2
diagMark("CONFIG_LOADED")
-- Validate persisted executor config before controls consume it; stale/corrupt values must not break the UI on Delta.
local CONFIG_DEFAULTS = {MinServerPlayers=10, MaxSpeed=62, AutoFarm=false, AutoFling=false, ESP_Outline=false, ESP_Fill=false, ESP_Name=false, ESP_Distance=false, LootESP=false, AntiFling=true, PredictionStyle="Classic", Prediction=false, ProjSpeed=100, OptimizeFPS=false, Crosshair=false, AntiAFK=false, ShowStats=true, WalkSpeed=16, JumpPower=50, Noclip=false, InfiniteJump=false, Fly=false, FlySpeed=60, Spin=false, SpinSpeed=12, CustomGravity=false, GravityValue=196.2, CameraNoclip=false, Bhop=false, BhopPower=5, AntiCoin=false, GlitchEnabled=false, GlitchMax=120, GlitchAcceleration=60, BoxESP=false, ChamsESP=false, TracersESP=false, RadarESP=false, ESPMaxDistance=250, FOVCircle=false, FOVRadius=150, FOVColor="Purple", SkeletonESP=false, SkeletonColor="Purple", ShaderPreset="Default", LocalAura="None", Tracers=false, TracerColor="Yellow", AutoPickup=false, PickupRange=300, BoxName="", BoxCurrency="Auto", BoxDelay=1, BoxAuto=false, BoxAnimation=false, MinServerPlayers=10, UITheme="Midnight", UIAccent="Violet", ConfigSchemaVersion=2}
local ENUM_CONFIG_VALUES = {
    PredictionStyle = {"Classic", "Compact", "HUD Only"},
    FOVColor = {"Purple", "Red", "Green", "Yellow", "Cyan", "Blue", "White"},
    SkeletonColor = {"White", "Purple", "Red", "Green", "Yellow", "Cyan"},
    ShaderPreset = {"Default", "Neon", "Cinematic"},
    LocalAura = {"None", "Fire", "Ice"},
    TracerColor = {"Yellow", "Purple", "Red", "Green", "Cyan", "Blue", "White"},
    BoxCurrency = {"Auto", "Candies", "Halloween Key", "Key", "Coins", "Gems"},
    UITheme = {"Midnight", "Obsidian", "Slate"},
    UIAccent = {"Crimson", "Orange", "Violet", "Cyan", "Emerald", "Gold"},
}
local function normalizeConfig()
    for key, defaultValue in pairs(CONFIG_DEFAULTS) do
        local value = CFG[key]
        if type(defaultValue) == "boolean" then
            if type(value) ~= "boolean" then CFG[key] = defaultValue end
        elseif type(defaultValue) == "number" then
            if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then CFG[key] = defaultValue end
        elseif type(defaultValue) == "string" then
            if type(value) ~= "string" then CFG[key] = defaultValue end
        end
    end
    for key, choices in pairs(ENUM_CONFIG_VALUES) do
        if not table.find(choices, CFG[key]) then CFG[key] = CONFIG_DEFAULTS[key] end
    end
    CFG.MaxSpeed = math.clamp(CFG.MaxSpeed, 25, 80)
    CFG.ProjSpeed = math.clamp(CFG.ProjSpeed, 50, 500)
    CFG.WalkSpeed = math.clamp(CFG.WalkSpeed, 16, 200)
    CFG.JumpPower = math.clamp(CFG.JumpPower, 50, 500)
    CFG.FOVRadius = math.clamp(CFG.FOVRadius, 20, 500)
    CFG.PickupRange = math.clamp(CFG.PickupRange, 20, 300)
    CFG.MinServerPlayers = math.clamp(math.floor(CFG.MinServerPlayers), 9, 30)
    CFG.FlySpeed = math.clamp(CFG.FlySpeed, 10, 250)
    CFG.SpinSpeed = math.clamp(CFG.SpinSpeed, 0, 60)
    CFG.GravityValue = math.clamp(CFG.GravityValue, 5, 400)
    CFG.BhopPower = math.clamp(CFG.BhopPower, 1, 10)
    CFG.GlitchMax = math.clamp(CFG.GlitchMax, 30, 300)
    CFG.GlitchAcceleration = math.clamp(CFG.GlitchAcceleration, 10, 300)
    CFG.ESPMaxDistance = math.clamp(CFG.ESPMaxDistance, 25, 1500)
    CFG.BoxDelay = math.clamp(CFG.BoxDelay, 0.5, 10)
end
normalizeConfig()
-- Prevent stale saved settings from forcing a reticle on during startup; it can be enabled manually in the UI.
CFG.Crosshair = false
-- Poll role data only while a feature actually needs it; farming alone must not issue a server query every second.
task.spawn(function()
    while task.wait(1) and isRunning do
        if CFG.AutoFling or CFG.Prediction or CFG.ESP_Outline or CFG.ESP_Fill or CFG.ESP_Name or CFG.ESP_Distance then
            pcall(function()
                local getData = ReplicatedStorage:FindFirstChild("GetPlayerData", true)
                if getData and getData:IsA("RemoteFunction") then
                    local ok, data = pcall(function() return getData:InvokeServer() end)
                    if ok and type(data) == "table" then roles = data end
                end
            end)
        end
    end
end)

local function ApplyPhysicsImpulse(targetChar) if not targetChar or not targetChar.Parent then return end local hrp = targetChar:FindFirstChild("HumanoidRootPart") if not hrp then return end local att = Instance.new("Attachment"); att.Parent = hrp local alignPos = Instance.new("AlignPosition"); alignPos.Mode = Enum.PositionAlignmentMode.OneAttachment; alignPos.Attachment0 = att; alignPos.Position = hrp.Position + Vector3.new(1500, 1500, 1500); alignPos.MaxForce = math.huge; alignPos.Responsiveness = 200; alignPos.Parent = hrp local alignOri = Instance.new("AlignOrientation"); alignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment; alignOri.Attachment0 = att; alignOri.MaxTorque = math.huge; alignOri.Responsiveness = 200; alignOri.Parent = hrp task.delay(0.5, function() if alignPos then alignPos:Destroy() end if alignOri then alignOri:Destroy() end if att then att:Destroy() end end) if crosshairObj then crosshairObj:FlashHit() end end
local function getClosestMurderer(pos) local cr, cd = nil, math.huge for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer and p.Character then local role = resolvePlayerRole(roles, p) if role and isKillerRole(role) then local pr = p.Character:FindFirstChild("HumanoidRootPart") if pr then local d = (pr.Position - pos).Magnitude if d < cd then cr, cd = pr, d end end end end end return cr, cd end
task.spawn(function() while task.wait(0.5) and isRunning do if CFG.AutoFling and currentSession and not currentSession.destroyed and currentSession.root then local m, d = getClosestMurderer(currentSession.root.Position) if m and d < 50 then ApplyPhysicsImpulse(m.Parent) task.wait(2) end end end end)

aimMarker = Instance.new("Part") aimMarker.Name = "LibAimMarker" aimMarker.Size = Vector3.new(1,1,1) aimMarker.Shape = Enum.PartType.Ball aimMarker.Color = Color3.fromRGB(255, 50, 50) aimMarker.Material = Enum.Material.Neon aimMarker.CanCollide = false aimMarker.CanTouch = false aimMarker.CanQuery = false aimMarker.Anchored = true aimMarker.Parent = Workspace aimMarker.Transparency = 1
task.spawn(function()
    while isRunning do
        if CFG.Prediction and currentSession and currentSession.root and currentSession.root.Parent then
            local murdererRoot = getClosestMurderer(currentSession.root.Position)
            if murdererRoot then
                local targetPlayer = Players:GetPlayerFromCharacter(murdererRoot.Parent)
                if targetPlayer then targetHUD:SetTarget(targetPlayer) end
                local camera = Workspace.CurrentCamera
                local camPos = camera and camera.CFrame.Position
                local aimPos = camPos and InterceptSolver.solve(murdererRoot.Position, murdererRoot.AssemblyLinearVelocity, camPos, CFG.ProjSpeed)
                if aimPos and CFG.PredictionStyle ~= "HUD Only" then
                    local size = CFG.PredictionStyle == "Compact" and 0.45 or 1
                    aimMarker.Size = Vector3.new(size, size, size)
                    aimMarker.CFrame = CFrame.new(aimPos)
                    aimMarker.Transparency = 0.35
                else
                    aimMarker.Transparency = 1
                end
            else
                aimMarker.Transparency = 1
                if targetHUD then targetHUD:SetTarget(nil) end
            end
        else
            aimMarker.Transparency = 1
            if targetHUD then targetHUD:SetTarget(nil) end
        end
        task.wait(CFG.Prediction and 0.1 or 0.35)
    end
end)

local function bindCharacter(char)
    if currentSession then
        currentSession.destroyed = true
        for _, connection in ipairs(currentSession.connections or {}) do pcall(function() connection:Disconnect() end) end
    end
    canFarmNow = false
    local root = char:WaitForChild("HumanoidRootPart", 10)
    local hum = char:WaitForChild("Humanoid", 10)
    if not (root and hum) or LocalPlayer.Character ~= char or not isRunning then return end
    local session = { character = char, root = root, humanoid = hum, destroyed = false, connections = {} }
    currentSession = session
    table.insert(session.connections, hum.Died:Connect(function()
        session.destroyed = true
        if currentSession == session then currentSession = nil; canFarmNow = false end
    end))
    table.insert(session.connections, char.AncestryChanged:Connect(function(_, parent)
        if parent == nil then
            session.destroyed = true
            for _, connection in ipairs(session.connections) do pcall(function() connection:Disconnect() end) end
            if currentSession == session then currentSession = nil; canFarmNow = false end
        end
    end))
    task.wait(3)
    if currentSession == session and not session.destroyed and hum.Health > 0 and isRunning then canFarmNow = true end
end
characterAddedConnection = LocalPlayer.CharacterAdded:Connect(bindCharacter) if LocalPlayer.Character then task.spawn(bindCharacter, LocalPlayer.Character) end

getTouchPart = function(obj)
    if not obj or not obj.Parent then return nil end
    if obj:IsA("BasePart") then return obj end
    if not obj:IsA("Model") then return nil end
    local best, bestScore = nil, -math.huge
    for _, descendant in ipairs(obj:GetDescendants()) do
        if descendant:IsA("BasePart") then
            local score = 0
            if descendant.CanTouch then score += 8 end
            if descendant.CanCollide then score += 2 end
            if string.lower(descendant.Name):find("coin", 1, true) then score += 4 end
            if string.lower(descendant.Name):find("hit", 1, true) or string.lower(descendant.Name):find("touch", 1, true) then score += 3 end
            if descendant.Transparency < 1 then score += 1 end
            if score > bestScore then best, bestScore = descendant, score end
        end
    end
    return best
end

local function isCoinContainerName(name)
    return name == "coincontainer" or name == "coin_container" or name == "coins"
        or name == "coinfolder" or name == "coin_folder" or name == "coinspawns"
        or name == "coin_spawn" or name == "coinspawn"
end

local function getCoinContainer(inst)
    local container = getActiveCoinContainer()
    if not container or not inst or not inst.Parent then return nil end
    if inst == container or inst:IsDescendantOf(container) then return container end
    return nil
end

local function hasCoinAncestor(inst)
    local ancestor = inst and inst.Parent
    while ancestor and ancestor ~= Workspace do
        local name = string.lower(ancestor.Name)
        if not isCoinContainerName(name)
            and (ancestor:IsA("BasePart") or ancestor:IsA("Model"))
            and name:match("^coin") then
            return true
        end
        ancestor = ancestor.Parent
    end
    return false
end

coinTracker = (function()
    local API = {}
    local coins = {}
    local observedAt = setmetatable({}, { __mode = "k" })
    local skipped = setmetatable({}, { __mode = "k" })
    local groundCache = setmetatable({}, { __mode = "k" })
    local GROUND_CACHE_TIME = 0.6
    local GROUND_CACHE_MOVE = 1.5
    local running = false
    local scanToken = 0
    local boundContainer = nil
    local containerAdded = nil
    local containerRemoving = nil
    local mapAdded = nil
    local mapDescendantAdded = nil
    local mapRemoving = nil

    local function disconnect(connection)
        if connection then pcall(function() connection:Disconnect() end) end
    end

    local function clearTargets()
        table.clear(coins)
        table.clear(skipped)
        table.clear(observedAt)
        table.clear(groundCache)
    end

    local function onRemoving(inst)
        local index = table.find(coins, inst)
        if index then table.remove(coins, index) end
        if inst then
            skipped[inst] = nil
            observedAt[inst] = nil
            groundCache[inst] = nil
        end
    end

    local function getCachedGround(obj, part)
        local now = os.clock()
        local cached = groundCache[obj]
        if cached and cached.part == part and now - cached.checkedAt < GROUND_CACHE_TIME
            and (part.Position - cached.position).Magnitude < GROUND_CACHE_MOVE then
            return cached.result
        end
        local result = hasGroundBelow(obj, part)
        groundCache[obj] = {
            part = part,
            position = part.Position,
            checkedAt = now,
            result = result
        }
        return result
    end

    local function add(inst)
        local current = inst
        while current and current ~= Workspace and current ~= boundContainer do
            if isCoin(current) and not table.find(coins, current) then
                table.insert(coins, current)
                observedAt[current] = os.clock()
            end
            current = current.Parent
        end
    end

    local function unbindContainer()
        disconnect(containerAdded)
        disconnect(containerRemoving)
        containerAdded = nil
        containerRemoving = nil
        boundContainer = nil
        clearTargets()
    end

    local function bindContainer()
        if not running then return end
        local container = getActiveCoinContainer()
        if container == boundContainer then return end
        unbindContainer()
        if not container or not container.Parent or not container:IsDescendantOf(Workspace) then return end

        boundContainer = container
        containerAdded = container.DescendantAdded:Connect(function(inst)
            if running and boundContainer == container then add(inst) end
        end)
        containerRemoving = container.DescendantRemoving:Connect(function(inst)
            if boundContainer == container then onRemoving(inst) end
        end)

        local token = scanToken
        task.spawn(function()
            local descendants = container:GetDescendants()
            for index, inst in ipairs(descendants) do
                if not running or scanToken ~= token or boundContainer ~= container then return end
                add(inst)
                if index % 120 == 0 then task.wait() end
            end
        end)
    end

    function API:Start()
        if running then return end
        running = true
        scanToken += 1
        local token = scanToken

        mapAdded = Workspace.ChildAdded:Connect(function()
            if running and scanToken == token then task.defer(bindContainer) end
        end)
        mapDescendantAdded = Workspace.DescendantAdded:Connect(function(inst)
            if not running or scanToken ~= token then return end
            if string.lower(inst.Name) == "coincontainer" then
                task.defer(bindContainer)
            end
        end)
        mapRemoving = Workspace.DescendantRemoving:Connect(function(inst)
            if not running or scanToken ~= token then return end
            if boundContainer and (inst == boundContainer or boundContainer:IsDescendantOf(inst)) then
                task.defer(bindContainer)
            end
        end)

        bindContainer()
    end

    function API:Stop()
        if not running then return end
        running = false
        scanToken += 1
        disconnect(mapAdded)
        disconnect(mapDescendantAdded)
        disconnect(mapRemoving)
        mapAdded = nil
        mapDescendantAdded = nil
        mapRemoving = nil
        unbindContainer()
    end

    function API:IsValid(obj)
        if not running or not obj or not obj.Parent or not obj:IsDescendantOf(Workspace) then return false end
        if not boundContainer or not obj:IsDescendantOf(boundContainer) or not isCoin(obj) then return false end
        local part = getTouchPart(obj)
        return part ~= nil and part.Parent ~= nil and part.CanTouch and part.Transparency < 0.98
    end

    function API:GetClosest(origin, maxDist)
        if not running then return nil, nil end
        -- A map/container can be replaced without a character respawn.
        if getActiveCoinContainer() ~= boundContainer then bindContainer() end
        if not boundContainer then return nil, nil end

        local best, bestSq = nil, (maxDist and maxDist * maxDist or math.huge)
        local now = os.clock()
        for i = #coins, 1, -1 do
            local obj = coins[i]
            if not obj or not obj.Parent or not obj:IsDescendantOf(boundContainer) or not isCoin(obj) then
                table.remove(coins, i)
                if obj then
                    skipped[obj] = nil
                    observedAt[obj] = nil
                    groundCache[obj] = nil
                end
            elseif (skipped[obj] or 0) <= now and now - (observedAt[obj] or now) >= 0.18 then
                local part = getTouchPart(obj)
                if part and part.Parent and part.CanTouch and part.Transparency < 0.98 then
                    local pos = part.Position
                    local offset = pos - origin
                    local ground = getCachedGround(obj, part)
                    local floorDelta = ground and math.abs(origin.Y - ground.Position.Y) or math.huge
                    -- Ignore unsupported coins, lobby templates, and coins on a different floor.
                    if ground and floorDelta <= 21 and math.abs(offset.Y) <= 24 then
                        local sq = offset:Dot(offset)
                        if sq < bestSq then bestSq = sq; best = obj end
                    else
                        skipped[obj] = now + 1.0
                    end
                else
                    table.remove(coins, i)
                    skipped[obj] = nil
                    observedAt[obj] = nil
                    groundCache[obj] = nil
                end
            end
        end
        return best, best and math.sqrt(bestSq) or nil
    end

    function API:GetStatus(origin, maxDist)
        if not running then return "OFF" end
        if not origin then return "WAITING" end
        if getActiveCoinContainer() ~= boundContainer then bindContainer() end
        if not boundContainer then return "WAIT MAP" end

        local eligible = 0
        local nearest = math.huge
        for _, obj in ipairs(coins) do
            if obj and obj.Parent and obj:IsDescendantOf(boundContainer) and isCoin(obj) then
                local part = getTouchPart(obj)
                if part and part.Parent and part.CanTouch and part.Transparency < 0.98 then
                    local ground = getCachedGround(obj, part)
                    local floorDelta = ground and math.abs(origin.Y - ground.Position.Y) or math.huge
                    local verticalDelta = math.abs(part.Position.Y - origin.Y)
                    if ground and floorDelta <= 21 and verticalDelta <= 24 then
                        eligible += 1
                        nearest = math.min(nearest, (part.Position - origin).Magnitude)
                    end
                end
            end
        end

        if eligible == 0 then return "WAIT COINS" end
        if maxDist and nearest > maxDist then return "OUT OF RANGE" end
        return "READY"
    end

    function API:Skip(obj, seconds)
        if not running or not obj then return end
        skipped[obj] = os.clock() + math.clamp(tonumber(seconds) or 2, 0.25, 15)
    end

    function API:Destroy()
        self:Stop()
    end
    return API
end)()

local glideInProgress = false
local function glideTo(target, speed, mode)
    local session = currentSession
    if glideInProgress or not session or session.destroyed or not session.root or not session.root.Parent
        or not session.humanoid or session.humanoid.Health <= 0 or not target or not target.Parent then
        return false
    end
    local character, root, humanoid = session.character, session.root, session.humanoid
    local startCFrame = root.CFrame
    local targetPart = getTouchPart(target)
    if not targetPart then return false end
    if mode == "farm" and (not coinTracker or not coinTracker:IsValid(target)
        or math.abs(targetPart.Position.Y - root.Position.Y) > 24) then return false end
    speed = math.clamp(tonumber(speed) or 62, 25, 80)

    local oldAnchored = root.Anchored
    local oldVelocity = root.AssemblyLinearVelocity
    local oldAngularVelocity = root.AssemblyAngularVelocity
    local oldAutoRotate = humanoid.AutoRotate
    local collisionState, touchState = {}, {}
    for _, part in ipairs(character:GetDescendants()) do
        if part:IsA("BasePart") then
            collisionState[part] = part.CanCollide
            touchState[part] = part.CanTouch
        end
    end
    local hipHeight = tonumber(humanoid.HipHeight) or 2
    -- Place the avatar's feet through the collectible's vertical band instead of stopping above it.
    local rootOffset = math.clamp(hipHeight + root.Size.Y * 0.5 - targetPart.Size.Y * 0.25, 2.2, 3.6)
    local distanceAtStart = (targetPart.Position + Vector3.new(0, rootOffset, 0) - root.Position).Magnitude
    local timeLimit = math.clamp(distanceAtStart / speed * 2.0 + 2.5, 4, 22)
    local arrived = false
    local collected = false
    local success, err
    local function restoreCollisionForPickup()
        for part, original in pairs(collisionState) do
            pcall(function() if part and part.Parent then part.CanCollide = original end end)
        end
        for part in pairs(touchState) do
            pcall(function() if part and part.Parent then part.CanTouch = true end end)
        end
    end
    local function targetWasCollected(part, wasTouchEnabled, wasTransparency)
        if not target or not target.Parent or not target:IsDescendantOf(Workspace) then return true end
        if part and part.Parent then
            if wasTouchEnabled and not part.CanTouch then return true end
            if wasTransparency < 0.98 and part.Transparency >= 0.98 then return true end
        end
        return false
    end
    local originalTargetCanTouch = targetPart.CanTouch
    local originalTargetTransparency = targetPart.Transparency
    glideInProgress = true
    success, err = pcall(function()
        -- Delta-safe smooth step movement: no anchoring; only temporary collision changes.
        root.Anchored = false
        humanoid.AutoRotate = false
        -- Clear inherited momentum once before stepping; clearing it every frame can fight replication.
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
        for part in pairs(collisionState) do
            if part.Parent then
                part.CanCollide = false
                part.CanTouch = true
            end
        end
        local startedAt = os.clock()
        local currentSpeed = 0
        local lastFarmTargetCheck = 0
        while isRunning and currentSession == session and not session.destroyed do
            if mode == "farm" and not CFG.AutoFarm then break end
            if mode == "pickup" and (CFG.AutoFarm or not CFG.AutoPickup) then break end
            if not root.Parent or humanoid.Health <= 0 or not target.Parent or not target:IsDescendantOf(Workspace) then break end
            targetPart = getTouchPart(target)
            if not targetPart or not targetPart.Parent then break end
            if mode == "farm" then
                if os.clock() - lastFarmTargetCheck >= 0.2 then
                    lastFarmTargetCheck = os.clock()
                    if not coinTracker or not coinTracker:IsValid(target) then break end
                end
                if not targetPart.CanTouch or targetPart.Transparency >= 0.98 then break end
            end

            local contactPosition = targetPart.Position + Vector3.new(0, rootOffset, 0)
            local delta = contactPosition - root.Position
            local distance = delta.Magnitude
            if mode == "farm" and math.abs(delta.Y) > 24 then break end
            if distance <= 0.8 then
                arrived = true
                -- Restore floor collisions before the collection attempt. The previous version
                -- kept the avatar non-collidable while trying to touch the coin, which could
                -- leave the feet below the hitbox and make the character hover beside it.
                restoreCollisionForPickup()
                local touchFn = firetouchinterest
                local touchParts = {}
                local function addTouchPart(part)
                    if part and part.Parent and part:IsA("BasePart") then
                        pcall(function() part.CanTouch = true end)
                        table.insert(touchParts, part)
                    end
                end
                addTouchPart(root)
                if mode == "farm" then
                    -- Keep the farm contact set small to avoid repeated touch events for every body part.
                    addTouchPart(character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg"))
                    addTouchPart(character:FindFirstChild("RightFoot") or character:FindFirstChild("Right Leg"))
                else
                    addTouchPart(character:FindFirstChild("Head"))
                    addTouchPart(character:FindFirstChild("UpperTorso"))
                    addTouchPart(character:FindFirstChild("Torso"))
                    addTouchPart(character:FindFirstChild("LowerTorso"))
                    addTouchPart(character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg"))
                    addTouchPart(character:FindFirstChild("RightFoot") or character:FindFirstChild("Right Leg"))
                end
                -- AutoFarm settles at one contact height instead of hopping through three heights.
                -- Keep AutoPickup's previous height fallback to avoid changing its behavior unnecessarily.
                local heightOffsets = mode == "farm"
                    -- Small contact-height retries cover R6/R15 rig and hitbox differences
                    -- without the large vertical hopping that made earlier farming look jerky.
                    and { rootOffset, math.clamp(rootOffset - 0.18, 2.0, 3.8), math.clamp(rootOffset + 0.18, 2.0, 3.8) }
                    or { rootOffset, math.max(2.0, rootOffset - 0.2), math.max(1.8, rootOffset - 0.45) }
                for _, heightOffset in ipairs(heightOffsets) do
                    if targetWasCollected(targetPart, originalTargetCanTouch, originalTargetTransparency) then collected = true break end
                    targetPart = getTouchPart(target)
                    if not targetPart or not targetPart.Parent then collected = true break end
                    local contact = targetPart.Position + Vector3.new(0, heightOffset, 0)
                    root.CFrame = CFrame.new(contact, contact + root.CFrame.LookVector)
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                    -- Allow the avatar to settle at the contact point before checking pickup state.
                    RunService.Heartbeat:Wait()
                    if typeof(touchFn) == "function" then
                        local maxAttempts = mode == "farm" and 2 or 3
                        for attempt = 1, maxAttempts do
                            for _, bodyPart in ipairs(touchParts) do
                                pcall(function() touchFn(bodyPart, targetPart, 0) end)
                                pcall(function() touchFn(targetPart, bodyPart, 0) end)
                            end
                            RunService.Heartbeat:Wait()
                            for _, bodyPart in ipairs(touchParts) do
                                pcall(function() touchFn(bodyPart, targetPart, 1) end)
                                pcall(function() touchFn(targetPart, bodyPart, 1) end)
                            end
                            if targetWasCollected(targetPart, originalTargetCanTouch, originalTargetTransparency) then collected = true break end
                            if attempt < maxAttempts then task.wait(0.05) end
                        end
                    else
                        task.wait(mode == "farm" and 0.1 or 0.18)
                    end
                    if targetWasCollected(targetPart, originalTargetCanTouch, originalTargetTransparency) then collected = true break end
                    if mode ~= "farm" then task.wait(0.08) end
                end
                -- Never leave the player parked inside the same uncollectable hitbox.
                if not collected and root.Parent and targetPart and targetPart.Parent then
                    local away = root.Position + Vector3.new(0, 0.8, 2.5)
                    root.CFrame = CFrame.new(away, away + root.CFrame.LookVector)
                    root.AssemblyLinearVelocity = Vector3.zero
                    root.AssemblyAngularVelocity = Vector3.zero
                end
                break
            end
            if os.clock() - startedAt > timeLimit then break end
            local frameDt = RunService.Heartbeat:Wait()
            local dt = math.clamp(frameDt, 1 / 240, 0.06)
            -- Accelerate into the route, then brake gently in the last few studs.
            currentSpeed = math.min(speed, currentSpeed + 155 * dt)
            local brakingSpeed = math.max(14, distance * 7)
            local step = math.min(math.min(currentSpeed, brakingSpeed) * dt, distance)
            if distance > 0 then
                local newPosition = root.Position + delta.Unit * step
                root.CFrame = CFrame.new(newPosition, newPosition + root.CFrame.LookVector)
            end
        end
    end)

    -- On an interrupted farm route, return smoothly to the exact starting position
    -- before restoring collisions; never leave the avatar suspended over an unsupported gap.
    if mode == "farm" and not arrived and root and root.Parent and humanoid
        and humanoid.Parent and humanoid.Health > 0 and LocalPlayer.Character == character then
        pcall(function()
            local from = root.Position
            local destination = startCFrame.Position
            for stepIndex = 1, 7 do
                if not root.Parent or humanoid.Health <= 0 then break end
                local alpha = stepIndex / 7
                local position = from:Lerp(destination, alpha)
                root.CFrame = CFrame.new(position, position + startCFrame.LookVector)
                RunService.Heartbeat:Wait()
            end
        end)
    end

    -- Always restore physics flags, even when the target disappears or the executor errors.
    pcall(function()
        if root and root.Parent then
            root.Anchored = oldAnchored
            root.AssemblyLinearVelocity = arrived and Vector3.zero or oldVelocity
            root.AssemblyAngularVelocity = arrived and Vector3.zero or oldAngularVelocity
        end
    end)
    pcall(function() if humanoid and humanoid.Parent then humanoid.AutoRotate = oldAutoRotate end end)
    for part, original in pairs(collisionState) do
        pcall(function() if part and part.Parent then part.CanCollide = original end end)
    end
    for part, original in pairs(touchState) do
        pcall(function() if part and part.Parent then part.CanTouch = original end end)
    end
    glideInProgress = false
    if not success then warn("[Liberium AutoFarm] movement recovered from error: " .. tostring(err)) end
    return success == true and collected
end


local function tryDistanceGunPickup(target, session)
    if not session or session.destroyed or not session.root or not session.root.Parent
        or not target or not target.Parent or not weaponTracker or not weaponTracker:IsValid(target) then
        return false, "invalid"
    end

    local touchFn = firetouchinterest
    if typeof(touchFn) ~= "function" then return false, "unavailable" end

    local root = session.root
    local character = session.character
    local targetPart = weaponTracker:GetTouchPart(target)
    if not targetPart or not targetPart.Parent or not targetPart.CanTouch then return false, "invalid" end
    if (targetPart.Position - root.Position).Magnitude > CFG.PickupRange then return false, "out-of-range" end

    local touchParts = {}
    local function addTouchPart(part)
        if part and part.Parent and part:IsA("BasePart") then
            table.insert(touchParts, part)
        end
    end

    addTouchPart(root)
    addTouchPart(character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
    addTouchPart(character:FindFirstChild("LeftHand") or character:FindFirstChild("Left Arm"))
    addTouchPart(character:FindFirstChild("RightFoot") or character:FindFirstChild("Right Leg"))
    addTouchPart(character:FindFirstChild("LeftFoot") or character:FindFirstChild("Left Leg"))

    -- Fire a short, bounded touch pulse from the current character parts.
    -- Unlike glideTo(), this routine never teleports, flies, anchors or edits collisions.
    for attempt = 1, 4 do
        if not isRunning or currentSession ~= session or session.destroyed
            or not root.Parent or not session.humanoid or session.humanoid.Health <= 0 then
            return false, "interrupted"
        end
        if not weaponTracker:IsValid(target) then return true, "collected" end

        targetPart = weaponTracker:GetTouchPart(target)
        if not targetPart or not targetPart.Parent or not targetPart.CanTouch then return false, "invalid" end
        if (targetPart.Position - root.Position).Magnitude > CFG.PickupRange then return false, "out-of-range" end

        for _, bodyPart in ipairs(touchParts) do
            if bodyPart.Parent then
                pcall(function() touchFn(bodyPart, targetPart, 0) end)
                pcall(function() touchFn(targetPart, bodyPart, 0) end)
            end
        end
        RunService.Heartbeat:Wait()
        for _, bodyPart in ipairs(touchParts) do
            if bodyPart.Parent then
                pcall(function() touchFn(bodyPart, targetPart, 1) end)
                pcall(function() touchFn(targetPart, bodyPart, 1) end)
            end
        end

        if not weaponTracker:IsValid(target) then return true, "collected" end
        if attempt < 4 then task.wait(0.08) end
    end

    return false, "unconfirmed"
end


-- Compact, non-interactive farm monitor designed for Delta on mobile.
-- It reports local script state only; it does not claim that the server accepted a pickup.
do
    farmHudGui = Instance.new("ScreenGui")
    farmHudGui.Name = "LiberiumFarmMonitor"
    farmHudGui.ResetOnSpawn = false
    farmHudGui.IgnoreGuiInset = true
    farmHudGui.DisplayOrder = 4
    farmHudGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    farmHudGui.Enabled = false
    farmHudGui.Parent = PlayerGui

    local pill = create("Frame", {
        Name = "StatusPill",
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 54),
        Size = UDim2.new(0, 228, 0, 30),
        BackgroundColor3 = THEME.Surface,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        Active = false,
        Parent = farmHudGui
    })
    corner(10).Parent = pill
    stroke(1, 0.25).Parent = pill
    local dot = create("Frame", {
        Name = "StateDot",
        Position = UDim2.fromOffset(10, 11),
        Size = UDim2.fromOffset(8, 8),
        BackgroundColor3 = THEME.Good,
        BorderSizePixel = 0,
        Active = false,
        Parent = pill
    })
    corner(4).Parent = dot
    farmHudLabel = label({
        Name = "StatusText",
        Position = UDim2.fromOffset(25, 0),
        Size = UDim2.new(1, -33, 1, 0),
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        Text = "AutoFarm • ready",
        TextColor3 = THEME.Text,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Active = false,
        Parent = pill
    })
end

local function updateFarmHUD(message, color, visible)
    if not farmHudGui or not farmHudLabel then return end
    farmHudGui.Enabled = visible == true and (CFG.AutoFarm or CFG.AutoPickup)
    if message and farmHudLabel.Text ~= message then farmHudLabel.Text = message end
    local dot = farmHudGui:FindFirstChild("StatusPill") and farmHudGui.StatusPill:FindFirstChild("StateDot")
    if dot and color then dot.BackgroundColor3 = color end
end

task.spawn(function()
    while isRunning do
        if CFG.AutoFarm and canFarmNow then
            updateFarmHUD("AutoFarm • searching for coins", THEME.Accent2, true)
            local session = currentSession
            local root = session and session.root
            if root and root.Parent and session and not session.destroyed then
                local target = coinTracker:GetClosest(root.Position, 220)
                if target then
                    updateFarmHUD("AutoFarm • moving to coin", THEME.Good, true)
                    local okMove = glideTo(target, CFG.MaxSpeed, "farm")
                    -- Even unreachable coins get a temporary cooldown so the next coin can be attempted.
                    local stillPresent = target and target.Parent and target:IsDescendantOf(Workspace)
                    coinTracker:Skip(target, stillPresent and (okMove and 5.0 or 9.0) or 0.35)
                    task.wait(okMove and 0.08 or 0.15)
                else
                    updateFarmHUD("AutoFarm • no coin detected", Color3.fromRGB(255, 195, 90), true)
                    task.wait(0.2)
                end
            else
                updateFarmHUD("AutoFarm • waiting for character", Color3.fromRGB(255, 195, 90), true)
                task.wait(0.35)
            end
        else
            -- AutoPickup owns the HUD while it is enabled; avoid competing status writes
            -- from the idle AutoFarm loop.
            if CFG.AutoFarm then
                updateFarmHUD("AutoFarm • waiting for character", Color3.fromRGB(255, 195, 90), true)
            elseif not CFG.AutoPickup then
                updateFarmHUD("AutoFarm • off", THEME.SubText, false)
            end
            task.wait(0.25)
        end
    end
end)
task.spawn(function()
    while isRunning do
        if CFG.AutoPickup and canFarmNow and not CFG.AutoFarm then
            updateFarmHUD("AutoPickup • searching for guns", THEME.Accent2, true)
            local session = currentSession
            local root = session and session.root
            if root and root.Parent and session and not session.destroyed then
                local target, targetDistance = weaponTracker:GetClosest(root.Position, CFG.PickupRange)
                if target then
                    updateFarmHUD("AutoPickup • trying distance pickup", THEME.Good, true)
                    local collected, pickupState = tryDistanceGunPickup(target, session)
                    local stillPresent = target and target.Parent and target:IsDescendantOf(Workspace)
                    weaponTracker:Skip(target, stillPresent and (collected and 2.5 or 5.0) or 0.35)
                    if pickupState == "unavailable" then
                        updateFarmHUD("AutoPickup • distance touch unavailable", Color3.fromRGB(255, 195, 90), true)
                    elseif collected then
                        updateFarmHUD("AutoPickup • GunDrop disappeared", Color3.fromRGB(255,195,90), true)
                    else
                        updateFarmHUD("AutoPickup • pickup not confirmed", Color3.fromRGB(255, 195, 90), true)
                    end
                    task.wait(collected and 0.12 or 0.28)
                else
                    if targetDistance then
                        updateFarmHUD("AutoPickup • GunDrop out of range", Color3.fromRGB(255, 195, 90), true)
                    else
                        updateFarmHUD("AutoPickup • no dropped gun in active map", Color3.fromRGB(255, 195, 90), true)
                    end
                    task.wait(0.2)
                end
            else
                updateFarmHUD("AutoPickup • waiting for character", Color3.fromRGB(255, 195, 90), true)
                task.wait(0.5)
            end
        else
            if CFG.AutoPickup and not CFG.AutoFarm then
                updateFarmHUD("AutoPickup • waiting for character", Color3.fromRGB(255, 195, 90), true)
            elseif not CFG.AutoFarm and not CFG.AutoPickup then
                updateFarmHUD("AutoPickup • off", THEME.SubText, false)
            end
            task.wait(0.25)
        end
    end
end)

diagMark("WINDOW_CONSTRUCTOR_START")
roleHUD = RoleHUD.new(function() return roles end)
overheadTracker = OverheadTracker.new(function() return roles end, { MaxDistance = 150, UpdateInterval = 0.2, AutoStart = false })
local windowOk, windowResult = xpcall(function() return Lib.new("LIBERIUM HUB") end, function(err)
    local trace = (debug and debug.traceback and debug.traceback()) or ""
    return tostring(err) .. "\n" .. trace
end)
if not windowOk then
    table.insert(BootDiag.Errors, "WINDOW_CONSTRUCTOR: " .. tostring(windowResult):sub(1, 420))
    diagMark("WINDOW_CONSTRUCTOR_FAILED")
    error(windowResult)
end
win = windowResult
diagMark("WINDOW_CREATED")

diagMark("ESP_MANAGER_START")
advancedESP = ESPManager.new({
    Players = Players,
    LocalPlayer = LocalPlayer,
    RunService = RunService,
    Workspace = Workspace,
    ParentGui = PlayerGui,
    MaxDistance = CFG.ESPMaxDistance,
    GetRoleColor = function(player)
        local role = resolvePlayerRole(roles, player)
        local colors = {
            murderer = Color3.fromRGB(255, 70, 70),
            killer = Color3.fromRGB(255, 70, 70),
            zombie = Color3.fromRGB(255, 70, 70),
            sheriff = Color3.fromRGB(70, 140, 255),
            hero = Color3.fromRGB(255, 225, 45),
            innocent = Color3.fromRGB(70, 220, 120),
            survivor = Color3.fromRGB(70, 220, 120),
        }
        return colors[role] or THEME.Accent
    end,
})

diagMark("ESP_MANAGER_READY")
antiCoinObj = AntiCoin.new({
    Workspace = Workspace,
    Player = LocalPlayer,
    Notify = function(message, kind)
        if NotificationManager then
            NotificationManager.Notify(message, kind or "Info", 2)
        end
    end,
})

diagMark("FEATURE_MANAGERS_READY")
-- LIBERIUM API v92: additive developer facade.
-- Keeps the v91.18 UI and gameplay systems intact while providing a consistent
-- registry, event bus, middleware hooks, pre-checks, and cleanup lifecycle.
local LiberiumAPI = {}
do
    local api = { _win = win, _elements = {}, _events = {}, _hooks = {}, _unload = {}, _destroyed = false }
    local function normalizeId(value)
        return string.lower(tostring(value or "")):gsub("[^%w_%-]", "_")
    end
    local function track(obj)
        api._elements[normalizeId(obj.id)] = obj
        return obj
    end
    local function makeElement(id, control, kind)
        local obj = { id = id, kind = kind, control = control, _pre = {}, _opts = nil }
        function obj:get()
            if self.kind == "toggle" then return self._value end
            if self.kind == "slider" or self.kind == "dropdown" then return self._value end
            return self._value
        end
        function obj:Set(value, silent)
            if self.control and self.control.Set then self.control:Set(value, silent) end
            self._value = value
            return self
        end
        function obj:set(value, silent) return self:Set(value, silent) end
        function obj:Get() return self:get() end
        function obj:on(callback) self._callback = callback return self end
        function obj:pre(callback)
            if type(callback) == "function" then table.insert(self._pre, callback) end
            return self
        end
        function obj:opts()
            if self._opts then return self._opts end
            local sub = api._win.Tabs[#api._win.Tabs]
            local activeSub = sub and sub.ActiveSub
            if not activeSub then return nil end
            local sec = activeSub:AddSection(tostring(self.id) .. " OPTIONS")
            self._opts = api._makeSection(sec, tostring(self.id) .. "/options")
            return self._opts
        end
        return track(obj)
    end
    local function bindCallback(obj, callback)
        return function(value)
            for _, check in ipairs(obj._pre) do
                local ok, result = pcall(check, value)
                if not ok or result == false then return end
            end
            obj._value = value
            if obj._callback then task.spawn(obj._callback, value) end
            if callback then callback(value) end
            api:emit("change", obj.id, value)
        end
    end
    function api._makeSection(section, prefix)
        local wrapper = { _section = section, _prefix = prefix }
        local function idFor(config) return normalizeId(prefix .. "/" .. tostring(config.name or "element")) end
        function wrapper:toggle(config)
            config = config or {}
            local id = idFor(config)
            local obj
            local cb = config.callback
            local control = self._section:AddToggle(config.name or id, config.default == true or config.opts == true, function(v)
                if obj then bindCallback(obj, cb)(v) end
            end)
            obj = makeElement(id, control, "toggle")
            obj._value = config.default == true or config.opts == true
            return obj
        end
        function wrapper:slider(config)
            config = config or {}
            local id = idFor(config)
            local obj
            local control = self._section:AddSlider(config.name or id, tonumber(config.min) or 0, tonumber(config.max) or 100, tonumber(config.default) or 0, function(v)
                if obj then bindCallback(obj, config.callback)(v) end
            end, tonumber(config.step) or 1)
            obj = makeElement(id, control, "slider")
            obj._value = tonumber(config.default) or 0
            return obj
        end
        function wrapper:dropdown(config)
            config = config or {}
            local id = idFor(config)
            local obj
            local control = self._section:AddDropdown(config.name or id, config.list or {}, config.default, function(v)
                if obj then bindCallback(obj, config.callback)(v) end
            end)
            obj = makeElement(id, control, "dropdown")
            obj._value = config.default
            return obj
        end
        function wrapper:button(config)
            config = config or {}
            local id = idFor(config)
            local obj
            local control = self._section:AddButton(config.name or id, function()
                if obj then
                    for _, check in ipairs(obj._pre) do
                        local ok, result = pcall(check, true)
                        if not ok or result == false then return end
                    end
                end
                if config.callback then task.spawn(config.callback) end
                api:emit("action", id)
            end)
            obj = makeElement(id, control, "button")
            return obj
        end
        function wrapper:label(config)
            config = config or {}
            local id = idFor(config)
            local obj = makeElement(id, nil, "label")
            obj._value = config.text or config.name or ""
            return obj
        end
        return wrapper
    end
    function api:tab(config, icon)
        local name = type(config) == "table" and config.name or config
        local glyph = type(config) == "table" and config.icon or icon
        local tab = self._win:AddTab(tostring(name or "Tab"), glyph)
        local wrapper = { _tab = tab }
        function wrapper:sec(sectionConfig)
            local sectionName = type(sectionConfig) == "table" and sectionConfig.name or sectionConfig
            local sub = self._tab:AddSubTab(tostring(sectionName or "Section"))
            local sec = sub:AddSection(tostring(sectionName or "Section"))
            return api._makeSection(sec, normalizeId(name) .. "/" .. normalizeId(sectionName))
        end
        function wrapper:sub(subConfig)
            local subName = type(subConfig) == "table" and subConfig.name or subConfig
            local sub = self._tab:AddSubTab(tostring(subName or "Sub"))
            local subWrapper = { _sub = sub }
            function subWrapper:sec(secConfig)
                local secName = type(secConfig) == "table" and secConfig.name or secConfig
                return api._makeSection(self._sub:AddSection(tostring(secName or "Section")), normalizeId(name) .. "/" .. normalizeId(subName) .. "/" .. normalizeId(secName))
            end
            return subWrapper
        end
        return wrapper
    end
    function api:el(id) return self._elements[normalizeId(id)] end
    function api:on(eventName, callback)
        if type(callback) ~= "function" then return nil end
        local bucket = self._events[eventName] or {}
        self._events[eventName] = bucket
        local entry = { callback = callback, connected = true }
        table.insert(bucket, entry)
        local connection = {}
        function connection:Disconnect() entry.connected = false end
        return connection
    end
    function api:emit(eventName, ...)
        local bucket = self._events[eventName]
        if not bucket then return end
        for _, entry in ipairs(bucket) do
            if entry.connected then task.spawn(entry.callback, ...) end
        end
    end
    function api:hook(name, middleware)
        if type(middleware) ~= "function" then return false end
        local bucket = self._hooks[name] or {}
        self._hooks[name] = bucket
        table.insert(bucket, middleware)
        return true
    end
    function api:dispatchHook(name, original, ...)
        local args = table.pack(...)
        local function invoke(index, ...)
            local middleware = self._hooks[name] and self._hooks[name][index]
            if not middleware then return original(...) end
            return middleware(function(...) return invoke(index + 1, ...) end, ...)
        end
        return invoke(1, table.unpack(args, 1, args.n))
    end
    function api:unload(callback)
        if type(callback) == "function" then table.insert(self._unload, callback) end
    end
    function api:destroy()
        if self._destroyed then return end
        self._destroyed = true
        for _, callback in ipairs(self._unload) do pcall(callback) end
        for _, bucket in pairs(self._events) do
            for _, entry in ipairs(bucket) do entry.connected = false end
        end
        table.clear(self._elements)
        table.clear(self._hooks)
    end
    -- Public API accepts both Shitaro-style dot calls (sh.tab(...)) and colon calls.
    local function dualCall(method)
        return function(first, ...)
            if first == api then return method(api, ...) end
            return method(api, first, ...)
        end
    end
    api.tab = dualCall(api.tab)
    api.el = dualCall(api.el)
    api.on = dualCall(api.on)
    api.emit = dualCall(api.emit)
    api.hook = dualCall(api.hook)
    api.dispatchHook = dualCall(api.dispatchHook)
    api.unload = dualCall(api.unload)
    LiberiumAPI = api
end
local sh = LiberiumAPI
win.API = sh
table.insert(win.Conns, { Disconnect = function() sh:destroy() end })

local tHome = win:AddTab("Home", "⌂")
local sHome = tHome:AddSubTab("Overview")
local secHome = sHome:AddSection("LIVE OVERVIEW")

local homeHero = create("Frame", {
    Name="HomeHero",
    Size=UDim2.new(1,0,0,78),
    BackgroundColor3=Color3.fromRGB(29,23,52),
    BackgroundTransparency=0.06,
    Parent=secHome.Frame
}, {
    corner(13),
    stroke(1,0.42),
    create("UIGradient", {
        Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromRGB(65,39,105)),
            ColorSequenceKeypoint.new(0.54,Color3.fromRGB(27,37,68)),
            ColorSequenceKeypoint.new(1,Color3.fromRGB(17,65,76))
        }),
        Rotation=0
    })
})
label({
    Text="LIBERIUM  /  MM2",
    Font=Enum.Font.GothamBlack,
    TextSize=16,
    TextColor3=THEME.Text,
    Position=UDim2.fromOffset(14,10),
    Size=UDim2.new(1,-28,0,24),
    Parent=homeHero
})
label({
    Text="НЕОНОВЫЙ ЦЕНТР УПРАВЛЕНИЯ  •  DELTA MOBILE",
    Font=Enum.Font.GothamSemibold,
    TextSize=9,
    TextColor3=Color3.fromRGB(190,202,233),
    Position=UDim2.fromOffset(15,39),
    Size=UDim2.new(1,-30,0,17),
    Parent=homeHero
})

local homeGrid = create("Frame", {
    Name="HomeStatusGrid",
    Size=UDim2.new(1,0,0,112),
    BackgroundTransparency=1,
    Parent=secHome.Frame
}, {
    create("UIGridLayout", {
        CellSize=UDim2.new(0.5,-5,0,52),
        CellPadding=UDim2.fromOffset(8,8),
        FillDirection=Enum.FillDirection.Horizontal,
        FillDirectionMaxCells=2,
        SortOrder=Enum.SortOrder.LayoutOrder
    })
})

local function makeHomeStatusCard(parent, order, titleText)
    local card = create("Frame", {
        Name="Home_"..titleText:gsub("%W",""),
        LayoutOrder=order,
        BackgroundColor3=THEME.Element,
        BackgroundTransparency=0.12,
        BorderSizePixel=0,
        Parent=parent
    }, {
        corner(10),
        stroke(1,0.72),
        create("UIGradient", {
            Color=ColorSequence.new(Color3.fromRGB(28,32,54),Color3.fromRGB(14,23,39)),
            Rotation=90
        })
    })
    label({
        Text=titleText:upper(),
        Font=Enum.Font.GothamBold,
        TextSize=8,
        TextColor3=THEME.SubText,
        Position=UDim2.fromOffset(9,5),
        Size=UDim2.new(1,-18,0,13),
        Parent=card
    })
    local value = label({
        Text="ПРОВЕРКА",
        Font=Enum.Font.GothamBlack,
        TextSize=10,
        TextColor3=THEME.Accent2,
        Position=UDim2.fromOffset(9,20),
        Size=UDim2.new(1,-38,0,21),
        Parent=card
    })
    create("Frame", {
        Name="StatusDot",
        AnchorPoint=Vector2.new(1,0.5),
        Position=UDim2.new(1,-9,0,30),
        Size=UDim2.fromOffset(7,7),
        BackgroundColor3=THEME.Accent2,
        BorderSizePixel=0,
        Parent=card
    }, {corner(4),stroke(1,0.38)})
    return value
end

local homeFarmValue = makeHomeStatusCard(homeGrid,1,"АВТОФАРМ")
local homePickupValue = makeHomeStatusCard(homeGrid,2,"ПОДБОР ОРУЖИЯ")
local homeEspValue = makeHomeStatusCard(homeGrid,3,"ВИЗУАЛЬНЫЙ ESP")
local homeMapValue = makeHomeStatusCard(homeGrid,4,"СОСТОЯНИЕ РАУНДА")

local homeHint = create("Frame", {
    Name="HomeHint",
    Size=UDim2.new(1,0,0,57),
    BackgroundColor3=THEME.Surface,
    BackgroundTransparency=0.12,
    Parent=secHome.Frame
}, {corner(10),stroke(1,0.78)})
label({
    Text="АВТОФАРМ ожидает появления монет на активной карте. АВТОПОДБОР ждёт настоящий дроп оружия; модели в лобби подобрать нельзя.",
    Font=Enum.Font.GothamMedium,
    TextSize=9,
    TextColor3=THEME.SubText,
    TextWrapped=true,
    Position=UDim2.fromOffset(10,6),
    Size=UDim2.new(1,-20,1,-12),
    Parent=homeHint
})

local function setHomeValue(target, value, color)
    local statusRU = {READY="ГОТОВО", WAITING="ОЖИДАНИЕ", ["OUT OF RANGE"]="ВНЕ ДАЛЬНОСТИ", ["WAIT MAP"]="ОЖИДАНИЕ КАРТЫ", ["WAIT COINS"]="ОЖИДАНИЕ МОНЕТ", ["NO DROP"]="НЕТ ДРОПА", PAUSED="ПАУЗА", ROUND="РАУНД", ["LOBBY / WAIT"]="ЛОББИ / ОЖИДАНИЕ", LOADING="ЗАГРУЗКА", OFF="ВЫКЛ", ON="ВКЛ"}
    value = statusRU[value] or value
    if target and target.Parent then
        if target.Text ~= value then target.Text = value end
        target.TextColor3 = color
        local dot = target.Parent:FindFirstChild("StatusDot")
        if dot then
            dot.BackgroundColor3 = color
            dot.BackgroundTransparency = color == THEME.SubText and 0.45 or 0
        end
    end
end

task.spawn(function()
    while isRunning and homeFarmValue and homeFarmValue.Parent do
        local good = THEME.Good
        local muted = THEME.SubText
        local waitColor = Color3.fromRGB(255,195,90)

        if CFG.AutoFarm then
            if not canFarmNow then
                setHomeValue(homeFarmValue,"WAITING",waitColor)
            else
                local session = currentSession
                if not session or session.destroyed or not session.root or not session.root.Parent then
                    setHomeValue(homeFarmValue,"WAITING",waitColor)
                else
                    local farmStatus = coinTracker:GetStatus(session.root.Position,220)
                    local farmColor = farmStatus == "READY" and good
                        or farmStatus == "OUT OF RANGE" and waitColor
                        or farmStatus == "WAIT MAP" and waitColor
                        or farmStatus == "WAIT COINS" and waitColor
                        or muted
                    setHomeValue(homeFarmValue,farmStatus,farmColor)
                end
            end
        else
            setHomeValue(homeFarmValue,"OFF",muted)
        end

        if CFG.AutoPickup then
            if CFG.AutoFarm then
                setHomeValue(homePickupValue,"PAUSED",muted)
            elseif not canFarmNow then
                setHomeValue(homePickupValue,"WAITING",waitColor)
            else
                local session = currentSession
                if not session or session.destroyed or not session.root or not session.root.Parent then
                    setHomeValue(homePickupValue,"WAITING",waitColor)
                else
                    local pickupStatus = weaponTracker:GetStatus(session.root.Position,CFG.PickupRange)
                    local pickupColor = pickupStatus == "READY" and good
                        or pickupStatus == "OUT OF RANGE" and waitColor
                        or pickupStatus == "NO DROP" and waitColor
                        or muted
                    setHomeValue(homePickupValue,pickupStatus,pickupColor)
                end
            end
        else
            setHomeValue(homePickupValue,"OFF",muted)
        end

        local espActive = CFG.ESP_Outline or CFG.ESP_Fill or CFG.ESP_Name or CFG.ESP_Distance or CFG.SkeletonESP or CFG.LootESP
        setHomeValue(homeEspValue,espActive and "ON" or "OFF",espActive and THEME.Accent2 or muted)

        local map = getActiveMap()
        if map and map:FindFirstChild("CoinContainer") then
            setHomeValue(homeMapValue,"ROUND",good)
        elseif map and map:FindFirstChild("Spawns") then
            setHomeValue(homeMapValue,"LOBBY / WAIT",waitColor)
        else
            setHomeValue(homeMapValue,"LOADING",muted)
        end

        task.wait(0.75)
    end
end)

boxFarm = BoxFarm.new({
    Storage = game:GetService("ReplicatedStorage"),
    Player = LocalPlayer,
    BoxId = CFG.BoxName,
    Currency = CFG.BoxCurrency,
    Delay = CFG.BoxDelay,
    ShowAnimation = CFG.BoxAnimation,
    Notify = function(title, message, kind)
        if NotificationManager then
            NotificationManager.Notify(title, message, kind or "Info")
        end
    end,
})

local tFarm = win:AddTab("Farm", "💰"); local sFarm = tFarm:AddSubTab("Coins"); local secF = sFarm:AddSection("Settings"); local farmToggle = secF:AddToggle("Auto Farm", CFG.AutoFarm, function(v) CFG.AutoFarm = v if v then coinTracker:Start(); if CFG.AutoPickup then weaponTracker:Stop() end else coinTracker:Stop(); if CFG.AutoPickup then weaponTracker:Start() end end end); local speedSlider = secF:AddSlider("Farm Speed", 25, 80, CFG.MaxSpeed, function(v) CFG.MaxSpeed = v end)
local sPick = tFarm:AddSubTab("Pickup"); local secPick = sPick:AddSection("Gun Pickup"); local pickupToggle = secPick:AddToggle("Auto Pickup Guns", CFG.AutoPickup, function(v) CFG.AutoPickup = v if v and not CFG.AutoFarm then weaponTracker:Start() else weaponTracker:Stop() end end); local pickupRangeSlider = secPick:AddSlider("Pickup Distance", 20, 300, CFG.PickupRange, function(v) CFG.PickupRange = v end)

local sBoxes = tFarm:AddSubTab("Boxes"); local secBoxes = sBoxes:AddSection("Mystery Box Opener")
local boxOptions = boxFarm:GetBoxOptions()
if #boxOptions == 0 then boxOptions = {"Catalog unavailable"} end
local initialBox = CFG.BoxName ~= "" and CFG.BoxName or boxOptions[1]
local boxSelect = secBoxes:AddDropdown("Box", boxOptions, initialBox, function(value)
    if boxFarm:SetBox(value) then CFG.BoxName = boxFarm.SelectedBox end
end)
local currencySelect = secBoxes:AddDropdown("Pay With", {"Auto", "Candies", "Halloween Key", "Key", "Coins", "Gems"}, CFG.BoxCurrency, function(value)
    if boxFarm:SetCurrency(value) then CFG.BoxCurrency = value end
end)
local boxDelaySlider = secBoxes:AddSlider("Open Delay", 0.5, 10, CFG.BoxDelay, function(value)
    CFG.BoxDelay = value
    boxFarm:SetDelay(value)
end)
local boxAnimationToggle = secBoxes:AddToggle("Show Animation", CFG.BoxAnimation, function(value)
    CFG.BoxAnimation = value
    boxFarm:SetShowAnimation(value)
end)
local boxAutoToggle = secBoxes:AddToggle("Auto Open", CFG.BoxAuto, function(value)
    CFG.BoxAuto = value
    boxFarm:SetAuto(value)
end)
local boxOpenOnce = secBoxes:AddButton("Open Once", function()
    task.spawn(function()
        local ok, message = boxFarm:OpenOnce()
        if not ok and NotificationManager then
            NotificationManager.Notify("Фарм ящиков", tostring(message), "Warning")
        end
    end)
end)
local secBoxStats = sBoxes:AddSection("Opening Stats")
local boxOpenedLabel = secBoxStats:AddLabel("Opened: 0")
local boxStatusLabel = secBoxStats:AddLabel("Status: Idle")
local boxBalanceLabel = secBoxStats:AddLabel("Balance: —")
local boxDropLabel = secBoxStats:AddLabel("Last Drop: —")
boxFarm:SetBox(initialBox)
if boxFarm.SelectedBox then CFG.BoxName = boxFarm.SelectedBox end
boxFarm:SetCurrency(CFG.BoxCurrency)
boxFarm:SetDelay(CFG.BoxDelay)
boxFarm:SetShowAnimation(CFG.BoxAnimation)
boxFarm:SetAuto(CFG.BoxAuto)
task.spawn(function()
    while isRunning and win and not win.Destroyed do
        local stats = boxFarm:GetStats()
        boxOpenedLabel:Set("Opened: " .. tostring(stats.Opened), true)
        boxStatusLabel:Set("Status: " .. tostring(stats.Status), true)
        boxBalanceLabel:Set("Balance: " .. tostring(stats.Balance) .. " " .. tostring(stats.Currency), true)
        boxDropLabel:Set("Last Drop: " .. tostring(stats.LastDrop), true)
        task.wait(0.6)
    end
end)

local tVis = win:AddTab("Visuals", "👁"); local sVis = tVis:AddSubTab("ESP"); local secV = sVis:AddSection("Players"); local espOutlineToggle = secV:AddToggle("ESP Outline", CFG.ESP_Outline, function(v) CFG.ESP_Outline = v roleHUD:Refresh() if CFG.ESP_Outline or CFG.ESP_Fill then roleHUD:Start() else roleHUD:Stop() end end); local espFillToggle = secV:AddToggle("ESP Fill", CFG.ESP_Fill, function(v) CFG.ESP_Fill = v roleHUD:Refresh() if CFG.ESP_Outline or CFG.ESP_Fill then roleHUD:Start() else roleHUD:Stop() end end); local espNameToggle = secV:AddToggle("ESP Name", CFG.ESP_Name, function(v) CFG.ESP_Name = v if CFG.ESP_Name or CFG.ESP_Distance then overheadTracker:Start() else overheadTracker:Stop() end end); local espDistToggle = secV:AddToggle("ESP Distance", CFG.ESP_Distance, function(v) CFG.ESP_Distance = v if CFG.ESP_Name or CFG.ESP_Distance then overheadTracker:Start() else overheadTracker:Stop() end end)
colorFromName = function(name)
    local colors = { White=Color3.fromRGB(255,255,255), Purple=Color3.fromRGB(157,105,255), Red=Color3.fromRGB(255,70,70), Green=Color3.fromRGB(70,230,120), Yellow=Color3.fromRGB(255,220,48), Cyan=Color3.fromRGB(70,230,255), Blue=Color3.fromRGB(80,150,255) }
    return colors[name] or colors.White
end
local sSkel = tVis:AddSubTab("Skeleton"); local secSkel = sSkel:AddSection("Bones"); local skelToggle = secSkel:AddToggle("Skeleton ESP", CFG.SkeletonESP, function(v) CFG.SkeletonESP = v if v then skeletonObj:SetVisible(true) else skeletonObj:SetVisible(false) end end); local skelColorDropdown = secSkel:AddDropdown("Skeleton Color", {"White", "Purple", "Red", "Green", "Yellow", "Cyan"}, CFG.SkeletonColor, function(v) CFG.SkeletonColor = v if skeletonObj then skeletonObj:SetColor(colorFromName(v)) end end)

local sAdvESP = tVis:AddSubTab("Advanced"); local secAdvESP = sAdvESP:AddSection("Player Overlay"); local boxEspToggle = secAdvESP:AddToggle("Box ESP", CFG.BoxESP, function(v) CFG.BoxESP = v; advancedESP:SetBox(v) end); local chamsEspToggle = secAdvESP:AddToggle("Chams ESP", CFG.ChamsESP, function(v) CFG.ChamsESP = v; advancedESP:SetChams(v) end); local tracersEspToggle = secAdvESP:AddToggle("Tracers", CFG.TracersESP, function(v) CFG.TracersESP = v; advancedESP:SetTracers(v) end); local radarEspToggle = secAdvESP:AddToggle("Radar", CFG.RadarESP, function(v) CFG.RadarESP = v; advancedESP:SetRadar(v) end); local espDistanceSlider = secAdvESP:AddSlider("Max ESP Distance", 25, 1500, CFG.ESPMaxDistance, function(v) CFG.ESPMaxDistance = v; advancedESP:SetMaxDistance(v) end)
local sLoot = tVis:AddSubTab("Loot"); local secLoot = sLoot:AddSection("Collectibles"); local lootToggle = secLoot:AddToggle("Enable Loot ESP", CFG.LootESP, function(v) CFG.LootESP = v if v then lootObj:Start() else lootObj:Stop() end end)
local sPerf = tVis:AddSubTab("Performance"); local secP = sPerf:AddSection("Optimization"); local optToggle = secP:AddToggle("Optimize FPS", CFG.OptimizeFPS, function(v) CFG.OptimizeFPS = v VisualOptimizer.OptimizeVisuals(v) end); local statsToggle = secP:AddToggle("Show Stats", CFG.ShowStats, function(v) CFG.ShowStats = v if statsObj then statsObj:SetVisible(v) end end)
local sAes = tVis:AddSubTab("Aesthetics"); local secAes = sAes:AddSection("Shaders"); local shaderPresetDropdown = secAes:AddDropdown("Shader Preset", {"Default", "Neon", "Cinematic"}, "Default", function(v) CFG.ShaderPreset = v; AestheticsManager.ApplyShaderPreset(v) end); local secAura = sAes:AddSection("Auras"); local auraDropdown = secAura:AddDropdown("Local Aura", {"None", "Fire", "Ice"}, "None", function(v) CFG.LocalAura = v; if v == "None" then AestheticsManager.RemoveAura(LocalPlayer) else AestheticsManager.SetAura(LocalPlayer, v) end end)

local tPlayer = win:AddTab("Player", "🏃"); local sMove = tPlayer:AddSubTab("Movement"); local secMove = sMove:AddSection("Speed & Jump"); local wsSlider = secMove:AddSlider("Walk Speed", 16, 200, CFG.WalkSpeed, function(v) CFG.WalkSpeed = v movementObj:SetWalkSpeed(v) end); local jpSlider = secMove:AddSlider("Jump Power", 50, 500, CFG.JumpPower, function(v) CFG.JumpPower = v movementObj:SetJumpPower(v) end); local noclipToggle = secMove:AddToggle("Noclip (Phase Walk)", CFG.Noclip, function(v) CFG.Noclip = v movementObj:SetCollision(not v) end)
    
local sAdvancedMove = tPlayer:AddSubTab("Advanced"); local secAdvancedMove = sAdvancedMove:AddSection("Movement Extensions"); local antiCoinToggle = secAdvancedMove:AddToggle("Anti Coin", CFG.AntiCoin, function(v) CFG.AntiCoin = v if antiCoinObj then antiCoinObj:SetEnabled(v) end end); local infiniteJumpToggle = secAdvancedMove:AddToggle("Infinite Jump", CFG.InfiniteJump, function(v) CFG.InfiniteJump = v if movementPlus then movementPlus:SetInfiniteJump(v) end end); local flyToggle = secAdvancedMove:AddToggle("Fly", CFG.Fly, function(v) CFG.Fly = v if movementPlus then movementPlus:SetFly(v) end end); local flySpeedSlider = secAdvancedMove:AddSlider("Fly Speed", 10, 250, CFG.FlySpeed, function(v) CFG.FlySpeed = v if movementPlus then movementPlus:SetFlySpeed(v) end end); local spinToggle = secAdvancedMove:AddToggle("Spin", CFG.Spin, function(v) CFG.Spin = v if movementPlus then movementPlus:SetSpin(v) end end); local spinSpeedSlider = secAdvancedMove:AddSlider("Spin Speed", 0, 60, CFG.SpinSpeed, function(v) CFG.SpinSpeed = v if movementPlus then movementPlus:SetSpinSpeed(v) end end); local gravityToggle = secAdvancedMove:AddToggle("Custom Gravity", CFG.CustomGravity, function(v) CFG.CustomGravity = v if movementPlus then movementPlus:SetGravity(v) end end); local gravitySlider = secAdvancedMove:AddSlider("Gravity", 5, 400, CFG.GravityValue, function(v) CFG.GravityValue = v if movementPlus then movementPlus:SetGravityValue(v) end end); local cameraNoclipToggle = secAdvancedMove:AddToggle("Camera Noclip", CFG.CameraNoclip, function(v) CFG.CameraNoclip = v if movementPlus then movementPlus:SetCameraNoclip(v) end end); local bhopToggle = secAdvancedMove:AddToggle("Bhop", CFG.Bhop, function(v) CFG.Bhop = v if movementPlus then movementPlus:SetBhop(v) end end); local bhopPowerSlider = secAdvancedMove:AddSlider("Bhop Power", 1, 10, CFG.BhopPower, function(v) CFG.BhopPower = v if movementPlus then movementPlus:SetBhopPower(v) end end); local glitchToggle = secAdvancedMove:AddToggle("Speed Glitch", CFG.GlitchEnabled, function(v) CFG.GlitchEnabled = v if movementPlus then movementPlus:SetGlitch(v) end end); local glitchMaxSlider = secAdvancedMove:AddSlider("Glitch Max Speed", 30, 300, CFG.GlitchMax, function(v) CFG.GlitchMax = v if movementPlus then movementPlus:SetGlitchMaxSpeed(v) end end); local glitchAccelSlider = secAdvancedMove:AddSlider("Glitch Acceleration", 10, 300, CFG.GlitchAcceleration, function(v) CFG.GlitchAcceleration = v if movementPlus then movementPlus:SetGlitchAcceleration(v) end end)

local tCom = win:AddTab("Combat", "⚔"); local sCom = tCom:AddSubTab("Fling"); local secC = sCom:AddSection("Actions"); local autoFlingToggle = secC:AddToggle("Auto Fling", CFG.AutoFling, function(v) CFG.AutoFling = v end); secC:AddButton("Manual Fling", function() if not currentSession or currentSession.destroyed or not currentSession.root then return end local m = getClosestMurderer(currentSession.root.Position) if m then ApplyPhysicsImpulse(m.Parent) end end); local antiFlingToggle = secC:AddToggle("Anti-Fling", CFG.AntiFling, function(v) CFG.AntiFling = v if v then Stabilizer.Start() else Stabilizer.Stop() end end)
local sAim = tCom:AddSubTab("Aim"); local secA = sAim:AddSection("Prediction"); local predictionToggle = secA:AddToggle("Show Aim Prediction", CFG.Prediction, function(v) CFG.Prediction = v end); local projSpeedSlider = secA:AddSlider("Projectile Speed", 50, 500, CFG.ProjSpeed, function(v) CFG.ProjSpeed = v end); local predictionStyleDropdown = secA:AddDropdown("Prediction Style", {"Classic", "Compact", "HUD Only"}, CFG.PredictionStyle, function(v) CFG.PredictionStyle = v end)
local secAimVis = sAim:AddSection("Visuals"); local crosshairToggle = secAimVis:AddToggle("Crosshair", CFG.Crosshair, function(v) CFG.Crosshair = v if crosshairObj then crosshairObj:SetVisible(v) end end); local fovToggle = secAimVis:AddToggle("Show FOV Circle", CFG.FOVCircle, function(v) CFG.FOVCircle = v if v then if not fovObj then fovObj = FOVCircle.new(PlayerGui, CFG.FOVRadius) end if fovObj then fovObj:SetRadius(CFG.FOVRadius); fovObj:SetColor(colorFromName(CFG.FOVColor)) end else if fovObj then fovObj:Destroy() fovObj = nil end end end); local fovRadiusSlider = secAimVis:AddSlider("FOV Radius", 20, 500, CFG.FOVRadius, function(v) CFG.FOVRadius = v if fovObj then fovObj:SetRadius(v) end end); local fovColorDropdown = secAimVis:AddDropdown("FOV Circle Color", {"Purple", "Red", "Green", "Yellow", "Cyan", "Blue", "White"}, CFG.FOVColor, function(v) CFG.FOVColor = v if fovObj then fovObj:SetColor(colorFromName(v)) end end); local tracerColorDropdown = secAimVis:AddDropdown("Tracer Color", {"Yellow", "Purple", "Red", "Green", "Cyan", "Blue", "White"}, CFG.TracerColor, function(v) CFG.TracerColor = v end); local tracerToggle = secAimVis:AddToggle("Bullet Tracers", CFG.Tracers, function(v) CFG.Tracers = v if v then startTracerHooks() else stopTracerHooks() end end)

local tSet = win:AddTab("Settings", "⚙"); local sCfg = tSet:AddSubTab("Config"); local secCfg = sCfg:AddSection("Configuration"); secCfg:AddButton("Save Settings", function() local ok = Config:Save(CFG, "settings") if ok then NotificationManager.Notify("Настройки сохранены!", "Success", 3) else NotificationManager.Notify("Сохранено только в памяти", "Info", 3) end end)
local sAppearance = tSet:AddSubTab("Appearance"); local secAppearance = sAppearance:AddSection("Interface Theme"); local uiThemeDropdown = secAppearance:AddDropdown("Base Theme", {"Midnight", "Obsidian", "Slate"}, CFG.UITheme, function(v) CFG.UITheme = v; if win and win._theme then win._theme:SetBase(v) end end); local uiAccentDropdown = secAppearance:AddDropdown("Accent Color", {"Crimson", "Orange", "Violet", "Cyan", "Emerald", "Gold"}, CFG.UIAccent, function(v) CFG.UIAccent = v; if win and win._theme then win._theme:SetAccent(v) end end); if win and win._theme then win._theme:SetBase(CFG.UITheme); win._theme:SetAccent(CFG.UIAccent) end
local minPlayersSlider
secCfg:AddButton("Load Settings", function()
    local loaded = Config:Load("settings")
    if type(loaded) ~= "table" or next(loaded) == nil then
        NotificationManager.Notify("Настройки не найдены", "Warning", 3)
        return
    end
    local loadedSchemaVersion = tonumber(loaded.ConfigSchemaVersion) or 0
    for key, value in pairs(loaded) do
        if CFG[key] ~= nil then CFG[key] = value end
    end
    if loadedSchemaVersion < 2 and CFG.PickupRange == 100 then CFG.PickupRange = 300 end
    CFG.ConfigSchemaVersion = 2
    -- Revalidate every persisted value, not only the few controls most likely to break.
    normalizeConfig()
    if minPlayersSlider then minPlayersSlider:Set(CFG.MinServerPlayers, true) end
    CFG.UITheme = (CFG.UITheme == "Obsidian" or CFG.UITheme == "Slate") and CFG.UITheme or "Midnight"
    CFG.UIAccent = ({Crimson=true, Orange=true, Violet=true, Cyan=true, Emerald=true, Gold=true})[CFG.UIAccent] and CFG.UIAccent or "Violet"
    uiThemeDropdown:Set(CFG.UITheme, true); uiAccentDropdown:Set(CFG.UIAccent, true)
    if win and win._theme then win._theme:SetBase(CFG.UITheme); win._theme:SetAccent(CFG.UIAccent) end
    if CFG.AutoFarm then coinTracker:Start() else coinTracker:Stop() end
    if CFG.AutoPickup and not CFG.AutoFarm then weaponTracker:Start() else weaponTracker:Stop() end

    farmToggle:Set(CFG.AutoFarm, true); speedSlider:Set(CFG.MaxSpeed, true)
    pickupToggle:Set(CFG.AutoPickup, true); pickupRangeSlider:Set(CFG.PickupRange, true)
    espOutlineToggle:Set(CFG.ESP_Outline, true); espFillToggle:Set(CFG.ESP_Fill, true)
    espNameToggle:Set(CFG.ESP_Name, true); espDistToggle:Set(CFG.ESP_Distance, true)
    skelToggle:Set(CFG.SkeletonESP, true); skelColorDropdown:Set(CFG.SkeletonColor, true)
    boxEspToggle:Set(CFG.BoxESP, true); advancedESP:SetBox(CFG.BoxESP)
    chamsEspToggle:Set(CFG.ChamsESP, true); advancedESP:SetChams(CFG.ChamsESP)
    tracersEspToggle:Set(CFG.TracersESP, true); advancedESP:SetTracers(CFG.TracersESP)
    radarEspToggle:Set(CFG.RadarESP, true); advancedESP:SetRadar(CFG.RadarESP)
    espDistanceSlider:Set(CFG.ESPMaxDistance, true); advancedESP:SetMaxDistance(CFG.ESPMaxDistance)
    lootToggle:Set(CFG.LootESP, true); autoFlingToggle:Set(CFG.AutoFling, true)
    antiFlingToggle:Set(CFG.AntiFling, true); predictionToggle:Set(CFG.Prediction, true)
    projSpeedSlider:Set(CFG.ProjSpeed, true); predictionStyleDropdown:Set(CFG.PredictionStyle, true)
    crosshairToggle:Set(CFG.Crosshair, true); fovToggle:Set(CFG.FOVCircle, true)
    fovRadiusSlider:Set(CFG.FOVRadius, true); fovColorDropdown:Set(CFG.FOVColor, true)
    tracerColorDropdown:Set(CFG.TracerColor, true); tracerToggle:Set(CFG.Tracers, true)
    optToggle:Set(CFG.OptimizeFPS, true); statsToggle:Set(CFG.ShowStats, true)
    wsSlider:Set(CFG.WalkSpeed, true); jpSlider:Set(CFG.JumpPower, true)
    noclipToggle:Set(CFG.Noclip, true); afkToggle:Set(CFG.AntiAFK, true)
    infiniteJumpToggle:Set(CFG.InfiniteJump, true); movementPlus:SetInfiniteJump(CFG.InfiniteJump); antiCoinToggle:Set(CFG.AntiCoin, true); antiCoinObj:SetEnabled(CFG.AntiCoin); glitchToggle:Set(CFG.GlitchEnabled, true); movementPlus:SetGlitchMaxSpeed(CFG.GlitchMax); movementPlus:SetGlitchAcceleration(CFG.GlitchAcceleration); glitchMaxSlider:Set(CFG.GlitchMax, true); glitchAccelSlider:Set(CFG.GlitchAcceleration, true); movementPlus:SetGlitch(CFG.GlitchEnabled)
    flyToggle:Set(CFG.Fly, true); movementPlus:SetFlySpeed(CFG.FlySpeed); movementPlus:SetFly(CFG.Fly)
    flySpeedSlider:Set(CFG.FlySpeed, true); spinToggle:Set(CFG.Spin, true); movementPlus:SetSpinSpeed(CFG.SpinSpeed); movementPlus:SetSpin(CFG.Spin)
    spinSpeedSlider:Set(CFG.SpinSpeed, true); gravityToggle:Set(CFG.CustomGravity, true); movementPlus:SetGravityValue(CFG.GravityValue); movementPlus:SetGravity(CFG.CustomGravity); gravitySlider:Set(CFG.GravityValue, true); cameraNoclipToggle:Set(CFG.CameraNoclip, true); movementPlus:SetCameraNoclip(CFG.CameraNoclip); bhopToggle:Set(CFG.Bhop, true); movementPlus:SetBhopPower(CFG.BhopPower); bhopPowerSlider:Set(CFG.BhopPower, true); movementPlus:SetBhop(CFG.Bhop)
    if roleHUD then if CFG.ESP_Outline or CFG.ESP_Fill then roleHUD:Start() else roleHUD:Stop() end; roleHUD:Refresh() end
    if overheadTracker then if CFG.ESP_Name or CFG.ESP_Distance then overheadTracker:Start() else overheadTracker:Stop() end end
    if skeletonObj then skeletonObj:SetVisible(CFG.SkeletonESP); skeletonObj:SetColor(colorFromName(CFG.SkeletonColor)) end
    boxEspToggle:Set(CFG.BoxESP, true); advancedESP:SetBox(CFG.BoxESP)
    chamsEspToggle:Set(CFG.ChamsESP, true); advancedESP:SetChams(CFG.ChamsESP)
    tracersEspToggle:Set(CFG.TracersESP, true); advancedESP:SetTracers(CFG.TracersESP)
    radarEspToggle:Set(CFG.RadarESP, true); advancedESP:SetRadar(CFG.RadarESP)
    espDistanceSlider:Set(CFG.ESPMaxDistance, true); advancedESP:SetMaxDistance(CFG.ESPMaxDistance)
    if lootObj then if CFG.LootESP then lootObj:Start() else lootObj:Stop() end end
    if statsObj then statsObj:SetVisible(CFG.ShowStats) end
    if movementObj then movementObj:SetWalkSpeed(CFG.WalkSpeed); movementObj:SetJumpPower(CFG.JumpPower); movementObj:SetCollision(not CFG.Noclip) end
    if CFG.FOVCircle then
        if not fovObj then fovObj = FOVCircle.new(PlayerGui, CFG.FOVRadius) end
        if fovObj then fovObj:SetRadius(CFG.FOVRadius); fovObj:SetColor(colorFromName(CFG.FOVColor)) end
    elseif fovObj then fovObj:Destroy(); fovObj = nil end
    if crosshairObj then crosshairObj:SetVisible(CFG.Crosshair) end
    if CFG.Tracers then startTracerHooks() else stopTracerHooks() end
    if CFG.OptimizeFPS then VisualOptimizer.OptimizeVisuals(true) else VisualOptimizer.OptimizeVisuals(false) end
    if CFG.AntiFling then Stabilizer.Start() else Stabilizer.Stop() end
    if CFG.AntiAFK then SessionManager.StartAntiAFK() else SessionManager.StopAntiAFK() end
    if shaderPresetDropdown and loaded.ShaderPreset then shaderPresetDropdown:Set(loaded.ShaderPreset, true); AestheticsManager.ApplyShaderPreset(loaded.ShaderPreset) end
    if auraDropdown and loaded.LocalAura then auraDropdown:Set(loaded.LocalAura, true); if loaded.LocalAura == "None" then AestheticsManager.RemoveAura(LocalPlayer) else AestheticsManager.SetAura(LocalPlayer, loaded.LocalAura) end end
    NotificationManager.Notify("Настройки загружены и применены", "Success", 3)
end)
local sSess = tSet:AddSubTab("Session"); local secSess = sSess:AddSection("Anti-AFK"); local afkToggle = secSess:AddToggle("Enable Anti-AFK", CFG.AntiAFK, function(v) CFG.AntiAFK = v if v then SessionManager.StartAntiAFK() else SessionManager.StopAntiAFK() end end); local secTeleport = sSess:AddSection("Teleport"); secTeleport:AddButton("Rejoin Server", function() SessionManager.RejoinServer() end); secTeleport:AddButton("Server Hop", function() SessionManager.ServerHop() end); minPlayersSlider = secTeleport:AddSlider("Minimum Server Players", 9, 30, CFG.MinServerPlayers, function(v) CFG.MinServerPlayers = math.floor(v) end, 1)

task.defer(function() if CFG.AutoFarm then coinTracker:Start(); farmToggle:Set(true, true) end if CFG.AutoPickup and not CFG.AutoFarm then weaponTracker:Start(); pickupToggle:Set(true, true) else weaponTracker:Stop() end if CFG.ESP_Outline or CFG.ESP_Fill then espOutlineToggle:Set(CFG.ESP_Outline, true) espFillToggle:Set(CFG.ESP_Fill, true) roleHUD:Start() end if CFG.ESP_Name or CFG.ESP_Distance then espNameToggle:Set(CFG.ESP_Name, true) espDistToggle:Set(CFG.ESP_Distance, true) overheadTracker:Start() end if CFG.SkeletonESP then skelToggle:Set(true, true) skeletonObj:SetVisible(true) end skeletonObj:SetColor(colorFromName(CFG.SkeletonColor)) if CFG.LootESP then lootToggle:Set(true, true) lootObj:Start() end if CFG.AntiFling then antiFlingToggle:Set(true, true) Stabilizer.Start() end if CFG.OptimizeFPS then optToggle:Set(true, true) VisualOptimizer.OptimizeVisuals(true) end if CFG.AntiAFK then afkToggle:Set(true, true) SessionManager.StartAntiAFK() end if CFG.WalkSpeed ~= 16 then wsSlider:Set(CFG.WalkSpeed, true) movementObj:SetWalkSpeed(CFG.WalkSpeed) end if CFG.JumpPower ~= 50 then jpSlider:Set(CFG.JumpPower, true) movementObj:SetJumpPower(CFG.JumpPower) end if CFG.Noclip then noclipToggle:Set(true, true) movementObj:SetCollision(false) end
    infiniteJumpToggle:Set(CFG.InfiniteJump, true); movementPlus:SetInfiniteJump(CFG.InfiniteJump)
    flySpeedSlider:Set(CFG.FlySpeed, true); movementPlus:SetFlySpeed(CFG.FlySpeed); flyToggle:Set(CFG.Fly, true); movementPlus:SetFly(CFG.Fly)
    spinSpeedSlider:Set(CFG.SpinSpeed, true); movementPlus:SetSpinSpeed(CFG.SpinSpeed); spinToggle:Set(CFG.Spin, true); movementPlus:SetSpin(CFG.Spin)
    gravitySlider:Set(CFG.GravityValue, true); movementPlus:SetGravityValue(CFG.GravityValue); gravityToggle:Set(CFG.CustomGravity, true); movementPlus:SetGravity(CFG.CustomGravity); cameraNoclipToggle:Set(CFG.CameraNoclip, true); movementPlus:SetCameraNoclip(CFG.CameraNoclip); bhopPowerSlider:Set(CFG.BhopPower, true); movementPlus:SetBhopPower(CFG.BhopPower); bhopToggle:Set(CFG.Bhop, true); movementPlus:SetBhop(CFG.Bhop) if CFG.FOVCircle then fovToggle:Set(true, true) if not fovObj then fovObj = FOVCircle.new(PlayerGui, CFG.FOVRadius) end if fovObj then fovObj:SetRadius(CFG.FOVRadius); fovObj:SetColor(colorFromName(CFG.FOVColor)) end end if CFG.Tracers then tracerToggle:Set(true, true); startTracerHooks() end shaderPresetDropdown:Set(CFG.ShaderPreset, true); AestheticsManager.ApplyShaderPreset(CFG.ShaderPreset); auraDropdown:Set(CFG.LocalAura, true); if CFG.LocalAura == "None" then AestheticsManager.RemoveAura(LocalPlayer) else AestheticsManager.SetAura(LocalPlayer, CFG.LocalAura) end end)

statsObj = StatsTracker.new(PlayerGui, { Position = UDim2.new(0, 10, 0, 180) }) statsObj:SetVisible(CFG.ShowStats)
crosshairObj = Crosshair.new(PlayerGui, { Color = Color3.fromRGB(255, 255, 255), Size = 20 })
-- Reticle remains hidden until the Crosshair toggle is explicitly enabled.
crosshairObj:SetVisible(false)
targetHUD = TargetHUD.new(PlayerGui)
movementObj = MovementUtility.new()
movementPlus = MovementPlus.new({ Player = LocalPlayer, Workspace = Workspace, RunService = RunService, UserInputService = UserInputService })
lootObj = LootTracker.new(PlayerGui)
skeletonObj = SkeletonVisualizer.new(PlayerGui)

logGui = Instance.new("ScreenGui") logGui.Name = "LiberiumLogs" logGui.ResetOnSpawn = false logGui.IgnoreGuiInset = true logGui.DisplayOrder = 5 logGui.Parent = PlayerGui
eventLogger = EventLogger.new(logGui) eventLogger:Log("Liberium Hub loaded.", Color3.fromRGB(140, 100, 255))

Hotkeys.Bind(Enum.KeyCode.F1, function() espOutlineToggle:Set(not CFG.ESP_Outline) end) Hotkeys.Bind(Enum.KeyCode.F2, function() farmToggle:Set(not CFG.AutoFarm) end) Hotkeys.Bind(Enum.KeyCode.F3, function() autoFlingToggle:Set(not CFG.AutoFling) end) Hotkeys.Bind(Enum.KeyCode.F4, function() optToggle:Set(not CFG.OptimizeFPS) end)
uiToggle = UIToggle.new(win.Gui, { Keybind = Enum.KeyCode.RightShift, AccentColor = THEME.Accent, OnToggle = function(visible) if blur then blur.Enabled = visible end NotificationManager.Notify(visible and "UI shown" or "UI hidden", "Info", 1.5) end })
task.delay(0.8, function() if NotificationManager then NotificationManager.Notify("Liberium Hub v91.70 ready", "Success", 2.5) end end)
if CFG.AntiFling then Stabilizer.Start() end

-- v91.15 Delta/MM2 full static audit fixes: Hero=yellow, role-coloured ESP fill/outline, touch retry and dead-target cooldowns,
-- shared target-part selection, no duplicate coin tracking, non-anchored stepped movement,
-- multi-limb touch pulse, physics restoration, working prediction-style presets, and complete config validation.
-- Static review only: runtime behavior still needs verification in Delta on-device.

-- v91.16 audit notes: Pulse-style smooth coin routing (original implementation), contact collisions restored at pickup,
-- coin hitbox offsets account for avatar/coin dimensions, failed targets receive a longer cooldown, and UI tabs gained
-- an active neon rail, refined spacing, glass surfaces, and responsive sizing. Not a copy of PulseHub proprietary source.
-- v91.17: added a compact, non-interactive mobile status pill for AutoFarm/AutoPickup state and diagnostics.
-- v91.18: Loot ESP tracks candy-named pickups only; coin AutoFarm and weapon AutoPickup remain separate.
-- v91.18 UI pass: increased mobile control hit areas and adjusted base dimensions for phone readability.
-- v91.19: portrait-first touch layout, adaptive sidebar/content sizing, larger tap targets,
-- horizontal subtab scrolling, and unified neon dropdown styling.
-- v91.20: larger dropdown rows, improved selected-state contrast, and expanded touch popup height.
-- v91.21: AutoFarm/AutoPickup touch-part fallback supports both R15 feet and R6 legs;
-- AutoFarm also retries at two nearby contact heights to reduce near-miss collections.
-- v91.22: AutoPickup exclusively owns its HUD while active, preventing status flicker;
-- enlarged floating mobile UI toggle for easier touch access.
-- v91.23: dropdowns reset stale labels when options change and destroy idempotently.
-- v91.24: slider dragging and window dragging track the initiating pointer, avoiding
-- accidental release when a second touch ends first.
-- v91.25: StatsTracker and TargetHUD now render inside dedicated ScreenGuis;
-- Loot ESP Billboards are parented directly to PlayerGui rather than a Folder.
-- v91.26: main window and floating toggle respect Core UI safe insets; portrait/landscape
-- scaling reserves additional vertical room on touch devices.
-- v91.27: disabled role ESP no longer creates hidden Highlights; Stop destroys and clears
-- role Highlight instances/state to prevent stale objects across repeated toggles.
-- v91.28: reserves safe-area vertical space on all touch devices, including landscape layouts.
-- v91.29: aura creation validates player, character, selected preset and manager lifetime
-- both before and after waiting for HumanoidRootPart, preventing stale async effects.
-- v91.30: Movement, TargetHUD and EventLogger discard delayed Humanoid waits when
-- a newer character has already replaced the one that started the task.
-- v91.31: TargetHUD replaces old humanoid health listeners on respawn; EventLogger keeps
-- at most one active Died listener per player and removes it on death/leave.
-- v91.32: Tracers now watch delayed/recreated Backpacks and respawned Characters;
-- removed containers release their watcher slots, and destroyed Tools disconnect their callbacks.
-- v91.33: portrait touch layouts use the narrow sidebar; landscape touch layouts switch
-- to a shorter 620x460 panel and compute scale without forcing an overflowing minimum.
-- v91.34: Noclip watches character.DescendantAdded so accessories and nested parts
-- inserted mid-session also have collisions disabled; the watcher disconnects on reset.
-- v91.35: TargetHUD clears the previous target's health fraction/bar immediately on target change.
-- v91.36: SkeletonVisualizer now starts hidden so Skeleton ESP cannot appear before its toggle/config enables it.
-- v91.37: StatsTracker only subscribes to RenderStepped while the stats panel is visible;
-- hiding or unloading it disconnects the per-frame updater and resets its counters.
-- v91.38: OverheadTracker and SkeletonVisualizer now reject delayed work when a player
-- has already switched to a different Character, even if the old Model is still parented.
-- v91.39: ESP Distance no longer depends on successful role detection; unknown roles use neutral color.
-- v91.40: AutoFarm and AutoPickup show waiting-for-character during respawn; AutoFarm owns HUD when both are enabled.
-- v91.41: role-data polling also runs for ESP Name/Distance so overhead labels retain role-specific colors.
-- v91.42: TargetHUD tracks and cancels all six fade tweens on rapid target changes/unload,
-- preventing stale transparency animations from competing with the current target.
-- v91.43: cancels the previous target's health-bar tween before resetting the new target's bar.
-- v91.44: Prediction loop sleeps longer while disabled and returns to 0.1s updates only when enabled.
-- v91.45: Skeleton ESP now builds its Beam/Attachment objects only while enabled and clears
-- them when disabled; stale asynchronous builds are invalidated by the player token.
-- v91.46: OverheadTracker creates BillboardGuis only while Name/Distance ESP is active;
-- Stop clears entries/listeners and Start rebuilds for current characters.
-- v91.47: coin/weapon trackers scan Workspace and connect Descendant events only while
-- their AutoFarm/AutoPickup toggle is enabled; initial scans run in 350-instance batches.
-- v91.48: AutoFarm has priority if both toggles are enabled; the weapon tracker stops
-- during coin farming and restarts automatically when AutoFarm is turned off.
-- v91.50: refined brand header, navigation chrome, active tab states, glass section cards, touch-friendly
-- switches/sliders, chevron dropdowns, adaptive popup heights and stronger popup stacking; public UI API stays intact.
-- v91.50 hotfix: farm targets must be on a nearby supported floor; interrupted farm movement eases back
-- to the saved start CFrame before restoring collisions, and character death immediately clears farm-ready state.
-- v91.56: Skeleton ESP now places Beam attachments at Motor6D C0/C1 joint positions, with an edge-offset
-- fallback for custom rigs; per-bone attachments replace center-of-part anchors for cleaner R6/R15 lines.
-- v91.57: stale Skeleton ESP builds now clear attachments only when their build token is still current,
-- preventing an older respawn task from deleting a newer character build.
-- v91.58: previous-run cleanup now executes before the new run caches/reuses LiberiumBlur,
-- preventing the old cleanup closure from destroying the new BlurEffect reference.
-- v91.59: config schema version 2 migrates legacy default pickup range once; a user-saved 100-stud
-- range is preserved on restart and during manual config reload.
-- v91.60: Shader Preset tracks effects created by Liberium separately from existing Lighting effects;
-- pre-existing properties are restored on unload, and superseded preset tweens are cancelled safely.
-- v91.62: opening a dropdown cancels an in-flight close/open tween before starting a fresh expansion,
-- preventing rapid taps from leaving the popup at a stale/intermediate height.
-- v91.63: AutoFarm caches each coin's floor raycast briefly and invalidates it when the coin moves,
-- reducing repeated raycast work on mobile while keeping the same-floor and ground-gap checks.
-- v91.64: GunDrop lookup returns its measured distance even when it exceeds Pickup Distance; the HUD now
-- distinguishes an out-of-range drop from a map with no dropped gun at all.
-- v91.65: Home dashboard reports actual gun-pickup state (NO DROP, OUT OF RANGE, READY, PAUSED, WAITING)
-- using the live active-map GunDrop lookup instead of a generic SEARCHING label.
-- v91.66: Home AutoFarm card now uses the same active CoinContainer, floor-support and vertical checks
-- as the collector, showing WAIT MAP / WAIT COINS / OUT OF RANGE / READY instead of a generic ACTIVE.
-- v91.67: Dropdowns choose above/below placement from the remaining visible ScrollingFrame space,
-- clamp popup height to that space, and reset the option scroll position when opened.
-- v91.69: Home status cards gain color-coded state dots and narrower text sizing so long diagnostic
-- states remain more readable in the two-column mobile layout.
-- v91.61: Aura manager tracks the exact character instance and destroys old emitter/light on CharacterRemoving,
-- aura disable, player removal, and unload; stale respawn tasks remain blocked by the existing state checks.
-- v91.55: coin tracker now binds only to the active CoinContainer, scans its descendants in small batches,
-- automatically rebinds on map/container replacement, and removes the previous full-Workspace initial scan.
-- v91.54: adds a live Home dashboard for farm, gun pickup, ESP and map state without changing
-- the existing tab/section/control API or moving the original feature pages.
-- v91.53: AutoPickup resolves only the active map GunDrop with a real TouchTransmitter hitbox;
-- decorative lobby guns are not treated as pickups. Gun tracker is now a lightweight live lookup,
-- and AutoFarm coins must belong to the active map CoinContainer.
-- v91.51: Noclip captures and restores exact Humanoid FallingDown/Ragdoll state values (including false);
-- AutoPickup controls and HUD use explicit Gun/Gun Distance labels.
-- v91.52: the mobile floating toggle shares the violet/cyan glass palette, changes state contrast clearly,
-- and the main top bar explicitly accepts drag input for steadier touch interaction.
-- v91.49: candy Loot ESP now uses compact neon-glass labels; the startup notification reports the correct build.
-- v91.49: default AutoPickup range increased to 300 studs (including migration from the old 100-stud default).
-- v91.49: AutoFarm only tracks touchable coin objects inside a live CoinContainer, waits for
-- stable targets, rejects targets without ground support or with unsafe vertical offsets, and
-- revalidates targets during movement. AutoPickup is gun-only and uses bounded distance-touch
-- attempts without moving the character. The existing sidebar UI receives a darker neon-glass pass.
-- Status is client-side only; a disappeared GunDrop is not proof the server granted the weapon.

-- v91.69: bounded startup readiness checks prevent nil LocalPlayer access and indefinite PlayerGui waits on early Delta execution.
-- v91.70: brand refresh updates the visible product title, status pill, footer and startup notice;\n-- existing feature code and UI control API are intentionally preserved.\n-- Static source validation only; in-game execution still requires an on-device Delta test.


-- Final temporary boot checkpoint; remove diagnostics after runtime validation.
diagMark("SCRIPT_INITIALIZATION_COMPLETE")
