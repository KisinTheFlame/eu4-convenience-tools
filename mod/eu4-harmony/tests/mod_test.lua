local function opened(language)
  local mod = open()
  mod:world({ player = "CAS", provinces = { { id = 1, name = "Toledo", owner = "CAS" } } })
  local paused = false
  mod:answer("time.get", function() return { paused = paused, speed = 2 } end)
  mod:answer("time.pause", function() paused = true; return nil end)
  mod:answer("province.options", { { action = "raze", can = true, reasons = { "eligible" }, cost = { { resource = "adm", amount = 0 } } } })
  mod:answer("province.raze", nil)
  if language then mod:language(language) end
  mod:session(nil)
  mod:entry("tools")
  return mod
end

test("one click pauses and starts without confirmation, and repeated clicks do not duplicate work", function()
  local mod = opened()
  assert(mod:window("tools").result.text == "")
  assert(mod:window("tools").result.tooltip == "")
  mod:press("tools", "raze")
  assert(#mod:calls("time.pause") == 1)
  assert(mod:window("tools").raze.enabled == false)
  local repeated_ok = pcall(function() mod:press("tools", "raze") end)
  assert(not repeated_ok, "disabled button should reject repeated clicks")
  for _ = 1, 4 do mod:frame() end
  assert(#mod:calls("province.raze") == 1, (mod:window("tools").result.text .. " | " .. table.concat(mod:log(), " | ")):gsub("\n", " | "))
  assert(#mod:calls("time.resume") == 0)
  assert(mod:window("tools").raze.enabled == true)
  assert(#mod:errors() == 0, mod:errors()[1])
end)

test("all five player languages show translated results", function()
  for language, prefix in pairs({ simp_chinese = "焚掠", trad_chinese = "焚掠", japanese = "破壊", korean = "초토화", english = "Raze" }) do
    local mod = opened(language)
    mod:answer("province.options", { { action = "raze", can = false, reasons = { "CT_NOT_ALLOWED" }, cost = { { resource = "adm", amount = 0 } } } })
    mod:press("tools", "raze")
    for _ = 1, 4 do mod:frame() end
    assert(#mod:errors() == 0, language .. ": " .. tostring(mod:errors()[1]))
    local result = mod:window("tools").result.text
    assert(result:sub(1, #prefix) == prefix, language .. ": " .. tostring(result))
    assert(not result:find("\n", 1, true), language .. ": result is one line")
    local tooltip = mod:window("tools").result.tooltip
    assert(tooltip ~= "" and not tooltip:find("CT_", 1, true), language .. ": translated reason tooltip")
    mod:session(nil)
    assert(mod:window("tools").result.text == "" and mod:window("tools").result.tooltip == "", language .. ": reset clears result and tooltip")
  end
end)

test("an extension reload or new session cannot carry an unfinished batch", function()
  local mod = opened()
  mod:press("tools", "raze")
  mod:session(nil)
  mod:frame()
  assert(#mod:calls("province.raze") == 0)
  assert(mod:window("tools").raze.enabled == true)
end)

local function opened_subjects(language, relations)
  local mod = open()
  local list = relations or {
    { kind = "subject", country = "ARM", subject_type = "vassal" },
    { kind = "subject", country = "FOI", subject_type = "vassal" },
  }
  mod:world({
    player = "FRA",
    countries = { FRA = #list > 0 and { relations = list } or {} },
    provinces = { { id = 183, name = "Paris", owner = "FRA" } },
  })
  local paused = false
  local active = { ARM = false, FOI = true }
  local raw = { ARM = 10000, FOI = 40000 }
  mod:answer("time.get", function() return { paused = paused, speed = 2 } end)
  mod:answer("time.pause", function() paused = true; return nil end)
  mod:answer("subject.options", function(args)
    local on = active[args.subject]
    return { {
      interaction = "divert_trade",
      name = "Divert Trade",
      active = on,
      liberty_desire_change = on and -30000 or 30000,
      can = true,
    } }
  end)
  mod:answer("subject.liberty_desire", function(args)
    local r = raw[args.subject]
    local c = math.max(0, math.min(100000, r))
    return { liberty_desire = c, raw = r, disloyal_at = 50000, disloyal = c >= 50000 }
  end)
  mod:answer("subject.interact", function(args)
    active[args.subject] = not active[args.subject]
    raw[args.subject] = raw[args.subject] + (active[args.subject] and 30000 or -30000)
    return nil
  end)
  if language then mod:language(language) end
  mod:session(nil)
  mod:entry("tools")
  return mod
end

test("divert trade and cancel divert trade work through the panel in all five languages", function()
  local prefixes = {
    simp_chinese = { "开启转移贸易", "取消转移贸易" },
    trad_chinese = { "開啟轉移貿易", "取消轉移貿易" },
    japanese = { "交易転送を有効化", "交易転送を解除" },
    korean = { "무역력 이양 켜기", "무역력 이양 끄기" },
    english = { "Divert trade", "Cancel divert trade" },
  }
  for language, pair in pairs(prefixes) do
    local mod = opened_subjects(language)
    mod:press("tools", "divert_trade")
    for _ = 1, 6 do mod:frame() end
    assert(#mod:errors() == 0, language .. ": " .. tostring(mod:errors()[1]))
    assert(#mod:calls("subject.interact") == 1, language .. ": only ARM should be enabled")
    local res1 = mod:window("tools").result.text
    assert(res1:sub(1, #pair[1]) == pair[1], language .. ": " .. tostring(res1))
    assert(mod:window("tools").result.tooltip ~= "" and not mod:window("tools").result.tooltip:find("CT_", 1, true))

    mod:press("tools", "cancel_divert_trade")
    for _ = 1, 6 do mod:frame() end
    assert(#mod:errors() == 0, language .. ": " .. tostring(mod:errors()[1]))
    assert(#mod:calls("subject.interact") == 3, language .. ": both ARM and FOI should be cancelled")
    local res2 = mod:window("tools").result.text
    assert(res2:sub(1, #pair[2]) == pair[2], language .. ": " .. tostring(res2))
  end
end)

test("divert trade with no subjects reports 0/0/0 and a translated no-subjects tooltip", function()
  local mod = opened_subjects("simp_chinese", {})
  mod:press("tools", "divert_trade")
  for _ = 1, 4 do mod:frame() end
  assert(#mod:errors() == 0, tostring(mod:errors()[1]))
  assert(#mod:calls("subject.interact") == 0)
  assert(mod:window("tools").result.text == "开启转移贸易：完成0，跳过0，失败0", mod:window("tools").result.text)
  assert(mod:window("tools").result.tooltip == "当前没有属国", mod:window("tools").result.tooltip)
end)
