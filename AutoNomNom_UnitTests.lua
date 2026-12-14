-- AutoNomNom release unit tests.
-- These tests exercise warning timing and a bounded synthetic performance case.
AutoNomNom = AutoNomNom or {}
local nn = AutoNomNom
nn.UnitTests = nn.UnitTests or {}

local testWarningIntervalSeconds = 600

local testCases = {
    {
        name = "one consumed stack is identified",
        run = function()
            return nn.UnitTests.DetectConsumedFood(
                { ["food-a"] = 2, ["food-b"] = 4 },
                { ["food-a"] = 1, ["food-b"] = 4 }
            ) == "food-a"
        end,
    },
    {
        name = "multiple simultaneous stack changes are rejected",
        run = function()
            return nn.UnitTests.DetectConsumedFood(
                { ["food-a"] = 2, ["food-b"] = 4 },
                { ["food-a"] = 1, ["food-b"] = 3 }
            ) == nil
        end,
    },
    {
        name = "new food appearing between snapshots is rejected",
        run = function()
            return nn.UnitTests.DetectConsumedFood(
                { ["food-a"] = 2 },
                { ["food-a"] = 2, ["food-c"] = 1 }
            ) == nil
        end,
    },
    {
        name = "new warning sends immediately",
        run = function()
            local now = GetFrameTimeSeconds()
            return nn.RunTimingTest({
                expected = "normal",
                warningInterval = testWarningIntervalSeconds,
                importance = "normal",
                messageText = "new warning",
                buffActive = false,
                remainingBuffTime = 0,
                lastMessageText = "previous warning",
                lastMessageTime = now,
            })
        end,
    },
    {
        name = "repeated warning waits for configured interval",
        run = function()
            local now = GetFrameTimeSeconds()
            return nn.RunTimingTest({
                expected = "none",
                warningInterval = testWarningIntervalSeconds,
                importance = "normal",
                messageText = "repeated warning",
                buffActive = false,
                remainingBuffTime = 0,
                lastMessageText = "repeated warning",
                lastMessageTime = now,
            })
        end,
    },
    {
        name = "repeated warning sends after configured interval",
        run = function()
            local now = GetFrameTimeSeconds()
            local interval = testWarningIntervalSeconds
            return nn.RunTimingTest({
                expected = "normal",
                warningInterval = testWarningIntervalSeconds,
                importance = "normal",
                messageText = "repeated warning",
                buffActive = false,
                remainingBuffTime = 0,
                lastMessageText = "repeated warning",
                lastMessageTime = now - interval - 1,
            })
        end,
    },
    {
        name = "urgent warning sends on fast cadence below ten minutes",
        run = function()
            local now = GetFrameTimeSeconds()
            return nn.RunTimingTest({
                expected = "urgent",
                warningInterval = testWarningIntervalSeconds,
                importance = "urgent",
                messageText = "urgent warning",
                buffActive = true,
                remainingBuffTime = 300,
                lastMessageText = "urgent warning",
                lastMessageTime = now - 61,
            })
        end,
    },
    {
        name = "urgent warning above ten minutes stays on normal cadence",
        run = function()
            local now = GetFrameTimeSeconds()
            return nn.RunTimingTest({
                expected = "none",
                warningInterval = testWarningIntervalSeconds,
                importance = "urgent",
                messageText = "urgent warning",
                buffActive = true,
                remainingBuffTime = 601,
                lastMessageText = "urgent warning",
                lastMessageTime = now,
            })
        end,
    },
    {
        name = "empty warning is suppressed",
        run = function()
            local now = GetFrameTimeSeconds()
            return nn.RunTimingTest({
                expected = "none",
                warningInterval = testWarningIntervalSeconds,
                importance = nil,
                messageText = nil,
                buffActive = false,
                remainingBuffTime = 0,
                lastMessageText = nil,
                lastMessageTime = now,
            })
        end,
    },
}

local performanceIterations = 1000
local performanceLimitMilliseconds = 100

function nn.UnitTests.ReleaseSuite()
    local passed = 0

    for _, testCase in ipairs(testCases) do
        if testCase.run() then
            passed = passed + 1
        end
    end

    local performanceCase = {
        expected = "none",
        warningInterval = testWarningIntervalSeconds,
        importance = "normal",
        messageText = "performance warning",
        buffActive = false,
        remainingBuffTime = 0,
        lastMessageText = "performance warning",
        lastMessageTime = GetFrameTimeSeconds() + 1000,
    }

    local allChecksPassed = true
    local startedAt = GetGameTimeMilliseconds()
    for _ = 1, performanceIterations do
        if not nn.RunTimingTest(performanceCase) then
            allChecksPassed = false
        end
    end
    local elapsedMilliseconds = GetGameTimeMilliseconds() - startedAt

    if allChecksPassed and elapsedMilliseconds <= performanceLimitMilliseconds then
        passed = passed + 1
    end

    return passed, #testCases + 1
end
