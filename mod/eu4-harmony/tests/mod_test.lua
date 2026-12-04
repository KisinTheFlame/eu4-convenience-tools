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
