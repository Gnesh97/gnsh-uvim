local TestLib = require("tests.lua.testlib")

print("Running UVIM Lua test suite...")

-- Suites
require("tests.lua.weighted_test")
require("tests.lua.slots_test")
require("tests.lua.generation_test")

-- Finish and print summary
TestLib.summary()
