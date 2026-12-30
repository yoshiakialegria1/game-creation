local M = require("./mock") M.start() local E,Story=M.E,M.Story E.CFG.fast=true
local function t(n,f) local a=os.clock() for _=1,20 do f() end print(n,(os.clock()-a)*50 .." ms") end
Story.begin({step="c1_bell",p={11,-3,0}})
t("frame",function() M.step(1/60) end)
t("pick",E.pick) t("draw",function() E.drawView(.016,0) end) t("sync",Story.sync) t("move",function() E.movePlayer(.01) end)
local a=os.clock() require("@lune/task").wait() print("wait",os.clock()-a)
require("@lune/process").exit(0)
