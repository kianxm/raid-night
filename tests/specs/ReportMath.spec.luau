--!strict
local expect = require("../lib/expect")
local ReportMath = require("../../src/Client/Hud/ReportMath")

local tests = {}

tests["variant: in server and name known, offline, and Unknown wins"] = function()
	expect.eq(ReportMath.variant(true, true), "InServer")
	expect.eq(ReportMath.variant(false, true), "Offline")
	expect.eq(ReportMath.variant(true, false), "Unknown", "unknown name beats in-server")
	expect.eq(ReportMath.variant(false, false), "Unknown")
end

tests["stepKey picks the copy for each input mode"] = function()
	expect.eq(ReportMath.stepKey("touch"), "reportStepTouch")
	expect.eq(ReportMath.stepKey("desktop"), "reportStepKeys")
	expect.eq(ReportMath.stepKey("gamepad"), "reportStepPad")
end

tests["revenge line only for InServer with a live revenge"] = function()
	expect.eq(ReportMath.showRevengeLine("InServer", true), true)
	expect.eq(ReportMath.showRevengeLine("InServer", false), false)
	expect.eq(ReportMath.showRevengeLine("Offline", true), false)
	expect.eq(ReportMath.showRevengeLine("Unknown", true), false)
end

return tests
