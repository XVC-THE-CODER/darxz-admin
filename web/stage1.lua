local STAGE_TOKEN = "5dc547f9dbce798c9d1005f02e6052bf"
local MAIN_URL = "https://darxz-script.vercel.app/main"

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
        "dex" .. "explorer"
    }

    for _, blockedName in ipairs(names) do
        if string.find(normalized, blockedName, 1, true) then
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

    local success, coreGui = pcall(function()
        return game:GetService("CoreGui")
    end)

    if success and coreGui then
        table.insert(roots, coreGui)
    end

    for _, root in ipairs(roots) do
        local childrenSuccess, children = pcall(function()
            return root:GetChildren()
        end)

        if childrenSuccess and children then
            for _, child in ipairs(children) do
                if isBlockedName(child.Name) then
                    return true
                end
            end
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

    for name in pairs(environment) do
        if isBlockedName(name) then
            return true
        end
    end

    return false
end

local function checkHook()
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
    return checkGui() or checkGlobals() or checkHook()
end

local function fetchMain()
    local headers = {
        ["X-Loader-Stage"] = STAGE_TOKEN
    }

    local requestFunction = request or http_request or (syn and syn.request) or (http and http.request)

    if requestFunction then
        local success, response = pcall(requestFunction, {
            Url = MAIN_URL,
            Method = "GET",
            Headers = headers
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
    warn("Pemeriksaan awal tidak lolos. Proses dihentikan, masuk ulang lalu coba lagi.")
    return
end

local mainSource = fetchMain()

if not mainSource then
    warn("Tahap utama gagal diambil.")
    return
end

if isBlocked() then
    warn("Pemeriksaan awal tidak lolos. Proses dihentikan, masuk ulang lalu coba lagi.")
    return
end

local chunk = loadstring(mainSource)

if not chunk then
    warn("Tahap utama gagal dijalankan.")
    return
end

chunk()
