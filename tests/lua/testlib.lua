local TestLib = {}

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
