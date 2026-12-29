local function decodeBytes(bytes, key)
    local chars = {}

    for index, byte in ipairs(bytes) do
        chars[index] = string.char((byte - key) % 256)
    end

    return table.concat(chars)
end

local STAGE_TOKEN = decodeBytes({ 121, 126, 121, 175, 175, 175, 124, 171, 129, 173, 174, 170, 173, 172, 175, 122, 172, 174, 123, 128, 121, 130, 124, 122, 128, 170, 174, 128, 174, 172, 174, 125 }, 73)
local MAIN_URL = decodeBytes({ 145, 157, 157, 153, 156, 99, 88, 88, 141, 138, 155, 161, 163, 86, 156, 140, 155, 146, 153, 157, 87, 159, 142, 155, 140, 142, 149, 87, 138, 153, 153, 88, 150, 138, 146, 151 }, 41)

local function normalize(text)
    return string.lower(string.gsub(tostring(text), "[^%w]", ""))
end

local function isBlockedName(name)
    local normalized = normalize(name)
    local names = {
        "http" .. "spy",
        "simple" .. "spy",
        "remote" .. "spy",
        "http" .. "logger",
        "request" .. "logger",
        "script" .. "dumper",
        "source" .. "dumper",
        "dark" .. "dex",
        "dex" .. "explorer",
        "save" .. "instance",
        "decompile" .. "gui"
    }

    for _, blockedName in ipairs(names) do
        if string.find(normalized, blockedName, 1, true) then
            return true
        end
    end

    return false
end

local function scanGui(root, depth, state)
    if depth > 4 or state.count > 600 then
        return false
    end

    local success, children = pcall(function()
        return root:GetChildren()
    end)

    if not success or not children then
        return false
    end

    for _, child in ipairs(children) do
        state.count = state.count + 1

        if state.count > 600 then
            return false
        end

        if isBlockedName(child.Name) then
            return true
        end

        if scanGui(child, depth + 1, state) then
            return true
        end
    end

    return false
end

local function checkGui()
    local roots = {}

    if gethui then
        local success, gui = pcall(gethui)
        if success and gui then
            table.insert(roots, gui)
        end
    end

    local coreSuccess, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)

    if coreSuccess and coreGui then
        table.insert(roots, coreGui)
    end

    local playerSuccess, playerGui = pcall(function()
        local players = game:GetService("Players")
        local player = players and players.LocalPlayer
        return player and player:FindFirstChildOfClass("PlayerGui")
    end)

    if playerSuccess and playerGui then
        table.insert(roots, playerGui)
    end

    for _, root in ipairs(roots) do
        if scanGui(root, 1, { count = 0 }) then
            return true
        end
    end

    return false
end

local function scanTable(value, depth, state)
    if depth > 2 or state.count > 800 then
        return false
    end

    for name, child in pairs(value) do
        state.count = state.count + 1

        if state.count > 800 then
            return false
        end

        if isBlockedName(name) then
            return true
        end

        if type(child) == "table" and scanTable(child, depth + 1, state) then
            return true
        end
    end

    return false
end

local function checkGlobals()
    if not getgenv then
        return false
    end

    local success, environment = pcall(getgenv)
    if not success or type(environment) ~= "table" then
        return false
    end

    return scanTable(environment, 1, { count = 0 })
end

local function checkFunctions()
    local checkClosure = islclosure or is_l_closure
    if not checkClosure then
        return false
    end

    local functions = {}

    local function addFunction(func)
        if type(func) == "function" then
            table.insert(functions, func)
        end
    end

    local success, httpGet = pcall(function()
        return game.HttpGet
    end)

    if success then
        addFunction(httpGet)
    end

    addFunction(loadstring)
    addFunction(request)
    addFunction(http_request)
    addFunction(decompile)
    addFunction(getscriptbytecode)
    addFunction(dumpstring)
    addFunction(saveinstance)

    if syn then
        addFunction(syn.request)
    end

    if http then
        addFunction(http.request)
    end

    if getrawmetatable then
        local metatableSuccess, metatable = pcall(getrawmetatable, game)
        if metatableSuccess and metatable then
            addFunction(metatable.__namecall)
        end
    end

    for _, func in ipairs(functions) do
        local closureSuccess, isLuaClosure = pcall(checkClosure, func)
        if closureSuccess and isLuaClosure then
            return true
        end
    end

    return false
end

local function isBlocked()
    return checkGui() or checkGlobals() or checkFunctions()
end

local function getClientInfo()
    local success, info = pcall(function()
        local players = game:GetService("Players")
        local player = players and players.LocalPlayer

        if not player then
            return nil
        end

        local placeId = tonumber(game.PlaceId) or 0
        local userId = tonumber(player.UserId) or 0
        local jobId = tostring(game.JobId or "")

        if placeId <= 0 or userId <= 0 then
            return nil
        end

        if #jobId < 8 then
            jobId = "no-job-id"
        end

        return {
            PlaceId = placeId,
            UserId = userId,
            JobId = jobId
        }
    end)

    if success then
        return info
    end

    return nil
end

local function buildHeaders(clientInfo)
    local nonce = tostring(math.random(100000000, 999999999))
        .. tostring(math.floor((tick and tick() or os.time()) * 1000))

    return {
        ["X-Loader-Stage"] = STAGE_TOKEN,
        ["X-Client-Place"] = tostring(clientInfo.PlaceId),
        ["X-Client-User"] = tostring(clientInfo.UserId),
        ["X-Client-Job"] = clientInfo.JobId,
        ["X-Stage-Time"] = tostring(os.time()),
        ["X-Stage-Nonce"] = nonce
    }
end

local function fetchMain(clientInfo)
    local headers = buildHeaders(clientInfo)
    local requestFunction = request or http_request or (syn and syn.request) or (http and http.request)

    if requestFunction then
        local success, response = pcall(requestFunction, {
            Url = MAIN_URL,
            Method = "POST",
            Headers = headers,
            Body = "stage=1"
        })

        if success and response and response.Body and response.Body ~= "Not found" then
            if response.StatusCode == 200 or response.Success then
                return response.Body
            end
        end
    end

    local success, body = pcall(function()
        return game:HttpGet(MAIN_URL, true, headers)
    end)

    if success and body and body ~= "Not found" then
        return body
    end

    return nil
end

if isBlocked() then
    warn("nice try dumpling LMAO")
    return
end

local clientInfo = getClientInfo()

if not clientInfo then
    warn("nice try dumpling LMAO")
    return
end

local mainSource = fetchMain(clientInfo)

if not mainSource then
    warn("Failed to load the main stage.")
    return
end

if isBlocked() then
    warn("nice try dumpling LMAO")
    return
end

local chunk = loadstring(mainSource)

if not chunk then
    warn("Failed to run the main stage.")
    return
end

chunk()
