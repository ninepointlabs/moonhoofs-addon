-- SavedVariables for Moonhoof's Addon.
local _, ns = ...

local DB = {}
ns.DB = DB

DB.SCHEMA = 1

local function deepDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then target[k] = {} end
            deepDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end
DB.deepDefaults = deepDefaults

DB.accountDefaults = {
    schema = DB.SCHEMA,
    debug = false,
}

DB.charDefaults = {
    schema = DB.SCHEMA,
    buffBar = {
        enabled = true,
        locked = false,
        point = nil,
        driveby = true,
        includePets = false,
        refreshSeconds = 0,
    },
    motw = {
        enabled = true,
        key = nil,
        mod = "shift",
    },
    thorns = {
        enabled = true,
        key = nil,
        mod = "shift",
    },
}

function DB.Init(account, char)
    account = deepDefaults(account or {}, DB.accountDefaults)
    char = deepDefaults(char or {}, DB.charDefaults)
    DB.global, DB.char = account, char
    ns.db = { global = account, char = char }
    return account, char
end
