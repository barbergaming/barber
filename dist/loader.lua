local source = "https://raw.githubusercontent.com/barbergaming/barber/main/dist/"

-- shows a message on screen (the console is hard to reach on mobile) and in the console
local function notify(text, is_error)
    (is_error and warn or print)("juju.lol reborn: " .. text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "juju.lol reborn",
            Text = tostring(text):sub(1, 180),
            Duration = is_error and 10 or 4,
        })
    end)
end

getgenv().JUJU_TRACE = false
getgenv().JUJU_DEBUG = false
getgenv().JUJU_DEV = nil

getgenv().JUJU_ASSET = function(name)
    local ok, body = pcall(game.HttpGet, game, source .. (name:gsub(" ", "%%20")))
    if ok and body and #body > 0 then
        return body
    end
end

local http = game:GetService("HttpService")
local market = game:GetService("MarketplaceService")

local function fetch(name)
    local ok, body = pcall(game.HttpGet, game, source .. name .. "?t=" .. os.time())
    if ok and body and #body > 0 then
        return body
    end
end

local ok, index = pcall(function()
    return http:JSONDecode(fetch("index.json") or "{}")
end)

if not ok then
    index = {}
end

local placeName = ""
pcall(function()
    placeName = market:GetProductInfo(game.PlaceId).Name:lower()
end)

local copy = nil
local copyFile = nil

for id, info in pairs(index) do
    local matched = table.find(info.places or {}, game.PlaceId) or table.find(info.games or {}, game.GameId)
    if not matched then
        for _, name in ipairs(info.names or {}) do
            if placeName:find(name, 1, true) then
                matched = true
                break
            end
        end
    end
    if matched then
        copy = id
        copyFile = info.file
        break
    end
end

-- Hypershot by what it contains, in case the place id or name in index.json does not match this server
if not copy and index["hypershot"] then
    local entities = workspace:WaitForChild("Entities", 5)
    local modules = game:GetService("ReplicatedStorage"):FindFirstChild("Modules")

    if entities and modules and modules:FindFirstChild("NetworkModule2") then
        copy = "hypershot"
        copyFile = index["hypershot"].file
        notify("hypershot detected by its contents (PlaceId " .. game.PlaceId .. " is not in index.json)")
    end
end

getgenv().JUJU_COPY = copy

local file = copy and (copyFile or "juju.lua") or "universal.lua"
local body = fetch(file)

if not body then
    return notify("failed to download " .. file .. " from " .. source .. " (check the repository path and that dist/ is uploaded)", true)
end

local chunk, err = loadstring(body)
if not chunk then
    return notify("could not compile " .. file .. ": " .. tostring(err), true)
end

notify("loading " .. (copy or "universal") .. " build")

local ran, failure = xpcall(chunk, function(e)
    return debug.traceback(tostring(e), 2)
end)

if not ran then
    notify("runtime error while starting: " .. tostring(failure):sub(1, 120), true)
    warn(failure)
end
