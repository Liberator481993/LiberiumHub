--[[
MM2 FOREIGN PROFILE DIAGNOSTIC v2
Read-only diagnostic for the official MM2 profile inventory path.
It never accepts/declines/sends trades and never invokes unknown remotes.
The only optional server request is the same official RemoteFunction used by
MM2's ViewProfileModule: ReplicatedStorage.Remotes.Extras.GetFullInventory
with the selected player's username. It runs only after the user taps PROBE.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local LocalPlayer = Players.LocalPlayer

local old = nil
pcall(function()
    old = (gethui and gethui()) or game:GetService("CoreGui")
end)
if old then
    local previous = old:FindFirstChild("MM2ProfileDiagnosticV2")
    if previous then previous:Destroy() end
end

local report = {}
local selected = nil
local lastProbe = "Not run"
local lastProbeReport = {}
local probeBusy = false
local startedAt = os.clock()
local scanCount = 0

local function add(line)
    report[#report + 1] = tostring(line)
end
local function safePath(obj)
    local ok, value = pcall(function() return obj:GetFullName() end)
    return ok and value or tostring(obj)
end
local function sortedKeys(t, limit)
    local keys = {}
    if type(t) ~= "table" then return keys end
    for k in pairs(t) do keys[#keys + 1] = tostring(k) end
    table.sort(keys)
    while #keys > (limit or 30) do table.remove(keys) end
    return keys
end
local function countTable(t)
    local n = 0
    if type(t) == "table" then for _ in pairs(t) do n = n + 1 end end
    return n
end
local function className(obj)
    local ok, v = pcall(function() return obj.ClassName end)
    return ok and v or "?"
end
local function visible(obj)
    local cur = obj
    while cur and cur ~= game do
        if cur:IsA("GuiObject") and not cur.Visible then return false end
        if cur:IsA("ScreenGui") and not cur.Enabled then return false end
        cur = cur.Parent
    end
    return true
end
local function textOf(obj)
    local out = {}
    pcall(function()
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            local t = tostring(obj.Text or "")
            if t ~= "" then out[#out + 1] = t:sub(1, 70) end
        end
    end)
    return table.concat(out, " ")
end
local function getPlayerGui()
    return LocalPlayer and LocalPlayer:FindFirstChildOfClass("PlayerGui")
end

local gui = Instance.new("ScreenGui")
gui.Name = "MM2ProfileDiagnosticV2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 1000000
local parent = old
if not parent then parent = getPlayerGui() end
if not parent then error("No CoreGui/gethui/PlayerGui parent available") end
gui.Parent = parent

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 330, 0, 330)
frame.Position = UDim2.new(0.5, -165, 0.5, -165)
frame.BackgroundColor3 = Color3.fromRGB(15, 18, 27)
frame.BorderSizePixel = 0
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", frame)
stroke.Color = Color3.fromRGB(90, 160, 220)
stroke.Transparency = 0.2

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -18, 0, 30)
title.Position = UDim2.fromOffset(9, 6)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(235, 242, 255)
title.Text = "MM2 PROFILE DIAGNOSTIC v2"
title.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -18, 0, 38)
status.Position = UDim2.fromOffset(9, 36)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 11
status.TextWrapped = true
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextYAlignment = Enum.TextYAlignment.Top
status.TextColor3 = Color3.fromRGB(170, 190, 215)
status.Text = "Выбери игрока из списка ниже. PROBE проверяет официальный профильный запрос."
status.Parent = frame

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -18, 0, 145)
list.Position = UDim2.fromOffset(9, 78)
list.BackgroundColor3 = Color3.fromRGB(22, 27, 39)
list.BorderSizePixel = 0
list.ScrollBarThickness = 4
list.CanvasSize = UDim2.new()
list.Parent = frame
Instance.new("UICorner", list).CornerRadius = UDim.new(0, 8)
local layout = Instance.new("UIListLayout", list)
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    list.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 6)
end)

local function button(text, x, width, y)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(0, width, 0, 34)
    b.Position = UDim2.fromOffset(x, y)
    b.BackgroundColor3 = Color3.fromRGB(35, 54, 78)
    b.BorderSizePixel = 0
    b.TextColor3 = Color3.fromRGB(240, 245, 255)
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.Text = text
    b.Parent = frame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 7)
    return b
end
local scanBtn = button("RESCAN", 9, 75, 235)
local probeBtn = button("PROBE SELECTED", 89, 125, 235)
local copyBtn = button("COPY REPORT", 219, 102, 235)
local closeBtn = button("CLOSE", 9, 75, 275)
local selectedLabel = Instance.new("TextLabel")
selectedLabel.Size = UDim2.new(1, -100, 0, 30)
selectedLabel.Position = UDim2.fromOffset(90, 277)
selectedLabel.BackgroundTransparency = 1
selectedLabel.TextColor3 = Color3.fromRGB(190, 210, 235)
selectedLabel.Font = Enum.Font.Gotham
selectedLabel.TextSize = 10
selectedLabel.TextXAlignment = Enum.TextXAlignment.Left
selectedLabel.Text = "Target: none"
selectedLabel.Parent = frame

-- Mobile drag support.
local dragging, dragInput, dragStart, startPos
frame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)
frame.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

local function makePlayerRows()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local others = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then others[#others + 1] = p end
    end
    table.sort(others, function(a, b) return a.Name:lower() < b.Name:lower() end)
    for i, p in ipairs(others) do
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, -8, 0, 28)
        b.BackgroundColor3 = selected == p and Color3.fromRGB(49, 91, 128) or Color3.fromRGB(31, 38, 53)
        b.BorderSizePixel = 0
        b.TextColor3 = Color3.fromRGB(230, 238, 250)
        b.Font = Enum.Font.Gotham
        b.TextSize = 11
        b.TextXAlignment = Enum.TextXAlignment.Left
        b.Text = "  " .. p.Name .. "  |  UserId " .. tostring(p.UserId)
        b.LayoutOrder = i
        b.Parent = list
        Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
        b.MouseButton1Click:Connect(function()
            selected = p
            selectedLabel.Text = "Target: " .. p.Name
            makePlayerRows()
        end)
    end
    if not selected or not selected.Parent then
        selected = others[1]
        selectedLabel.Text = "Target: " .. (selected and selected.Name or "none")
    end
end

local function scanGuiRoots()
    local roots = {}
    local pg = getPlayerGui()
    if pg then roots[#roots + 1] = pg end
    for _, serviceName in ipairs({"CoreGui"}) do
        local ok, service = pcall(function() return game:GetService(serviceName) end)
        if ok and service then roots[#roots + 1] = service end
    end
    local found = {}
    local keywords = {"profile", "view", "inventory", "skins", "weapons", "pets", "player"}
    for _, root in ipairs(roots) do
        local ok, descendants = pcall(function() return root:GetDescendants() end)
        if ok then
            for _, obj in ipairs(descendants) do
                local name = tostring(obj.Name):lower()
                local txt = textOf(obj):lower()
                local matched = false
                for _, word in ipairs(keywords) do
                    if name:find(word, 1, true) or txt:find(word, 1, true) then matched = true break end
                end
                if matched then
                    found[#found + 1] = string.format("GUI %s <%s> visible=%s text=%q",
                        safePath(obj), className(obj), tostring(visible(obj)), textOf(obj))
                end
            end
        end
    end
    add("GUI keyword matches=" .. #found)
    for i = 1, math.min(#found, 100) do add(found[i]) end
end

local function inspectProfileModule(target)
    local modules = ReplicatedStorage:FindFirstChild("Modules")
    local moduleScript = modules and modules:FindFirstChild("ViewProfileModule")
    add("ViewProfileModule instance=" .. tostring(moduleScript ~= nil)
        .. (moduleScript and (" class=" .. className(moduleScript)) or ""))
    if not moduleScript or not moduleScript:IsA("ModuleScript") then return end
    local ok, module = pcall(require, moduleScript)
    add("ViewProfileModule require=" .. tostring(ok) .. " type=" .. type(module))
    if not ok or type(module) ~= "table" then
        add("ViewProfileModule require error=" .. tostring(module))
        return
    end
    add("ViewProfileModule exported keys=" .. table.concat(sortedKeys(module, 60), ","))
    local inventories = module.PlayerInventories
    add("PlayerInventories type=" .. type(inventories) .. " count=" .. countTable(inventories))
    if type(inventories) == "table" then
        add("PlayerInventories keys=" .. table.concat(sortedKeys(inventories, 80), ","))
        local entry = target and inventories[target.Name]
        add("target native entry=" .. tostring(type(entry)))
        if type(entry) == "table" then
            add("native entry keys=" .. table.concat(sortedKeys(entry, 50), ","))
            local data = entry.Data
            add("native Data type=" .. type(data) .. " keys=" .. table.concat(sortedKeys(data, 50), ","))
            if type(data) == "table" then
                for _, kind in ipairs({"Weapons", "Pets"}) do
                    local sections = data[kind]
                    add("native " .. kind .. " sections=" .. countTable(sections)
                        .. " keys=" .. table.concat(sortedKeys(sections, 30), ","))
                    if type(sections) == "table" then
                        local n = 0
                        for _, section in pairs(sections) do n = n + countTable(section) end
                        add("native " .. kind .. " item records=" .. n)
                    end
                end
            end
        end
    end
end

local function inspectRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local extras = remotes and remotes:FindFirstChild("Extras")
    local remote = extras and extras:FindFirstChild("GetFullInventory")
    add("Remote path ReplicatedStorage.Remotes.Extras.GetFullInventory="
        .. tostring(remote ~= nil) .. (remote and (" class=" .. className(remote)) or ""))
    if remote and remote:IsA("RemoteFunction") then
        add("RemoteFunction class confirmed; InvokeServer will only run on explicit PROBE tap.")
    end
end

local function inspectTargetUi(target)
    if not target then add("No target selected") return end
    add("Target=" .. target.Name .. " UserId=" .. tostring(target.UserId)
        .. " still in server=" .. tostring(target.Parent == Players))
    local roots = {getPlayerGui()}
    local count, hits = 0, 0
    for _, root in ipairs(roots) do
        if root then
            for _, obj in ipairs(root:GetDescendants()) do
                local n = tostring(obj.Name):lower()
                if n:find("profile", 1, true) or n:find("view", 1, true) then
                    hits = hits + 1
                    if hits <= 40 then add("Profile/View node: " .. safePath(obj) .. " <" .. className(obj) .. ">") end
                end
                if n:find(target.Name:lower(), 1, true) then
                    count = count + 1
                    if count <= 20 then add("Target-name UI node: " .. safePath(obj) .. " text=" .. textOf(obj)) end
                end
            end
        end
    end
    add("Profile/View nodes=" .. hits .. " target-name UI nodes=" .. count)
end

local function scan()
    report = {}
    scanCount = scanCount + 1
    add("MM2 FOREIGN PROFILE DIAGNOSTIC v2")
    add("Timestamp=" .. os.date("!%Y-%m-%dT%H:%M:%SZ"))
    add("Elapsed=" .. string.format("%.1fs", os.clock() - startedAt) .. " scan=" .. scanCount)
    add("Executor=" .. tostring(identifyexecutor and identifyexecutor() or "unknown"))
    add("LocalPlayer=" .. LocalPlayer.Name .. " UserId=" .. tostring(LocalPlayer.UserId))
    local others = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then others[#others + 1] = p.Name .. "#" .. tostring(p.UserId) end
    end
    add("Other players (" .. #others .. ")=" .. table.concat(others, ", "))
    inspectRemote()
    inspectTargetUi(selected)
    inspectProfileModule(selected)
    scanGuiRoots()
    add("Last probe=" .. lastProbe)
    if #lastProbeReport > 0 then
        add("--- LAST PROBE DETAILS ---")
        for _, line in ipairs(lastProbeReport) do add(line) end
    end
    status.Text = "Scan #" .. scanCount .. " complete. " .. (#report) .. " report lines. Target: " .. (selected and selected.Name or "none")
end

local function describePayload(payload)
    add("Probe return type=" .. type(payload))
    if type(payload) ~= "table" then
        add("Probe scalar/string=" .. tostring(payload):sub(1, 500))
        return
    end
    add("Payload top-level keys=" .. table.concat(sortedKeys(payload, 80), ","))
    for _, key in ipairs({"Data", "Weapons", "Pets", "Uniques", "Inventory"}) do
        local value = payload[key]
        if value ~= nil then
            add("Payload." .. key .. " type=" .. type(value) .. " count=" .. countTable(value)
                .. " keys=" .. table.concat(sortedKeys(value, 50), ","))
        end
    end
    local data = payload.Data
    if type(data) == "table" then
        for _, kind in ipairs({"Weapons", "Pets"}) do
            local sections = data[kind]
            add("Payload.Data." .. kind .. " type=" .. type(sections)
                .. " sections=" .. countTable(sections))
            if type(sections) == "table" then
                local total = 0
                for sectionName, section in pairs(sections) do
                    local n = countTable(section)
                    total = total + n
                    add("section " .. tostring(sectionName) .. " records=" .. n
                        .. " sampleKeys=" .. table.concat(sortedKeys(section, 12), ","))
                end
                add("Payload.Data." .. kind .. " total records=" .. total)
            end
        end
    end
    local uniques = payload.Uniques
    if type(uniques) == "table" then
        add("Payload.Uniques records=" .. countTable(uniques)
            .. " sampleKeys=" .. table.concat(sortedKeys(uniques, 20), ","))
    end
end

local function probe()
    if probeBusy then return end
    if not selected or not selected.Parent then
        status.Text = "Сначала выбери игрока из списка."
        return
    end
    probeBusy = true
    probeBtn.Text = "PROBING..."
    report = {}
    add("MM2 OFFICIAL PROFILE REMOTE PROBE")
    add("Target=" .. selected.Name .. " UserId=" .. tostring(selected.UserId))
    add("Timestamp=" .. os.date("!%Y-%m-%dT%H:%M:%SZ"))
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local extras = remotes and remotes:FindFirstChild("Extras")
    local remote = extras and extras:FindFirstChild("GetFullInventory")
    if not remote or not remote:IsA("RemoteFunction") then
        lastProbe = "FAILED: official RemoteFunction missing"
        add(lastProbe)
    else
        local ok, result = pcall(function()
            return remote:InvokeServer(selected.Name)
        end)
        if not ok then
            lastProbe = "FAILED: " .. tostring(result)
            add(lastProbe)
        else
            lastProbe = "SUCCESS: official RemoteFunction returned " .. type(result)
            add(lastProbe)
            describePayload(result)
        end
    end
    -- Re-read the game's own profile module after the official request.
    inspectProfileModule(selected)
    lastProbeReport = {}
    for i, line in ipairs(report) do lastProbeReport[i] = line end
    probeBtn.Text = "PROBE SELECTED"
    status.Text = "Probe finished: " .. lastProbe
    probeBusy = false
end

scanBtn.MouseButton1Click:Connect(function()
    makePlayerRows()
    scan()
end)
probeBtn.MouseButton1Click:Connect(probe)
copyBtn.MouseButton1Click:Connect(function()
    local output = table.concat(report, "\n")
    local copied = false
    for _, fn in ipairs({
        function() if setclipboard then setclipboard(output); return true end end,
        function() if toclipboard then toclipboard(output); return true end end,
        function() if Clipboard and Clipboard.set then Clipboard.set(output); return true end end
    }) do
        local ok, value = pcall(fn)
        if ok and value then copied = true break end
    end
    status.Text = copied and "Отчёт скопирован — отправь его сюда." or "Clipboard API недоступен. Проверь файл/лог executor."
end)
closeBtn.MouseButton1Click:Connect(function() gui:Destroy() end)

makePlayerRows()
scan()
task.spawn(function()
    -- Watch for delayed profile module population while the user navigates.
    -- No remote calls are made by this watcher.
    for i = 1, 30 do
        if not gui.Parent then break end
        task.wait(2)
        if not gui.Parent then break end
        scan()
    end
end)
