local TestLib = {}

-- Provide fallback JSON support for pure Lua test runner if _G.json does not exist
if not _G.json then
    local Json = {}
    local function encodeValue(val)
        local t = type(val)
        if t == "nil" then
            return "null"
        elseif t == "boolean" or t == "number" then
            return tostring(val)
        elseif t == "string" then
            local escaped = val:gsub('\\', '\\\\'):gsub('"', '\\"'):gsub('\n', '\\n'):gsub('\r', '\\r'):gsub('\t', '\\t')
            return '"' .. escaped .. '"'
        elseif t == "table" then
            local isArray = true
            local count = 0
            for k, _ in pairs(val) do
                count = count + 1
                if type(k) ~= "number" or k <= 0 or math.floor(k) ~= k then
                    isArray = false
                end
            end
            if count == 0 then
                return "{}"
            end
            if isArray and val[1] ~= nil then
                local parts = {}
                for i = 1, #val do
                    table.insert(parts, encodeValue(val[i]))
                end
                return "[" .. table.concat(parts, ",") .. "]"
            else
                local parts = {}
                local keys = {}
                for k in pairs(val) do table.insert(keys, tostring(k)) end
                table.sort(keys)
                for _, k in ipairs(keys) do
                    local v = val[k] or val[tonumber(k)]
                    table.insert(parts, string.format('"%s":%s', k, encodeValue(v)))
                end
                return "{" .. table.concat(parts, ",") .. "}"
            end
        else
            return "null"
        end
    end

    function Json.encode(val)
        return encodeValue(val)
    end

    function Json.decode(str)
        if type(str) ~= "string" then return nil end
        local pos = 1
        local len = #str

        local function skipWs()
            while pos <= len do
                local c = str:sub(pos, pos)
                if c == ' ' or c == '\t' or c == '\r' or c == '\n' then
                    pos = pos + 1
                else
                    break
                end
            end
        end

        local parseValue

        local function parseString()
            pos = pos + 1 -- skip opening quote
            local chars = {}
            while pos <= len do
                local c = str:sub(pos, pos)
                if c == '"' then
                    pos = pos + 1
                    return table.concat(chars)
                elseif c == '\\' then
                    pos = pos + 1
                    local esc = str:sub(pos, pos)
                    if esc == 'n' then table.insert(chars, '\n')
                    elseif esc == 'r' then table.insert(chars, '\r')
                    elseif esc == 't' then table.insert(chars, '\t')
                    else table.insert(chars, esc) end
                    pos = pos + 1
                else
                    table.insert(chars, c)
                    pos = pos + 1
                end
            end
            error("Unterminated string")
        end

        local function parseNumber()
            local start = pos
            if str:sub(pos, pos) == '-' then pos = pos + 1 end
            while pos <= len and str:sub(pos, pos):match("[%d%.eE%+-]") do
                pos = pos + 1
            end
            local numStr = str:sub(start, pos - 1)
            local num = tonumber(numStr)
            if not num then error("Invalid number: " .. numStr) end
            return num
        end

        local function parseArray()
            pos = pos + 1 -- skip '['
            local arr = {}
            skipWs()
            if pos <= len and str:sub(pos, pos) == ']' then
                pos = pos + 1
                return arr
            end
            while pos <= len do
                local item = parseValue()
                table.insert(arr, item)
                skipWs()
                local c = str:sub(pos, pos)
                if c == ']' then
                    pos = pos + 1
                    return arr
                elseif c == ',' then
                    pos = pos + 1
                    skipWs()
                else
                    error("Expected ',' or ']' in array at " .. pos)
                end
            end
            error("Unterminated array")
        end

        local function parseObject()
            pos = pos + 1 -- skip '{'
            local obj = {}
            skipWs()
            if pos <= len and str:sub(pos, pos) == '}' then
                pos = pos + 1
                return obj
            end
            while pos <= len do
                skipWs()
                if str:sub(pos, pos) ~= '"' then
                    error("Expected string key in object at " .. pos)
                end
                local key = parseString()
                skipWs()
                if str:sub(pos, pos) ~= ':' then
                    error("Expected ':' after key at " .. pos)
                end
                pos = pos + 1 -- skip ':'
                skipWs()
                local val = parseValue()
                obj[key] = val
                skipWs()
                local c = str:sub(pos, pos)
                if c == '}' then
                    pos = pos + 1
                    return obj
                elseif c == ',' then
                    pos = pos + 1
                    skipWs()
                else
                    error("Expected ',' or '}' in object at " .. pos)
                end
            end
            error("Unterminated object")
        end

        parseValue = function()
            skipWs()
            if pos > len then error("Unexpected end of JSON") end
            local c = str:sub(pos, pos)
            if c == '{' then
                return parseObject()
            elseif c == '[' then
                return parseArray()
            elseif c == '"' then
                return parseString()
            elseif c == 't' and str:sub(pos, pos + 3) == "true" then
                pos = pos + 4
                return true
            elseif c == 'f' and str:sub(pos, pos + 4) == "false" then
                pos = pos + 5
                return false
            elseif c == 'n' and str:sub(pos, pos + 3) == "null" then
                pos = pos + 4
                return nil
            elseif c == '-' or c:match("%d") then
                return parseNumber()
            else
                error("Unexpected character in JSON: " .. c .. " at " .. pos)
            end
        end

        local status, result = pcall(function()
            local res = parseValue()
            return res
        end)
        if status then
            return result
        else
            return nil
        end
    end

    _G.json = Json
end

local passed = 0
local failed = 0
local errors = {}

function TestLib.assertEqual(actual, expected, msg)
    if actual ~= expected then
        error(string.format("%s: expected %s, got %s", msg or "assertion failed", tostring(expected), tostring(actual)), 2)
    end
end

function TestLib.assertTrue(actual, msg)
    if not actual then
        error(string.format("%s: expected true, got %s", msg or "assertion failed", tostring(actual)), 2)
    end
end

function TestLib.assertFalse(actual, msg)
    if actual then
        error(string.format("%s: expected false, got %s", msg or "assertion failed", tostring(actual)), 2)
    end
end

function TestLib.assertNear(actual, expected, tolerance, msg)
    local tol = tolerance or 1e-6
    if math.abs(actual - expected) > tol then
        error(string.format("%s: expected %s (+-%s), got %s", msg or "assertion failed", tostring(expected), tostring(tol), tostring(actual)), 2)
    end
end

function TestLib.assertTableLength(tbl, length, msg)
    local count = 0
    if tbl then
        for _ in pairs(tbl) do
            count = count + 1
        end
    end
    if count ~= length then
        error(string.format("%s: expected length %d, got %d", msg or "assertion failed", length, count), 2)
    end
end

-- Mock FiveM globals for test runner
if not _G.exports then
    local registeredExports = {}
    local uvimExports = {}
    _G.exports = setmetatable({
        uvim = uvimExports
    }, {
        __call = function(_, name, fn)
            registeredExports[name] = fn
            uvimExports[name] = fn
        end,
        __index = function(_, res)
            if res == 'uvim' then return uvimExports end
            return setmetatable({}, {
                __index = function(_, fnName)
                    return function(...) return true end
                end
            })
        end
    })
end

if not _G.TriggerEvent then
    _G.TriggerEvent = function(...) end
end

if not _G.TriggerClientEvent then
    _G.TriggerClientEvent = function(...) end
end

if not _G.GetResourceState then
    _G.GetResourceState = function(...) return 'started' end
end

function TestLib.test(name, fn)
    local status, err = pcall(fn)
    if status then
        passed = passed + 1
        io.write(".")
    else
        failed = failed + 1
        table.insert(errors, { name = name, err = err })
        io.write("F")
    end
end

function TestLib.summary()
    io.write("\n")
    if #errors > 0 then
        print("\nFailures:")
        for i, item in ipairs(errors) do
            print(string.format("[%d] %s: %s", i, item.name, tostring(item.err)))
        end
        print(string.format("\nFAILED: %d passed, %d failed", passed, failed))
        os.exit(1)
    else
        print(string.format("\nPASSED: %d passed, 0 failed", passed))
        os.exit(0)
    end
end

return TestLib
