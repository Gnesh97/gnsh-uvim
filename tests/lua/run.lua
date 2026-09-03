local TestLib = require("tests.lua.testlib")

print("Running UVIM Lua test suite...")

-- Suites
require("tests.lua.weighted_test")
require("tests.lua.slots_test")
require("tests.lua.generation_test")
require("tests.lua.registry_test")
require("tests.lua.persistence_test")
require("tests.lua.api_test")

-- Finish and print summary
TestLib.summary()
