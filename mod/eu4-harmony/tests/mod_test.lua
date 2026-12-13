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

local function opened_build(language, opts)
  opts = opts or {}
  local mod = open()
  local treasury = opts.treasury or 600
  local built = {}
  local paused = false
  local catalog = {
    { building = "workshop", name = opts.workshop_name or "Workshop", base_cost = 100000, is_manufactory = false },
    { building = "temple", name = "Temple", base_cost = 100000, is_manufactory = false },
    { building = "textile", name = "Textile Manufactory", base_cost = 500000, is_manufactory = true },
  }
  for _, extra in ipairs(opts.extras or {}) do
    catalog[#catalog + 1] = extra
  end
  local panel = opts.panel or {
    width = 396,
    height = 488,
    icons = {
      { sprite = "GFX_banner_right_2", frame = 1, x = 248, y = 97 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 4, x = 265, y = 100 },
    },
    labels = {
      { text = "Production", x = 294, y = 106, width = 90, height = 18, align = "left" },
    },
    slots = {
      { building = "workshop", sprite = "GFX_workshop", x = 268, y = 129 },
      { building = "temple", sprite = "GFX_temple", x = 268, y = 226 },
      { building = "manufactory", sprite = "GFX_manufactory", x = 9, y = 420 },
    },
  }
  mod:world({
    player = "TUR",
    countries = { TUR = { treasury = treasury } },
    provinces = {
      { id = 151, name = "Constantinople", owner = "TUR" },
      { id = 148, name = "Selanik", owner = "TUR" },
      { id = 146, name = "Athens", owner = "ATH" },
    },
  })
  mod:answer("country.get", function(args)
    return { tag = args.country or "TUR", treasury = treasury, relations = { { kind = "subject", country = "ATH", subject_type = "vassal" } } }
  end)
  mod:answer("time.get", function() return { paused = paused, speed = 2 } end)
  mod:answer("time.pause", function() paused = true; return nil end)
  mod:answer("building.catalog", catalog)
  mod:answer("building.panel", panel)
  mod:answer("building.candidates", function(args)
    local b = args.building
    local list = {}
    if b == "workshop" or b == "storehouse" then
      if not built[151 .. ":" .. b] then
        list[#list + 1] = {
          province = 151, owner = "TUR", resolved_building = b,
          can = treasury >= 100, can_ignore_treasury = true,
          cost = 100000, benefit = 500, benefit_per_cost = 5000, development = 30000,
        }
      end
      if not built[148 .. ":" .. b] then
        list[#list + 1] = {
          province = 148, owner = "TUR", resolved_building = b,
          can = treasury >= 200, can_ignore_treasury = true,
          cost = 200000, benefit = 600, benefit_per_cost = 3000, development = 15000,
        }
      end
      if args.include_subjects and not built[146 .. ":" .. b] then
        list[#list + 1] = {
          province = 146, owner = "ATH", resolved_building = b,
          can = treasury >= 100, can_ignore_treasury = true,
          cost = 100000, benefit = 800, benefit_per_cost = 8000, development = 12000,
        }
      end
    end
    return { building = b, treasury = math.floor(treasury * 1000 + 0.5), candidates = #list > 0 and list or nil }
  end)
  mod:answer("building.options", function(args)
    local p = args.province
    local cost = p == 148 and 200 or 100
    local out = {}
    for _, key in ipairs({ "workshop", "storehouse" }) do
      if not built[p .. ":" .. key] then
        out[#out + 1] = {
          action = "build", building = key, can = treasury >= cost,
          cost = { { resource = "ducats", amount = cost } },
        }
      end
    end
    return { province = p, options = #out > 0 and out or nil }
  end)
  mod:answer("building.build", function(args)
    local cost = args.province == 148 and 200 or 100
    built[args.province .. ":" .. args.building] = true
    treasury = treasury - cost
    return nil
  end)
  if language then mod:language(language) end
  mod:session(nil)
  mod:entry("tools")
  mod:press("tools", "open_build")
  mod:frame()
  return mod
end

test("batch build window mirrors native building panel, uses native steppers and checkbox, omits treasury/affordable, and persists within session", function()
  local mod = opened_build("english", { treasury = 600 })
  local bw = mod:window("build")
  assert(bw.open, "build sub-window should open: " .. tostring(mod:errors()[1]))
  assert(bw.build_max.enabled == false, "execute buttons disabled before selecting a building")
  assert(bw.toggle_subjects.frame == 1, "checkbox starts unchecked")

  -- Select slot 1 (workshop)
  mod:press("build", "b_1")
  mod:press("build", "count_inc", { right = true })    -- 5 + 10 = 15
  mod:press("build", "count_dec", { shift = true })    -- 15 - 5 = 10
  mod:press("build", "reserve_inc", { shift = true })  -- 500 + 10 = 510
  mod:press("build", "reserve_inc", { ctrl = true })   -- 510 + 1000 = 1510
  mod:press("build", "reserve_dec", { right = true })  -- 1510 - 1000 = 510
  mod:press("build", "toggle_subjects")
  bw = mod:window("build")
  assert(bw.count_value.text == "10", bw.count_value.text)
  assert(bw.reserve_value.text == "510", bw.reserve_value.text)
  assert(bw.toggle_subjects.frame == 2, "checkbox checked")
  assert(bw.summary_title.text == "Workshop", bw.summary_title.text)
  assert(bw.summary_info.text == "Buildable: 3", bw.summary_info.text)
  assert(not bw.summary_info.text:find("Treasury", 1, true) and not bw.summary_info.text:find("affordable", 1, true))

  -- Close and reopen in the same session: state persists.
  mod:close("build")
  mod:entry("tools")
  mod:press("tools", "open_build")
  mod:frame()
  bw = mod:window("build")
  assert(bw.count_value.text == "10" and bw.reserve_value.text == "510")
  assert(bw.toggle_subjects.frame == 2 and bw.summary_title.text == "Workshop")

  -- New session resets build state.
  mod:session(nil)
  mod:entry("tools")
  mod:press("tools", "open_build")
  mod:frame()
  bw = mod:window("build")
  assert(bw.count_value.text == "5" and bw.reserve_value.text == "500")
  assert(bw.toggle_subjects.frame == 1 and bw.summary_title.text == "Select a building")
  assert(#mod:errors() == 0, tostring(mod:errors()[1]))
end)

test("batch build runs across all five languages and mirrors tall multi-page mod building panels natively", function()
  local markers = {
    simp_chinese = "建造",
    trad_chinese = "建造",
    english = "Build",
    japanese = "建設",
    korean = "건설",
  }
  for language, marker in pairs(markers) do
    local mod = opened_build(language, { treasury = 600 })
    mod:press("build", "b_1") -- workshop
    mod:press("build", "build_reserve") -- treasury 600, reserve 500 -> builds 151 (cost 100), skips 148 (cost 200)
    for _ = 1, 6 do mod:frame() end
    assert(#mod:errors() == 0, language .. ": " .. tostring(mod:errors()[1]))
    assert(#mod:calls("building.build") == 1, language .. ": got " .. #mod:calls("building.build") .. " | " .. tostring(mod:window("build").build_result.text))
    local res = mod:window("build").build_result.text
    assert(res:find(marker, 1, true), language .. ": " .. tostring(res))
    assert(not res:find("CT_", 1, true), language .. ": untranslated key in result")
    local tip = mod:window("build").build_result.tooltip
    assert(tip ~= "" and not tip:find("CT_", 1, true), language .. ": translated skip reason tooltip")
  end

  -- Tall mod panel (> 496px) paginates cleanly and builds a custom mod building on page 2.
  local tall_panel = {
    width = 420,
    height = 660,
    icons = {
      { sprite = "GFX_banner_left_3", frame = 1, x = 4, y = 0 },
      { sprite = "GFX_banner_left_3", frame = 1, x = 4, y = 550 },
    },
    labels = {
      { text = "Vanilla", x = 44, y = 9, width = 100, height = 18, align = "left" },
      { text = "Custom", x = 44, y = 559, width = 100, height = 18, align = "left" },
    },
    slots = {
      { building = "workshop", sprite = "GFX_workshop", x = 9, y = 32 },
      { building = "storehouse", sprite = "GFX_storehouse", x = 9, y = 582 },
    },
  }
  local modded = opened_build("english", {
    treasury = 600,
    panel = tall_panel,
    extras = { { building = "storehouse", name = "Storehouse", base_cost = 100000, is_manufactory = false } },
  })
  local bw = modded:window("build")
  assert(bw.page_label.text == "1 / 2", bw.page_label.text)
  assert(bw.b_1.visible == true and bw.b_2.visible == false, "page 1 shows slot 1 and hides page 2 slot 2")
  modded:press("build", "page_next")
  bw = modded:window("build")
  assert(bw.page_label.text == "2 / 2", bw.page_label.text)
  assert(bw.b_1.visible == false and bw.b_2.visible == true, "page 2 shows custom mod slot 2")
  modded:press("build", "b_2")
  modded:press("build", "toggle_subjects")
  modded:press("build", "count_dec", { right = true }) -- 5 - 10 clamped to 1
  modded:press("build", "build_count")
  for _ = 1, 6 do modded:frame() end
  assert(#modded:errors() == 0, tostring(modded:errors()[1]))
  local calls = modded:calls("building.build")
  assert(#calls == 1 and calls[1].province == 146 and calls[1].building == "storehouse", "subject province 146 has highest bpc")
end)

local function opened_tributaries(language, opts)
  opts = opts or {}
  local mod = open()
  local relations = opts.relations or {
    { kind = "subject", country = "KOR", subject_type = "tributary_state" },
    { kind = "subject", country = "DAI", subject_type = "custom_mod_tributary" },
    { kind = "subject", country = "RYU", subject_type = "tributary_state" },
    { kind = "subject", country = "YAN", subject_type = "vassal" },
  }
  local state = opts.state or {
    KOR = { can_send = true, current = "manpower", cooldown = false, small = false },
    DAI = { can_send = true, current = "adm", cooldown = false, small = false },
    RYU = { can_send = true, current = "manpower", cooldown = false, small = true },
    YAN = { can_send = false },
  }
  mod:world({
    player = "MNG",
    countries = { MNG = #relations > 0 and { relations = relations } or {} },
    provinces = { { id = 1816, name = "Beijing", owner = "MNG" } },
  })
  local paused = false
  mod:answer("time.get", function() return { paused = paused, speed = 2 } end)
  mod:answer("time.pause", function() paused = true; return nil end)
  mod:answer("subject.tribute_options", function(args)
    local s = state[args.subject]
    if not s or not s.can_send then
      return { can_send_tribute = false }
    end
    local types = {
      { key = "none", name = "Nothing", amount = 0 },
      { key = "cash", name = "Ducats", amount = 2000 },
      { key = "adm", name = "Administrative Power", amount = s.small and 0 or 2000 },
      { key = "dip", name = "Diplomatic Power", amount = s.small and 0 or 2000 },
      { key = "mil", name = "Military Power", amount = s.small and 0 or 2000 },
      { key = "manpower", name = "Manpower", amount = 300000 },
    }
    local out = {}
    for _, t in ipairs(types) do
      local active = s.current == t.key
      local reasons = {}
      local can = not active
      if can and t.key ~= "none" and t.amount == 0 then
        can = false
        reasons[#reasons + 1] = "Amount too small"
        reasons[#reasons + 1] = "Needs 34 total Development."
      end
      if can and s.cooldown then
        can = false
        reasons[#reasons + 1] = "You can only change Tribute once every month."
      end
      out[#out + 1] = {
        tribute_type = t.key,
        name = t.name,
        active = active,
        amount = t.amount,
        can = can,
        reasons = #reasons > 0 and reasons or nil,
        cost = nil,
      }
    end
    return {
      can_send_tribute = true,
      current = s.current,
      cooldown_until = s.cooldown and { year = 1444, month = 12, day = 11 } or nil,
      options = out,
    }
  end)
  mod:answer("subject.set_tribute", function(args)
    if opts.fail_on == args.subject then
      error("simulated failure")
    end
    local s = state[args.subject]
    s.current = args.tribute_type
    s.cooldown = true
    return nil
  end)
  if language then mod:language(language) end
  mod:session(nil)
  mod:entry("tools")
  return mod, state
end

test("batch tribute switch ignores vassals, skips already-set and small tributaries, and composes cleanly with cooldown", function()
  local mod, state = opened_tributaries("simp_chinese")
  -- Right-click on a tribute button is ignored.
  mod:press("tools", "tribute_adm", { right = true })
  assert(#mod:calls("time.pause") == 0 and #mod:calls("subject.set_tribute") == 0)

  -- 1) Click ADM: all 6 tribute buttons disable while running.
  mod:press("tools", "tribute_adm")
  local tw = mod:window("tools")
  for _, btn in ipairs({ "tribute_none", "tribute_cash", "tribute_adm", "tribute_dip", "tribute_mil", "tribute_manpower" }) do
    assert(tw[btn].enabled == false, btn .. " should be disabled while running")
  end
  for _ = 1, 8 do mod:frame() end
  assert(#mod:errors() == 0, tostring(mod:errors()[1]))
  tw = mod:window("tools")
  for _, btn in ipairs({ "tribute_none", "tribute_cash", "tribute_adm", "tribute_dip", "tribute_mil", "tribute_manpower" }) do
    assert(tw[btn].enabled == true, btn .. " should re-enable after finish")
  end
  local calls = mod:calls("subject.set_tribute")
  assert(#calls == 1 and calls[1].subject == "KOR" and calls[1].tribute_type == "adm", "only KOR should switch to adm")
  assert(state.KOR.current == "adm" and state.RYU.current == "manpower", "small RYU keeps original tribute without fallback")
  assert(mod:window("tools").result.text == "贡品切为行政点：完成1，跳过2，失败0", mod:window("tools").result.text)
  local tip = mod:window("tools").result.tooltip
  assert(tip:find("当前已是该贡品类型", 1, true) and tip:find("Amount too small", 1, true), tip)

  -- 2) Click Cash right after: DAI switches before RYU (tag order), while KOR stays adm on cooldown.
  mod:press("tools", "tribute_cash")
  for _ = 1, 8 do mod:frame() end
  assert(#mod:errors() == 0, tostring(mod:errors()[1]))
  calls = mod:calls("subject.set_tribute")
  assert(#calls == 3 and calls[2].subject == "DAI" and calls[3].subject == "RYU", "DAI then RYU in sorted tag order")
  assert(state.KOR.current == "adm" and state.DAI.current == "cash" and state.RYU.current == "cash")
  assert(mod:window("tools").result.text == "贡品切为金币：完成2，跳过1，失败0", mod:window("tools").result.text)
  assert(mod:window("tools").result.tooltip:find("once every month", 1, true), mod:window("tools").result.tooltip)

  -- 3) Verify dip and manpower buttons end-to-end on a fresh session.
  local mod2, state2 = opened_tributaries("english")
  mod2:press("tools", "tribute_dip")
  for _ = 1, 8 do mod2:frame() end
  assert(#mod2:errors() == 0, tostring(mod2:errors()[1]))
  assert(state2.DAI.current == "dip" and state2.KOR.current == "dip" and state2.RYU.current == "manpower")
  assert(mod2:window("tools").result.text == "Tribute (Dip): done 2, skipped 1, failed 0", mod2:window("tools").result.text)

  local mod3, state3 = opened_tributaries("english")
  mod3:press("tools", "tribute_manpower")
  for _ = 1, 8 do mod3:frame() end
  assert(#mod3:errors() == 0, tostring(mod3:errors()[1]))
  assert(state3.DAI.current == "manpower" and state3.KOR.current == "manpower" and state3.RYU.current == "manpower")
  assert(mod3:window("tools").result.text == "Tribute (Manpower): done 1, skipped 2, failed 0", mod3:window("tools").result.text)
end)

test("batch tribute switch reports no tributaries cleanly and translates all five languages", function()
  -- Only a vassal, no tributary subjects:
  local vassal_only = opened_tributaries("simp_chinese", {
    relations = { { kind = "subject", country = "YAN", subject_type = "vassal" } },
    state = { YAN = { can_send = false } },
  })
  vassal_only:press("tools", "tribute_none")
  for _ = 1, 4 do vassal_only:frame() end
  assert(#vassal_only:errors() == 0, tostring(vassal_only:errors()[1]))
  assert(#vassal_only:calls("subject.set_tribute") == 0)
  assert(vassal_only:window("tools").result.text == "贡品切为无：完成0，跳过0，失败0", vassal_only:window("tools").result.text)
  assert(vassal_only:window("tools").result.tooltip == "当前没有可切换贡品的朝贡国", vassal_only:window("tools").result.tooltip)

  -- All five languages translate action names and empty reasons without leaking CT_ keys.
  local prefixes = {
    simp_chinese = "贡品切为军事点",
    trad_chinese = "貢品切為軍事點",
    english = "Tribute (Mil)",
    japanese = "貢物（軍事点）",
    korean = "조공(군사력)",
  }
  for language, prefix in pairs(prefixes) do
    local mod = opened_tributaries(language, { relations = {}, state = {} })
    mod:press("tools", "tribute_mil")
    for _ = 1, 4 do mod:frame() end
    assert(#mod:errors() == 0, language .. ": " .. tostring(mod:errors()[1]))
    local res = mod:window("tools").result.text
    assert(res:sub(1, #prefix) == prefix, language .. ": " .. tostring(res))
    local tip = mod:window("tools").result.tooltip
    assert(tip ~= "" and not tip:find("CT_", 1, true), language .. ": " .. tostring(tip))
  end
end)

test("batch tribute switch continues past an individual failure without reverting earlier switches", function()
  local mod, state = opened_tributaries("english", { fail_on = "DAI" })
  mod:press("tools", "tribute_none")
  for _ = 1, 8 do mod:frame() end
  assert(#mod:errors() == 0, tostring(mod:errors()[1]))
  assert(state.KOR.current == "none" and state.RYU.current == "none" and state.DAI.current == "adm")
  assert(mod:window("tools").result.text == "Tribute (None): done 2, skipped 0, failed 1", mod:window("tools").result.text)
  assert(mod:window("tools").result.tooltip:find("simulated failure", 1, true), mod:window("tools").result.tooltip)
end)

test("idle frames skip work when closed, scan one building per frame, and stay in sync on state changes", function()
  local mod = opened_build("english", { treasury = 600 })
  -- opened_build ran 1 frame (slot 1 of 3); verify strictly 1 building scanned per frame.
  assert(#mod:calls("building.candidates") == 1, "frame 1 scans 1 building")
  mod:frame()
  assert(#mod:calls("building.candidates") == 2, "frame 2 scans 1 building")
  mod:frame()
  assert(#mod:calls("building.candidates") == 3, "frame 3 scans 1 building")

  -- Additional idle frames while open must not re-scan buildings.
  for _ = 1, 10 do mod:frame() end
  assert(#mod:calls("building.candidates") == 3)

  -- Selecting a building clears the no-selection tooltip; player observer transitions update enabled state while open.
  mod:press("build", "b_1")
  assert(mod:window("build").build_max.enabled == true)
  assert(mod:window("build").build_max.tooltip == "", "selecting a building clears CT_BUILD_NO_SELECTION tooltip")
  local observe = true
  mod:answer("session.get", function()
    local res = { number = 1, observing = observe, date = { year = 1444, month = 11, day = 11 } }
    if not observe then res.player = "TUR" end
    return res
  end)
  mod:frame()
  assert(mod:window("build").build_max.enabled == false, "clearing player disables buttons on open window")
  observe = false
  mod:frame()
  assert(mod:window("build").build_max.enabled == true, "restoring player re-enables buttons on open window")

  -- Closing build mid-batch still finishes and repaints result + re-enabled buttons when reopened.
  mod:press("build", "build_count")
  mod:close("build")
  for _ = 1, 6 do mod:frame() end
  mod:entry("tools")
  mod:press("tools", "open_build")
  mod:frame()
  local bw = mod:window("build")
  assert(bw.build_max.enabled == true, "reopening after background finish re-enables execute buttons")
  assert(bw.build_result.text:find("Build", 1, true), "reopening shows finished build result: " .. tostring(bw.build_result.text))

  -- Closing build mid-scan (1 of 2 remaining queued slots scanned) stops further candidate scans; closed windows do not poll session.get.
  local scans_before_close = #mod:calls("building.candidates")
  mod:close("build")
  assert(not mod:window("tools").open, "opening build panel already closed tools panel")
  local session_calls = #mod:calls("session.get")
  for _ = 1, 10 do mod:frame() end
  assert(#mod:calls("building.candidates") == scans_before_close, "closing build mid-scan stops scanning")
  assert(#mod:calls("session.get") == session_calls, "closed windows must not poll session.get on idle frames")
  assert(#mod:errors() == 0, tostring(mod:errors()[1]))
end)
