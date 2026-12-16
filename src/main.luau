repeat task.wait() until game:IsLoaded()

local base = getbase()
local FVariables = {}
local offsets = _G.custom_offsets or "https://getvexor.fyi/fflags.hpp"

local prefix_types = {
    DFFlag = "boolean", FFlag = "boolean", SFFlag = "boolean",
    DFInt  = "number",  FInt  = "number",  SFInt  = "number",
    DFLog  = "number",  FLog  = "number",
    DFString = "string", FString = "string", SFString = "string",
}

local function strip_prefix(fvar)
    for prefix, ftype in prefix_types do
        if fvar:sub(1, #prefix) == prefix then
            return fvar:sub(#prefix + 1), ftype
        end
    end
    return fvar, "unknown"
end

local function ends_with(s, suf)
    return #s >= #suf and s:sub(-#suf) == suf
end

local string_suffixes = {
    "Url", "URL", "Uri", "URI", "Urls", "URLs", "ServerUrl", "UrlEndpoint",
    "Endpoint", "Host", "HostName", "Domain", "FilePath", "Directory",
    "Namespace", "Token", "Secret", "Prefix", "Suffix",
}
local string_contains = { "Url", "URL", "Endpoint", "OverrideUrl", "HostName" }

local number_suffixes = {
    "Ms", "MS", "Millis", "Milliseconds", "Micros", "Us", "Seconds", "Secs", "Sec",
    "Hz", "Count", "Size", "Bytes", "KiB", "KB", "MB", "MiB", "Bits", "Capacity",
    "Percent", "Percentage", "HundredthsPercent", "HundredthsPercentage",
    "Thousandths", "Permille", "Permyriad", "BasisPoints",
    "Rate", "Interval", "Max", "Min", "Limit", "Threshold", "Timeout", "Delay",
    "Duration", "Attempts", "Retries", "Retry", "Tries", "Budget", "Depth",
    "Factor", "Scale", "Alpha", "Beta", "Gamma", "Gain", "Constant", "Multiplier",
    "Step", "Radius", "Distance", "Speed", "Angle", "Deg", "Degrees", "Weight",
    "Fraction", "Ratio", "Chance", "Probability", "Priority", "Index", "Num", "Den",
    "Version", "Id", "ID", "Amount", "Total", "Batch", "Threads", "ThreadCount",
    "Port", "Period",
}

local boolean_prefixes = {
    "Enable", "Enabled", "Disable", "Disabled", "Allow", "Deny", "Use", "UseNew",
    "Is", "Has", "Have", "Can", "Should", "Will", "With", "Without", "Always", "Never",
    "Force", "Ignore", "Skip", "Prefer", "Require", "Support", "Show", "Hide",
    "Include", "Exclude", "Log", "Debug", "Telemetry", "Test",
}

local boolean_suffixes = {
    "Enabled", "Disabled", "Log", "Logs", "Flag", "Test", "Dev", "Rollout", "Always", "Never",
}

local type_overrides = {}

local function detect_type(name)
    local _, ptype = strip_prefix(name)
    if ptype ~= "unknown" then return ptype end

    if type_overrides[name] then return type_overrides[name] end

    for _, s in string_suffixes do
        if ends_with(name, s) then return "string" end
    end
    for _, s in string_contains do
        if name:find(s, 1, true) then return "string" end
    end

    for _, s in number_suffixes do
        if ends_with(name, s) then return "number" end
    end

    for _, p in boolean_prefixes do
        if name:sub(1, #p) == p then return "boolean" end
    end
    for _, s in boolean_suffixes do
        if ends_with(name, s) then return "boolean" end
    end

    return "boolean"
end

local function luau_setfflag(name, fflag_type, value)
    if not name then error("no name argument") end
    if value == nil and fflag_type ~= nil then
        fflag_type, value = nil, fflag_type
    end

    local bare, ptype = strip_prefix(name)
    name = bare
    fflag_type = fflag_type or (ptype ~= "unknown" and ptype) or detect_type(name)

    local address = FVariables[name]
    if not address then
        warn("invalid fflag "..tostring(name))
        return
    end

    local success = pcall(function()
        if fflag_type == "boolean" then
            memory_write("byte", base + address, (value == true or value == "True" or value == 1 or value == "1") and 1 or 0)
        elseif fflag_type == "double" then
            memory_write("double", base + address, tonumber(value))
        elseif fflag_type == "int" then
            memory_write("int", base + address, tonumber(value))
        elseif fflag_type == "number" then
            if tostring(value):match("%.%d") then
                memory_write("double", base + address, tonumber(value))
            else
                memory_write("int", base + address, tonumber(value))
            end
        elseif fflag_type == "string" then
            memory_write("string", base + address, tostring(value))
        end
    end)

    if not success then
        warn("invalid fflag or syntax is wrong")
    end
end

local function luau_getfflag(name, fflag_type)
    if not name then error("no name argument") end
    local bare, ptype = strip_prefix(name)
    name = bare
    fflag_type = fflag_type or (ptype ~= "unknown" and ptype) or detect_type(name)

    local address = FVariables[name]
    if not address then
        return nil
    end

    local success, result = pcall(function()
        if fflag_type == "boolean" then
            return memory_read("byte", base + address) == 1
        elseif fflag_type == "double" then
            return memory_read("double", base + address)
        elseif fflag_type == "int" then
            return memory_read("int", base + address)
        elseif fflag_type == "number" then
            return memory_read("int", base + address)
        elseif fflag_type == "string" then
            return memory_read("string", base + address)
        end
        return nil
    end)

    if not success then return nil end
    return result
end

local success, result = pcall(function()
    return httpget(offsets)
end)

if success and result then
    for line in result:gmatch("[^\r\n]+") do
        local name, offset = line:match("uintptr_t%s+([%w_]+)%s*=%s*0x(%x+)")
        if name and offset then
            FVariables[name] = tonumber(offset, 16)
        end
    end
end

_G.luau_setfflag = luau_setfflag
_G.luau_getfflag = luau_getfflag
_G.custom_offsets = nil
