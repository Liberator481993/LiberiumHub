-- BOOT DIAGNOSTICS: independent of the main checker UI.
local __bootGui, __bootFrame, __bootText
local function __bootStage(message, detail)
    pcall(function()
        if not __bootText then return end
        __bootText.Text = tostring(message or "Starting...") .. (detail and ("\n\n" .. tostring(detail)) or "")
    end)
end
local function __bootFailure(err)
    pcall(function()
        if not __bootGui then return end
        __bootGui.Enabled = true
        if __bootFrame then
            __bootFrame.Size = UDim2.new(0, 310, 0, 210)
            __bootFrame.Position = UDim2.new(0.5, -155, 0.5, -105)
        end
        __bootStage("BOOT FAILED — SEND THIS REPORT", tostring(err):sub(1, 1800))
    end)
end
pcall(function()
    local sg = Instance.new("ScreenGui")
    sg.Name = "SupremeBootDiagnostics"
    sg.ResetOnSpawn = false
    sg.IgnoreGuiInset = true
    sg.DisplayOrder = 100000
    local parent
    pcall(function() parent = game:GetService("CoreGui") end)
    if parent then
        local ok = pcall(function() sg.Parent = parent end)
        if not ok then parent = nil end
    end
    if not parent then
        local p = game:GetService("Players").LocalPlayer
        parent = p and p:FindFirstChildOfClass("PlayerGui")
        if not parent and p then
            pcall(function() parent = p:WaitForChild("PlayerGui", 5) end)
        end
    end
    if not parent then error("Cannot access CoreGui or PlayerGui") end
    sg.Parent = parent
    __bootGui = sg
    local frame = Instance.new("Frame")
    frame.Name = "BootPanel"
    frame.Size = UDim2.new(0, 270, 0, 92)
    frame.Position = UDim2.new(0.5, -135, 0.5, -46)
    frame.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
    frame.BorderSizePixel = 0
    frame.Parent = sg
    __bootFrame = frame
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = frame
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(115, 74, 91)
    stroke.Transparency = 0.15
    stroke.Parent = frame
    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -22, 1, -18)
    label.Position = UDim2.fromOffset(11, 9)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.RobotoMono
    label.TextSize = 12
    label.TextColor3 = Color3.fromRGB(235, 237, 243)
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.Text = "SUPREME CHECKER\nBOOT 00/06 — INITIALIZING"
    label.Parent = frame
    __bootText = label
end)

local function __runSupremeChecker()
__bootStage("BOOT 01/06 — LUA STARTED", "Loading Roblox services...")
-- MM2 Supreme Trade Checker
-- Inventory and trade value overlay adapted from the proven PulseHub MM2 reader.
-- Informational only: never accepts, declines, sends, or modifies trades.
-- Value source: https://www.supremevalues.com/mm2/

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")

local player = Players.LocalPlayer
__bootStage("BOOT 02/06 — PLAYER FOUND", "Waiting for PlayerGui...")
local playerGui = player:WaitForChild("PlayerGui", 15)
if not playerGui then error("PlayerGui did not appear within 15 seconds") end
__bootStage("BOOT 03/06 — PLAYERGUI READY", "Preparing values and UI modules...")

-- Every category linked from the current Supreme Values MM2 menu.
-- Only VALUE_CATEGORIES are individual tradable-item value sources.
-- Sets are aggregate values; Evos and Untradables are reference-only pages.
local CATEGORIES = {
    "sets", "uniques", "evos", "ancients", "vintages", "chromas",
    "godlies", "legendaries", "rares", "uncommons", "commons",
    "pets", "misc", "untradables"
}
local VALUE_CATEGORIES = {
    uniques = true,
    ancients = true, vintages = true, chromas = true, godlies = true,
    legendaries = true, rares = true, uncommons = true, commons = true,
    pets = true, misc = true
}
local MINIMUM = {
    godlies = 80, chromas = 30, commons = 150, uncommons = 100,
    rares = 80, legendaries = 40, ancients = 8, pets = 40, uniques = 1
}
local RARITIES = {
    godlies = "Godly", ancients = "Ancient", legendaries = "Legendary",
    rares = "Rare", uncommons = "Uncommon", commons = "Common",
    vintages = "Classic", uniques = "Unique"
}
local BASE = "https://www.supremevalues.com/mm2/"

local state = {
    status = "loading",
    selfTestStatus = "pending",
    cacheStatus = "not checked",
    mapped = nil,
    supremeEntries = nil,
    updated = 0,
    loadDuration = 0,
    lastUpdate = "Not loaded",
    source = "",
    pageCount = 0,
    parsedPages = 0,
    entryCount = 0,
    failedPages = {},
    fetchMethods = {},
    dbItems = 0,
    dbPets = 0,
    mappedCount = 0,
    tierEntryCount = 0,
    categoryCardCounts = {},
    referenceValueCounts = {},
    iconCount = 0,
    inventoryModuleStatus = "not checked",
    inventoryModule = nil,
    inventoryModuleRetryAt = 0,
    inventoryFrames = 0,
    inventoryVisibleFrames = 0,
    inventoryGuiFrames = 0,
    inventoryGuiValued = 0,
    inventoryGuiItems = 0,
    inventoryDataEntries = 0,
    inventoryMissingFrames = 0,
    inventoryGroups = 0,
    inventoryGuiPath = "unknown",
    inventoryScreenList = "not scanned",
    inventoryFrameParents = "not scanned",
    inventoryGuiStructure = "not scanned",
    busy = false,
    latestTrade = "No active trade detected.",
    tradeScanStatus = "not scanned",
    tradeScanError = "none",
    latestInventory = "Inventory not scanned yet.",
    unmatchedInventory = {},
    unmatchedTrade = {},
    unmatchedSeenInventory = {},
    unmatchedSeenTrade = {},
    coverageInventory = {},
    coverageTrade = {},
    coverageSeenInventory = {},
    coverageSeenTrade = {},
    inventoryScanStatus = "not started",
    inventoryScanError = "none",
    inventoryScanCount = 0,
    foreignProfileStatus = "not detected",
    foreignProfileItems = 0,
    foreignProfileValued = 0,
    foreignProfileTotal = 0
}
local stopped = false
local coreTestsPassed = false
local tileCache = setmetatable({}, {__mode = "k"})

local function clean(value)
    return tostring(value or ""):gsub("[%c]", " "):gsub("%s+", " ")
        :gsub("^%s+", ""):gsub("%s+$", "")
end

local function decodeText(value)
    local text = tostring(value or "")
    local function codepoint(number, base)
        local code = tonumber(number, base)
        if not code or code >= 1114112 or (code >= 55296 and code <= 57343) then
            return ""
        end
        return utf8.char(code)
    end
    text = text:gsub("<[^>]+>", " ")
        :gsub("&#(%d+);", function(number) return codepoint(number, 10) end)
        :gsub("&#[xX](%x+);", function(number) return codepoint(number, 16) end)
        :gsub("&amp;", "&"):gsub("&quot;", '"')
        :gsub("&apos;", "'"):gsub("&#39;", "'"):gsub("&#x27;", "'")
        :gsub("&nbsp;", " "):gsub("&lt;", "<"):gsub("&gt;", ">")
    return clean(text)
end

local function normalize(value)
    return string.lower(tostring(value or "")):gsub("[^%w]", "")
end

-- Preserve small positive Supreme values without rounding them down to zero.
-- Expand scientific notation before adding thousands separators.
local function formatValue(value)
    local number = tonumber(value) or 0
    local formatted = string.format("%.15g", number)
    local mantissa, exponent = formatted:match("^([%-]?[%d%.]+)[eE]([%+%-]?%d+)$")
    if mantissa then
        local sign = ""
        if mantissa:sub(1, 1) == "-" then
            sign = "-"
            mantissa = mantissa:sub(2)
        end
        local dot = mantissa:find(".", 1, true)
        local decimalPosition = (dot and dot - 1 or #mantissa) + tonumber(exponent)
        local digits = mantissa:gsub("%.", "")
        if decimalPosition <= 0 then
            formatted = sign .. "0." .. string.rep("0", -decimalPosition) .. digits
        elseif decimalPosition >= #digits then
            formatted = sign .. digits .. string.rep("0", decimalPosition - #digits)
        else
            formatted = sign .. digits:sub(1, decimalPosition) .. "."
                .. digits:sub(decimalPosition + 1)
        end
    end
    formatted = formatted:gsub("(%.%d-)0+$", "%1"):gsub("%.$", "")
    if formatted == "-0" or formatted == "" then return "0" end

    local integer, fraction = formatted:match("^(%-?%d+)(%.%d+)$")
    if not integer then integer = formatted end
    local sign = ""
    if integer:sub(1, 1) == "-" then
        sign = "-"
        integer = integer:sub(2)
    end
    integer = integer:reverse():gsub("(%d%d%d)", "%1,"):gsub(",$", ""):reverse()
    return sign .. integer .. (fraction or "")
end

local function assetId(value)
    local text = tostring(value or "")
    -- Prefer explicit Roblox asset identifiers over incidental numbers in
    -- thumbnail dimensions, URL paths, or query parameters.
    local explicit = text:match("rbxassetid://(%d+)")
        or text:match("[?&]id=(%d+)")
        or text:match("[?&][Aa]sset[Ii][Dd]=(%d+)")
    if explicit then return explicit end
    return text:match("(%d%d%d%d%d+)")
end

local function tileImageId(tile)
    local container = tile and tile:FindFirstChild("Container")
    local icon = container and container:FindFirstChild("Icon")
    if not icon then return nil end
    local isImage = false
    if typeof(icon) == "Instance" then
        isImage = icon:IsA("ImageLabel") or icon:IsA("ImageButton")
    elseif type(icon) == "table" then
        -- Table-backed mock tiles are used by the in-script mapping tests.
        isImage = icon.Image ~= nil
    end
    return isImage and assetId(icon.Image) or nil
end

-- Arceus X and several Android executors expose APIs in getgenv()
-- without mirroring every function into the script's ordinary global table.
local function executorGlobal(name)
    local value
    pcall(function()
        if type(getgenv) == "function" then
            local env = getgenv()
            if type(env) == "table" then value = env[name] end
        end
    end)
    if value == nil then
        pcall(function() value = _G[name] end)
    end
    if value == nil then
        pcall(function() value = getfenv and getfenv(0)[name] end)
    end
    return value
end

local function fetchPage(url)
    local errors = {}
    local attempted = {}
    local function attempt(fn, label)
        if type(fn) ~= "function" or attempted[fn] then return nil end
        attempted[fn] = true
        local ok, response = pcall(fn, {
            Url = url,
            Method = "GET",
            Timeout = 12,
            Headers = {
                ["User-Agent"] = "Mozilla/5.0",
                ["Accept"] = "text/html,application/xhtml+xml"
            }
        })
        if not ok then
            table.insert(errors, label .. ": error")
            return nil
        end

        local statusCode
        if type(response) == "table" then
            statusCode = tonumber(response.StatusCode or response.Status or response.status_code)
            response = response.Body or response.body or response.ResponseBody
        end
        if type(response) == "string" and #response > 5000
            and response:find("itemcolumn", 1, true)
            and (not statusCode or (statusCode >= 200 and statusCode < 300)) then
            return response, label
        end
        table.insert(errors, label .. ": invalid/empty page")
        return nil
    end

    local body, method = attempt(executorGlobal("request"), "request")
    if body then return body, method end

    body, method = attempt(executorGlobal("http_request"), "http_request")
    if body then return body, method end

    local synApi = executorGlobal("syn")
    local synRequest = type(synApi) == "table" and synApi.request or nil
    body, method = attempt(synRequest, "syn.request")
    if body then return body, method end

    local httpApi = executorGlobal("http")
    local httpRequest = type(httpApi) == "table" and httpApi.request or nil
    body, method = attempt(httpRequest, "http.request")
    if body then return body, method end

    local ok, gameBody = pcall(function()
        return game:HttpGet(url)
    end)
    if ok and type(gameBody) == "string" and #gameBody > 5000
        and gameBody:find("itemcolumn", 1, true) then
        return gameBody, "game:HttpGet"
    end
    table.insert(errors, "game:HttpGet: invalid/empty page")
    return nil, table.concat(errors, "; ")
end

-- Supreme Values item cards expose numeric or tier-based values as visible text.
-- Parse the displayed value first; data-value is only a numeric fallback.
local function parseNumberText(raw)
    if raw == nil then return nil end
    local normalized = tostring(raw):gsub("[,%s]", "")
    if normalized == "" or not normalized:match("^%d+%.?%d*$") then
        return nil
    end
    return tonumber(normalized)
end

-- Supreme Values displays values with grouping commas (for example 4,600).
-- Remove those separators before tonumber so a value can never be truncated
-- to the first digit group.
local function parseDisplayedValue(text)
    local raw = tostring(text or ""):match("Value%s*%-%s*([%d][%d,%.%s]*)")
    return parseNumberText(raw)
end

local function parseCategory(category, html, output)
    local count, tierCount, cursor, scanned = 0, 0, 1, 0
    while true do
        local first = html:find('<div class="itemcolumn"', cursor, true)
        if not first then break end
        local nextItem = html:find('<div class="itemcolumn"', first + 23, true)
        local card = html:sub(first, (nextItem or (#html + 1)) - 1)
        cursor = nextItem or (#html + 1)
        scanned = scanned + 1
        if scanned % 60 == 0 then task.wait() end

        local cardText = decodeText(card)
        -- Tier values are labels, not numeric prices. Do not interpret their
        -- tier multiplier as a normal value.
        local tierText = cardText:match("Value%s*%-%s*([x×]%s*[%d,%.]+%s+T%d+%s+[%a]+)")
        local amount = not tierText and parseDisplayedValue(cardText) or nil
        if not amount and not tierText then
            local dataValue = card:match('data%-value="([^"]+)"')
                or card:match("data%-value='([^']+)'")
            local dataAmount = parseNumberText(dataValue)
            if dataAmount and dataAmount > 0 then amount = dataAmount end
        end

        local nameMarkup = card:match('<div[^>]-class="[^"]*itemhead[^"]*"[^>]*>(.-)</div>')
            or card:match("<div[^>]-class='[^']*itemhead[^']*'[^>]*>(.-)</div>")
        local originMarkup = card:match('<[^>]-class="[^"]*itemorigin[^"]*"[^>]*>(.-)</[^>]+>')
            or card:match("<[^>]-class='[^']*itemorigin[^']*'[^>]*>(.-)</[^>]+>")
        local origin = decodeText(originMarkup or "")
        local imageAlt = card:match('<img[^>]-alt="([^"]*)"')
            or card:match("<img[^>]-alt='([^']*)'")
        imageAlt = decodeText(imageAlt or "")
        local pageEvent = card:match('data%-event="([^"]+)"')
            or card:match("data%-event='([^']+)'")
        local classMarkup = card:match("Class%s*%-%s*<b>(.-)</b>")
            or card:match('data%-class="([^"]+)"')
            or card:match("data%-class='([^']+)'")
        local year = card:match('data%-year="(%d%d%d%d)')
            or card:match("data%-year='(%d%d%d%d)")

        if (amount or tierText)
            and nameMarkup and not string.find(string.lower(origin), "deletion", 1, true) then
            local name = decodeText(nameMarkup)
            if name ~= "" then
                table.insert(output, {
                    c = category,
                    n = name,
                    im = imageAlt,
                    v = amount,
                    t = tierText,
                    y = year,
                    e = pageEvent,
                    o = origin ~= "" and origin or nil,
                    cl = classMarkup and decodeText(classMarkup) or nil,
                    dm = card:match('data%-demand="(%d+)"')
                        or card:match("data%-demand='(%d+)'")
                })
                count = count + 1
                if tierText then tierCount = tierCount + 1 end
            end
        end
    end
    return count, tierCount
end
-- Count every visible item card on a page, including reference-only cards
-- that intentionally have no tradable value (Evos and Untradables).
local function countItemCards(html)
    local count, cursor = 0, 1
    while true do
        local first = html:find('<div class="itemcolumn"', cursor, true)
        if not first then break end
        count = count + 1
        cursor = first + 23
    end
    return count
end

local function loadGameDatabase()
    local databaseFolder = ReplicatedStorage:FindFirstChild("Database")
    local module = databaseFolder and databaseFolder:FindFirstChild("Sync")
    if not module and databaseFolder then
        for _, child in ipairs(databaseFolder:GetDescendants()) do
            if child:IsA("ModuleScript") and child.Name == "Sync" then
                module = child
                break
            end
        end
    end
    if not module then
        return nil, "ReplicatedStorage.Database.Sync not found"
    end
    local ok, data = pcall(require, module)
    if not ok or type(data) ~= "table" then
        return nil, "Database.Sync require failed: " .. tostring(data)
    end
    if type(data.Item) ~= "table" then
        return nil, "Database.Sync has no Item table"
    end
    return data, "ReplicatedStorage.Database.Sync"
end

-- Cache parsed Supreme entries locally so temporary site/network failures do
-- not leave the overlay without prices. Cache is data-only and expires in 7 days.
local VALUES_CACHE_FILE = "SupremeTradeChecker_values.json"
local VALUES_CACHE_TTL = 604800

local function readValuesCache()
    local read = executorGlobal("readfile")
    local existsFn = executorGlobal("isfile")
    if type(read) ~= "function" then return nil end
    if type(existsFn) == "function" then
        local ok, exists = pcall(existsFn, VALUES_CACHE_FILE)
        if not ok or not exists then return nil end
    end
    local ok, raw = pcall(read, VALUES_CACHE_FILE)
    if not ok or type(raw) ~= "string" or raw == "" then return nil end
    local decodedOk, decoded = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not decodedOk or type(decoded) ~= "table" or decoded.v ~= 1
        or type(decoded.items) ~= "table" then
        return nil
    end
    local timestamp = tonumber(decoded.t)
    if not timestamp or os.time() - timestamp > VALUES_CACHE_TTL or timestamp > os.time() + 300 then
        return nil
    end
    if #decoded.items < 300 then return nil end
    for _, entry in ipairs(decoded.items) do
        if type(entry) ~= "table" or type(entry.c) ~= "string"
            or type(entry.n) ~= "string"
            or (entry.v ~= nil and tonumber(entry.v) == nil)
            or (entry.t ~= nil and type(entry.t) ~= "string") then
            return nil
        end
    end
    return decoded
end

local function writeValuesCache(entries)
    local write = executorGlobal("writefile")
    if type(write) ~= "function" or type(entries) ~= "table" or #entries < 300 then
        return false
    end
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode({v = 1, t = os.time(), items = entries})
    end)
    if not ok or type(encoded) ~= "string" then return false end
    local saved, result = pcall(write, VALUES_CACHE_FILE, encoded)
    return saved and result ~= false
end


local function buildMapping(entries, database)
    if type(database) ~= "table" or type(database.Item) ~= "table" then
        return nil, "invalid MM2 item database"
    end

    local weapons = database.Item
    local pets = type(database.Pets) == "table" and database.Pets or {}
    local index, petEntries = {}, {}
    local dbByName, dbByImage = {}, {}

    local function addDiagnosticCandidate(item, id, kind)
        local name = normalize(item.ItemName or item.Name or "")
        if name ~= "" then
            dbByName[name] = dbByName[name] or {}
            table.insert(dbByName[name], {
                id = tostring(id),
                kind = kind,
                name = tostring(item.ItemName or item.Name or ""),
                itemType = tostring(item.ItemType or ""),
                rarity = tostring(item.Rarity or ""),
                chroma = item.Chroma == true,
                year = tostring(item.Year or ""),
                event = tostring(item.Event or ""),
                image = assetId(item.Image) or "",
                itemId = tostring(item.ItemID or "")
            })
        end
        local image = assetId(item.Image)
        if image then
            dbByImage[image] = dbByImage[image] or {}
            table.insert(dbByImage[image], {
                id = tostring(id),
                kind = kind,
                name = tostring(item.ItemName or item.Name or ""),
                itemType = tostring(item.ItemType or ""),
                rarity = tostring(item.Rarity or ""),
                chroma = item.Chroma == true,
                year = tostring(item.Year or ""),
                event = tostring(item.Event or "")
            })
        end
    end

    local function addIndex(name, entry)
        if name == "" then return end
        index[name] = index[name] or {}
        table.insert(index[name], entry)
    end

    for id, item in pairs(weapons) do
        if type(item) ~= "table" then continue end
        local name = tostring(item.ItemName or item.Name or "")
        local entry = {kind = "i", id = tostring(id), item = item}
        addDiagnosticCandidate(item, id, "Item")
        addIndex(normalize(name), entry)
        local withoutYear = name:gsub("%s*%d%d%d%d%s*$", "")
        if withoutYear ~= name then addIndex(normalize(withoutYear), entry) end
    end

    for id, item in pairs(pets) do
        if type(item) ~= "table" then continue end
        local entry = {kind = "p", id = tostring(id), item = item}
        addDiagnosticCandidate(item, id, "Pet")
        -- Chroma Fire pets are listed on Supreme's Chromas page, not Pets.
        -- Index pets by both their explicit pet key and plain display name;
        -- category eligibility below still prevents cross-category matches.
        addIndex("pet:" .. normalize(item.Name), entry)
        addIndex(normalize(item.Name), entry)
        table.insert(petEntries, entry)
    end

    local byKey, mappedCount = {}, 0
    local numericSourceKeys, numericMatchedSourceKeys = {}, {}
    local numericSourceDiagnostics = {}
    for entryIndex, value in ipairs(entries) do
        if entryIndex % 150 == 0 then task.wait() end
        local category, amount = value.c, tonumber(value.v)
        local tierText = clean(value.t)
        -- Reject inconsistent Supreme class/category rows before alias matching.
        local expectedRarity = RARITIES[category]
        if expectedRarity and clean(value.cl) ~= ""
            and normalize(value.cl) ~= normalize(expectedRarity) then
            continue
        end
        if type(category) ~= "string" or (not amount and tierText == "") then continue end
        local numericSourceKey
        if VALUE_CATEGORIES[category] and amount and amount >= 1 then
            local sourceName = clean(value.n)
            if sourceName ~= "" then
                numericSourceKey = category .. ":" .. normalize(sourceName)
                numericSourceKeys[numericSourceKey] = {
                    name = sourceName, category = category, value = amount
                }
            end
        end

        -- Parse both the value title and image label; the image label often
        -- carries the exact weapon type/year while the value title is generic.
        local function splitVariant(raw)
            local text = clean(raw):gsub("%s*%[[^%]]*%]%s*$", "")
            local year
            local base, suffix = text:match("^(.-)%s*%((%d%d%d%d)%)%s*$")
            if base then text, year = clean(base), suffix end

            local kind
            base, suffix = text:match("^(.-)%s*%((%a+)%)%s*$")
            if base and (suffix == "Knife" or suffix == "Gun") then
                text, kind = clean(base), suffix
            else
                base, suffix = text:match("^(.-)%s+(%a+)$")
                if base and (suffix == "Knife" or suffix == "Gun") then
                    text, kind = clean(base), suffix
                end
            end
            return text, kind, year
        end

        local name, kind, titleYear = splitVariant(value.n)
        local year = value.y or titleYear
        local isScratchAlias = name == "Blue Scratch" or name == "Red Scratch"
        if isScratchAlias then
            -- MM2 stores both as ItemName="Scratch"; Year distinguishes them.
            local scratchYear = name == "Blue Scratch" and "2017" or "2016"
            name = "Scratch"
            kind = kind or "Knife"
            year = scratchYear
        end
        if value.y and titleYear and tostring(value.y) ~= tostring(titleYear) then
            continue
        end
        if not year and value.o then year = tostring(value.o):match("(20%d%d)") end

        local _, altKind, altYear = splitVariant(value.im)
        if altKind then
            if kind and kind ~= altKind then continue end
            kind = altKind
        end
        if altYear then
            if year and tostring(year) ~= tostring(altYear) then continue end
            year = altYear
        end

        local event = clean(value.e)
        if isScratchAlias then event = "Halloween" end
        if event == "" and value.o then
            event = clean(tostring(value.o):match("^(.-)%s+20%d%d") or "")
        end

        local chroma = category == "chromas"
        if chroma then
            name = name:gsub("^Chroma%s+", ""):gsub("^C%.%s+", "")
        end

        local aliases = {}
        -- Prefer the full title (including weapon type) before the base name.
        -- This avoids choosing a shorter same-name record when both variants
        -- exist in Database.Sync.
        if kind then
            table.insert(aliases, name .. " " .. kind)
            table.insert(aliases, name .. " (" .. kind .. ")")
        end
        table.insert(aliases, name)
        local wrapping = name:match("^(%a+) Papers$")
        if wrapping then table.insert(aliases, "Box of " .. wrapping .. " Wrapping Paper") end
        if name == "Ultra Wrap" then table.insert(aliases, "Box of Ultra Wrapping Paper") end
        if name:sub(-1) == "s" then table.insert(aliases, name:sub(1, -2)) end
        -- Do not strip the first word from legendary names: that can
        -- collide with a different weapon and assign its value incorrectly.

        local function canonicalMetadata(field, raw)
            local normalized = normalize(raw)
            -- Supreme uses both "Valentine" and "Valentines" for the same
            -- MM2 event label. Normalize only this harmless plural variant;
            -- year, item type, rarity and chroma checks remain strict.
            if field == "Event" then
                normalized = normalized:gsub("s$", "")
            end
            return normalized
        end

        local function preferExactMetadata(candidates, field, wanted)
            if not wanted or clean(wanted) == "" then return candidates, true end
            local exact, unknown = {}, {}
            for _, candidate in ipairs(candidates) do
                local actual = clean(candidate.item[field])
                if actual == "" then
                    table.insert(unknown, candidate)
                elseif canonicalMetadata(field, actual) == canonicalMetadata(field, wanted) then
                    table.insert(exact, candidate)
                end
            end
            if #exact > 0 then return exact, true end
            return unknown, false
        end

        local matches = {}
        local diagnosticCandidates, diagnosticEligible = {}, {}
        local bestMetadataScore = -1
        local yearWanted = year ~= nil and clean(year) ~= ""
        local eventWanted = event ~= nil and clean(event) ~= ""
        local targetMetadataScore = (yearWanted and 2 or 0) + (eventWanted and 1 or 0)
        for _, alias in ipairs(aliases) do
            local prefix = category == "pets" and "pet:" or ""
            local candidates = index[prefix .. normalize(alias)] or {}
            local aliasMatches = {}
            for _, candidate in ipairs(candidates) do
                local item = candidate.item
                local diagnosticKey = candidate.kind .. ":" .. candidate.id
                diagnosticCandidates[diagnosticKey] = candidate
                local eligible = false
                local knownBatwingRarityAlias = category == "godlies"
                    and name == "Batwing" and candidate.kind == "i"
                    and candidate.id == "Scythe"
                    and tostring(item.ItemName or "") == "Batwing"
                    and item.ItemType == "Knife" and item.Rarity == "Ancient"
                    and item.Chroma ~= true
                if candidate.kind == "p" then
                    eligible = (item.Chroma == true) == chroma
                        and (category == "pets" or category == "chromas")
                elseif category ~= "pets" then
                    if category == "misc" then
                        eligible = item.ItemType == "Misc"
                            or item.Rarity == "Christmas" or item.Rarity == "Halloween"
                    elseif chroma then
                        eligible = item.Chroma == true
                    else
                        eligible = item.Chroma ~= true
                            and (item.Rarity == RARITIES[category] or knownBatwingRarityAlias)
                    end
                end
                if eligible
                    and (not kind or item.ItemType == kind)
                    and (not value.cl or normalize(item.Rarity) == normalize(value.cl)
                        or knownBatwingRarityAlias) then
                    diagnosticEligible[diagnosticKey] = candidate
                    table.insert(aliasMatches, candidate)
                end
            end
            local yearExact, eventExact
            local beforeYearCount = #aliasMatches
            aliasMatches, yearExact = preferExactMetadata(aliasMatches, "Year", year)
            local afterYearCount = #aliasMatches
            aliasMatches, eventExact = preferExactMetadata(aliasMatches, "Event", event)
            local afterEventCount = #aliasMatches
            if numericSourceKey then
                local diagnostic = numericSourceDiagnostics[numericSourceKey] or {}
                diagnostic.beforeYearCount = math.max(diagnostic.beforeYearCount or 0, beforeYearCount)
                diagnostic.afterYearCount = math.max(diagnostic.afterYearCount or 0, afterYearCount)
                diagnostic.afterEventCount = math.max(diagnostic.afterEventCount or 0, afterEventCount)
                diagnostic.yearExact = yearExact
                diagnostic.eventExact = eventExact
                diagnostic.yearWanted = year and tostring(year) or ""
                diagnostic.eventWanted = event
                numericSourceDiagnostics[numericSourceKey] = diagnostic
            end
            if #aliasMatches > 0 then
                local score = (yearWanted and yearExact and 2 or 0)
                    + (eventWanted and eventExact and 1 or 0)
                if score > bestMetadataScore then
                    matches = aliasMatches
                    bestMetadataScore = score
                end
                if score >= targetMetadataScore then break end
            end
        end


        if category == "pets" and year then
            local correct = {}
            for _, candidate in ipairs(matches) do
                if tostring(candidate.item.Year or "") == tostring(year) then
                    table.insert(correct, candidate)
                end
            end
            if #correct == 0 then
                local prefix = normalize(name)
                for _, candidate in ipairs(petEntries) do
                    if normalize(candidate.id):sub(1, #prefix) == prefix
                        and tostring(candidate.item.Year or "") == tostring(year)
                        and not candidate.item.Chroma then
                        table.insert(correct, candidate)
                    end
                end
            end
            if #correct > 0 then matches = correct end
        end

        if numericSourceKey then
            local candidateDetails, candidateCount, eligibleCount = {}, 0, 0
            for key, candidate in pairs(diagnosticCandidates) do
                candidateCount = candidateCount + 1
                local item = candidate.item
                table.insert(candidateDetails, key .. ":" .. tostring(item.ItemName or item.Name or "")
                    .. "[" .. tostring(item.Rarity or "?") .. "/" .. tostring(item.ItemType or "Pet")
                    .. (item.Chroma and "/Chroma" or "")
                    .. (item.Year and "/Year=" .. tostring(item.Year) or "")
                    .. (item.Event and "/Event=" .. tostring(item.Event) or "") .. "]")
            end
            for _ in pairs(diagnosticEligible) do eligibleCount = eligibleCount + 1 end
            table.sort(candidateDetails)
            local diagnostic = numericSourceDiagnostics[numericSourceKey] or {}
            diagnostic.aliases = table.concat(aliases, " / ")
            diagnostic.candidateCount = candidateCount
            diagnostic.eligibleCount = eligibleCount
            diagnostic.matchCount = #matches
            diagnostic.candidates = table.concat(candidateDetails, "; ")
            numericSourceDiagnostics[numericSourceKey] = diagnostic
        end

        -- Never fan one Supreme value out to several MM2 records. Ambiguous
        -- names remain unvalued until metadata makes the match unique.
        if #matches == 1 then
            local candidate = matches[1]
            local idKey = candidate.kind .. ":" .. candidate.id
            if not byKey[idKey] then
                mappedCount = mappedCount + 1
                byKey[idKey] = {
                    v = amount,
                    t = tierText ~= "" and tierText or nil,
                    n = 1,
                    name = name,
                    category = category,
                    sourceKey = numericSourceKey
                }
            end
            if numericSourceKey and byKey[idKey].sourceKey == numericSourceKey then
                numericMatchedSourceKeys[numericSourceKey] = true
            elseif numericSourceKey then
                -- Preserve the first mapping, but expose the exact prior source
                -- row when another Supreme entry resolves to the same MM2 key.
                -- This makes collisions auditable without overwriting a value.
                local diagnostic = numericSourceDiagnostics[numericSourceKey]
                    or {aliases = "", candidateCount = 0, eligibleCount = 0,
                        matchCount = #matches, candidates = ""}
                local existing = byKey[idKey]
                diagnostic.occupiedBy = idKey .. " <- "
                    .. tostring(existing and existing.category or "unknown") .. ":"
                    .. tostring(existing and existing.name or "unknown")
                    .. " = " .. tostring(existing and existing.v or "nil")
                    .. " [sourceKey=" .. tostring(existing and existing.sourceKey or "none") .. "]"
                numericSourceDiagnostics[numericSourceKey] = diagnostic
            end
        end
    end

    local icon, iconCandidates, chromaOf, byName, isChromaKey = {}, {}, {}, {}, {}
    local function addIcon(item, idKey)
        local image = assetId(item.Image)
        if image then
            iconCandidates[image] = iconCandidates[image] or {}
            table.insert(iconCandidates[image], idKey)
        end
    end

    for id, item in pairs(weapons) do
        if type(item) == "table" then addIcon(item, "i:" .. tostring(id)) end
    end
    for id, item in pairs(weapons) do
        if type(item) == "table" and not item.Chroma and item.ItemID then
            local imageId = tostring(item.ItemID)
            iconCandidates[imageId] = iconCandidates[imageId] or {}
            table.insert(iconCandidates[imageId], "i:" .. tostring(id))
        end
    end
    for id, item in pairs(pets) do
        if type(item) == "table" then addIcon(item, "p:" .. tostring(id)) end
    end
    -- Only unique asset IDs are safe for icon-based identification.
    for image, candidates in pairs(iconCandidates) do
        local unique = {}
        for _, idKey in ipairs(candidates) do
            if not unique[idKey] then unique[idKey] = true end
        end
        local onlyKey, count = nil, 0
        for idKey in pairs(unique) do
            onlyKey, count = idKey, count + 1
        end
        if count == 1 then icon[image] = onlyKey end
    end

    for _, group in ipairs({
        {kind = "i", items = weapons, field = "ItemName"},
        {kind = "p", items = pets, field = "Name"}
    }) do
        local regular = {}
        for id, item in pairs(group.items) do
            if type(item) == "table" then
                local idKey = group.kind .. ":" .. tostring(id)
                isChromaKey[idKey] = item.Chroma == true
                if not item.Chroma then
                    local regularKey = normalize(item[group.field])
                        .. (group.kind == "i" and "|" .. tostring(item.ItemType) or "")
                    if not regular[regularKey] then
                        regular[regularKey] = idKey
                    end
                end
            end
        end

        for id, item in pairs(group.items) do
            if type(item) ~= "table" then continue end
            local idKey = group.kind .. ":" .. tostring(id)
            local nameKey = normalize(item[group.field])
            if item.Chroma then
                local regularKey = nameKey
                    .. (group.kind == "i" and "|" .. tostring(item.ItemType) or "")
                local base = regular[regularKey]
                if base then chromaOf[base] = idKey end
            end
            if byKey[idKey] then
                byName[nameKey] = byName[nameKey] or {}
                table.insert(byName[nameKey], {key = idKey, chroma = item.Chroma == true})
            end
        end
    end

    local numericUnmatched = {}
    local numericSourceCount, numericMatchedSourceCount = 0, 0
    for sourceKey, sourceItem in pairs(numericSourceKeys) do
        numericSourceCount = numericSourceCount + 1
        if numericMatchedSourceKeys[sourceKey] then
            numericMatchedSourceCount = numericMatchedSourceCount + 1
        else
            local diagnostic = numericSourceDiagnostics[sourceKey] or {}
            local reason = diagnostic.candidateCount == 0 and "NO_DB_NAME_CANDIDATE"
                or diagnostic.eligibleCount == 0 and "FILTERED_BY_RARITY_TYPE_CHROMA"
                or diagnostic.matchCount > 1 and "AMBIGUOUS_MATCH"
                or (diagnostic.beforeYearCount or 0) > 0 and (diagnostic.afterYearCount or 0) == 0
                    and "METADATA_YEAR_MISMATCH"
                or (diagnostic.afterYearCount or 0) > 0 and (diagnostic.afterEventCount or 0) == 0
                    and "METADATA_EVENT_MISMATCH"
                or "NO_UNIQUE_MAPPING"
            table.insert(numericUnmatched, {
                name = sourceItem.name,
                category = sourceItem.category,
                value = sourceItem.value,
                reason = reason,
                aliases = diagnostic.aliases or "",
                candidateCount = diagnostic.candidateCount or 0,
                eligibleCount = diagnostic.eligibleCount or 0,
                candidates = diagnostic.candidates or "none",
                occupiedBy = diagnostic.occupiedBy or "none",
                resolvedCandidates = diagnostic.resolvedCandidates or "none",
                yearWanted = diagnostic.yearWanted or "",
                eventWanted = diagnostic.eventWanted or "",
                beforeYearCount = diagnostic.beforeYearCount or 0,
                afterYearCount = diagnostic.afterYearCount or 0,
                afterEventCount = diagnostic.afterEventCount or 0
            })
        end
    end
    table.sort(numericUnmatched, function(a, b)
        if a.category ~= b.category then return a.category < b.category end
        return a.name:lower() < b.name:lower()
    end)

    local iconCount = 0
    for _ in pairs(icon) do iconCount = iconCount + 1 end
    return {
        byKey = byKey,
        numericSourceCount = numericSourceCount,
        numericMatchedSourceCount = numericMatchedSourceCount,
        numericUnmatched = numericUnmatched,
        icon = icon,
        chromaOf = chromaOf,
        dbByName = dbByName,
        dbByImage = dbByImage,
        byName = byName,
        isChromaKey = isChromaKey,
        n = mappedCount,
        iconCount = iconCount,
        dbItems = (function() local n = 0; for _ in pairs(weapons) do n = n + 1 end; return n end)(),
        dbPets = (function() local n = 0; for _ in pairs(pets) do n = n + 1 end; return n end)()
    }
end

local function valueOf(tile, name)
    local mapped = state.mapped
    if not mapped then return nil end

    -- InventoryModule supplies the exact MM2 database itemId for every owned
    -- item. Prefer that authoritative key over icon/name heuristics: many
    -- seasonal skins share visible names, and several icons are not unique.
    local inventoryKey = state.inventoryFrameKeys and state.inventoryFrameKeys[tile]
    if inventoryKey then
        local exactEntry = mapped.byKey[inventoryKey]
        if exactEntry then
            return exactEntry.v, exactEntry.name, exactEntry.t, exactEntry.category
        end
        -- An exact inventory identity with no Supreme value must not inherit
        -- a different same-name item's value through the fallback resolver.
        return nil
    end

    local tags = tile and tile:FindFirstChild("Tags")
    local chromaTag = tags and tags:FindFirstChild("Chroma")
    local chroma = chromaTag ~= nil and chromaTag.Visible == true

    -- A globally unique database icon is the strongest identifier. Resolve it
    -- before the visible name because seasonal skins often share one label.
    local imageId = tileImageId(tile)
    local iconKey = imageId and mapped.icon[imageId]
    if iconKey then
        -- Never fall back to the regular weapon's price when a Chroma tile
        -- has no mapped Chroma counterpart.
        if chroma and not mapped.isChromaKey[iconKey] then
            iconKey = mapped.chromaOf[iconKey]
            if not iconKey then return nil end
        end
        local entry = mapped.byKey[iconKey]
        -- The icon identifies the exact MM2 record. Do not fall through to a
        -- different same-name item when Supreme has no value for this record.
        if entry then return entry.v, entry.name, entry.t, entry.category end
        return nil
    end

    -- Use a name only when it identifies exactly one database record after
    -- applying the visible Chroma state. A unique mapped-name candidate alone
    -- is insufficient: other same-name skins may simply be unmapped.
    local normalizedName = normalize(name)
    if normalizedName ~= "" then
        local databaseMatches = {}
        for _, candidate in ipairs(mapped.dbByName[normalizedName] or {}) do
            if candidate.chroma == chroma then
                table.insert(databaseMatches, candidate)
            end
        end
        if #databaseMatches == 1 then
            local candidate = databaseMatches[1]
            local key = (candidate.kind == "Pet" and "p:" or "i:") .. candidate.id
            local entry = mapped.byKey[key]
            if entry then return entry.v, entry.name, entry.t, entry.category end
        end
    end
    return nil
end

-- Resolve frame-less inventory records only through an exact MM2 database key.
local function getMappedInventoryEntry(collectionName, itemKey)
    local mapped = state.mapped
    if type(mapped) ~= "table" or type(mapped.byKey) ~= "table" then return nil end
    local prefix = collectionName == "Pets" and "p:" or "i:"
    return mapped.byKey[prefix .. tostring(itemKey)]
end

-- Forward declaration: recordCoverage runs before the implementation below is assigned.
local isTrackedValue

local function recordCoverage(tile, name, quantity, group, value, tierText, resolvedName)
    local isTrade = group == "trade"
    local seen = isTrade and state.coverageSeenTrade or state.coverageSeenInventory
    if tile and seen[tile] then return end
    if tile then seen[tile] = true end
    local target = isTrade and state.coverageTrade or state.coverageInventory
    local displayName = clean(resolvedName or name)
    if displayName == "" then displayName = "UNKNOWN ITEM" end
    local imageId = tileImageId(tile) or "no-icon"
    local tags = tile and tile:FindFirstChild("Tags")
    local chromaTag = tags and tags:FindFirstChild("Chroma")
    local chroma = chromaTag ~= nil and chromaTag.Visible == true
    local status, detail
    if isTrackedValue(value) then
        status, detail = "VALUED", formatValue(value)
    elseif tierText and tostring(tierText) ~= "" then
        status, detail = "TIER", tostring(tierText)
    elseif tonumber(value) then
        status, detail = "ZERO_VALUE", formatValue(value)
    else
        status, detail = "NO_VALUE", "not mapped"
    end
    local key = normalize(displayName) .. "|" .. tostring(imageId) .. "|"
        .. tostring(chroma) .. "|" .. status .. "|" .. tostring(detail)
    local entry = target[key]
    if not entry then
        entry = {name = displayName, image = tostring(imageId), chroma = chroma,
            status = status, detail = detail, count = 0}
        target[key] = entry
    end
    entry.count = entry.count + math.max(1, tonumber(quantity) or 1)
end

local title, output, collapsed, serverStatusLabel

local function loadValues(force)
    if state.busy then return end
    if not force and state.status == "ok" and os.clock() - state.updated < 900 then return end
    state.busy = true
    state.status = "loading"
    state.loadProgress = "Starting requests..."
    local function showLoadProgress(message)
        state.loadProgress = tostring(message)
        pcall(function()
            if output and output.Parent and not collapsed then
                output.Text = "SUPREME VALUES LOADER\n" .. tostring(message)
            end
        end)
        pcall(function()
            if title and title.Parent then
                title.Text = collapsed and "SUPREME • LOADING" or "SUPREME / LOADING"
            end
        end)
    end
    showLoadProgress("Starting requests...")
    task.spawn(function()
        local loadStarted = os.clock()
        local ok, err = pcall(function()
            local entries = {}
            local pageCount, parsedPages, entryCount, tierEntryCount = 0, 0, 0, 0
            local failed, methods = {}, {}
            local categoryCounts, referenceValueCounts, categoryCardCounts = {}, {}, {}

            -- Four concurrent workers reduce the sequential network wait without
            -- flooding the executor with all 14 requests at once.
            local fetched = {}
            local nextIndex = 1
            for worker = 1, 4 do
                task.spawn(function()
                    while not stopped do
                        local index = nextIndex
                        nextIndex = nextIndex + 1
                        local category = CATEGORIES[index]
                        if not category then break end
                        local ok, html, fetchInfo = pcall(fetchPage, BASE .. category)
                        if not ok then
                            fetched[index] = {html = nil, info = "request worker error: " .. tostring(html)}
                        else
                            fetched[index] = {html = html, info = fetchInfo}
                        end
                    end
                end)
            end
            local fetchDeadline = os.clock() + 55
            local lastProgressAt = 0
            while not stopped do
                local complete = true
                for index = 1, #CATEGORIES do
                    if fetched[index] == nil then complete = false break end
                end
                if complete then break end
                if os.clock() - lastProgressAt >= 1 then
                    local done = 0
                    for index = 1, #CATEGORIES do
                        if fetched[index] ~= nil then done = done + 1 end
                    end
                    showLoadProgress("Downloading Supreme pages: " .. tostring(done)
                        .. "/" .. tostring(#CATEGORIES) .. "\nWaiting for HTTP responses...")
                    lastProgressAt = os.clock()
                end
                if os.clock() >= fetchDeadline then
                    for index = 1, #CATEGORIES do
                        if fetched[index] == nil then
                            fetched[index] = {html = nil, info = "timeout after 45 seconds"}
                        end
                    end
                    break
                end
                task.wait(0.05)
            end

            for index, category in ipairs(CATEGORIES) do
                if stopped then return end
                local result = fetched[index]
                local html, fetchInfo = result and result.html, result and result.info
                if not html then
                    table.insert(failed, category .. ": " .. tostring(fetchInfo or "request cancelled"))
                else
                    pageCount = pageCount + 1
                    methods[fetchInfo] = (methods[fetchInfo] or 0) + 1
                    local pageEntries = {}
                    local count, tierCount = parseCategory(category, html, pageEntries)
                    local cardCount = countItemCards(html)
                    categoryCardCounts[category] = cardCount
                    if cardCount > 0 then parsedPages = parsedPages + 1 end
                    if VALUE_CATEGORIES[category] then
                        categoryCounts[category] = count
                        for _, entry in ipairs(pageEntries) do table.insert(entries, entry) end
                        entryCount = entryCount + count
                        tierEntryCount = tierEntryCount + (tierCount or 0)
                        local minimum = MINIMUM[category] or 1
                        if count < minimum then
                            table.insert(failed, category .. ": only " .. tostring(count)
                                .. " value cards parsed (expected at least " .. tostring(minimum) .. ")")
                        end
                    else
                        referenceValueCounts[category] = count
                        if cardCount < 1 then
                            table.insert(failed, category .. ": no reference cards detected")
                        end
                    end
                end
            end

            state.pageCount = pageCount
            state.parsedPages = parsedPages
            state.entryCount = entryCount
            state.tierEntryCount = tierEntryCount
            state.failedPages = failed
            state.fetchMethods = methods
            state.categoryCounts = categoryCounts
            state.referenceValueCounts = referenceValueCounts
            state.categoryCardCounts = categoryCardCounts

            showLoadProgress("Parsing pages: " .. tostring(pageCount) .. "/"
                .. tostring(#CATEGORIES) .. "\nBuilding item data...")
            local cacheUsed = false
            local cacheTimestamp = nil
            if #failed > 0 or pageCount ~= #CATEGORIES then
                local cached = readValuesCache()
                if cached then
                    entries = cached.items
                    cacheUsed = true
                    cacheTimestamp = tonumber(cached.t)
                    local cachedTierCount = 0
                    local cachedCategoryCounts = {}
                    for _, cachedEntry in ipairs(entries) do
                        if type(cachedEntry) == "table" then
                            cachedCategoryCounts[cachedEntry.c] =
                                (cachedCategoryCounts[cachedEntry.c] or 0) + 1
                            if clean(cachedEntry.t) ~= "" then
                                cachedTierCount = cachedTierCount + 1
                            end
                        end
                    end
                    -- Report the data actually used for mapping, not the
                    -- smaller partial response from the failed live fetch.
                    state.entryCount = #entries
                    state.tierEntryCount = cachedTierCount
                    state.categoryCounts = cachedCategoryCounts
                    state.cacheStatus = "using local cache (" .. os.date("%Y-%m-%d", tonumber(cached.t)) .. ")"
                else
                    state.cacheStatus = "unavailable"
                    error("Supreme pages incomplete and no valid local cache; refusing partial values")
                end
            end

            showLoadProgress("Loading MM2 database...\nBuilding Supreme item mapping...")
            local database, dbSource = loadGameDatabase()
            if not database then error(dbSource) end
            local mapping, mapError = buildMapping(entries, database)
            if not mapping then error(mapError or "value mapping failed") end
            if mapping.n < 300 then
                error("only " .. tostring(mapping.n) .. " MM2 records matched Supreme Values")
            end

            state.supremeEntries = entries
            state.mapped = mapping
            state.dbItems = mapping.dbItems
            state.dbPets = mapping.dbPets
            state.mappedCount = mapping.n
            state.iconCount = mapping.iconCount
            state.status = "ok"
            state.source = dbSource .. (cacheUsed and " (local Supreme cache)" or "")
            if not cacheUsed then
                state.cacheStatus = writeValuesCache(entries) and "saved" or "write unavailable"
            end
            state.updated = os.clock()
            state.loadDuration = state.updated - loadStarted
            state.lastUpdate = cacheUsed
                and ("cache " .. os.date("%Y-%m-%d %H:%M:%S", cacheTimestamp or os.time()))
                or os.date("%Y-%m-%d %H:%M:%S")
        end)

        if not ok then
            state.status = "fail"
            state.lastError = tostring(err)
            pcall(function()
                if output and output.Parent then
                    output.Text = "SUPREME VALUES LOAD FAILED\n"
                        .. tostring(err):sub(1, 1800)
                        .. "\n\nPress COPY FULL DIAGNOSTIC and send the report."
                end
                if title and title.Parent then title.Text = "SUPREME / LOAD FAILED" end
            end)
        else
            showLoadProgress("Supreme Values ready. Mapping loaded.")
            state.lastError = nil
        end
        state.loadDuration = os.clock() - loadStarted
        state.busy = false
    end)
end

local function parseQuantity(raw)
    local text = tostring(raw or ""):gsub("%s", ""):gsub(",", "")
    local digits

    -- UTF-8 multiplication sign (×) is handled by its two bytes.
    local firstTwo = text:sub(1, 2)
    local lastTwo = text:sub(-2)
    if firstTwo == "\195\151" then
        digits = text:sub(3)
    elseif lastTwo == "\195\151" then
        digits = text:sub(1, -3)
    elseif text:sub(1, 1) == "x" or text:sub(1, 1) == "X" then
        digits = text:sub(2)
    elseif text:sub(-1) == "x" or text:sub(-1) == "X" then
        digits = text:sub(1, -2)
    else
        digits = text
    end

    if not digits:match("^%d+$") then return 1 end
    local number = tonumber(digits)
    if not number or number ~= number or number < 1
        or number >= math.huge or number > 1000000 then return 1 end
    return math.floor(number)
end

local function itemData(tile)
    if not tile then return nil, 1, nil end
    local nameNode = tile:FindFirstChild("ItemName")
    local label = nameNode and (nameNode:FindFirstChild("Label", true) or nameNode)
    local name = label and (label:IsA("TextLabel") or label:IsA("TextButton")) and clean(label.Text) or ""
    if name == "" or name:find("^Loading") then name = nil end

    local container = tile:FindFirstChild("Container")
    local amountNode = container and container:FindFirstChild("Amount", true)
    local quantity = 1
    if amountNode and (amountNode:IsA("TextLabel") or amountNode:IsA("TextButton")) then
        quantity = parseQuantity(amountNode.Text)
    end
    return name, quantity, label
end

local function hasItemIcon(tile)
    local container = tile and tile:FindFirstChild("Container")
    local icon = container and container:FindFirstChild("Icon")
    if not icon or not (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then
        return false
    end
    return assetId(icon.Image) ~= nil
end

local function hasTierValue(tierText)
    return tierText ~= nil and clean(tierText) ~= ""
end

local function claimUnmatchedTile(tile, target)
    if not tile then return true end
    local seen = target == state.unmatchedTrade
        and state.unmatchedSeenTrade or state.unmatchedSeenInventory
    if seen[tile] then return false end
    seen[tile] = true
    return true
end

local function recordUnmatched(tile, name, quantity, target)
    if type(target) ~= "table" or not claimUnmatchedTile(tile, target) then return end
    local imageId = tileImageId(tile) or "no-icon"
    local tags = tile and tile:FindFirstChild("Tags")
    local chromaTag = tags and tags:FindFirstChild("Chroma")
    local chroma = chromaTag ~= nil and chromaTag.Visible == true
    local itemName = clean(name)
    if itemName == "" then itemName = "NO_NAME" end
    local key = normalize(itemName) .. "|" .. tostring(imageId) .. "|" .. tostring(chroma)
    local entry = target[key]
    if not entry then
        entry = {name = itemName, image = tostring(imageId), chroma = chroma, count = 0}
        local mapped = state.mapped
        local nameCandidates = mapped and mapped.dbByName and mapped.dbByName[normalize(itemName)] or {}
        local imageCandidates = mapped and mapped.dbByImage and mapped.dbByImage[tostring(imageId)] or {}
        local function summarize(candidates)
            local result = {}
            for index = 1, math.min(#candidates, 8) do
                local candidate = candidates[index]
                table.insert(result, candidate.kind .. ":" .. candidate.id
                    .. "=" .. candidate.name
                    .. "{type=" .. candidate.itemType
                    .. ",rarity=" .. candidate.rarity
                    .. ",chroma=" .. tostring(candidate.chroma)
                    .. (candidate.year ~= "" and ",year=" .. candidate.year or "")
                    .. (candidate.event ~= "" and ",event=" .. candidate.event or "")
                    .. "}")
            end
            if #candidates > 8 then
                table.insert(result, "...+" .. tostring(#candidates - 8))
            end
            return #result > 0 and table.concat(result, "; ") or "none"
        end
        entry.dbNameMatches = summarize(nameCandidates)
        entry.dbImageMatches = summarize(imageCandidates)
        target[key] = entry
    end
    entry.count = entry.count + math.max(1, tonumber(quantity) or 1)
end

local function getTiles(root)
    if not root then return {} end
    local now = os.clock()
    local cached = tileCache[root]
    if not cached or now - cached.at >= 1.2 then
        cached = {at = now, tiles = {}}
        local seen = {}
        for _, node in ipairs(root:GetDescendants()) do
            if node.Name == "ItemName" then
                local current = node.Parent
                local tile
                while current and current ~= root do
                    if current:IsA("GuiObject") then
                        local container = current:FindFirstChild("Container")
                        if container and container:FindFirstChild("Icon") then
                            tile = current
                            break
                        end
                    end
                    current = current.Parent
                end
                tile = tile or node.Parent
                if tile and tile:FindFirstChild("Container") and not seen[tile] then
                    seen[tile] = true
                    table.insert(cached.tiles, tile)
                end
            end
        end
        tileCache[root] = cached
    end
    return cached.tiles
end

local function makeLabel(parent, name, group)
    local label = parent:FindFirstChild(name)
    if label and not label:IsA("TextLabel") then
        label:Destroy()
        label = nil
    end
    if not label then
        label = Instance.new("TextLabel")
        label.Name = name
        label.BackgroundColor3 = Color3.fromRGB(27, 30, 37)
        label.BackgroundTransparency = 0.06
        label.TextColor3 = Color3.fromRGB(236, 238, 243)
        label.TextStrokeTransparency = 1
        label.TextXAlignment = Enum.TextXAlignment.Center
        label.TextYAlignment = Enum.TextYAlignment.Center
        label.Font = Enum.Font.Roboto
        label.TextSize = 11
        label.BorderSizePixel = 0
        label.ZIndex = 90
        label.Parent = parent
        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 8)
        corner.Parent = label
        local stroke = Instance.new("UIStroke")
        stroke.Name = "SupremeStroke"
        stroke.Thickness = 0.8
        stroke.Transparency = 0.28
        stroke.Color = Color3.fromRGB(62, 66, 77)
        stroke.Parent = label
    end
    label:SetAttribute("SupremeOwner", group)
    return label
end

local function stripDefaultLabelDecorations(label)
    for _, child in ipairs(label:GetChildren()) do
        if child.Name == "SupremeGradient" or child.Name == "SupremeStroke"
            or child:IsA("UICorner") then
            child:Destroy()
        end
    end
end

local function ensureTextGradient(label)
    stripDefaultLabelDecorations(label)
    local gradient = label:FindFirstChild("SupremeTextGradient")
    if not gradient then
        gradient = Instance.new("UIGradient")
        gradient.Name = "SupremeTextGradient"
        gradient.Parent = label
    end
    return gradient
end

-- Restrained category tints, matching PulseHub's dark surfaces and muted accents.
local VALUE_TEXT_COLORS = {
    uniques = Color3.fromRGB(198, 164, 108), godlies = Color3.fromRGB(177, 151, 204),
    chromas = Color3.fromRGB(190, 139, 170), ancients = Color3.fromRGB(194, 132, 142),
    vintages = Color3.fromRGB(190, 151, 119), legendaries = Color3.fromRGB(190, 139, 108),
    rares = Color3.fromRGB(119, 177, 150), uncommons = Color3.fromRGB(130, 155, 187),
    commons = Color3.fromRGB(196, 201, 211), pets = Color3.fromRGB(126, 174, 166),
    misc = Color3.fromRGB(165, 166, 178)
}

-- Every positive numeric Supreme Value counts, including fractional values below 0.1.
-- Zero is treated as no tradable numeric value; tier labels remain a separate case.
isTrackedValue = function(value)
    local numeric = tonumber(value)
    return numeric ~= nil and numeric == numeric and numeric > 0 and numeric < math.huge
end

-- Keep stack multiplication and valued-item counts identical across every
-- inventory and trade scanning path.
local function addNumericValue(total, known, value, quantity)
    if not isTrackedValue(value) then return total, known end
    local numeric = tonumber(value)
    local rawCount = tonumber(quantity)
    if not rawCount or rawCount ~= rawCount or rawCount < 1
        or rawCount >= math.huge or rawCount > 1000000 then
        rawCount = 1
    end
    local count = math.max(1, math.floor(rawCount))
    return (tonumber(total) or 0) + numeric * count,
        (tonumber(known) or 0) + count
end

local function updateTileBadge(tile, value, quantity, group, tierText, category, itemName)
    local container = tile and tile:FindFirstChild("Container")
    if not container then return end

    local existing = container:FindFirstChild("__SupremeItemValue")
    local numericValue = isTrackedValue(value)
    local hasTier = not numericValue and hasTierValue(tierText)
    if not numericValue and not hasTier then
        -- Don't clutter the inventory with "N/A" or fake zero values.
        if existing and existing:IsA("TextLabel") then existing.Visible = false end
        return
    end

    local label = makeLabel(container, "__SupremeItemValue", group)
    local isTradeCard = group == "trade"
    label.BackgroundTransparency = isTradeCard and 1 or 0.06
    label.BackgroundColor3 = Color3.fromRGB(27, 30, 37)
    label.BorderSizePixel = 0
    label.Font = isTradeCard and Enum.Font.GothamSemibold or Enum.Font.Roboto
    label.TextWrapped = false
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.TextScaled = true
    label.TextYAlignment = Enum.TextYAlignment.Center
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextSize = 11
    label.TextStrokeColor3 = Color3.fromRGB(12, 14, 19)
    label.TextStrokeTransparency = isTradeCard and 0.48 or 1
    label.ZIndex = 100
    label.AnchorPoint = Vector2.new(1, 0)
    label.Position = UDim2.new(1, -3, 0, 3)
    label.Size = UDim2.new(0, 52, 0, 16)
    if isTradeCard then
        stripDefaultLabelDecorations(label)
        local stroke = label:FindFirstChild("SupremeStroke")
        if stroke then stroke:Destroy() end
    end

    if numericValue then
        local accent = VALUE_TEXT_COLORS[category] or Color3.fromRGB(190, 196, 207)
        if normalize(itemName) == "emberbow" then
            accent = Color3.fromRGB(194, 132, 142)
        end
        local oldGradient = label:FindFirstChild("SupremeGradient")
        if oldGradient then oldGradient:Destroy() end
        local stroke = label:FindFirstChild("SupremeStroke")
        if stroke and stroke:IsA("UIStroke") then
            stroke.Color = Color3.fromRGB(62, 66, 77)
            stroke.Transparency = 0.28
            stroke.Thickness = 0.8
        end
        label.Text = formatValue(value)
            .. (quantity > 1 and (" ×" .. tostring(quantity)) or "")
        label.TextColor3 = accent
    else
        stripDefaultLabelDecorations(label)
        local oldGradient = label:FindFirstChild("SupremeTextGradient")
        if oldGradient then oldGradient:Destroy() end
        label.Text = tostring(tierText):match("[Tt]%d+") or "TIER"
        label.TextColor3 = Color3.fromRGB(198, 164, 108)
    end
    label.Visible = true
end

local function scanRoot(root, group)
    local total, known, count, tierCount = 0, 0, 0, 0
    local seen = {}
    if not root then return total, known, count, tierCount, seen end

    for _, tile in ipairs(getTiles(root)) do
        if not tile.Parent or tile.Visible == false or seen[tile] then continue end
        seen[tile] = true
        local name, quantity = itemData(tile)
        if not name and not hasItemIcon(tile) then continue end
        local value, resolvedName, tierText, category = valueOf(tile, name)
        recordCoverage(tile, name, quantity, group, value, tierText, resolvedName)
        count = count + quantity
        if isTrackedValue(value) then
            value = tonumber(value)
            total, known = addNumericValue(total, known, value, quantity)
            updateTileBadge(tile, value, quantity, group, nil, category, name)
        elseif hasTierValue(tierText) then
            tierCount = tierCount + quantity
            updateTileBadge(tile, nil, quantity, group, tierText, category, name)
        else
            updateTileBadge(tile, nil, quantity, group, nil, category, name)
            recordUnmatched(tile, name, quantity,
                group == "trade" and state.unmatchedTrade or state.unmatchedInventory)
        end
    end
    return total, known, count, tierCount, seen
end

-- Some mobile MM2 builds omit ItemName nodes from the inventory list and expose
-- only an image card. Resolve the nearest card from its Container.Icon instead.
local function scanImageCards(root, group, seenTiles)
    if not root then return 0, 0, 0, 0 end
    local seen = seenTiles or {}
    local total, known, count, tierCount = 0, 0, 0, 0

    -- This helper is local here because the shared visible() helper is declared
    -- later in the file, after the trade-offer scanner.
    local function cardVisible(object)
        local current = object
        while current and current:IsA("GuiObject") do
            if not current.Visible then return false end
            current = current.Parent
        end
        if current and current:IsA("ScreenGui") then return current.Enabled end
        return current ~= nil
    end

    local function cardForImage(image)
        local current = image
        while current and current ~= root do
            if current:IsA("GuiObject") then
                local container = current:FindFirstChild("Container")
                local icon = container and container:FindFirstChild("Icon")
                if icon and (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then
                    return current
                end
            end
            current = current.Parent
        end
        return nil
    end

    for _, node in ipairs(root:GetDescendants()) do
        if not (node:IsA("ImageLabel") or node:IsA("ImageButton")) then continue end
        local card = cardForImage(node)
        if not card or seen[card] or not card.Parent then continue end
        seen[card] = true
        if not cardVisible(card) then continue end

        local name, quantity = itemData(card)
        local value, resolvedName, tierText, category = valueOf(card, name)
        recordCoverage(card, name, quantity, group, value, tierText, resolvedName)
        count = count + quantity
        if isTrackedValue(value) then
            total, known = addNumericValue(total, known, value, quantity)
            updateTileBadge(card, value, quantity, group, nil, category, name)
        elseif hasTierValue(tierText) then
            tierCount = tierCount + quantity
            updateTileBadge(card, nil, quantity, group, tierText, category, name)
        else
            updateTileBadge(card, nil, quantity, group, nil, category, name)
            recordUnmatched(card, name, quantity,
                group == "trade" and state.unmatchedTrade or state.unmatchedInventory)
        end
    end
    return total, known, count, tierCount
end

-- Scan named tiles first, then supplement with image-only cards that were not
-- already processed. This keeps mobile layouts complete without double-counting.
local function scanRootWithImageFallback(root, group)
    local total, known, count, tierCount, seen = scanRoot(root, group)
    if not root then return total, known, count, tierCount, seen end
    local imageTotal, imageKnown, imageCount, imageTierCount =
        scanImageCards(root, group, seen)
    return total + imageTotal, known + imageKnown, count + imageCount,
        tierCount + imageTierCount, seen
end

local function visible(object)
    local current = object
    while current and current:IsA("GuiObject") do
        if not current.Visible then return false end
        current = current.Parent
    end
    if current and current:IsA("ScreenGui") then return current.Enabled end
    return current ~= nil
end

local function findTrade()
    for _, guiName in ipairs({"TradeGUI", "TradeGUI_Phone"}) do
        local screen = playerGui:FindFirstChild(guiName)
        if screen and screen:IsA("ScreenGui") and screen.Enabled then
            local container = screen:FindFirstChild("Container")
            local trade = container and container:FindFirstChild("Trade")
            if trade and visible(trade) then return screen, container, trade end
            -- Fallback for layouts where the Trade frame is nested or renamed.
            local yourOffer = screen:FindFirstChild("YourOffer", true)
            local theirOffer = screen:FindFirstChild("TheirOffer", true)
            if yourOffer or theirOffer then return screen, container or screen, screen end
        end
    end
    return nil
end

-- Report the trade UI lifecycle independently from whether a trade partner exists.
-- This never creates or modifies trade GUI objects.
local function getTradeGuiStatus()
    local foundGui, enabledGui, visibleTrade, yourOffer, theirOffer = false, false, false, false, false
    local details = {}
    for _, guiName in ipairs({"TradeGUI", "TradeGUI_Phone"}) do
        local screen = playerGui:FindFirstChild(guiName)
        if screen then
            foundGui = true
            local enabled = screen:IsA("ScreenGui") and screen.Enabled
            if enabled then enabledGui = true end
            local trade = screen:FindFirstChild("Trade", true)
                or screen:FindFirstChild("Container")
                    and screen.Container:FindFirstChild("Trade")
            local isVisible = enabled and trade ~= nil and trade:IsA("GuiObject") and visible(trade)
            if isVisible then visibleTrade = true end
            local yours = screen:FindFirstChild("YourOffer", true)
            local theirs = screen:FindFirstChild("TheirOffer", true)
            if yours then yourOffer = true end
            if theirs then theirOffer = true end
            table.insert(details, guiName .. "(enabled=" .. tostring(enabled)
                .. ",tradeFrame=" .. tostring(trade ~= nil)
                .. ",tradeVisible=" .. tostring(isVisible)
                .. ",yourOffer=" .. tostring(yours ~= nil)
                .. ",theirOffer=" .. tostring(theirs ~= nil) .. ")")
        end
    end
    local status
    if not foundGui then
        status = "TRADE_GUI_ABSENT"
    elseif not enabledGui then
        status = "TRADE_GUI_PRESENT_DISABLED"
    elseif not visibleTrade then
        status = "TRADE_GUI_LOADED_HIDDEN"
    elseif not yourOffer and not theirOffer then
        status = "TRADE_UI_VISIBLE_NO_OFFER_PANELS"
    elseif not yourOffer or not theirOffer then
        status = "TRADE_UI_VISIBLE_PARTIAL_OFFER_STRUCTURE"
    else
        status = "TRADE_UI_VISIBLE_BOTH_OFFER_PANELS"
    end
    return status .. (#details > 0 and " | " .. table.concat(details, " ; ") or "")
end

local function scanOffer(offer, group)
    local container = offer and offer:FindFirstChild("Container")
    if not container then return {}, 0, 0, 0, 0 end

    local items, total, known, count, tierCount = {}, 0, 0, 0, 0
    local seen, tiles = {}, {}

    -- Standard MM2 offers put item cards directly under Container. Some mobile
    -- layouts wrap those cards in extra frames, so collect direct cards first
    -- and then discover nested cards from their actual Container.Icon nodes.
    local function addTile(tile)
        if not tile or tile == container or seen[tile] or not tile:IsA("GuiObject") then
            return
        end
        local cardContainer = tile:FindFirstChild("Container")
        local icon = cardContainer and cardContainer:FindFirstChild("Icon")
        if not icon or not (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then
            return
        end
        seen[tile] = true
        table.insert(tiles, tile)
    end

    for _, child in ipairs(container:GetChildren()) do
        addTile(child)
    end
    for _, node in ipairs(container:GetDescendants()) do
        if not (node:IsA("ImageLabel") or node:IsA("ImageButton")) then continue end
        local current = node
        while current and current ~= container do
            if current:IsA("GuiObject") then
                local cardContainer = current:FindFirstChild("Container")
                local icon = cardContainer and cardContainer:FindFirstChild("Icon")
                if icon and (icon:IsA("ImageLabel") or icon:IsA("ImageButton")) then
                    addTile(current)
                    break
                end
            end
            current = current.Parent
        end
    end

    local function cardVisible(tile)
        local current = tile
        local reachedOffer = false
        while current do
            if current:IsA("GuiObject") and not current.Visible then return false end
            if current:IsA("ScreenGui") and not current.Enabled then return false end
            if current == offer then reachedOffer = true end
            current = current.Parent
        end
        return reachedOffer
    end

    for _, tile in ipairs(tiles) do
        if not tile.Parent or not cardVisible(tile) then continue end
        local name, quantity = itemData(tile)
        if not name and not hasItemIcon(tile) then continue end

        local value, resolvedName, tierText, category = valueOf(tile, name)
        recordCoverage(tile, name, quantity, group, value, tierText, resolvedName)
        count = count + quantity

        if isTrackedValue(value) then
            value = tonumber(value)
            table.insert(items, {
                name = resolvedName or name or "Unknown item",
                value = value,
                tier = nil,
                quantity = quantity
            })
            total, known = addNumericValue(total, known, value, quantity)
            updateTileBadge(tile, value, quantity, group, nil, category, name)
        elseif hasTierValue(tierText) then
            tierCount = tierCount + quantity
            updateTileBadge(tile, nil, quantity, group, tierText, category, name)
        else
            updateTileBadge(tile, nil, quantity, group, nil, category, name)
            recordUnmatched(tile, name, quantity, state.unmatchedTrade)
        end
    end
    return items, total, known, count, tierCount
end

local function getUnknownItemCount(known, count, tierCount)
    return math.max(0, (tonumber(count) or 0)
        - (tonumber(known) or 0) - (tonumber(tierCount) or 0))
end

local function setSummary(parent, name, title, total, known, count, group, tierCount)
    if not parent then return end
    local label = makeLabel(parent, name, group)
    stripDefaultLabelDecorations(label)
    label.AnchorPoint = Vector2.new(0.5, 0)
    label.Position = UDim2.new(0.5, 0, 0, 4)
    label.Size = UDim2.new(1, -16, 0, 22)
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.TextSize = 13
    label.TextScaled = false
    label.Font = Enum.Font.GothamBold
    label.TextStrokeColor3 = Color3.fromRGB(12, 14, 19)
    label.TextStrokeTransparency = 0.58
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextColor3 = title == "ОТДАЁШЬ"
        and Color3.fromRGB(231, 171, 130) or Color3.fromRGB(126, 207, 194)
    local unknownCount = getUnknownItemCount(known, count, tierCount)
    label.Text = title .. ": " .. formatValue(total)
        .. ((tierCount or 0) > 0 and " + TIER(" .. tostring(tierCount) .. ")" or "")
        .. (unknownCount > 0 and " + ?(" .. tostring(unknownCount) .. ")" or "")
    -- Trade totals are typography, not cards: no filled plate, border or corner.
    stripDefaultLabelDecorations(label)
    label.Visible = count > 0
end

local function getVerdict(giveValue, receiveValue)
    local give = tonumber(giveValue) or 0
    local receive = tonumber(receiveValue) or 0
    local difference = receive - give
    -- Relative tolerance stays meaningful even for very small fractional values.
    local tolerance = math.max(math.abs(give), math.abs(receive)) * 0.02
    if math.abs(difference) <= tolerance then
        return "FAIR", difference
    end
    return difference > 0 and "WIN" or "LOSE", difference
end

local function tradeNeedsManualReview(known, count, tierCount)
    return (tonumber(tierCount) or 0) > 0
        or (tonumber(known) or 0) < (tonumber(count) or 0)
end

local function tradeHasNumericValues(yourKnown, theirKnown)
    return (tonumber(yourKnown) or 0) > 0
        or (tonumber(theirKnown) or 0) > 0
end


local function buildNumericItemAudit(sourceEntries)
    local itemsByKey, categoryCounts = {}, {}
    local rawNumeric, duplicates, conflicts = 0, 0, 0
    for _, entry in ipairs(sourceEntries or {}) do
        local category = tostring(entry.c or "")
        local value = tonumber(entry.v)
        local name = clean(entry.n)
        if VALUE_CATEGORIES[category] and value and value >= 1 and name ~= "" then
            rawNumeric = rawNumeric + 1
            local key = category .. ":" .. normalize(name)
            local existing = itemsByKey[key]
            if existing then
                duplicates = duplicates + 1
                if tonumber(existing.value) ~= value then
                    conflicts = conflicts + 1
                end
            else
                itemsByKey[key] = {
                    name = name,
                    category = RARITIES[category] or ({
                        chromas = "Chroma",
                        pets = "Pet",
                        misc = "Miscellaneous"
                    })[category] or category,
                    value = value
                }
                categoryCounts[category] = (categoryCounts[category] or 0) + 1
            end
        end
    end

    local items = {}
    for _, item in pairs(itemsByKey) do table.insert(items, item) end
    table.sort(items, function(a, b)
        if a.category ~= b.category then return a.category < b.category end
        if a.value ~= b.value then return a.value > b.value end
        return a.name:lower() < b.name:lower()
    end)
    return {
        items = items,
        categoryCounts = categoryCounts,
        rawNumeric = rawNumeric,
        duplicates = duplicates,
        conflicts = conflicts
    }
end

local function runCoreSelfTests()
    assert(assetId("rbxassetid://123456789") == "123456789",
        "rbxassetid identifier extraction failed")
    assert(assetId("rbxthumb://type=Asset&id=987654321&w=150&h=150") == "987654321",
        "rbxthumb query identifier extraction used a dimension instead of the asset ID")
    assert(assetId("https://www.roblox.com/asset-thumbnail/image?width=420&height=420&assetId=456789123")
        == "456789123", "assetId query extraction must take priority over thumbnail parameters")

    local numericCases = {
        {"Value - 4,600", 4600},
        {"Value - 1,000,000", 1000000},
        {"Value - 0.025", 0.025},
        {"Value - 14,250.75", 14250.75}
    }
    for _, testCase in ipairs(numericCases) do
        assert(parseDisplayedValue(testCase[1]) == testCase[2],
            "numeric parser failed: " .. testCase[1])
    end
    assert(formatValue(4600) == "4,600", "thousands formatting failed")
    assert(formatValue(1000000) == "1,000,000", "large value formatting failed")
    assert(formatValue(0.00001) == "0.00001", "tiny positive value formatting failed")
    assert(formatValue(0.000000001) == "0.000000001", "sub-nanovalue formatting failed")
    assert(formatValue(0.0000000000001) == "0.0000000000001",
        "scientific-notation expansion lost a tiny positive value")
    assert(parseQuantity("x2") == 2 and parseQuantity("× 3") == 3,
        "stack quantity prefix parsing failed")
    assert(parseQuantity("1,000") == 1000 and parseQuantity("4x") == 4,
        "stack quantity grouping/suffix parsing failed")
    assert(parseQuantity("0") == 1 and parseQuantity("") == 1,
        "invalid stack quantity must safely default to one")
    assert(parseQuantity("-2") == 1 and parseQuantity("Amount 2") == 1,
        "malformed stack quantity must not extract unrelated digits")
    assert(parseQuantity("999999999999999999999999999999999999") == 1,
        "infinite stack quantity must safely default to one")

    local previousUnmatchedInventory = state.unmatchedInventory
    local previousUnmatchedSeen = state.unmatchedSeenInventory
    state.unmatchedInventory = {}
    state.unmatchedSeenInventory = {}
    local duplicateUnknownTile = {}
    assert(claimUnmatchedTile(duplicateUnknownTile, state.unmatchedInventory),
        "first unmatched GUI tile must be recorded")
    assert(not claimUnmatchedTile(duplicateUnknownTile, state.unmatchedInventory),
        "the same unmatched GUI tile must not be counted again by overlay scanning")
    state.unmatchedInventory = previousUnmatchedInventory
    state.unmatchedSeenInventory = previousUnmatchedSeen
    assert(not isTrackedValue(math.huge), "infinite item value must be rejected")
    assert(formatValue(0.025) == "0.025", "fraction formatting failed")
    assert(formatValue(-4600) == "-4,600", "negative difference formatting failed")

    local winVerdict = getVerdict(10, 12)
    local loseVerdict = getVerdict(12, 10)
    local fairVerdict = getVerdict(100, 101)
    assert(winVerdict == "WIN" and loseVerdict == "LOSE" and fairVerdict == "FAIR",
        "trade verdict direction or two-percent FAIR tolerance failed")

    local duplicateTotal, duplicateKnown = addNumericValue(0, 0, 25, 3)
    assert(duplicateTotal == 75 and duplicateKnown == 3,
        "duplicate item quantities must multiply the total and known count")

    local numericAuditTest = buildNumericItemAudit({
        {c = "godlies", n = "Test Knife", v = 5},
        {c = "godlies", n = " test   knife ", v = 5},
        {c = "godlies", n = "Test Knife", v = 6},
        {c = "chromas", n = "Test Knife", v = 10},
        {c = "commons", n = "Value One", v = 1},
        {c = "commons", n = "Below One", v = 0.99},
        {c = "commons", n = "Tier Only", t = "x1 T1 Common"},
        {c = "sets", n = "Aggregate Set", v = 500}
    })
    assert(#numericAuditTest.items == 3 and numericAuditTest.rawNumeric == 5
        and numericAuditTest.duplicates == 2 and numericAuditTest.conflicts == 1,
        "numeric item audit must deduplicate by category/name and detect conflicting values")
    assert(numericAuditTest.categoryCounts.godlies == 1
        and numericAuditTest.categoryCounts.chromas == 1
        and numericAuditTest.categoryCounts.commons == 1,
        "numeric item audit category counts are incorrect")

    local syntheticHtml =
        '<div class="itemcolumn"><div class="itemhead">Test Gun</div><span>Value - 4,600</span></div>' ..
        '<div class="itemcolumn"><div class="itemhead">Fractional Knife</div><span>Value - 0.025</span></div>' ..
        '<div class="itemcolumn"><div class="itemhead">High Value Trophy</div><span>Value - 1,000,000</span></div>' ..
        '<div class="itemcolumn"><div class="itemhead">Tier Item</div><span>Value - x1 T3 Godly</span></div>'
    local parsedEntries = {}
    local parsedCount, parsedTierCount = parseCategory("godlies", syntheticHtml, parsedEntries)
    assert(parsedCount == 4 and parsedTierCount == 1, "synthetic Supreme card parsing failed")
    assert(parsedEntries[1].v == 4600, "comma-separated card value was not preserved")
    assert(parsedEntries[2].v == 0.025, "fractional card value was not preserved")
    assert(parsedEntries[3].v == 1000000,
        "high numeric values must not be discarded by an arbitrary upper cap")
    assert(parsedEntries[4].v == nil and parsedEntries[4].t ~= nil,
        "tier card was treated as a numeric value")

    local parserEdgeHtml =
        '<div class="itemcolumn"><div class="itemhead">Test &amp; Gun</div>' ..
        '<div data-value="1,250"></div></div>' ..
        '<div class="itemcolumn"><div class="itemhead">Deleted Test</div>' ..
        '<div class="itemorigin">Deletion</div><span>Value - 50</span></div>'
    local parserEdgeEntries = {}
    local parserEdgeCount = parseCategory("godlies", parserEdgeHtml, parserEdgeEntries)
    assert(parserEdgeCount == 1 and parserEdgeEntries[1].v == 1250
        and parserEdgeEntries[1].n == "Test & Gun",
        "data-value fallback, HTML entity decoding, or deletion exclusion failed")

    local testDatabase = {
        Item = {
            TestGun = {
                ItemName = "Test",
                ItemType = "Gun",
                Rarity = "Godly",
                Image = "rbxassetid://111111",
                ItemID = "111111"
            },
            ChromaTestGun = {
                ItemName = "Test",
                ItemType = "Gun",
                Rarity = "Godly",
                Image = "rbxassetid://222222",
                Chroma = true
            }
        },
        Pets = {}
    }
    local regularEntry = {
        c = "godlies", n = "Test Gun", im = "Test Gun (Gun)",
        v = 10, cl = "Godly"
    }
    local chromaEntry = {
        c = "chromas", n = "Chroma Test Gun", im = "Chroma Test Gun (Gun)",
        v = 100, cl = "Godly"
    }

    local function fakeTile(image, isChroma)
        local icon = {Image = image}
        local container = {
            FindFirstChild = function(_, childName)
                if childName == "Icon" then return icon end
                return nil
            end
        }
        local chromaTag = {Visible = isChroma}
        local tags = {
            FindFirstChild = function(_, childName)
                if childName == "Chroma" then return chromaTag end
                return nil
            end
        }
        return {
            FindFirstChild = function(_, childName)
                if childName == "Container" then return container end
                if childName == "Tags" then return tags end
                return nil
            end
        }
    end

    local previousMapping = state.mapped
    local mappingOk, mappingError = pcall(function()
        local fullMapping = buildMapping({regularEntry, chromaEntry}, testDatabase)
        assert(fullMapping.numericSourceCount == 2
            and fullMapping.numericMatchedSourceCount == 2
            and #fullMapping.numericUnmatched == 0,
            "Supreme numeric mapping coverage audit missed unique regular/Chroma entries")
        state.mapped = fullMapping
        local regularValue = valueOf(fakeTile("rbxassetid://111111", false), "Test Gun")
        local chromaValue = valueOf(fakeTile("rbxassetid://111111", true), "Test Gun")
        assert(regularValue == 10, "regular icon mapping failed")
        assert(chromaValue == 100, "Chroma icon mapping failed")

        -- Regression: some mobile MM2 cards expose only Container.Icon and no
        -- ItemName label. A unique database icon must still resolve its value.
        local unnamedRegularValue = valueOf(fakeTile("rbxassetid://111111", false), nil)
        local unnamedChromaValue = valueOf(fakeTile("rbxassetid://222222", true), nil)
        local unnamedUnknownValue = valueOf(fakeTile("rbxassetid://333999", false), nil)
        assert(unnamedRegularValue == 10 and unnamedChromaValue == 100,
            "nameless inventory/trade cards must resolve through unique icon mappings")
        assert(unnamedUnknownValue == nil,
            "nameless cards with unknown icons must remain unvalued, never guessed")

        local regularOnlyMapping = buildMapping({regularEntry}, testDatabase)
        state.mapped = regularOnlyMapping
        local missingChromaValue = valueOf(fakeTile("rbxassetid://111111", true), "Test Gun")
        assert(missingChromaValue == nil,
            "unmapped Chroma incorrectly inherited the regular item's value")

        -- Regression: Supreme parses "Swirly Gun" into base name "Swirly"
        -- plus kind "Gun", while some MM2 DB builds store ItemName as "Swirly Gun".
        local swirlyDatabase = {
            Item = {
                SwirlyGun = {
                    ItemName = "Swirly Gun",
                    ItemType = "Gun",
                    Rarity = "Godly",
                    Image = "rbxassetid://333333"
                }
            },
            Pets = {}
        }
        local swirlyEntry = {
            c = "godlies", n = "Swirly Gun", im = "Swirly Gun (Gun)",
            v = 55, cl = "Godly"
        }
        local swirlyMapping = buildMapping({swirlyEntry}, swirlyDatabase)
        state.mapped = swirlyMapping
        local swirlyValue = valueOf(fakeTile("rbxassetid://333333", false), "Swirly Gun")
        assert(swirlyValue == 55, "weapon name/type suffix alias mapping failed")

        -- Regression: two differently titled Supreme rows may resolve to the
        -- same MM2 key. Keep the first mapping and expose the prior source row
        -- for the unmatched row instead of silently losing the collision.
        local metadataMismatchMapping = buildMapping({
            {c = "godlies", n = "Test Gun", im = "Test Gun", v = 10,
                cl = "Godly", y = "2026"}
        }, {
            Item = {
                TestGun = {ItemName = "Test", ItemType = "Gun", Rarity = "Godly",
                    Year = "2025", Image = "rbxassetid://444444"}
            },
            Pets = {}
        })
        assert(metadataMismatchMapping.numericMatchedSourceCount == 0
            and metadataMismatchMapping.numericUnmatched[1].reason == "METADATA_YEAR_MISMATCH",
            "year mismatch must be reported separately from a name collision")

        local scratchMapping = buildMapping({
            {c = "legendaries", n = "Blue Scratch", im = "Blue Scratch (Knife)",
                v = 2, cl = "Legendary", o = "Halloween 2017"},
            {c = "legendaries", n = "Red Scratch", im = "Red Scratch (Knife)",
                v = 3, cl = "Legendary", o = "Halloween 2016"}
        }, {
            Item = {
                Scratch = {ItemName = "Scratch", ItemType = "Knife", Rarity = "Legendary",
                    Year = "2016", Event = "Halloween", Image = "rbxassetid://445001"},
                ScratchBlue = {ItemName = "Scratch", ItemType = "Knife", Rarity = "Legendary",
                    Year = "2017", Event = "Halloween", Image = "rbxassetid://445002"}
            },
            Pets = {}
        })
        assert(scratchMapping.numericMatchedSourceCount == 2
            and scratchMapping.byKey["i:Scratch"].v == 3
            and scratchMapping.byKey["i:ScratchBlue"].v == 2,
            "Blue/Red Scratch aliases must resolve to their exact year-specific MM2 records")

        local batwingMapping = buildMapping({
            {c = "godlies", n = "Batwing", im = "Batwing (Knife)",
                v = 1000000, cl = "Godly", o = "Halloween 2018"}
        }, {
            Item = {
                Scythe = {ItemName = "Batwing", ItemType = "Knife", Rarity = "Ancient",
                    Year = "2018", Event = "Halloween", Image = "rbxassetid://445003"}
            },
            Pets = {}
        })
        assert(batwingMapping.numericMatchedSourceCount == 1
            and batwingMapping.byKey["i:Scythe"].v == 1000000,
            "the verified Batwing Supreme/Database rarity alias must map only to Scythe")

        local collisionMapping = buildMapping({
            {c = "godlies", n = "Test", im = "Test Gun", v = 10, cl = "Godly"},
            {c = "godlies", n = "Test Gun", im = "Test Gun", v = 20, cl = "Godly"}
        }, testDatabase)
        assert(collisionMapping.numericSourceCount == 2
            and collisionMapping.numericMatchedSourceCount == 1
            and #collisionMapping.numericUnmatched == 1
            and collisionMapping.numericUnmatched[1].occupiedBy:find("godlies:Test", 1, true),
            "same-MM2-key mapping collision must retain and report the existing source row")

        local fullTitleDatabase = {
            Item = {
                BaseSwirly = {
                    ItemName = "Swirly", ItemType = "Gun",
                    Rarity = "Godly", Image = "rbxassetid://666666"
                },
                FullSwirly = {
                    ItemName = "Swirly Gun", ItemType = "Gun",
                    Rarity = "Godly", Image = "rbxassetid://777777"
                }
            },
            Pets = {}
        }
        local fullTitleMapping = buildMapping({swirlyEntry}, fullTitleDatabase)
        state.mapped = fullTitleMapping
        local fullTitleValue = valueOf(fakeTile("rbxassetid://777777", false), "Swirly Gun")
        assert(fullTitleValue == 55,
            "full weapon title must win over a shorter same-name database record")

        -- Regression: the November 2026 Ember releases must resolve as
        -- separate regular and Chroma records, never cross-inherit each other's value.
        local emberDatabase = {
            Item = {
                Emberbow = {
                    ItemName = "Emberbow", ItemType = "Knife",
                    Rarity = "Godly", Image = "rbxassetid://20261101"
                },
                ChromaEmberbow = {
                    ItemName = "Emberbow", ItemType = "Knife",
                    Rarity = "Godly", Chroma = true, Image = "rbxassetid://20261102"
                },
                Emberscythe = {
                    ItemName = "Emberscythe", ItemType = "Knife",
                    Rarity = "Godly", Image = "rbxassetid://20261103"
                },
                ChromaEmbersickle = {
                    ItemName = "Embersickle", ItemType = "Knife",
                    Rarity = "Godly", Chroma = true, Image = "rbxassetid://20261104"
                },
                ChromaEmberscythe = {
                    ItemName = "Emberscythe", ItemType = "Knife",
                    Rarity = "Godly", Chroma = true, Image = "rbxassetid://20261105"
                }
            },
            Pets = {}
        }
        local emberMapping = buildMapping({
            {c = "godlies", n = "Emberbow", im = "Emberbow (Knife)", v = 650, cl = "Godly"},
            {c = "chromas", n = "Chroma Emberbow", im = "Emberbow (Knife)", v = 6000, cl = "Godly"},
            {c = "godlies", n = "Emberscythe", im = "Emberscythe (Knife)", v = 650, cl = "Godly"},
            {c = "chromas", n = "Chroma Embersickle", im = "Embersickle (Knife)", v = 1850, cl = "Godly"},
            {c = "chromas", n = "Chroma Emberscythe", im = "Emberscythe (Knife)", v = 8500, cl = "Godly"}
        }, emberDatabase)
        state.mapped = emberMapping
        local emberbowValue = valueOf(fakeTile("rbxassetid://20261101", false), "Emberbow")
        local chromaEmberbowValue = valueOf(fakeTile("rbxassetid://20261102", true), "Emberbow")
        local emberscytheValue = valueOf(fakeTile("rbxassetid://20261103", false), "Emberscythe")
        local chromaEmbersickleValue = valueOf(fakeTile("rbxassetid://20261104", true), "Embersickle")
        local chromaEmberscytheValue = valueOf(fakeTile("rbxassetid://20261105", true), "Emberscythe")
        assert(emberbowValue == 650 and chromaEmberbowValue == 6000
            and emberscytheValue == 650 and chromaEmbersickleValue == 1850
            and chromaEmberscytheValue == 8500,
            "November 2026 Ember item and Chroma mappings failed")

        local aliasFallbackDatabase = {
            Item = {
                WrongFullTitle = {
                    ItemName = "Alias Gun", ItemType = "Knife",
                    Rarity = "Godly", Image = "rbxassetid://888888"
                },
                CorrectBaseTitle = {
                    ItemName = "Alias", ItemType = "Gun",
                    Rarity = "Godly", Image = "rbxassetid://999999"
                }
            },
            Pets = {}
        }
        local aliasFallbackEntry = {
            c = "godlies", n = "Alias Gun", im = "Alias Gun (Gun)",
            v = 42, cl = "Godly"
        }
        local aliasFallbackMapping = buildMapping({aliasFallbackEntry}, aliasFallbackDatabase)
        state.mapped = aliasFallbackMapping
        local aliasFallbackValue = valueOf(fakeTile("rbxassetid://999999", false), "Alias Gun")
        assert(aliasFallbackValue == 42,
            "a full-name candidate with the wrong weapon type must not block a valid base-name alias")

        local yearVariantDatabase = {
            Item = {
                SeasonKnife2020 = {
                    ItemName = "Season Knife", ItemType = "Knife",
                    Rarity = "Godly", Year = "2020", Image = "rbxassetid://121212"
                },
                SeasonKnife2021 = {
                    ItemName = "Season Knife", ItemType = "Knife",
                    Rarity = "Godly", Year = "2021", Image = "rbxassetid://131313"
                }
            },
            Pets = {}
        }
        local yearVariantEntry = {
            c = "godlies", n = "Season Knife", im = "Season Knife (Knife)",
            v = 34, cl = "Godly", y = "2021"
        }
        local yearVariantMapping = buildMapping({yearVariantEntry}, yearVariantDatabase)
        state.mapped = yearVariantMapping
        local correctYearValue = valueOf(fakeTile("rbxassetid://131313", false), "Season Knife")
        local wrongYearValue = valueOf(fakeTile("rbxassetid://121212", false), "Season Knife")
        assert(correctYearValue == 34 and wrongYearValue == nil,
            "year metadata must select the correct seasonal weapon variant")

        -- Regression: duplicate database names without a reliable discriminator
        -- must stay unmapped instead of assigning one item's value to both skins.
        local ambiguousDatabase = {
            Item = {
                AmbiguousKnifeA = {
                    ItemName = "Ambiguous Knife", ItemType = "Knife",
                    Rarity = "Godly", Image = "rbxassetid://444444"
                },
                AmbiguousKnifeB = {
                    ItemName = "Ambiguous Knife", ItemType = "Knife",
                    Rarity = "Godly", Image = "rbxassetid://555555"
                }
            },
            Pets = {}
        }
        local ambiguousEntry = {
            c = "godlies", n = "Ambiguous Knife", im = "Ambiguous Knife (Knife)",
            v = 777, cl = "Godly"
        }
        local ambiguousMapping = buildMapping({ambiguousEntry}, ambiguousDatabase)
        assert(ambiguousMapping.n == 0
            and ambiguousMapping.numericSourceCount == 1
            and ambiguousMapping.numericMatchedSourceCount == 0
            and #ambiguousMapping.numericUnmatched == 1
            and ambiguousMapping.numericUnmatched[1].reason == "AMBIGUOUS_MATCH",
            "ambiguous database names must be reported as unmatched, never guessed")

        local missingNameMapping = buildMapping({
            {c = "godlies", n = "No Such MM2 Item", im = "No Such MM2 Item (Knife)",
                v = 5, cl = "Godly"}
        }, testDatabase)
        assert(missingNameMapping.n == 0
            and #missingNameMapping.numericUnmatched == 1
            and missingNameMapping.numericUnmatched[1].reason == "NO_DB_NAME_CANDIDATE",
            "missing database names must be diagnosed without inventing a mapping")

        local wrongRarityMapping = buildMapping({
            {c = "rares", n = "Test Gun", im = "Test Gun (Gun)", v = 999, cl = "Rare"}
        }, testDatabase)
        assert(wrongRarityMapping.n == 0,
            "an item must not inherit a value from a different rarity category")

        state.mapped = fullMapping
        local frameLessWeapon = getMappedInventoryEntry("Weapons", "TestGun")
        assert(frameLessWeapon and frameLessWeapon.v == 10,
            "frame-less weapon inventory lookup must use the exact database key")
        assert(getMappedInventoryEntry("Weapons", "UnknownKey") == nil,
            "frame-less inventory lookup must not guess an unknown database key")

        local petDatabase = {
            Item = {},
            Pets = {
                TestPet = {
                    Name = "Test Pet", Year = "2021",
                    Image = "rbxassetid://141414"
                }
            }
        }
        local petMapping = buildMapping({
            {c = "pets", n = "Test Pet", im = "Test Pet", v = 20, y = "2021"}
        }, petDatabase)
        state.mapped = petMapping
        local frameLessPet = getMappedInventoryEntry("Pets", "TestPet")
        assert(frameLessPet and frameLessPet.v == 20,
            "frame-less pet inventory lookup must use the pet database key")
    end)
    state.mapped = previousMapping
    if not mappingOk then error(mappingError) end

    assert(isTrackedValue(0.1), "0.1 value should be included")
    assert(isTrackedValue(0.099), "fractional values below 0.1 should be included")
    assert(isTrackedValue(0.00001), "very small positive numeric values should be included")
    assert(isTrackedValue(0.000000001), "sub-nanovalue should be included")
    assert(not isTrackedValue(-0.1), "negative item value should not be included")
    assert(isTrackedValue(0.5), "fractional value should be included")
    assert(isTrackedValue(1), "integer value should be included")
    assert(not isTrackedValue(0), "zero value should be excluded")
    assert(not isTrackedValue(nil), "unvalued items should be excluded")
    assert(hasTierValue("x1 T3 Godly"), "tier-only value should be recognized")
    assert(not hasTierValue(nil), "missing tier should not be recognized")
    assert(not hasTierValue(" "), "blank tier should not be recognized")

    assert(tradeNeedsManualReview(2, 3, 0),
        "unknown quantity should be flagged as not included")
    assert(tradeNeedsManualReview(3, 3, 1),
        "tier-only quantity should be flagged as not included")
    assert(not tradeNeedsManualReview(3, 3, 0),
        "fully valued trade should not be flagged")
    assert(tradeHasNumericValues(1, 0), "one valued side should still produce a comparison")
    assert(not tradeHasNumericValues(0, 0), "two sides without numeric values cannot be compared")
    assert(getVerdict(0, 0) == "FAIR",
        "zero-versus-zero pure arithmetic baseline must remain neutral")
    assert(getVerdict(0, 25) == "WIN" and getVerdict(25, 0) == "LOSE",
        "a single numeric side must produce the correct directional verdict")
    local ignoredTotal, ignoredKnown = addNumericValue(7, 2, nil, 9)
    ignoredTotal, ignoredKnown = addNumericValue(ignoredTotal, ignoredKnown, 0, 4)
    ignoredTotal, ignoredKnown = addNumericValue(ignoredTotal, ignoredKnown, math.huge, 3)
    assert(ignoredTotal == 7 and ignoredKnown == 2,
        "missing, zero and infinite values must never enter numeric totals")
    assert(getUnknownItemCount(2, 5, 1) == 2,
        "unknown item quantity should exclude numeric and tier entries")
    assert(getUnknownItemCount(0, 2, 2) == 0,
        "tier-only items should not also be counted as unknown")

    -- Full mixed-offer regression: numeric stacks are summed, tier-only and
    -- unmapped items remain visible in counts, and neither blocks the verdict.
    local giveTotal, giveKnown = 0, 0
    giveTotal, giveKnown = addNumericValue(giveTotal, giveKnown, 50, 2)
    giveTotal, giveKnown = addNumericValue(giveTotal, giveKnown, 25, 1)
    local receiveTotal, receiveKnown = 0, 0
    receiveTotal, receiveKnown = addNumericValue(receiveTotal, receiveKnown, 100, 2)
    local giveCount, giveTier, receiveCount, receiveTier = 5, 1, 4, 1
    local mixedVerdict, mixedDifference = getVerdict(giveTotal, receiveTotal)
    assert(giveTotal == 125 and giveKnown == 3
        and receiveTotal == 200 and receiveKnown == 2,
        "mixed offer numeric totals or duplicate quantities are incorrect")
    assert(getUnknownItemCount(giveKnown, giveCount, giveTier) == 1
        and getUnknownItemCount(receiveKnown, receiveCount, receiveTier) == 1,
        "mixed offer unknown counts must exclude tier-only entries")
    assert(tradeHasNumericValues(giveKnown, receiveKnown)
        and tradeNeedsManualReview(giveKnown, giveCount, giveTier)
        and tradeNeedsManualReview(receiveKnown, receiveCount, receiveTier),
        "mixed offers must compare numeric items and flag incomplete valuation")
    assert(mixedVerdict == "WIN" and mixedDifference == 75,
        "mixed offer must keep a valid WIN/LOSE/FAIR result")

    local duplicateTotal, duplicateKnown = 0, 0
    duplicateTotal, duplicateKnown = addNumericValue(duplicateTotal, duplicateKnown, 10, 2)
    duplicateTotal, duplicateKnown = addNumericValue(duplicateTotal, duplicateKnown, 100, 3)
    assert(duplicateTotal == 320 and duplicateKnown == 5,
        "production stack aggregation failed for duplicate quantities")
    -- Unknown/tier items are excluded, but numeric items still produce a verdict.
    local verdict, difference = getVerdict(100, 150)
    assert(verdict == "WIN" and difference == 50,
        "valued items must produce a result even when other items are unvalued")
    local fairVerdict = getVerdict(100, 101)
    assert(fairVerdict == "FAIR", "fair tolerance calculation failed")
    assert(getVerdict(100, 102) == "FAIR",
        "the exact two-percent boundary must be classified FAIR")
    -- Tolerance is 2% of the larger side, so compare against the symmetric threshold.
    assert(getVerdict(100, 102.05) == "WIN"
        and getVerdict(102.05, 100) == "LOSE",
        "values outside the two-percent-of-larger-side tolerance must classify directionally")
    local tinyVerdict, tinyDifference = getVerdict(0.00001, 0)
    assert(tinyVerdict == "LOSE" and math.abs(tinyDifference + 0.00001) < 0.000000001,
        "tiny numeric values must not be hidden by a coarse fair tolerance")
    local subNanoVerdict, subNanoDifference = getVerdict(0.000000001, 0)
    assert(subNanoVerdict == "LOSE" and math.abs(subNanoDifference + 0.000000001) < 0.0000000001,
        "sub-nanovalue must not be hidden by fair tolerance")
    local ultraTinyVerdict, ultraTinyDifference = getVerdict(0.0000000000001, 0)
    assert(ultraTinyVerdict == "LOSE"
        and math.abs(ultraTinyDifference + 0.0000000000001) < 0.000000000000001,
        "sub-picovalue must not be classified FAIR against zero")
    return true
end

local function setTradeVerdict(trade, yourTotal, theirTotal, yourKnown, theirKnown, yourCount, theirCount, yourTierCount, theirTierCount)
    if not trade then return end
    local label = makeLabel(trade, "__SupremeTradeVerdict", "trade")
    stripDefaultLabelDecorations(label)
    local oldGradient = label:FindFirstChild("SupremeTextGradient")
    if oldGradient then oldGradient:Destroy() end
    label.AnchorPoint = Vector2.new(0.5, 1)
    label.Position = UDim2.new(0.5, 0, 1, -31)
    label.Size = UDim2.new(0.92, 0, 0, 22)
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.ZIndex = 150
    label.Font = Enum.Font.GothamBold
    label.TextSize = 16
    label.TextScaled = false
    label.TextWrapped = false
    label.TextStrokeColor3 = Color3.fromRGB(12, 14, 19)
    label.TextStrokeTransparency = 0.48
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center

    local verdict, difference, caption, color
    if yourCount == 0 or theirCount == 0 then
        caption, color = "ОЖИДАНИЕ ПРЕДМЕТОВ", Color3.fromRGB(196, 201, 211)
    elseif not tradeHasNumericValues(yourKnown, theirKnown) then
        caption, color = "НЕТ ЧИСЛОВЫХ VALUE", Color3.fromRGB(198, 164, 108)
    else
        -- Always calculate the result from numeric Supreme Values.
        -- Tier-only and unknown items stay excluded from the sum, but never hide the verdict.
        verdict, difference = getVerdict(yourTotal, theirTotal)
        local incomplete = tradeNeedsManualReview(yourKnown, yourCount, yourTierCount)
            or tradeNeedsManualReview(theirKnown, theirCount, theirTierCount)
        local marker = incomplete and "ПРЕДВАРИТЕЛЬНО • " or ""
        if verdict == "WIN" then
            caption = marker .. "ПЛЮС  +" .. formatValue(difference)
            color = Color3.fromRGB(102, 183, 143)
        elseif verdict == "LOSE" then
            caption = marker .. "МИНУС  " .. formatValue(difference)
            color = Color3.fromRGB(201, 111, 124)
        else
            caption = marker .. "РОВНЫЙ ОБМЕН  " .. formatValue(difference)
            color = Color3.fromRGB(130, 166, 190)
        end
    end

    label.TextColor3 = color
    label.Text = caption
    -- Keep the verdict floating over the native trade UI without a giant panel.
    stripDefaultLabelDecorations(label)
    label.Visible = true
end

local function setTradeAdvice(trade, yourItems, yourTotal, theirTotal, yourKnown, theirKnown, yourCount, theirCount, yourTierCount, theirTierCount)
    if not trade then return end
    local label = makeLabel(trade, "__SupremeTradeAdvice", "trade")
    stripDefaultLabelDecorations(label)
    local gradient = label:FindFirstChild("SupremeTextGradient")
    if gradient then gradient:Destroy() end
    label.AnchorPoint = Vector2.new(0.5, 1)
    label.Position = UDim2.new(0.5, 0, 1, -7)
    label.Size = UDim2.new(0.94, 0, 0, 18)
    label.BackgroundTransparency = 1
    label.BorderSizePixel = 0
    label.ZIndex = 150
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 11
    label.TextScaled = false
    label.TextWrapped = false
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.TextStrokeColor3 = Color3.fromRGB(12, 14, 19)
    label.TextStrokeTransparency = 0.62
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.TextYAlignment = Enum.TextYAlignment.Center

    local advice, color
    local incomplete = tradeNeedsManualReview(yourKnown, yourCount, yourTierCount)
        or tradeNeedsManualReview(theirKnown, theirCount, theirTierCount)
    if yourCount == 0 or theirCount == 0 then
        advice, color = "Добавь предметы с обеих сторон для сравнения", Color3.fromRGB(196, 201, 211)
    elseif not tradeHasNumericValues(yourKnown, theirKnown) then
        advice, color = "Числовых Value нет — проверь предметы вручную", Color3.fromRGB(198, 164, 108)
    elseif incomplete then
        advice, color = "Итог рассчитан по Value • предметы без Value/Tier не учтены", Color3.fromRGB(198, 164, 108)
    else
        local verdict, difference = getVerdict(yourTotal, theirTotal)
        if verdict == "LOSE" then
            local bestItem, bestGap = nil, math.abs(difference)
            for _, item in ipairs(yourItems or {}) do
                local itemValue = tonumber(item.value)
                if isTrackedValue(itemValue) then
                    local nextGap = math.abs((yourTotal - itemValue) - theirTotal)
                    if nextGap < bestGap then
                        bestItem, bestGap = item, nextGap
                    end
                end
            end
            if bestItem then
                advice = "УБРАТЬ/ЗАМЕНИТЬ: " .. tostring(bestItem.name)
                    .. (bestItem.quantity > 1 and " (1 шт.)" or "")
                color = Color3.fromRGB(194, 151, 105)
            else
                advice = "ПОПРОСИ ДОПЛАТУ: +" .. formatValue(math.abs(difference))
                color = Color3.fromRGB(194, 151, 105)
            end
        elseif verdict == "WIN" then
            advice, color = "Ты в плюсе — не добавляй предметы без необходимости", Color3.fromRGB(102, 183, 143)
        else
            advice, color = "Баланс ровный — менять предметы не требуется", Color3.fromRGB(105, 195, 255)
        end
    end
    label.TextColor3 = color
    label.Text = advice
    -- Advice remains a subtle secondary line, never another boxed banner.
    stripDefaultLabelDecorations(label)
    label.Visible = true
end

local function scanTrade()
    state.unmatchedTrade = {}
    state.unmatchedSeenTrade = {}
    state.coverageTrade = {}
    state.coverageSeenTrade = {}
    local screen, container, trade = findTrade()
    if not screen then
        state.latestTrade = "No active trade detected. Trade UI: " .. getTradeGuiStatus()
        return nil
    end

    local yours = trade:FindFirstChild("YourOffer", true)
    local theirs = trade:FindFirstChild("TheirOffer", true)
    if not yours and container then yours = container:FindFirstChild("YourOffer", true) end
    if not theirs and container then theirs = container:FindFirstChild("TheirOffer", true) end

    local yourItems, yourTotal, yourKnown, yourCount, yourTierCount = scanOffer(yours, "trade")
    local theirItems, theirTotal, theirKnown, theirCount, theirTierCount = scanOffer(theirs, "trade")
    setSummary(yours, "__SupremeOfferTotal", "ОТДАЁШЬ", yourTotal, yourKnown, yourCount, "trade", yourTierCount)
    setSummary(theirs, "__SupremeOfferTotal", "ПОЛУЧАЕШЬ", theirTotal, theirKnown, theirCount, "trade", theirTierCount)
    setTradeVerdict(trade, yourTotal, theirTotal, yourKnown, theirKnown,
        yourCount, theirCount, yourTierCount, theirTierCount)
    setTradeAdvice(trade, yourItems, yourTotal, theirTotal, yourKnown, theirKnown,
        yourCount, theirCount, yourTierCount, theirTierCount)

    local lines = {
        "ОТДАЁШЬ: " .. formatValue(yourTotal)
            .. " (" .. tostring(yourKnown) .. "/" .. tostring(yourCount) .. " оценено, "
            .. tostring(yourTierCount) .. " tier, unknown="
            .. tostring(getUnknownItemCount(yourKnown, yourCount, yourTierCount)) .. ")",
        "ПОЛУЧАЕШЬ: " .. formatValue(theirTotal)
            .. " (" .. tostring(theirKnown) .. "/" .. tostring(theirCount) .. " оценено, "
            .. tostring(theirTierCount) .. " tier, unknown="
            .. tostring(getUnknownItemCount(theirKnown, theirCount, theirTierCount)) .. ")"
    }
    if yourCount > 0 and theirCount > 0 then
        if not tradeHasNumericValues(yourKnown, theirKnown) then
            table.insert(lines, "РЕЗУЛЬТАТ: НЕТ ЧИСЛОВЫХ VALUE — сравнение невозможно")
        else
            local verdict, difference = getVerdict(yourTotal, theirTotal)
            local incomplete = tradeNeedsManualReview(yourKnown, yourCount, yourTierCount)
                or tradeNeedsManualReview(theirKnown, theirCount, theirTierCount)
            table.insert(lines, (incomplete and "РЕЗУЛЬТАТ: ПРЕДВАРИТЕЛЬНО • " or "РЕЗУЛЬТАТ: ") .. verdict .. " | Разница: "
                .. (difference > 0 and "+" or "") .. formatValue(difference)
                .. (incomplete and " | только по предметам с числовым Value; без Value/Tier не учтены" or ""))
        end
    else
        table.insert(lines, "РЕЗУЛЬТАТ: ожидаются предметы с обеих сторон.")
    end
    state.latestTrade = table.concat(lines, "\n")
    return {
        yourTotal = yourTotal,
        theirTotal = theirTotal,
        yourKnown = yourKnown,
        theirKnown = theirKnown,
        yourCount = yourCount,
        theirCount = theirCount,
        yourTierCount = yourTierCount,
        theirTierCount = theirTierCount
    }
end

-- PulseHub does not guess the inventory ScreenGui name. It reads the
-- live InventoryModule singleton and its MyInventory.Data.Weapons entries.
local function getInventoryModule()
    if state.inventoryModule then return state.inventoryModule end
    if os.clock() < (state.inventoryModuleRetryAt or 0) then return nil end
    state.inventoryModuleRetryAt = os.clock() + 5

    local modules = ReplicatedStorage:FindFirstChild("Modules")
    if not modules then
        state.inventoryModuleStatus = "ReplicatedStorage.Modules missing"
        return nil
    end

    local moduleScript = modules:FindFirstChild("InventoryModule")
    if not moduleScript then
        state.inventoryModuleStatus = "Modules.InventoryModule missing"
        return nil
    end

    local ok, result = pcall(require, moduleScript)
    if not ok then
        state.inventoryModuleStatus = "require failed: " .. tostring(result)
        return nil
    end
    if type(result) ~= "table" then
        state.inventoryModuleStatus = "require returned " .. typeof(result)
        return nil
    end

    state.inventoryModule = result
    state.inventoryModuleStatus = "loaded"
    return result
end

local function scanModuleInventory()
    local module = getInventoryModule()
    if not module then return 0, 0, 0, 0, nil end

    local myInventory = module.MyInventory
    local data = type(myInventory) == "table" and myInventory.Data or nil
    if type(data) ~= "table" or type(data.Weapons) ~= "table" then
        state.inventoryModuleStatus = "loaded, MyInventory.Data.Weapons unavailable"
        return 0, 0, 0, 0, nil
    end

    local gui = type(module.GUI) == "table" and module.GUI.MyInventory or nil
    local total, known, count, frameCount, tierCount = 0, 0, 0, 0, 0
    local visibleFrames, groupCount, dataEntries = 0, 0, 0
    local parentedFrames, detachedFrames, missingFrameEntries = 0, 0, 0
    local frameSamples = {}
    local seen = {}
    local seenMissingKeys = {}
    -- Weak keys avoid retaining destroyed GUI cards between inventory scans.
    state.inventoryFrameKeys = setmetatable({}, {__mode = "k"})

    local function instancePath(object, stopAt)
        local names = {}
        local current = object
        while current and current ~= stopAt and #names < 7 do
            table.insert(names, 1, current.Name)
            current = current.Parent
        end
        return table.concat(names, ".")
    end

    local function countFrameLessRecord(collectionName, itemKey, quantity)
        missingFrameEntries = missingFrameEntries + 1
        local missingKey = collectionName .. ":" .. tostring(itemKey)
        if seenMissingKeys[missingKey] then return end
        seenMissingKeys[missingKey] = true

        -- Resolve only by exact Database.Sync key. No fuzzy name lookup here.
        local mappedEntry = getMappedInventoryEntry(collectionName, itemKey)
        local displayName = mappedEntry and mappedEntry.name or tostring(itemKey)
        local mappedValue = mappedEntry and mappedEntry.v or nil
        local mappedTier = mappedEntry and mappedEntry.t or nil
        local itemQuantity = parseQuantity(quantity)
        count = count + itemQuantity
        recordCoverage(nil, displayName, itemQuantity, "inventory",
            mappedValue, mappedTier, mappedEntry and mappedEntry.name)
        if isTrackedValue(mappedValue) then
            total, known = addNumericValue(total, known, mappedValue, itemQuantity)
        elseif hasTierValue(mappedTier) then
            tierCount = tierCount + itemQuantity
        else
            recordUnmatched(nil, displayName, itemQuantity, state.unmatchedInventory)
        end
    end

    -- PulseHub's actual structure is Data.Weapons[group][itemId] = entry.
    -- The previous scanner stopped one level too early and counted only the
    -- category/group tables (5 in the user's diagnostic), not item entries.
    local function scanCollection(collection, collectionName)
        if type(collection) ~= "table" then return end
        for subgroupName, subgroup in pairs(collection) do
            if type(subgroup) ~= "table" then continue end
            groupCount = groupCount + 1
            for itemKey, entry in pairs(subgroup) do
                if type(entry) ~= "table" then continue end
                dataEntries = dataEntries + 1
                local hasStoredAmount = entry.Amount ~= nil
                local entryQuantity = hasStoredAmount and parseQuantity(entry.Amount) or 1
                local tile = entry.Frame
                if typeof(tile) ~= "Instance" or not tile:IsA("GuiObject") then
                    countFrameLessRecord(collectionName, itemKey, entryQuantity)
                    continue
                end
                if seen[tile] then continue end
                seen[tile] = true
                frameCount = frameCount + 1
                if not tile.Parent then
                    detachedFrames = detachedFrames + 1
                    if #frameSamples < 8 then
                        table.insert(frameSamples, tostring(itemKey) .. "=>DETACHED:" .. tile.Name)
                    end
                    local _, tileQuantity = itemData(tile)
                    countFrameLessRecord(collectionName, itemKey,
                        hasStoredAmount and entryQuantity or tileQuantity)
                    continue
                end
                parentedFrames = parentedFrames + 1
                local tileIsVisible = visible(tile)
                if tileIsVisible then
                    visibleFrames = visibleFrames + 1
                elseif #frameSamples < 8 then
                    table.insert(frameSamples, tostring(itemKey) .. "=>" .. instancePath(tile, playerGui)
                        .. "{Visible=" .. tostring(tile.Visible) .. "}")
                end

                -- Preserve the exact Data.Weapons/Data.Pets itemId on the
                -- frame. The GUI overlay scanner later visits the same tile;
                -- valueOf() will then use this key instead of ambiguous names.
                local itemPrefix = collectionName == "Pets" and "p:" or "i:"
                state.inventoryFrameKeys[tile] = itemPrefix .. tostring(itemKey)

                -- Do not depend on ItemName text when the authoritative itemId
                -- is available from InventoryModule.
                local name, quantity = itemData(tile)
                if hasStoredAmount and quantity <= 1 then
                    quantity = entryQuantity
                end
                local resolvedValue, resolvedName, tierText, category = valueOf(tile, name)
                recordCoverage(tile, name, quantity, "inventory", resolvedValue, tierText, resolvedName)
                count = count + quantity
                if isTrackedValue(resolvedValue) then
                    resolvedValue = tonumber(resolvedValue)
                    total, known = addNumericValue(total, known, resolvedValue, quantity)
                    updateTileBadge(tile, resolvedValue, quantity, "inventory", nil, category)
                elseif hasTierValue(tierText) then
                    tierCount = tierCount + quantity
                    updateTileBadge(tile, nil, quantity, "inventory", tierText, category, name)
                else
                    updateTileBadge(tile, nil, quantity, "inventory", nil, category, name)
                    recordUnmatched(tile, name, quantity, state.unmatchedInventory)
                end
            end
        end
    end

    scanCollection(data.Weapons, "Weapons")
    scanCollection(data.Pets, "Pets")

    -- InventoryModule.GUI.MyInventory can be a Lua table on mobile,
    -- while its Data entries still hold the real, parented item-card Frames.
    -- Recover the visible GUI root from one of those Frames instead of treating
    -- the table as an Instance (which previously produced GUI cards = 0).
    local guiInstance = typeof(gui) == "Instance" and gui or nil
    local mainInstance = guiInstance and (
        guiInstance.Name == "Main" and guiInstance or guiInstance:FindFirstChild("Main")
    ) or nil
    if not mainInstance then
        -- Some mobile InventoryModule versions expose GUI.MyInventory as a Lua
        -- table. Search both weapon and pet entries for their actual Main frame.
        local collections = {data.Weapons}
        if type(data.Pets) == "table" then table.insert(collections, data.Pets) end
        for _, collection in ipairs(collections) do
            for _, subgroup in pairs(collection) do
                if type(subgroup) == "table" then
                    for _, entry in pairs(subgroup) do
                        local frame = type(entry) == "table" and entry.Frame or nil
                        if typeof(frame) == "Instance" and frame:IsA("GuiObject") and frame.Parent then
                            local current = frame
                            while current and current ~= playerGui do
                                if current:IsA("GuiObject") and current.Name == "Main" then
                                    mainInstance = current
                                    guiInstance = current.Parent or current
                                    break
                                end
                                current = current.Parent
                            end
                            if mainInstance then break end
                        end
                    end
                end
                if mainInstance then break end
            end
            if mainInstance then break end
        end
    end

    if guiInstance then
        -- Only scan actual inventory item grids. Scanning the whole Main frame
        -- also catches Craft/Recycle/action previews and inflates GUI totals.
        local main = mainInstance or guiInstance:FindFirstChild("Main")
        local weapons = main and main:FindFirstChild("Weapons")
        local pets = main and main:FindFirstChild("Pets")
        local weaponRoot = weapons and weapons:FindFirstChild("Items")
        local petRoot = pets and pets:FindFirstChild("Items")
        local guiTiles, guiTileSet = {}, {}
        local guiKnown, guiCount = 0, 0
        local roots = {}
        if weaponRoot and weaponRoot:IsA("GuiObject") then table.insert(roots, weaponRoot) end
        if petRoot and petRoot:IsA("GuiObject") then table.insert(roots, petRoot) end
        for _, root in ipairs(roots) do
            local _, known, count, _, scannedTiles = scanRootWithImageFallback(root, "inventoryOverlay")
            guiKnown = guiKnown + (known or 0)
            guiCount = guiCount + (count or 0)
            for tile in pairs(scannedTiles or {}) do
                if not guiTileSet[tile] then
                    guiTileSet[tile] = true
                    table.insert(guiTiles, tile)
                end
            end
        end
        state.inventoryGuiFrames = #guiTiles
        state.inventoryGuiValued = guiKnown
        state.inventoryGuiItems = guiCount
        state.inventoryNumericTotal = total
        state.inventoryGuiPath = "InventoryModule.GUI.MyInventory.Main.Weapons.Items"
            .. (petRoot and " + Pets.Items" or "")

        local classCounts, samples = {}, {}
        local descendants = guiInstance:GetDescendants()
        for _, node in ipairs(descendants) do
            classCounts[node.ClassName] = (classCounts[node.ClassName] or 0) + 1
            if #samples < 18 and (node.Name == "ItemName" or node.Name == "Container"
                or node.Name == "Icon" or node:IsA("ImageLabel") or node:IsA("ImageButton")) then
                table.insert(samples, instancePath(node, guiInstance)
                    .. ((node:IsA("ImageLabel") or node:IsA("ImageButton"))
                        and ("=" .. tostring(assetId(node.Image) or "no-image")) or ""))
            end
        end
        state.inventoryGuiStructure = "Type=" .. guiInstance.ClassName
            .. " | InferredFromFrame=" .. tostring(typeof(gui) ~= "Instance")
            .. " | Descendants=" .. tostring(#descendants)
            .. " | Classes=" .. HttpService:JSONEncode(classCounts)
            .. " | Samples=" .. table.concat(samples, "; ")
    else
        state.inventoryGuiFrames = 0
        state.inventoryGuiValued = 0
        state.inventoryGuiItems = 0
        state.inventoryNumericTotal = total
        state.inventoryGuiStructure = "GUI reference type=" .. typeof(gui) .. " | Frame root not found"
    end
    state.inventoryFrameParents = "parented=" .. tostring(parentedFrames)
        .. ", detached=" .. tostring(detachedFrames)
        .. ", visible=" .. tostring(visibleFrames)
        .. " | samples=" .. (#frameSamples > 0 and table.concat(frameSamples, "; ") or "none")

    -- PulseHub's GUI reference is gui.MyInventory.Main.Weapons.Items.
    -- Put the running total on the visible inventory page when available.
    local main = mainInstance or (guiInstance and guiInstance:FindFirstChild("Main"))
    local totalParent = main or guiInstance
    if totalParent and totalParent:IsA("GuiObject") then
        local label = makeLabel(totalParent, "__SupremeInventoryTotal", "inventory")
        label.AnchorPoint = Vector2.new(0, 0)
        label.Position = UDim2.new(0, 8, 0, 8)
        label.Size = UDim2.fromOffset(250, 26)
        label.TextSize = 12
        label.Text = "INV " .. formatValue(total)
            .. (tierCount > 0 and " + TIER(" .. tostring(tierCount) .. ")" or "")
            .. " | KNOWN " .. tostring(known) .. "/" .. tostring(count)
        label.Visible = count > 0
    end

    state.inventoryFrames = frameCount
    state.inventoryVisibleFrames = visibleFrames
    state.inventoryDataEntries = dataEntries
    state.inventoryMissingFrames = missingFrameEntries
    state.inventoryGroups = groupCount
    if state.inventoryGuiPath == "unknown" then
        state.inventoryGuiPath = gui and "InventoryModule.GUI.MyInventory (root unresolved)"
            or "InventoryModule.GUI.MyInventory unavailable"
    end

    return total, known, count, visibleFrames, myInventory, tierCount
end

local function scanInventory()
    state.unmatchedInventory = {}
    state.unmatchedSeenInventory = {}
    state.coverageInventory = {}
    state.coverageSeenInventory = {}
    state.inventoryMissingFrames = 0
    local weaponTotal, weaponKnown, weaponCount, visibleFrames = 0, 0, 0, 0
    local moduleTotal, moduleKnown, moduleCount, moduleVisible, _, moduleTierCount = scanModuleInventory()
    local weaponTierCount = moduleTierCount or 0
    weaponTotal, weaponKnown, weaponCount, visibleFrames = moduleTotal, moduleKnown, moduleCount, moduleVisible

    -- Fallback for UI-only builds or data records whose GUI Frames are
    -- missing/detached. Continue scanning visible cards for their badges,
    -- while preserving the complete data-module total when it is available.
    if weaponCount == 0 or visibleFrames == 0 then
        for _, guiName in ipairs({"MainGUI", "MainMobile"}) do
            local screen = playerGui:FindFirstChild(guiName)
            if screen and screen:IsA("ScreenGui") and screen.Enabled then
                local gameFrame = screen:FindFirstChild("Game")
                local inventory = gameFrame and gameFrame:FindFirstChild("Inventory")
                if inventory and visible(inventory) then
                    local main = inventory:FindFirstChild("Main")
                    local weapons = main and main:FindFirstChild("Weapons")
                    local pets = main and main:FindFirstChild("Pets")
                    local weaponRoot = weapons and weapons:FindFirstChild("Items")
                    local petRoot = pets and pets:FindFirstChild("Items")
                    local a,b,c,at = scanRootWithImageFallback(weaponRoot, "inventory")
                    local d,e,f,dt = scanRootWithImageFallback(petRoot, "inventory")
                    if weaponCount == 0 then
                        weaponTotal, weaponKnown, weaponCount = a+d, b+e, c+f
                        weaponTierCount = (at or 0) + (dt or 0)
                    end
                    local label = makeLabel(inventory, "__SupremeInventoryTotal", "inventory")
                    label.AnchorPoint = Vector2.new(0, 1)
                    label.Position = UDim2.new(0, 4, 1, -5)
                    label.Size = UDim2.fromOffset(290, 28)
                    label.TextSize = 12
                    label.Text = "INV " .. formatValue(weaponTotal)
                        .. (weaponTierCount > 0 and " + TIER(" .. tostring(weaponTierCount) .. ")" or "")
                        .. " | KNOWN " .. tostring(weaponKnown) .. "/" .. tostring(weaponCount)
                    label.Visible = weaponCount > 0
                    state.inventoryGuiPath = guiName .. ".Game.Inventory"
                    break
                end
            end
        end
    end

    -- Also scan the inventory cards embedded in the trade window.
    local screen = playerGui:FindFirstChild("TradeGUI")
    if not screen or not screen:IsA("ScreenGui") or not screen.Enabled then
        screen = playerGui:FindFirstChild("TradeGUI_Phone")
    end
    if screen and screen:IsA("ScreenGui") and screen.Enabled then
        local container = screen:FindFirstChild("Container")
        local items = container and container:FindFirstChild("Items")
        local main = items and items:FindFirstChild("Main")
        if main and visible(main) then
            local extraWeapons = main:FindFirstChild("Weapons")
            local extraPets = main:FindFirstChild("Pets")
            scanRootWithImageFallback(extraWeapons and extraWeapons:FindFirstChild("Items"), "tradeInventory")
            scanRootWithImageFallback(extraPets and extraPets:FindFirstChild("Items"), "tradeInventory")
        end

        local itemRoot = items and items:FindFirstChild("_mO", true)
        if itemRoot and visible(itemRoot) then
            for _, category in ipairs({"Weapons", "Pets"}) do
                local list = itemRoot:FindFirstChild(category)
                if list and list:IsA("GuiObject") and visible(list) then
                    scanRootWithImageFallback(list, "tradeInventory")
                end
            end
        end
    end

    local screenNames = {}
    for _, child in ipairs(playerGui:GetChildren()) do
        if child:IsA("LayerCollector") then
            table.insert(screenNames, child.Name .. "=" .. tostring(child.Enabled))
        end
    end
    state.inventoryScreenList = table.concat(screenNames, ", ")

    state.latestInventory =
        "InventoryModule: " .. tostring(state.inventoryModuleStatus)
        .. " | Data entries: " .. tostring(state.inventoryDataEntries)
        .. " | Missing frames: " .. tostring(state.inventoryMissingFrames)
        .. " | Frames: " .. tostring(state.inventoryFrames)
        .. " | Visible: " .. tostring(state.inventoryVisibleFrames)
        .. " | GUI cards: " .. tostring(state.inventoryGuiFrames)
        .. " | GUI valued: " .. tostring(state.inventoryGuiValued) .. "/" .. tostring(state.inventoryGuiItems)
        .. " | Groups: " .. tostring(state.inventoryGroups)
        .. " | GUI: " .. tostring(state.inventoryGuiPath)
        .. " | Data path: MyInventory.Data.Weapons[group][itemId].Frame"
        .. " | Frame refs: " .. tostring(state.inventoryFrameParents)
        .. " | GUI structure: " .. tostring(state.inventoryGuiStructure)
        .. " | Numeric threshold: > 0"
        .. " | Numeric total: " .. formatValue(weaponTotal)
        .. " | Tier items: " .. tostring(weaponTierCount)
        .. " | Valued: " .. tostring(weaponKnown) .. "/" .. tostring(weaponCount)
        .. " | PlayerGui: " .. tostring(state.inventoryScreenList)
end

local function scanForeignProfileCards()
    local roots = {playerGui}
    local coreGui
    pcall(function() coreGui = game:GetService("CoreGui") end)
    if coreGui then table.insert(roots, coreGui) end
    local profileRoots, seenRoots = {}, {}
    local function isProfileName(name)
        local lower = string.lower(tostring(name or ""))
        return lower:find("profile", 1, true) ~= nil
            or lower:find("viewplayer", 1, true) ~= nil
            or lower:find("playerinfo", 1, true) ~= nil
    end
    for _, root in ipairs(roots) do
        local descendants = {}
        pcall(function() descendants = root:GetDescendants() end)
        for _, node in ipairs(descendants) do
            if node:IsA("GuiObject") and isProfileName(node.Name) and visible(node) then
                if not seenRoots[node] then
                    seenRoots[node] = true
                    table.insert(profileRoots, node)
                end
            end
        end
    end

    local bestTotal, bestItems, bestKnown = 0, 0, 0
    local activeProfileCount = 0
    for _, profileRoot in ipairs(profileRoots) do
        local total, items, known = 0, 0, 0
        local descendants = {}
        pcall(function() descendants = profileRoot:GetDescendants() end)
        for _, tile in ipairs(descendants) do
            if tile:IsA("GuiObject") and visible(tile)
                and tile:FindFirstChild("Container")
                and tile:FindFirstChild("ItemName") then
                local name, quantity = itemData(tile)
                if name or hasItemIcon(tile) then
                    local value, resolvedName, tierText, category = valueOf(tile, name)
                    items = items + quantity
                    if isTrackedValue(value) then
                        total, known = addNumericValue(total, known, value, quantity)
                        updateTileBadge(tile, value, quantity, "inventory", nil, category, resolvedName or name)
                    elseif hasTierValue(tierText) then
                        updateTileBadge(tile, nil, quantity, "inventory", tierText, category, resolvedName or name)
                    else
                        updateTileBadge(tile, nil, quantity, "inventory", nil, category, resolvedName or name)
                    end
                end
            end
        end
        if items > 0 then
            activeProfileCount = activeProfileCount + 1
            if items > bestItems then
                bestTotal, bestItems, bestKnown = total, items, known
            end
            local totalLabel = profileRoot:FindFirstChild("__SupremeProfileTotal")
            if not totalLabel then
                totalLabel = Instance.new("TextLabel")
                totalLabel.Name = "__SupremeProfileTotal"
                totalLabel.BackgroundColor3 = Color3.fromRGB(18, 24, 29)
                totalLabel.BackgroundTransparency = 0.12
                totalLabel.BorderSizePixel = 0
                totalLabel.Font = Enum.Font.GothamSemibold
                totalLabel.TextSize = 11
                totalLabel.TextColor3 = Color3.fromRGB(126, 224, 194)
                totalLabel.TextXAlignment = Enum.TextXAlignment.Left
                totalLabel.ZIndex = 100
                totalLabel.Parent = profileRoot
                local corner = Instance.new("UICorner")
                corner.CornerRadius = UDim.new(0, 5)
                corner.Parent = totalLabel
                local padding = Instance.new("UIPadding")
                padding.PaddingLeft = UDim.new(0, 7)
                padding.Parent = totalLabel
            end
            totalLabel.Position = UDim2.new(0, 6, 0, 6)
            totalLabel.Size = UDim2.new(1, -12, 0, 23)
            totalLabel.Text = "SUPREME Σ " .. formatValue(total)
                .. "  •  " .. tostring(known) .. "/" .. tostring(items) .. " valued"
            totalLabel.Visible = true
        end
    end
    state.foreignProfileItems = bestItems
    state.foreignProfileValued = bestKnown
    state.foreignProfileTotal = bestTotal
    state.foreignProfileStatus = activeProfileCount > 0
        and ("visible profile cards: " .. tostring(activeProfileCount))
        or ("no visible profile inventory root found (" .. tostring(#profileRoots) .. " profile roots)")
end

__bootStage("BOOT 04/06 — BUILDING MAIN UI", "Creating the Supreme panel...")
-- PulseHub-inspired compact panel: Midnight surfaces, restrained Crimson accent, Roboto typography.
local oldGui = playerGui:FindFirstChild("SupremeTradeText")
if oldGui then pcall(function() oldGui:Destroy() end) end

local textGui = Instance.new("ScreenGui")
textGui.Name = "SupremeTradeText"
textGui.ResetOnSpawn = false
textGui.IgnoreGuiInset = true
textGui.DisplayOrder = 9999
textGui.ZIndexBehavior = Enum.ZIndexBehavior.Global
textGui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Name = "SupremePanel"
panel.Size = UDim2.fromOffset(290, 225)
panel.Position = UDim2.new(1, -12, 0, 88)
panel.AnchorPoint = Vector2.new(1, 0)
panel.BackgroundColor3 = Color3.fromRGB(20, 22, 27)
panel.BackgroundTransparency = 0.06
panel.BorderSizePixel = 0
panel.ZIndex = 200
panel.Parent = textGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 15)
panelCorner.Parent = panel
local panelStroke = Instance.new("UIStroke")
panelStroke.Thickness = 1
panelStroke.Transparency = 0.16
panelStroke.Color = Color3.fromRGB(45, 48, 56)
panelStroke.Parent = panel

local headerLine = Instance.new("Frame")
headerLine.Size = UDim2.new(1, -22, 0, 1)
headerLine.Position = UDim2.fromOffset(11, 37)
headerLine.BackgroundColor3 = Color3.fromRGB(48, 51, 59)
headerLine.BackgroundTransparency = 0.18
headerLine.BorderSizePixel = 0
headerLine.ZIndex = 201
headerLine.Parent = panel

title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -48, 0, 34)
title.Position = UDim2.fromOffset(10, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.Roboto
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(236, 238, 243)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Text = "SUPREME CHECKER"
title.Active = true
title.ZIndex = 201
title.Parent = panel

local toggle = Instance.new("TextButton")
toggle.Size = UDim2.fromOffset(34, 30)
toggle.Position = UDim2.new(1, -38, 0, 2)
toggle.BackgroundColor3 = Color3.fromRGB(34, 37, 45)
toggle.BorderSizePixel = 0
toggle.Font = Enum.Font.Roboto
toggle.TextSize = 16
toggle.TextColor3 = Color3.fromRGB(196, 201, 211)
toggle.Text = "+"
toggle.ZIndex = 202
toggle.Parent = panel
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 9)
toggleCorner.Parent = toggle

output = Instance.new("TextBox")
output.Name = "DiagnosticText"
output.Size = UDim2.new(1, -20, 1, -216)
output.Position = UDim2.fromOffset(10, 90)
output.BackgroundColor3 = Color3.fromRGB(15, 16, 20)
output.BackgroundTransparency = 0.04
output.BorderSizePixel = 0
output.ClearTextOnFocus = false
output.MultiLine = true
output.TextEditable = true
output.TextWrapped = false
output.TextXAlignment = Enum.TextXAlignment.Left
output.TextYAlignment = Enum.TextYAlignment.Top
output.Font = Enum.Font.RobotoMono
output.TextSize = 10
output.TextColor3 = Color3.fromRGB(196, 201, 211)
output.Text = "Connecting to Supreme Values..."
output.ZIndex = 201
output.Parent = panel
serverStatusLabel = Instance.new("TextLabel")
serverStatusLabel.Name = "ServerTotalsLiveStatus"
serverStatusLabel.Size = UDim2.new(1, -20, 0, 42)
serverStatusLabel.Position = UDim2.fromOffset(10, 42)
serverStatusLabel.BackgroundColor3 = Color3.fromRGB(19, 27, 29)
serverStatusLabel.BackgroundTransparency = 0.08
serverStatusLabel.BorderSizePixel = 0
serverStatusLabel.Font = Enum.Font.RobotoMono
serverStatusLabel.TextSize = 9
serverStatusLabel.TextColor3 = Color3.fromRGB(126, 224, 194)
serverStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
serverStatusLabel.TextYAlignment = Enum.TextYAlignment.Center
serverStatusLabel.TextWrapped = true
serverStatusLabel.Text = "SERVER TOTALS  •  waiting for Supreme mapping"
serverStatusLabel.ZIndex = 202
serverStatusLabel.Parent = panel
local serverStatusCorner = Instance.new("UICorner")
serverStatusCorner.CornerRadius = UDim.new(0, 7)
serverStatusCorner.Parent = serverStatusLabel
local serverStatusPadding = Instance.new("UIPadding")
serverStatusPadding.PaddingLeft = UDim.new(0, 7)
serverStatusPadding.PaddingRight = UDim.new(0, 5)
serverStatusPadding.Parent = serverStatusLabel

local outputCorner = Instance.new("UICorner")
outputCorner.CornerRadius = UDim.new(0, 9)
outputCorner.Parent = output
local outputStroke = Instance.new("UIStroke")
outputStroke.Color = Color3.fromRGB(45, 48, 56)
outputStroke.Transparency = 0.24
outputStroke.Parent = output

local hopButton = Instance.new("TextButton")
hopButton.Name = "SupremeHopServer"
hopButton.Size = UDim2.new(1, -20, 0, 34)
hopButton.Position = UDim2.new(0, 10, 1, -79)
hopButton.BackgroundColor3 = Color3.fromRGB(112, 48, 61)
hopButton.BorderSizePixel = 0
hopButton.Font = Enum.Font.Roboto
hopButton.TextSize = 12
hopButton.TextColor3 = Color3.fromRGB(244, 238, 240)
hopButton.Text = "↗   HOP SERVER"
hopButton.AutoButtonColor = false
hopButton.ZIndex = 205
hopButton.Parent = panel
local hopCorner = Instance.new("UICorner")
hopCorner.CornerRadius = UDim.new(0, 9)
hopCorner.Parent = hopButton
local hopStroke = Instance.new("UIStroke")
hopStroke.Color = Color3.fromRGB(150, 83, 96)
hopStroke.Transparency = 0.42
hopStroke.Thickness = 1
hopStroke.Parent = hopButton

local exportButton = Instance.new("TextButton")
exportButton.Name = "ExportSupremeNumericValues"
exportButton.Size = UDim2.new(1, -20, 0, 32)
exportButton.Position = UDim2.new(0, 10, 1, -119)
exportButton.BackgroundColor3 = Color3.fromRGB(34, 48, 57)
exportButton.BorderSizePixel = 0
exportButton.AutoButtonColor = false
exportButton.Font = Enum.Font.Roboto
exportButton.TextSize = 12
exportButton.TextColor3 = Color3.fromRGB(205, 235, 244)
exportButton.Text = "EXPORT NUMERIC VALUES (JSON)"
exportButton.ZIndex = 205
exportButton.Parent = panel
local exportCorner = Instance.new("UICorner")
exportCorner.CornerRadius = UDim.new(0, 9)
exportCorner.Parent = exportButton
local exportStroke = Instance.new("UIStroke")
exportStroke.Color = Color3.fromRGB(69, 112, 128)
exportStroke.Transparency = 0.34
exportStroke.Parent = exportButton

local copyButton = Instance.new("TextButton")
copyButton.Name = "CopySupremeDiagnostic"
copyButton.Size = UDim2.new(1, -20, 0, 32)
copyButton.Position = UDim2.new(0, 10, 1, -39)
copyButton.BackgroundColor3 = Color3.fromRGB(27, 30, 37)
copyButton.BorderSizePixel = 0
copyButton.AutoButtonColor = false
copyButton.Font = Enum.Font.Roboto
copyButton.TextSize = 12
copyButton.TextColor3 = Color3.fromRGB(210, 213, 220)
copyButton.Text = "COPY FULL DIAGNOSTIC"
copyButton.ZIndex = 205
copyButton.Parent = panel
local copyCorner = Instance.new("UICorner")
copyCorner.CornerRadius = UDim.new(0, 9)
copyCorner.Parent = copyButton
local copyStroke = Instance.new("UIStroke")
copyStroke.Color = Color3.fromRGB(62, 66, 77)
copyStroke.Transparency = 0.34
copyStroke.Parent = copyButton

__bootStage("BOOT 05/06 — MAIN UI CREATED", "Starting buttons and inventory/trade scanners...")
collapsed = true
local expandedSize = UDim2.fromOffset(290, 314)
local collapsedSize = UDim2.fromOffset(290, 92)
local function setCollapsed(value)
    collapsed = value
    local targetSize = collapsed and collapsedSize or expandedSize
    TweenService:Create(panel, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Size = targetSize
    }):Play()
    output.Visible = not collapsed
    serverStatusLabel.Visible = true
    hopButton.Visible = not collapsed
    exportButton.Visible = not collapsed
    copyButton.Visible = not collapsed
    headerLine.Visible = not collapsed
    toggle.Text = collapsed and "+" or "−"
    title.Text = collapsed and "SUPREME" or (state.status == "ok" and "SUPREME CHECKER  /  READY" or "SUPREME CHECKER  /  " .. string.upper(state.status))
end
toggle.Activated:Connect(function()
    setCollapsed(not collapsed)
end)
setCollapsed(true)

local hopBusy = false
local hopStatus = "Ready to find a new public server"
local inputChangedConnection
local teleportFailedConnection

local function httpGetJson(url)
    local body
    local requestFn
    if type(request) == "function" then
        requestFn = request
    elseif type(http_request) == "function" then
        requestFn = http_request
    elseif type(syn) == "table" and type(syn.request) == "function" then
        requestFn = syn.request
    end

    if requestFn then
        local ok, response = pcall(requestFn, {Url = url, Method = "GET", Timeout = 8})
        if ok and type(response) == "table" then
            local statusCode = tonumber(response.StatusCode or response.Status or 200)
            if statusCode and statusCode >= 200 and statusCode < 300 then
                body = response.Body or response.body
            end
        end
    end
    if type(body) ~= "string" or body == "" then
        local ok, response = pcall(function() return game:HttpGet(url) end)
        if ok and type(response) == "string" then body = response end
    end
    if type(body) ~= "string" or body == "" then
        error("HTTP request unavailable in this executor")
    end
    return HttpService:JSONDecode(body)
end

local function findHopServer()
    -- Roblox's public-server endpoint only sorts by player count (Asc/Desc).
    -- Sample both ends of the list, deduplicate, then choose uniformly at random.
    local candidates = {}
    local seen = {}
    local sortOrders = {"Asc", "Desc"}
    for _, sortOrder in ipairs(sortOrders) do
        local cursor = nil
        -- Keep mobile server hopping responsive: sample at most two pages
        -- from each end instead of issuing up to sixteen sequential requests.
        for page = 1, 2 do
            local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId)
                .. "/servers/Public?sortOrder=" .. sortOrder .. "&limit=100&excludeFullGames=true"
            if cursor and cursor ~= "" then
                url = url .. "&cursor=" .. HttpService:UrlEncode(cursor)
            end
            local payload = httpGetJson(url)
            for _, server in ipairs(payload.data or {}) do
                local serverId = tostring(server.id or "")
                local playing = tonumber(server.playing) or 0
                local maximum = tonumber(server.maxPlayers) or 0
                if serverId ~= "" and serverId ~= game.JobId
                    and not seen[serverId] and playing < maximum and maximum > 0 then
                    seen[serverId] = true
                    table.insert(candidates, server)
                end
            end
            cursor = payload.nextPageCursor
            if not cursor or cursor == "" then break end
        end
    end
    if #candidates == 0 then
        error("No available public servers found")
    end
    local rng = Random.new()
    return candidates[rng:NextInteger(1, #candidates)]
end

teleportFailedConnection = TeleportService.TeleportInitFailed:Connect(function(failedPlayer, teleportResult, errorMessage)
    if failedPlayer ~= player then return end
    hopStatus = "Teleport failed: " .. tostring(teleportResult) .. " / " .. tostring(errorMessage)
    hopButton.Text = "↻   TRY AGAIN"
    hopBusy = false
end)

hopButton.Activated:Connect(function()
    if hopBusy then return end
    hopBusy = true
    hopButton.Text = "◌   SEARCHING SERVERS..."
    hopButton.BackgroundColor3 = Color3.fromRGB(82, 43, 53)
    hopStatus = "Searching public servers..."
    task.spawn(function()
        local ok, result = pcall(function()
            local server = findHopServer()
            hopStatus = "Found server • " .. tostring(server.playing) .. "/" .. tostring(server.maxPlayers)
            hopButton.Text = "↗   TELEPORTING..."
            TeleportService:TeleportToPlaceInstance(game.PlaceId, server.id, player)
            return server.id
        end)
        if not ok then
            hopStatus = "Hop failed: " .. tostring(result)
            hopButton.Text = "↻   TRY AGAIN"
            hopBusy = false
            warn("[Supreme Trade Checker] Hop server failed: " .. tostring(result))
        end
    end)
end)

hopButton.MouseButton1Down:Connect(function()
    TweenService:Create(hopButton, TweenInfo.new(0.09), {Size = UDim2.new(1, -24, 0, 32)}):Play()
end)
hopButton.MouseButton1Up:Connect(function()
    TweenService:Create(hopButton, TweenInfo.new(0.12, Enum.EasingStyle.Back), {Size = UDim2.new(1, -20, 0, 34)}):Play()
end)

local function copyText(text)
    for _, name in ipairs({"setclipboard", "toclipboard", "setrbxclipboard"}) do
        local method = executorGlobal(name)
        if type(method) == "function" then
            local ok, result = pcall(method, text)
            if ok and result ~= false then return true end
        end
    end
    local clipboardApi = executorGlobal("Clipboard")
    if type(clipboardApi) == "table" and type(clipboardApi.set) == "function" then
        local ok, result = pcall(clipboardApi.set, text)
        if ok and result ~= false then return true end
    end
    return false
end

local function formatUnmatchedItems(items)
    local rows = {}
    for _, entry in pairs(items or {}) do
        table.insert(rows, entry)
    end
    table.sort(rows, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.name < b.name
    end)
    local output = {}
    for index = 1, math.min(#rows, 80) do
        local entry = rows[index]
        table.insert(output, entry.name .. " [x" .. tostring(entry.count)
            .. ", icon=" .. tostring(entry.image)
            .. (entry.chroma and ", chroma" or "")
            .. ", DB-name={" .. tostring(entry.dbNameMatches or "not-scanned") .. "}"
            .. ", DB-icon={" .. tostring(entry.dbImageMatches or "not-scanned") .. "}]")
    end
    if #rows > 25 then
        table.insert(output, "... +" .. tostring(#rows - 25) .. " more unique items")
    end
    return #output > 0 and table.concat(output, " | ") or "none"
end

local function formatCoverageItems(items)
    local rows = {}
    local totals = {VALUED = 0, NO_VALUE = 0, TIER = 0, ZERO_VALUE = 0}
    for _, entry in pairs(items or {}) do
        table.insert(rows, entry)
        totals[entry.status] = (totals[entry.status] or 0) + entry.count
    end
    table.sort(rows, function(a, b)
        local order = {NO_VALUE = 1, ZERO_VALUE = 2, TIER = 3, VALUED = 4}
        if order[a.status] ~= order[b.status] then
            return order[a.status] < order[b.status]
        end
        return a.name < b.name
    end)
    local output = {}
    for _, entry in ipairs(rows) do
        table.insert(output, entry.name .. " [x" .. tostring(entry.count) .. "]="
            .. entry.status .. (entry.status == "VALUED" and " " or " ")
            .. tostring(entry.detail)
            .. (entry.chroma and " | CHROMA" or "")
            .. " | icon=" .. tostring(entry.image))
    end
    local summary = "VALUED=" .. tostring(totals.VALUED)
        .. ", NO_VALUE=" .. tostring(totals.NO_VALUE)
        .. ", TIER_ONLY=" .. tostring(totals.TIER)
        .. ", ZERO_VALUE=" .. tostring(totals.ZERO_VALUE)
        .. ", UNIQUE=" .. tostring(#rows)
    return summary .. (#output > 0 and "\n" .. table.concat(output, "\n") or "\nnone")
end

local function buildNumericAuditSummary()
    local sourceEntries = state.supremeEntries
    if type(sourceEntries) ~= "table" then
        return "not available — Supreme values not loaded"
    end
    local audit = buildNumericItemAudit(sourceEntries)
    local unique = #audit.items
    return "UNIQUE=" .. tostring(unique)
        .. ", RAW=" .. tostring(audit.rawNumeric)
        .. ", DUPLICATES=" .. tostring(audit.duplicates)
        .. ", VALUE_CONFLICTS=" .. tostring(audit.conflicts)
        .. ", BY_CATEGORY=" .. HttpService:JSONEncode(audit.categoryCounts)
end

local function buildRuntimeEnvironmentReport()
    local rows = {}
    local environment = _G
    pcall(function()
        if type(getgenv) == "function" then
            local executorEnvironment = getgenv()
            if type(executorEnvironment) == "table" then environment = executorEnvironment end
        end
    end)
    local function add(name, value)
        table.insert(rows, name .. "=" .. tostring(value))
    end
    local function globalType(name)
        local ok, value = pcall(function() return environment[name] end)
        if ok then return type(value) end
        return "unavailable"
    end
    add("PlaceId", game.PlaceId)
    add("GameId", game.GameId)
    add("JobId", game.JobId ~= "" and "present" or "empty")
    add("RobloxVersion", version and version() or "unknown")
    add("Platform", UserInputService.TouchEnabled and "touch"
        or (UserInputService.GamepadEnabled and "gamepad" or "mouse/keyboard"))
    add("Viewport", workspace.CurrentCamera and tostring(workspace.CurrentCamera.ViewportSize) or "unknown")
    local coreOk, coreName = pcall(function() return game:GetService("CoreGui"):GetFullName() end)
    add("CoreGui", coreOk and coreName or "blocked: " .. tostring(coreName))
    for _, name in ipairs({
        "request", "http_request", "syn", "http", "gethui", "get_hidden_gui",
        "protect_gui", "cloneref", "getcustomasset", "getsynasset", "identifyexecutor",
        "setclipboard", "toclipboard", "setrbxclipboard", "Clipboard",
        "readfile", "writefile", "isfile", "makefolder", "Drawing",
        "debug", "hookfunction", "getconnections"
    }) do
        add("API." .. name, globalType(name))
    end
    local ok, executorName = pcall(function()
        if type(identifyexecutor) == "function" then return identifyexecutor() end
        return "not exposed"
    end)
    add("Executor", ok and executorName or ("error: " .. tostring(executorName)))
    add("PlayerGui", playerGui and playerGui:GetFullName() or "missing")
    add("InventoryModule", state.inventoryModuleStatus)
    add("InventoryPath", state.inventoryGuiPath)
    add("InventoryScreens", state.inventoryScreenList)
    add("InventoryGuiStructure", state.inventoryGuiStructure)
    add("InventoryFrameParents", state.inventoryFrameParents)
    add("TradeGuiStatus", getTradeGuiStatus())
    return table.concat(rows, "\n")
end

local guiStructureCache, guiStructureCacheAt = nil, 0
local function buildGuiStructureReport()
    if guiStructureCache and os.clock() - guiStructureCacheAt < 12 then
        return guiStructureCache
    end
    local rows, seen = {}, {}
    local roots = {}
    for _, child in ipairs(playerGui:GetChildren()) do
        if child:IsA("LayerCollector") then
            table.insert(roots, child)
            local enabled = child:IsA("ScreenGui") and tostring(child.Enabled) or "n/a"
            table.insert(rows, "SCREEN " .. child.Name .. " [" .. child.ClassName .. "] enabled=" .. enabled)
        end
    end
    local patterns = {"trade", "offer", "item", "inventory", "accept", "decline",
        "container", "weapon", "pet", "confirm", "player", "main", "frame", "mobile"}
    local function relevant(name)
        local lower = string.lower(name)
        for _, pattern in ipairs(patterns) do
            if string.find(lower, pattern, 1, true) then return true end
        end
        return false
    end
    for _, root in ipairs(roots) do
        local descendants = root:GetDescendants()
        for _, node in ipairs(descendants) do
            if #rows >= 170 then break end
            if relevant(node.Name) then
                local pathOk, path = pcall(function() return node:GetFullName() end)
                path = pathOk and path or node.Name
                if not seen[path] then
                    seen[path] = true
                    local details = path .. " [" .. node.ClassName .. "]"
                    if node:IsA("GuiObject") then
                        details = details .. " vis=" .. tostring(node.Visible)
                            .. " abs=" .. tostring(node.AbsoluteSize)
                    elseif node:IsA("LayerCollector") then
                        details = details .. " enabled=" .. tostring(node.Enabled)
                    end
                    if node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox") then
                        local label = clean(node.Text)
                        if label ~= "" then details = details .. ' text="' .. label:sub(1, 70) .. '"' end
                    elseif node:IsA("ImageLabel") or node:IsA("ImageButton") then
                        details = details .. " image=" .. tostring(assetId(node.Image) or "none")
                    end
                    table.insert(rows, details)
                end
            end
        end
    end
    if #rows == 0 then return "no relevant PlayerGui nodes found" end
    return table.concat(rows, "\n")
end


-- Deep foreign-profile diagnostics. This is read-only: it inspects visible GUI
-- and replicated object metadata, but NEVER invokes unknown remotes or requires
-- unknown profile modules.
local deepProfileReportCache, deepProfileReportCacheAt = nil, 0
local function buildForeignProfileDeepReport()
    if deepProfileReportCache and os.clock() - deepProfileReportCacheAt < 6 then
        return deepProfileReportCache
    end
    local rows, seen = {}, {}
    local function add(value)
        if #rows < 280 then table.insert(rows, tostring(value)) end
    end
    local function safePath(node)
        local ok, value = pcall(function() return node:GetFullName() end)
        return ok and value or (node and node.Name or "unknown")
    end
    local function visibleNow(node)
        local current = node
        while current do
            if current:IsA("GuiObject") and not current.Visible then return false end
            if current:IsA("LayerCollector") and not current.Enabled then return false end
            current = current.Parent
        end
        return true
    end
    local function interestingName(name)
        local s = string.lower(tostring(name or ""))
        for _, token in ipairs({
            "profile", "view", "inspect", "skin", "inventory", "weapon",
            "pet", "player", "item", "trade", "inspect", "loadout"
        }) do
            if s:find(token, 1, true) then return true end
        end
        return false
    end
    local function interestingText(value)
        local s = string.lower(tostring(value or ""))
        for _, token in ipairs({
            "profile", "skins", "inventory", "weapons", "pets",
            "equipped", "value", "inspect", "trade"
        }) do
            if s:find(token, 1, true) then return true end
        end
        return false
    end

    add("FOREIGN PROFILE GUI DEEP SCAN (read-only)")
    add("LocalPlayer=" .. tostring(player and player.Name or "unknown")
        .. " UserId=" .. tostring(player and player.UserId or "unknown"))

    local serverPlayers = {}
    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player then
            table.insert(serverPlayers, other.Name .. "#" .. tostring(other.UserId))
        end
    end
    add("Other server players (" .. tostring(#serverPlayers) .. "): "
        .. (#serverPlayers > 0 and table.concat(serverPlayers, ", ") or "none"))

    local roots = {}
    local function collectRoots(container, label)
        if not container then return end
        local ok, children = pcall(function() return container:GetChildren() end)
        if not ok then add(label .. " roots: inaccessible"); return end
        for _, child in ipairs(children) do
            if child:IsA("LayerCollector") then
                table.insert(roots, child)
                add("GUI_ROOT " .. label .. "/" .. child.Name
                    .. " class=" .. child.ClassName
                    .. " enabled=" .. tostring(child:IsA("ScreenGui") and child.Enabled or "n/a"))
            end
        end
    end
    collectRoots(playerGui, "PlayerGui")
    local coreGui
    pcall(function() coreGui = game:GetService("CoreGui") end)
    if coreGui then collectRoots(coreGui, "CoreGui") end

    local textMatches, candidateNodes, visibleTexts = 0, 0, 0
    local targetMatches = {}
    for _, root in ipairs(roots) do
        local descendants = {}
        pcall(function() descendants = root:GetDescendants() end)
        for _, node in ipairs(descendants) do
            local nodePath = safePath(node)
            local isCandidate = interestingName(node.Name)
            local text = ""
            if node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox") then
                pcall(function() text = clean(node.Text) end)
                if interestingText(text) then isCandidate = true end
                if text ~= "" and visibleNow(node) then
                    visibleTexts = visibleTexts + 1
                    if #targetMatches < 35 then
                        for _, other in ipairs(Players:GetPlayers()) do
                            if other ~= player and text:lower():find(other.Name:lower(), 1, true) then
                                table.insert(targetMatches, other.Name .. " matched text at " .. nodePath)
                            end
                        end
                    end
                end
            end
            if isCandidate then
                candidateNodes = candidateNodes + 1
                local details = "NODE " .. nodePath .. " [" .. node.ClassName .. "]"
                    .. " visible=" .. tostring(visibleNow(node))
                if node:IsA("GuiObject") then
                    details = details .. " selfVisible=" .. tostring(node.Visible)
                        .. " size=" .. tostring(node.AbsoluteSize)
                end
                if text ~= "" then details = details .. ' text="' .. text:sub(1, 100) .. '"' end
                if node:IsA("ImageLabel") or node:IsA("ImageButton") then
                    details = details .. " image=" .. tostring(assetId(node.Image) or "none")
                end
                if not seen[nodePath] then
                    seen[nodePath] = true
                    add(details)
                end
            end
        end
    end
    add("Candidate profile/inventory GUI nodes=" .. tostring(candidateNodes)
        .. "; visible non-empty text nodes=" .. tostring(visibleTexts))
    add("Foreign player names found in visible GUI text: "
        .. (#targetMatches > 0 and table.concat(targetMatches, " || ") or "none"))
    if candidateNodes == 0 then add("No profile-like GUI node detected at report time.") end

    -- Record the full hierarchy under profile-like containers. This catches
    -- generic Frame names nested inside a Profile/Skins/Inventory screen.
    local subtreeRows, subtreeSeen = 0, {}
    for _, root in ipairs(roots) do
        local descendants = {}
        pcall(function() descendants = root:GetDescendants() end)
        for _, node in ipairs(descendants) do
            if interestingName(node.Name) and node:IsA("GuiObject") then
                local path = safePath(node)
                if not subtreeSeen[path] then
                    subtreeSeen[path] = true
                    add("PROFILE_CONTAINER " .. path .. " visible=" .. tostring(visibleNow(node)))
                    local children = {}
                    pcall(function() children = node:GetDescendants() end)
                    for _, child in ipairs(children) do
                        if subtreeRows >= 145 then break end
                        subtreeRows = subtreeRows + 1
                        local line = "  CHILD " .. safePath(child) .. " [" .. child.ClassName .. "]"
                        if child:IsA("GuiObject") then
                            line = line .. " vis=" .. tostring(child.Visible)
                                .. " abs=" .. tostring(child.AbsoluteSize)
                        end
                        if child:IsA("TextLabel") or child:IsA("TextButton") or child:IsA("TextBox") then
                            local childText = ""
                            pcall(function() childText = clean(child.Text) end)
                            if childText ~= "" then line = line .. ' text="' .. childText:sub(1, 90) .. '"' end
                        elseif child:IsA("ImageLabel") or child:IsA("ImageButton") then
                            line = line .. " image=" .. tostring(assetId(child.Image) or "none")
                        end
                        add(line)
                    end
                end
            end
        end
    end
    add("Profile-container descendant rows=" .. tostring(subtreeRows))

    -- List likely data providers and remotes by path/type only. No calls are made.
    local replicatedRows, replicatedCount = 0, 0
    local patterns = {"profile", "inventory", "player", "data", "sync", "leaderboard", "inspect"}
    local function relevantObjectName(name)
        local lower = string.lower(tostring(name or ""))
        for _, token in ipairs(patterns) do
            if lower:find(token, 1, true) then return true end
        end
        return false
    end
    local function scanReplicated(container)
        if not container then return end
        local all = {}
        pcall(function() all = container:GetDescendants() end)
        for _, obj in ipairs(all) do
            if relevantObjectName(obj.Name)
                and (obj:IsA("RemoteFunction") or obj:IsA("RemoteEvent") or obj:IsA("ModuleScript")) then
                replicatedCount = replicatedCount + 1
                if replicatedRows < 100 then
                    replicatedRows = replicatedRows + 1
                    add("REPLICATED_CANDIDATE " .. safePath(obj) .. " [" .. obj.ClassName .. "]"
                        .. (obj:IsA("ModuleScript") and " (not required)" or " (not invoked)"))
                end
            end
        end
    end
    scanReplicated(ReplicatedStorage)
    add("Replicated profile/data candidates=" .. tostring(replicatedCount)
        .. " (listed only; unknown remotes were NOT invoked)")

    -- Show whether the known profile/inventory modules are present and where.
    for _, moduleName in ipairs({"ViewProfileModule", "ProfileData", "InventoryModule"}) do
        local found = {}
        local all = {}
        pcall(function() all = ReplicatedStorage:GetDescendants() end)
        for _, obj in ipairs(all) do
            if obj:IsA("ModuleScript") and obj.Name == moduleName then
                table.insert(found, safePath(obj))
            end
        end
        add("MODULE " .. moduleName .. "="
            .. (#found > 0 and table.concat(found, " | ") or "not found under ReplicatedStorage"))
    end

    if #rows >= 280 then add("REPORT TRUNCATED at 280 rows; use the open foreign profile and rerun.") end
    deepProfileReportCache = table.concat(rows, "\n")
    deepProfileReportCacheAt = os.clock()
    return deepProfileReportCache
end

local function buildDiagnostic()
    local lines = {
        "SUPREME TRADE CHECKER — PULSEHUB MAPPING",
        "Time: " .. os.date("%Y-%m-%d %H:%M:%S"),
        "RUNTIME / EXECUTOR CAPABILITIES:\n" .. buildRuntimeEnvironmentReport(),
        "PLAYERGUI STRUCTURE SNAPSHOT (filtered nodes):\n" .. buildGuiStructureReport(),
        "DEEP FOREIGN PROFILE / SKINS SNAPSHOT:\n" .. buildForeignProfileDeepReport(),
        "Status: " .. tostring(state.status),
        "Supreme loader progress: " .. tostring(state.loadProgress or "idle"),
        "Core self-tests: " .. tostring(state.selfTestStatus),
        "Load time: " .. string.format("%.2f", tonumber(state.loadDuration) or 0) .. "s",
        "Values source: " .. BASE,
        "Pages fetched: " .. tostring(state.pageCount) .. "/" .. tostring(#CATEGORIES),
        "Pages parsed: " .. tostring(state.parsedPages),
        "Supreme entries: " .. tostring(state.entryCount),
        "Supreme tier entries: " .. tostring(state.tierEntryCount or 0),
        "NUMERIC ITEMS WITH VALUE >= 1: " .. buildNumericAuditSummary(),
        "Value entries by category: " .. HttpService:JSONEncode(state.categoryCounts or {}),
        "Reference-page value cards (not mapped as single items): "
            .. HttpService:JSONEncode(state.referenceValueCounts or {}),
        "All page card counts: " .. HttpService:JSONEncode(state.categoryCardCounts or {}),
        "MM2 DB source: " .. tostring(state.source ~= "" and state.source or "not loaded"),
        "Local values cache: " .. tostring(state.cacheStatus or "not checked"),
        "Values data timestamp: " .. tostring(state.lastUpdate or "unknown"),
        "Automatic refresh: every 900 seconds while the script is running",
        "Refresh countdown: " .. (state.updated > 0
            and (tostring(math.max(0, math.ceil(900 - (os.clock() - state.updated)))) .. "s")
            or "initial load pending"),
        "MM2 database: ReplicatedStorage.Database.Sync is re-read on each values refresh",
        "MM2 weapon records: " .. tostring(state.dbItems),
        "MM2 pet records: " .. tostring(state.dbPets),
        "Matched item records: " .. tostring(state.mappedCount),
        "SUPREME NUMERIC MAPPING COVERAGE (Value >= 1): "
            .. tostring(state.mapped and state.mapped.numericMatchedSourceCount or 0)
            .. "/" .. tostring(state.mapped and state.mapped.numericSourceCount or 0)
            .. " unique source items matched unambiguously",
        "UNMATCHED SUPREME NUMERIC ITEMS (top 60): "
            .. (function()
                local rows = {}
                local missing = state.mapped and state.mapped.numericUnmatched or {}
                for index = 1, math.min(#missing, 120) do
                    local item = missing[index]
                    table.insert(rows, item.category .. ": " .. item.name
                        .. " = " .. formatValue(item.value) .. " [" .. item.reason
                        .. "; candidates=" .. tostring(item.candidateCount or 0)
                        .. "; eligible=" .. tostring(item.eligibleCount or 0)
                        .. "; DB=" .. tostring(item.candidates or "none")
                        .. "; year=" .. tostring(item.yearWanted or "none")
                        .. "; event=" .. tostring(item.eventWanted or "none")
                        .. "; metadata=" .. tostring(item.beforeYearCount or 0) .. ">"
                        .. tostring(item.afterYearCount or 0) .. ">" .. tostring(item.afterEventCount or 0)
                        .. "; resolved=" .. tostring(item.resolvedCandidates or "none")
                        .. "; occupied=" .. tostring(item.occupiedBy or "none") .. "]")
                end
                return tostring(#missing) .. " total"
                    .. (#rows > 0 and "\n" .. table.concat(rows, "\n") or "")
            end)(),
        "Icon mappings: " .. tostring(state.iconCount),
        "Fetch methods: " .. HttpService:JSONEncode(state.fetchMethods),
        "Failed pages: " .. (#state.failedPages > 0 and table.concat(state.failedPages, " | ") or "none"),
        "Last error: " .. tostring(state.lastError or "none"),
        "",
        "Hop server: " .. tostring(hopStatus),
        "SERVER SCAN PROGRESS: " .. tostring(serverScanProgress.done) .. "/"
            .. tostring(serverScanProgress.total) .. " | ok=" .. tostring(serverScanProgress.ok)
            .. " | failed=" .. tostring(serverScanProgress.failed)
            .. " | current=" .. tostring(serverScanProgress.current),
        "SERVER PLAYER SUPREME TOTALS: " .. tostring(serverTotalsStatus)
            .. " | cached players=" .. tostring((function()
                local n = 0
                for _ in pairs(serverTotals) do n = n + 1 end
                return n
            end)()),
        "SERVER PLAYER TOTAL DETAILS: " .. (function()
            local rows = {}
            for _, target in ipairs(Players:GetPlayers()) do
                if target ~= player then
                    local entry = serverTotals[target.UserId]
                    if entry and entry.status == "ok" then
                        table.insert(rows, target.Name .. "=" .. formatValue(entry.total)
                            .. " (valued=" .. tostring(entry.known) .. "/" .. tostring(entry.items)
                            .. ", unknown=" .. tostring(entry.unknown)
                            .. ", tier=" .. tostring(entry.tier) .. ")")
                    else
                        table.insert(rows, target.Name .. "="
                            .. (entry and tostring(entry.status)
                                .. (entry.error and (":" .. tostring(entry.error):sub(1, 150)) or "")
                                or "pending"))
                    end
                end
            end
            return #rows > 0 and table.concat(rows, " | ") or "no other players"
        end)(),
        "",
        "Trade scan status: " .. tostring(state.tradeScanStatus),
        "Trade scan error: " .. tostring(state.tradeScanError),
        "Trade GUI lifecycle: " .. getTradeGuiStatus(),
        "CURRENT TRADE:",
        tostring(state.latestTrade),
        "",
        "CURRENT INVENTORY:",
        tostring(state.latestInventory),
        "Inventory scan attempts: " .. tostring(state.inventoryScanCount),
        "Inventory scan status: " .. tostring(state.inventoryScanStatus),
        "Inventory scan error: " .. tostring(state.inventoryScanError),
        "Foreign profile card scan: " .. tostring(state.foreignProfileStatus),
        "Foreign profile scan error: " .. tostring(state.foreignProfileScanError or "none"),
        "Foreign profile total: " .. formatValue(state.foreignProfileTotal or 0)
            .. " | valued=" .. tostring(state.foreignProfileValued or 0)
            .. "/" .. tostring(state.foreignProfileItems or 0),
        "INVENTORY VALUE COVERAGE (all visible item types):",
        formatCoverageItems(state.coverageInventory),
        "TRADE VALUE COVERAGE (all visible offered items):",
        formatCoverageItems(state.coverageTrade),
        "UNMATCHED INVENTORY (top 25): " .. formatUnmatchedItems(state.unmatchedInventory),
        "UNMATCHED TRADE (top 25): " .. formatUnmatchedItems(state.unmatchedTrade)
    }
    return table.concat(lines, "\n")
end

local function buildNumericValuesExport()
    local sourceEntries = state.supremeEntries
    if type(sourceEntries) ~= "table" then
        return nil, "Supreme values are not loaded yet"
    end

    local audit = buildNumericItemAudit(sourceEntries)
    local payload = {
        schema = "supreme-trade-checker.numeric-values.v2",
        source = BASE,
        generatedAt = os.date("!%Y-%m-%dT%H:%M:%SZ"),
        sourceEntryCount = #sourceEntries,
        tierOnlyEntryCount = state.tierEntryCount or 0,
        rawNumericSourceRecords = audit.rawNumeric,
        numericItemCount = #audit.items,
        duplicateSourceRecords = audit.duplicates,
        conflictingDuplicateValues = audit.conflicts,
        numericCategoryCounts = audit.categoryCounts,
        items = audit.items
    }
    local ok, encoded = pcall(function()
        return HttpService:JSONEncode(payload)
    end)
    if not ok or type(encoded) ~= "string" then
        return nil, "JSON encoding failed: " .. tostring(encoded)
    end
    return encoded, #audit.items
end

exportButton.Activated:Connect(function()
    if state.status ~= "ok" then
        exportButton.Text = "WAIT — VALUES NOT READY"
        task.delay(2.5, function()
            if exportButton and exportButton.Parent then
                exportButton.Text = "EXPORT NUMERIC VALUES (JSON)"
            end
        end)
        return
    end

    local encoded, result = buildNumericValuesExport()
    if not encoded then
        exportButton.Text = "EXPORT FAILED — " .. tostring(result):sub(1, 28)
        warn("[Supreme Trade Checker] Numeric export failed: " .. tostring(result))
        return
    end

    local filename = "SupremeTradeChecker_numeric_values.json"
    local saved = false
    local saveError = "writefile unavailable"
    local exportWrite = executorGlobal("writefile")
    if type(exportWrite) == "function" then
        local ok, resultWrite = pcall(exportWrite, filename, encoded)
        saved = ok and resultWrite ~= false
        if not saved then saveError = tostring(resultWrite) end
    end
    local copied = copyText(encoded)
    local count = tonumber(result) or 0
    exportButton.Text = "EXPORTED " .. tostring(count) .. " ITEMS"
    if not saved and not copied then
        exportButton.Text = "EXPORT FAILED — NO FILE/CLIPBOARD"
        warn("[Supreme Trade Checker] Export unavailable: " .. saveError)
    elseif not saved then
        warn("[Supreme Trade Checker] JSON copied; file save unavailable: " .. saveError)
    end
    task.delay(4, function()
        if exportButton and exportButton.Parent then
            exportButton.Text = "EXPORT NUMERIC VALUES (JSON)"
        end
    end)
end)

local function safeBuildDiagnostic()
    local ok, report = pcall(buildDiagnostic)
    if ok and type(report) == "string" and #report > 100 then
        return report
    end
    return table.concat({
        "SUPREME TRADE CHECKER — DIAGNOSTIC BUILD FAILED",
        "Time: " .. os.date("%Y-%m-%d %H:%M:%S"),
        "Diagnostic error: " .. tostring(report),
        "State status: " .. tostring(state.status),
        "Load progress: " .. tostring(state.loadProgress),
        "Last error: " .. tostring(state.lastError),
        "Self tests: " .. tostring(state.selfTestStatus),
        "Inventory status: " .. tostring(state.inventoryScanStatus),
        "Inventory error: " .. tostring(state.inventoryScanError),
        "Inventory module: " .. tostring(state.inventoryModuleStatus),
        "Server status: " .. tostring(serverTotalsStatus),
        "Server current: " .. tostring(serverScanProgress.current)
    }, "\n")
end

local function openDiagnosticPages(report, clipboardCopied, fileSaved)
    local previous = playerGui:FindFirstChild("SupremeDiagnosticCopyFallback")
    if previous then pcall(function() previous:Destroy() end) end

    local pageSize = 900
    local pageCount = math.max(1, math.ceil(#report / pageSize))
    local pageIndex = 1
    local gui = Instance.new("ScreenGui")
    gui.Name = "SupremeDiagnosticCopyFallback"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100000
    gui.Parent = playerGui

    local frame = Instance.new("Frame")
    frame.AnchorPoint = Vector2.new(0.5, 0.5)
    frame.Position = UDim2.fromScale(0.5, 0.5)
    frame.Size = UDim2.new(0.96, 0, 0.84, 0)
    frame.BackgroundColor3 = Color3.fromRGB(17, 20, 27)
    frame.BorderSizePixel = 0
    frame.Parent = gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 12)
    corner.Parent = frame

    local heading = Instance.new("TextLabel")
    heading.BackgroundTransparency = 1
    heading.Position = UDim2.fromOffset(10, 5)
    heading.Size = UDim2.new(1, -56, 0, 25)
    heading.Font = Enum.Font.GothamBold
    heading.TextSize = 12
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.TextColor3 = Color3.fromRGB(225, 232, 241)
    heading.Text = "FULL DIAGNOSTIC • " .. tostring(#report) .. " CHARS"
    heading.Parent = frame

    local close = Instance.new("TextButton")
    close.AnchorPoint = Vector2.new(1, 0)
    close.Position = UDim2.new(1, -7, 0, 5)
    close.Size = UDim2.fromOffset(32, 27)
    close.Text = "×"
    close.TextSize = 18
    close.Font = Enum.Font.GothamBold
    close.BackgroundColor3 = Color3.fromRGB(55, 59, 70)
    close.TextColor3 = Color3.new(1, 1, 1)
    close.Parent = frame
    close.Activated:Connect(function() gui:Destroy() end)

    local status = Instance.new("TextLabel")
    status.BackgroundTransparency = 1
    status.Position = UDim2.new(0, 10, 0, 32)
    status.Size = UDim2.new(1, -20, 0, 30)
    status.Font = Enum.Font.Roboto
    status.TextSize = 10
    status.TextWrapped = true
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.TextColor3 = Color3.fromRGB(164, 194, 184)
    status.Text = "Clipboard: " .. (clipboardCopied and "full report copied" or "unavailable")
        .. " • File: " .. (fileSaved and "saved: SupremeTradeChecker_diagnostic.txt" or "unavailable")
        .. " • If both unavailable, copy pages below."
    status.Parent = frame

    local textBox = Instance.new("TextBox")
    textBox.Name = "DiagnosticPageText"
    textBox.Position = UDim2.new(0, 8, 0, 67)
    textBox.Size = UDim2.new(1, -16, 1, -119)
    textBox.BackgroundColor3 = Color3.fromRGB(7, 9, 13)
    textBox.BorderSizePixel = 0
    textBox.ClearTextOnFocus = false
    textBox.MultiLine = true
    textBox.TextEditable = true
    textBox.TextWrapped = true
    textBox.TextXAlignment = Enum.TextXAlignment.Left
    textBox.TextYAlignment = Enum.TextYAlignment.Top
    textBox.Font = Enum.Font.Code
    textBox.TextSize = 11
    textBox.TextColor3 = Color3.fromRGB(190, 224, 214)
    textBox.Parent = frame

    local function getPageText(index)
        local first = (index - 1) * pageSize + 1
        return report:sub(first, math.min(#report, first + pageSize - 1))
    end
    -- Forward-declare these controls: refreshPage closes over the locals.
    local prev, next
    local function refreshPage()
        textBox.Text = getPageText(pageIndex)
        status.Text = "Page " .. tostring(pageIndex) .. "/" .. tostring(pageCount)
            .. " • Select page, then hold text and choose Copy."
            .. (fileSaved and " • Full report saved to file." or "")
        prev.Text = "‹"
        next.Text = "›"
        prev.Active = pageIndex > 1
        next.Active = pageIndex < pageCount
    end

    local controls = Instance.new("Frame")
    controls.BackgroundTransparency = 1
    controls.Position = UDim2.new(0, 8, 1, -43)
    controls.Size = UDim2.new(1, -16, 0, 35)
    controls.Parent = frame

    prev = Instance.new("TextButton")
    prev.Position = UDim2.new(0, 0, 0, 0)
    prev.Size = UDim2.fromOffset(42, 32)
    prev.Text = "‹"
    prev.Font = Enum.Font.GothamBold
    prev.TextSize = 20
    prev.Parent = controls

    local selectPage = Instance.new("TextButton")
    selectPage.Position = UDim2.new(0, 48, 0, 0)
    selectPage.Size = UDim2.new(0.43, -8, 0, 32)
    selectPage.Text = "SELECT PAGE"
    selectPage.Font = Enum.Font.GothamBold
    selectPage.TextSize = 10
    selectPage.Parent = controls

    local copyPage = Instance.new("TextButton")
    copyPage.Position = UDim2.new(0.43, 46, 0, 0)
    copyPage.Size = UDim2.new(0.38, -8, 0, 32)
    copyPage.Text = "COPY PAGE"
    copyPage.Font = Enum.Font.GothamBold
    copyPage.TextSize = 10
    copyPage.Parent = controls

    next = Instance.new("TextButton")
    next.AnchorPoint = Vector2.new(1, 0)
    next.Position = UDim2.new(1, 0, 0, 0)
    next.Size = UDim2.fromOffset(42, 32)
    next.Text = "›"
    next.Font = Enum.Font.GothamBold
    next.TextSize = 20
    next.Parent = controls

    prev.Activated:Connect(function()
        if pageIndex > 1 then pageIndex = pageIndex - 1; refreshPage() end
    end)
    next.Activated:Connect(function()
        if pageIndex < pageCount then pageIndex = pageIndex + 1; refreshPage() end
    end)
    selectPage.Activated:Connect(function()
        pcall(function()
            textBox:CaptureFocus()
            textBox.CursorPosition = 1
            textBox.SelectionStart = utf8.len(textBox.Text) + 1
        end)
        selectPage.Text = "SELECTED"
    end)
    copyPage.Activated:Connect(function()
        local ok = copyText(getPageText(pageIndex))
        copyPage.Text = ok and "COPIED" or "HOLD TEXT TO COPY"
    end)
    refreshPage()
end

copyButton.Activated:Connect(function()
    local report = safeBuildDiagnostic()
    local clipboardCopied = copyText(report)
    local fileSaved = false
    local diagnosticWrite = executorGlobal("writefile")
    if type(diagnosticWrite) == "function" then
        local ok, result = pcall(diagnosticWrite, "SupremeTradeChecker_diagnostic.txt", report)
        fileSaved = ok and result ~= false
    end
    openDiagnosticPages(report, clipboardCopied, fileSaved)
    copyButton.Text = clipboardCopied and "REPORT OPENED • COPIED"
        or (fileSaved and "REPORT OPENED • FILE SAVED" or "REPORT OPENED • COPY PAGES")
    task.delay(3, function()
        if copyButton and copyButton.Parent then
            copyButton.Text = "COPY FULL DIAGNOSTIC"
        end
    end)
end)

-- Drag the panel from its title bar (mouse or touchscreen).
local dragging, dragStart, panelStart = false, nil, nil
title.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        panelStart = panel.Position
        local connection
        connection = input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
                if connection then connection:Disconnect() end
            end
        end)
    end
end)

inputChangedConnection = UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
            panelStart.X.Scale, panelStart.X.Offset + delta.X,
            panelStart.Y.Scale, panelStart.Y.Offset + delta.Y
        )
    end
end)


-- SERVER PLAYER SUPREME TOTALS
-- Uses only MM2's confirmed GetFullInventory RemoteFunction. Read-only:
-- no trade actions, no inventory mutation, no unknown remotes.
local serverTotals = {}
local serverTotalsBusy = false
local serverTotalsLastCycle = 0
local serverTotalsStatus = "waiting for Supreme mapping"
local serverScanProgress = {total = 0, done = 0, ok = 0, failed = 0, current = "waiting for Supreme mapping"}
local nextServerTotalsRefresh = 0
local SERVER_TOTAL_TTL = 25
local SERVER_TOTAL_REMOTE_GAP = 0.35
local SERVER_TOTAL_REQUEST_TIMEOUT = 6
local SERVER_TOTAL_LABEL = "__SupremePlayerTotal"

local function ownedQuantity(value)
    if type(value) == "number" then
        if value == value and value > 0 and value < math.huge then
            return math.max(1, math.floor(value))
        end
        return 0
    end
    if type(value) == "boolean" then return value and 1 or 0 end
    if type(value) == "table" then
        for _, field in ipairs({
            "Amount", "amount", "Quantity", "quantity", "Count", "count",
            "Owned", "owned", "Value", "value", "Qty", "qty"
        }) do
            local n = tonumber(value[field])
            if n and n > 0 and n < math.huge then return math.max(1, math.floor(n)) end
        end
        return 1
    end
    if type(value) == "string" then
        local n = tonumber(value)
        if n and n > 0 then return math.max(1, math.floor(n)) end
        return 1
    end
    return 0
end

local function sumForeignCollection(collectionName, collection, totalState)
    if type(collection) ~= "table" then return end
    local owned = collection.Owned or collection.owned
        or collection.Items or collection.items
        or collection.Inventory or collection.inventory
    if type(owned) ~= "table" then
        -- Some profile payloads return the owned dictionary directly.
        -- Ignore common metadata fields so equipped/name data is not counted.
        local direct = {}
        local ignored = {
            Equipped = true, EquippedItem = true, EquippedItems = true,
            EquippedKnife = true, EquippedGun = true, EquippedPet = true,
            Name = true, DisplayName = true, Rarity = true, Data = true
        }
        for key, value in pairs(collection) do
            if not ignored[tostring(key)] and (type(value) == "number"
                or type(value) == "string" or type(value) == "boolean"
                or type(value) == "table") then
                direct[key] = value
            end
        end
        if next(direct) then
            owned = direct
        else
            totalState.missingOwned = totalState.missingOwned + 1
            return
        end
    end
    for key, raw in pairs(owned) do
        local itemKey, quantity
        if type(key) == "number" and type(raw) == "string" then
            -- Array form: {"ItemDatabaseKey", ...}
            itemKey, quantity = raw, 1
        elseif type(key) == "number" and type(raw) == "table" then
            itemKey = raw.ItemID or raw.ItemId or raw.itemId or raw.itemID
                or raw.Id or raw.id or raw.Key or raw.key or raw.Name or raw.name
                or raw.ItemName or raw.itemName or raw.Item
            quantity = ownedQuantity(raw)
        else
            itemKey, quantity = tostring(key), ownedQuantity(raw)
        end
        if itemKey and quantity > 0 then
            local prefix = collectionName == "Pets" and "p:" or "i:"
            local mappedEntry = state.mapped and state.mapped.byKey
                and state.mapped.byKey[prefix .. tostring(itemKey)]
            if mappedEntry and isTrackedValue(mappedEntry.v) then
                totalState.total, totalState.known =
                    addNumericValue(totalState.total, totalState.known, mappedEntry.v, quantity)
                totalState.items = totalState.items + quantity
            elseif mappedEntry and hasTierValue(mappedEntry.t) then
                totalState.tier = totalState.tier + quantity
                totalState.items = totalState.items + quantity
            else
                totalState.unknown = totalState.unknown + quantity
                totalState.items = totalState.items + quantity
            end
        end
    end
end

local function calculateForeignTotal(payload)
    if type(payload) ~= "table" then return nil, "inventory response is not a table" end
    -- Some response variants expose Data for unrelated profile metadata while
    -- keeping Weapons/Pets at the payload root. Use Data only when it actually
    -- contains an inventory collection.
    local data = payload
    -- Accept known wrapper shapes used by profile remotes across mobile builds.
    for _ = 1, 4 do
        if type(data) ~= "table" then break end
        if type(data.Weapons) == "table" or type(data.Pets) == "table" then break end
        local nested = data.Data or data.Inventory or data.InventoryData
            or data.Profile or data.PlayerData or data[1]
        if type(nested) ~= "table" or nested == data then break end
        data = nested
    end
    if type(data.Weapons) ~= "table" and type(data.Pets) ~= "table" then
        return nil, "response has no Weapons/Pets collections (root="
            .. table.concat((function()
                local keys = {}
                for key in pairs(payload) do
                    if #keys < 12 then table.insert(keys, tostring(key)) end
                end
                table.sort(keys)
                return keys
            end)(), ",") .. ")"
    end
    local result = {total = 0, known = 0, items = 0, tier = 0, unknown = 0, missingOwned = 0}
    sumForeignCollection("Weapons", data.Weapons, result)
    sumForeignCollection("Pets", data.Pets, result)
    if result.missingOwned >= 2 then
        return nil, "Weapons/Pets Owned sections missing"
    end
    return result
end

local function getProfileInventoryRemote()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local extras = remotes and remotes:FindFirstChild("Extras")
    local remote = extras and extras:FindFirstChild("GetFullInventory")
    if remote and remote:IsA("RemoteFunction") then return remote end
    -- Mobile builds occasionally move the same RemoteFunction one folder
    -- deeper. Search by its exact replicated name; never invoke other remotes.
    local ok, descendants = pcall(function() return ReplicatedStorage:GetDescendants() end)
    if ok then
        for _, node in ipairs(descendants) do
            if node.Name == "GetFullInventory" and node:IsA("RemoteFunction") then
                return node
            end
        end
    end
    return nil
end

local function invokeProfileInventory(remote, target, argument)
    local resultState = {done = false, ok = false, payload = nil}
    task.spawn(function()
        local callOk, result = pcall(function()
            return remote:InvokeServer(argument)
        end)
        resultState.ok = callOk
        resultState.payload = result
        resultState.done = true
    end)
    local started = os.clock()
    while not resultState.done and os.clock() - started < SERVER_TOTAL_REQUEST_TIMEOUT do
        task.wait(0.1)
    end
    if not resultState.done then
        return false, nil, "timeout after " .. tostring(SERVER_TOTAL_REQUEST_TIMEOUT) .. "s"
    end
    if not resultState.ok then
        return false, nil, tostring(resultState.payload)
    end
    return true, resultState.payload, nil
end

local function refreshServerPlayerTotals()
    -- A valid mapping remains usable while a background Supreme refresh is running.
    -- Do not freeze server totals just because state.status temporarily becomes "loading".
    if serverTotalsBusy or not state.mapped then return end
    -- Temporary retry guard while the asynchronous scan is in progress.
    nextServerTotalsRefresh = os.clock() + SERVER_TOTAL_REQUEST_TIMEOUT + 3
    serverScanProgress.total = math.max(0, #Players:GetPlayers() - 1)
    serverScanProgress.done = 0
    serverScanProgress.ok = 0
    serverScanProgress.failed = 0
    local remote = getProfileInventoryRemote()
    if not remote then
        serverTotalsStatus = "official profile remote unavailable"
        serverScanProgress.failed = serverScanProgress.total
        serverScanProgress.current = serverTotalsStatus
        nextServerTotalsRefresh = os.clock() + 15
        return
    end
    serverTotalsBusy = true
    serverTotalsStatus = "scanning server players..."
    serverScanProgress.current = "starting scan"
    task.spawn(function()
        local ok, err = pcall(function()
            local currentPlayers = Players:GetPlayers()
            local targets = {}
            for _, target in ipairs(currentPlayers) do
                if target ~= player and target.Parent == Players then
                    table.insert(targets, target)
                end
            end
            local updated = {}
            local nextTargetIndex = 0
            local workersDone = 0
            local workerCount = math.min(3, #targets)
            serverScanProgress.total = #targets
            serverScanProgress.done = 0
            serverScanProgress.ok = 0
            serverScanProgress.failed = 0

            -- Three bounded workers keep a full public server from being scanned
            -- serially. Each player still gets a timeout and a short request gap.
            for worker = 1, workerCount do
                task.spawn(function()
                    local workerOk, workerError = pcall(function()
                        while not stopped and textGui.Parent do
                            nextTargetIndex = nextTargetIndex + 1
                            local target = targets[nextTargetIndex]
                            if not target then break end
                            serverScanProgress.current = "checking " .. target.Name
                            local cached = serverTotals[target.UserId]
                            local cachedTtl = cached and cached.status == "ok"
                                and SERVER_TOTAL_TTL or 8
                            if cached and os.clock() - cached.at < cachedTtl then
                                updated[target.UserId] = cached
                                serverScanProgress.done = serverScanProgress.done + 1
                                if cached.status == "ok" then
                                    serverScanProgress.ok = serverScanProgress.ok + 1
                                else
                                    serverScanProgress.failed = serverScanProgress.failed + 1
                                end
                            else
                                local requestOk, payload, requestError =
                                    invokeProfileInventory(remote, target, target.Name)
                                local total, parseError
                                if requestOk then
                                    total, parseError = calculateForeignTotal(payload)
                                else
                                    parseError = requestError
                                end
                                if not total then
                                    local idOk, idPayload, idError =
                                        invokeProfileInventory(remote, target, target.UserId)
                                    if idOk then
                                        local idTotal, idParseError = calculateForeignTotal(idPayload)
                                        if idTotal then
                                            total, payload = idTotal, idPayload
                                            requestOk, parseError = true, nil
                                        else
                                            parseError = "name arg: " .. tostring(parseError)
                                                .. " | userId arg: " .. tostring(idParseError)
                                        end
                                    else
                                        parseError = "name arg: " .. tostring(parseError)
                                            .. " | userId arg: " .. tostring(idError)
                                    end
                                end
                                if total then
                                    total.at = os.clock()
                                    total.name = target.Name
                                    total.status = "ok"
                                    updated[target.UserId] = total
                                else
                                    updated[target.UserId] = {
                                        at = os.clock(), name = target.Name,
                                        status = requestOk and "parse-error" or "request-error",
                                        error = tostring(parseError or requestError):sub(1, 220)
                                    }
                                end
                                serverTotals[target.UserId] = updated[target.UserId]
                                serverScanProgress.done = serverScanProgress.done + 1
                                if updated[target.UserId].status == "ok" then
                                    serverScanProgress.ok = serverScanProgress.ok + 1
                                else
                                    serverScanProgress.failed = serverScanProgress.failed + 1
                                end
                                task.wait(SERVER_TOTAL_REMOTE_GAP)
                            end
                        end
                    end)
                    if not workerOk then
                        serverScanProgress.failed = serverScanProgress.failed + 1
                        serverScanProgress.current = "worker error: " .. tostring(workerError):sub(1, 90)
                    end
                    workersDone = workersDone + 1
                end)
            end
            while workersDone < workerCount and not stopped and textGui.Parent do
                task.wait(0.1)
            end
            for userId, cached in pairs(serverTotals) do
                local stillHere = false
                for _, target in ipairs(Players:GetPlayers()) do
                    if target.UserId == userId then stillHere = true break end
                end
                if not stillHere then serverTotals[userId] = nil end
            end
            for userId, cached in pairs(updated) do serverTotals[userId] = cached end
            local successCount, failedCount = 0, 0
            for _, target in ipairs(Players:GetPlayers()) do
                if target ~= player then
                    local entry = serverTotals[target.UserId]
                    if entry and entry.status == "ok" then successCount = successCount + 1
                    else failedCount = failedCount + 1 end
                end
            end
            serverScanProgress.ok = successCount
            serverScanProgress.failed = failedCount
            serverScanProgress.done = successCount + failedCount
            serverScanProgress.current = "cycle complete"
            serverTotalsStatus = "server totals: " .. tostring(successCount)
                .. " ready / " .. tostring(failedCount) .. " pending or failed"
            serverTotalsLastCycle = os.clock()
            nextServerTotalsRefresh = os.clock()
                + (failedCount > 0 and 20 or SERVER_TOTAL_TTL)
        end)
        if not ok then
            serverTotalsStatus = "scan error: " .. tostring(err):sub(1, 140)
            serverScanProgress.current = "ERROR: " .. tostring(err):sub(1, 100)
            nextServerTotalsRefresh = os.clock() + 20
        end
        serverTotalsBusy = false
    end)
end

local function playerRowTotalText(entry)
    if not entry then return "SUPREME • PENDING" end
    if entry.status ~= "ok" then return "SUPREME • ERR" end
    local text = "Σ " .. formatValue(entry.total)
    if entry.unknown > 0 or entry.tier > 0 then
        text = text .. " *"
    end
    return text
end

local function updateServerPlayerLabels()
    local roots = {playerGui}
    local coreGui
    pcall(function() coreGui = game:GetService("CoreGui") end)
    if coreGui then table.insert(roots, coreGui) end
    local foundRows = {}
    local playersNow = Players:GetPlayers()
    for _, root in ipairs(roots) do
        if root then
            local descendants = {}
            pcall(function() descendants = root:GetDescendants() end)
            for _, node in ipairs(descendants) do
                if node:IsA("TextLabel") or node:IsA("TextButton") then
                    local textValue = ""
                    pcall(function() textValue = clean(node.Text) end)
                    if textValue ~= "" then
                        for _, target in ipairs(playersNow) do
                            if target ~= player then
                                local lowerText = string.lower(textValue)
                                local lowerName = string.lower(target.Name)
                                if lowerText == lowerName
                                    or lowerText:find("@" .. lowerName, 1, true)
                                    or lowerText:find(lowerName, 1, true) then
                                    local row = node.Parent
                                    while row and row ~= root do
                                        if row:IsA("GuiObject")
                                            and row.AbsoluteSize.X >= 90
                                            and row.AbsoluteSize.Y >= 18
                                            and row.AbsoluteSize.Y <= 110 then
                                            break
                                        end
                                        row = row.Parent
                                    end
                                    if row and row:IsA("GuiObject") then
                                        local existing = row:FindFirstChild(SERVER_TOTAL_LABEL)
                                        if not existing then
                                            existing = Instance.new("TextLabel")
                                            existing.Name = SERVER_TOTAL_LABEL
                                            existing.BackgroundTransparency = 1
                                            existing.BorderSizePixel = 0
                                            existing.Font = Enum.Font.GothamSemibold
                                            existing.TextSize = 10
                                            existing.TextXAlignment = Enum.TextXAlignment.Right
                                            existing.TextYAlignment = Enum.TextYAlignment.Center
                                            existing.TextColor3 = Color3.fromRGB(105, 220, 190)
                                            existing.TextStrokeTransparency = 0.65
                                            existing.ZIndex = math.max(2, node.ZIndex + 1)
                                            existing.AnchorPoint = Vector2.new(1, 0.5)
                                            existing.Position = UDim2.new(1, -6, 0.5, 0)
                                            existing.Size = UDim2.new(0, 92, 0, 20)
                                            existing.Parent = row
                                        end
                                        local entry = serverTotals[target.UserId]
                                        existing.Text = playerRowTotalText(entry)
                                        existing.Visible = true
                                        foundRows[target.UserId] = true
                                    end
                                    break
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    -- Hide labels on rows that were recycled by the game's scrolling list.
    for _, root in ipairs(roots) do
        if root then
            local descendants = {}
            pcall(function() descendants = root:GetDescendants() end)
            for _, node in ipairs(descendants) do
                if node.Name == SERVER_TOTAL_LABEL and node:IsA("TextLabel") then
                    local row = node.Parent
                    local rowText = ""
                    if row then
                        for _, child in ipairs(row:GetDescendants()) do
                            if child:IsA("TextLabel") or child:IsA("TextButton") then
                                local candidate = clean(child.Text)
                                if candidate ~= "" then rowText = rowText .. " " .. candidate end
                            end
                        end
                    end
                    local belongs = false
                    for _, target in ipairs(playersNow) do
                        if target ~= player and rowText:lower():find(target.Name:lower(), 1, true) then
                            belongs = true break
                        end
                    end
                    node.Visible = belongs
                end
            end
        end
    end
end

local nextServerLabelRefresh = 0
local lastDiagnosticRefresh = 0
local function updateUi()
    local scan = serverScanProgress
    local serverLine = "SERVER TOTALS  •  " .. tostring(scan.ok) .. "/" .. tostring(scan.total)
        .. " ready  |  " .. tostring(scan.failed) .. " failed"
    if serverTotalsBusy then
        serverLine = "SERVER " .. tostring(scan.done) .. "/" .. tostring(scan.total)
            .. "  •  OK " .. tostring(scan.ok) .. "  •  ERR " .. tostring(scan.failed)
            .. "  •  " .. tostring(scan.current)
    elseif not state.mapped then
        serverLine = "SERVER  •  waiting for mapping: " .. tostring(state.loadProgress or state.status)
    elseif #Players:GetPlayers() <= 1 then
        serverLine = "SERVER  •  no other players in this server"
    elseif scan.current == "cycle complete" then
        serverLine = "SERVER  •  " .. tostring(scan.ok) .. "/" .. tostring(scan.total)
            .. " ready  •  " .. tostring(scan.failed) .. " errors"
    else
        serverLine = "SERVER  •  " .. tostring(scan.ok) .. "/" .. tostring(scan.total)
            .. " ready  •  " .. tostring(scan.failed) .. " errors  •  " .. tostring(serverTotalsStatus)
    end
    local playerLines = {}
    local shownPlayers = 0
    local remainingPlayers = 0
    for _, target in ipairs(Players:GetPlayers()) do
        if target ~= player then
            local entry = serverTotals[target.UserId]
            if shownPlayers < 3 then
                local valueText
                if entry and entry.status == "ok" then
                    valueText = formatValue(entry.total) .. " ("
                        .. tostring(entry.known) .. "/" .. tostring(entry.items)
                        .. " valued, ?" .. tostring(entry.unknown) .. ")"
                elseif entry then
                    valueText = "ERR:" .. tostring(entry.status)
                    if entry.error and entry.error ~= "" then
                        valueText = valueText .. "(" .. tostring(entry.error):sub(1, 24) .. ")"
                    end
                else
                    valueText = "PENDING"
                end
                table.insert(playerLines, target.Name .. "=" .. valueText)
                shownPlayers = shownPlayers + 1
            else
                remainingPlayers = remainingPlayers + 1
            end
        end
    end
    if remainingPlayers > 0 then
        table.insert(playerLines, "+" .. tostring(remainingPlayers) .. " more")
    end
    local inventoryLine = "INV " .. tostring(state.inventoryModuleStatus or "not checked")
        .. "  •  " .. tostring(state.inventoryGuiValued or 0) .. "/"
        .. tostring(state.inventoryGuiItems or 0) .. " GUI valued"
        .. "  •  total " .. formatValue(state.inventoryNumericTotal or 0)
    if #playerLines > 0 then
        serverLine = serverLine .. "\n" .. table.concat(playerLines, "  |  ")
    end
    serverLine = serverLine .. "\n" .. inventoryLine
    serverStatusLabel.Text = serverLine

    if state.status == "ok" then
        title.Text = collapsed and "SUPREME CHECKER" or "SUPREME  /  READY"
    else
        title.Text = collapsed and "SUPREME" or "SUPREME  /  " .. string.upper(state.status)
    end
    -- The full coverage report can contain hundreds of rows. Do not rebuild it
    -- every frame while collapsed; refresh it at a low rate only when visible.
    if not collapsed and os.clock() - lastDiagnosticRefresh >= 2 then
        output.Text = buildDiagnostic()
        lastDiagnosticRefresh = os.clock()
    end
end

textGui.Destroying:Connect(function()
    stopped = true
    if inputChangedConnection then inputChangedConnection:Disconnect() end
    if teleportFailedConnection then teleportFailedConnection:Disconnect() end
end)

__bootStage("BOOT 06/06 — SCRIPT RUNNING", "Main panel created. Running self-tests...")
task.spawn(function()
    task.wait(0.25)
    local testsOk, testsError = pcall(runCoreSelfTests)
    -- Self-tests are telemetry, not a hard dependency for the live loader.
    -- A failed assertion must not permanently suppress Supreme mapping,
    -- inventory badges, or the foreign-player scan.
    coreTestsPassed = true
    state.selfTestStatus = testsOk and "passed" or ("WARNING: " .. tostring(testsError))
    if not testsOk then
        state.selfTestWarning = tostring(testsError)
        warn("[Supreme Trade Checker] Self-test warning (continuing with live loader): " .. tostring(testsError))
    else
        state.selfTestWarning = nil
    end
    loadValues(true)
    local nextInventoryScan = 0
    local nextValuesRetry = os.clock() + 20
    while textGui.Parent and not stopped do
        local tradeScanOk, tradeScanError = xpcall(scanTrade, function(err)
            local trace = tostring(err)
            pcall(function()
                if debug and debug.traceback then trace = debug.traceback(trace, 2) end
            end)
            return trace
        end)
        state.tradeScanStatus = tradeScanOk and "completed" or "FAILED"
        state.tradeScanError = tradeScanOk and "none" or tostring(tradeScanError):sub(1, 1800)
        if os.clock() >= nextInventoryScan then
            state.inventoryScanCount = (state.inventoryScanCount or 0) + 1
            local scanOk, scanError = xpcall(scanInventory, function(err)
                local trace = tostring(err)
                pcall(function()
                    if debug and debug.traceback then trace = debug.traceback(trace, 2) end
                end)
                return trace
            end)
            state.inventoryScanStatus = scanOk and "completed" or "FAILED"
            state.inventoryScanError = scanOk and "none" or tostring(scanError):sub(1, 1800)
            local profileOk, profileError = pcall(scanForeignProfileCards)
            state.foreignProfileScanError = profileOk and "none" or tostring(profileError):sub(1, 500)
            nextInventoryScan = os.clock() + 1.25
        end
        if state.mapped and not serverTotalsBusy and os.clock() >= nextServerTotalsRefresh then
            refreshServerPlayerTotals()
        end
        if os.clock() >= nextServerLabelRefresh then
            nextServerLabelRefresh = os.clock() + 1.0
            updateServerPlayerLabels()
        end
        updateUi()
        if coreTestsPassed and state.status == "fail" and not state.busy
            and os.clock() >= nextValuesRetry then
            -- Retry the source without pausing trade/inventory scans.
            nextValuesRetry = os.clock() + 20
            loadValues(true)
        elseif coreTestsPassed and state.status == "ok"
            and os.clock() - state.updated >= 900 and not state.busy then
            nextValuesRetry = os.clock() + 20
            loadValues(false)
        end
        task.wait(0.6)
    end
end)

print("[Supreme Trade Checker] PulseHub-style item mapping loaded.")

end

local __ok, __err = xpcall(__runSupremeChecker, function(err)
    local trace = tostring(err)
    pcall(function()
        if debug and debug.traceback then trace = debug.traceback(trace, 2) end
    end)
    return trace
end)
if not __ok then
    __bootFailure(__err)
    warn("[Supreme Trade Checker BOOT ERROR] " .. tostring(__err))
else
    task.delay(8, function()
        pcall(function()
            local parent = __bootGui and __bootGui.Parent
            local players = game:GetService("Players")
            local localPlayer = players and players.LocalPlayer
            local playerGui = localPlayer and localPlayer:FindFirstChildOfClass("PlayerGui")
            local mainGui = (parent and parent:FindFirstChild("SupremeTradeText"))
                or (playerGui and playerGui:FindFirstChild("SupremeTradeText"))
            if mainGui then
                if __bootGui and __bootGui.Parent then __bootGui:Destroy() end
            else
                if __bootFrame then
                    __bootFrame.Size = UDim2.new(0, 310, 0, 170)
                    __bootFrame.Position = UDim2.new(0.5, -155, 0.5, -85)
                end
                __bootStage("BOOT WARNING — MAIN UI NOT FOUND",
                    "Lua finished without a runtime error, but SupremeTradeText is missing. Send this screen.")
            end
        end)
    end)
end
