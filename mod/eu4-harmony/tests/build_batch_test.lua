local build_batch = require("build_batch")

local function fixture(opts)
  opts = opts or {}
  local f = {
    player = opts.player or "TUR",
    number = opts.number or 1,
    paused = opts.paused or false,
    treasury = opts.treasury or 500, -- ducats (f64 as country.get returns)
    calls = {},
    provinces = opts.provinces or {},
  }
  local by_id = {}
  for _, p in ipairs(f.provinces) do by_id[p.province] = p end

  local g = {
    session = { get = function() return { player = f.player, number = f.number } end },
    time = {
      get = function() return { paused = f.paused } end,
      pause = function() f.paused = true; return true end,
    },
    country = {
      get = function(tag)
        if f.treasury_err then return nil, { message = f.treasury_err } end
        return { tag = tag, treasury = f.treasury }
      end,
    },
    building = {
      options = function(id)
        local p = by_id[id]
        if not p then return { province = id, options = {} } end
        if p.gone then return { province = id, options = {} } end
        local cost_ducats = (p.live_cost or p.cost) / 1000
        return {
          province = id,
          options = { {
            action = "build",
            building = p.resolved_building,
            can = p.live_can ~= false and (p.live_cost or p.cost) <= math.floor(f.treasury * 1000 + 0.5),
            reasons = p.live_reasons or {},
            cost = { { resource = "ducats", amount = cost_ducats } },
          } },
        }
      end,
      build = function(id, key)
        f.calls[#f.calls + 1] = { id, key }
        local p = by_id[id]
        if p and p.fail then return nil, { message = p.fail } end
        local deduct = p and (p.actual_deduct ~= nil and p.actual_deduct or (p.live_cost or p.cost)) or 0
        f.treasury = (math.floor(f.treasury * 1000 + 0.5) - deduct) / 1000
        if p then p.gone = true end
        return true
      end,
    },
  }
  return f, g
end

local function make_snapshot(f, key)
  local list = {}
  for _, p in ipairs(f.provinces) do
    list[#list + 1] = {
      province = p.province,
      owner = p.owner or f.player,
      resolved_building = p.resolved_building,
      can = p.can ~= false,
      can_ignore_treasury = p.can_ignore_treasury ~= false,
      reasons = {},
      cost = p.cost,
      benefit = p.benefit or 1000,
      benefit_per_cost = p.benefit_per_cost,
      development = p.development,
    }
  end
  return {
    building = key,
    treasury = math.floor(f.treasury * 1000 + 0.5),
    candidates = list,
  }
end

local function finish(job, g)
  for _ = 1, 200 do if build_batch.step(job, g) then return end end
  error("build batch did not finish")
end

test("extra_buildings returns empty for pure vanilla catalog and preserves custom mod buildings", function()
  local vanilla = {}
  for _, key in ipairs(build_batch.VANILLA_GRID) do
    if key ~= "manufactory" then
      vanilla[#vanilla + 1] = { building = key, name = key, base_cost = 100000, is_manufactory = false }
    end
  end
  for key in pairs(build_batch.VANILLA_GOODS_MANUFACTORIES) do
    vanilla[#vanilla + 1] = { building = key, name = key, base_cost = 500000, is_manufactory = true }
  end
  for key in pairs(build_batch.VANILLA_NATIVE_BUILDINGS) do
    vanilla[#vanilla + 1] = { building = key, name = key, base_cost = 100000, is_manufactory = false }
  end
  assert(#build_batch.extra_buildings(vanilla) == 0, "pure vanilla must show 0 mod buildings")

  vanilla[#vanilla + 1] = { building = "storehouse", name = "Storehouse", base_cost = 100000, is_manufactory = false }
  vanilla[#vanilla + 1] = { building = "windmill", name = "Windmill", base_cost = 200000, is_manufactory = false }
  local extra = build_batch.extra_buildings(vanilla)
  assert(#extra == 2 and extra[1].building == "storehouse" and extra[2].building == "windmill")
end)

test("candidates rank by benefit_per_cost desc, development desc, province id asc and max mode builds until treasury runs out", function()
  local f, g = fixture({
    treasury = 250,
    provinces = {
      { province = 30, resolved_building = "workshop", cost = 100000, benefit_per_cost = 4000, development = 10000 },
      { province = 10, resolved_building = "workshop", cost = 100000, benefit_per_cost = 5000, development = 15000, owner = "BYZ" },
      { province = 20, resolved_building = "workshop", cost = 100000, benefit_per_cost = 5000, development = 20000 },
      { province = 5,  resolved_building = "workshop", cost = 100000, benefit_per_cost = 5000, development = 15000 },
    },
  })
  local job = build_batch.new("max", "workshop", "Workshop", true, nil, g.session.get(), make_snapshot(f, "workshop"))
  finish(job, g)
  -- Order: 20 (bpc 5000, dev 20k) -> 5 (bpc 5000, dev 15k, id 5) -> 10 & 30 skipped for lack of treasury (50 left).
  assert(#f.calls == 2 and f.calls[1][1] == 20 and f.calls[2][1] == 5)
  assert(job.succeeded == 2 and job.skipped == 2 and job.failed == 0)
  assert(job.reasons.CT_BUILD_NO_TREASURY == 2)
  assert(f.paused)
end)

test("count mode stops at N and finishes cleanly when fewer than N candidates exist", function()
  local f, g = fixture({
    treasury = 1000,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 100000, benefit_per_cost = 6000, development = 10000 },
      { province = 2, resolved_building = "temple", cost = 100000, benefit_per_cost = 5000, development = 10000 },
      { province = 3, resolved_building = "temple", cost = 100000, benefit_per_cost = 4000, development = 10000 },
    },
  })
  local job = build_batch.new("count", "temple", "Temple", false, 2, g.session.get(), make_snapshot(f, "temple"))
  finish(job, g)
  assert(#f.calls == 2 and f.calls[1][1] == 1 and f.calls[2][1] == 2)
  assert(job.succeeded == 2 and job.skipped == 0 and job.failed == 0)

  local f2, g2 = fixture({
    treasury = 1000,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 100000, benefit_per_cost = 6000, development = 10000 },
    },
  })
  local job2 = build_batch.new("count", "temple", "Temple", false, 5, g2.session.get(), make_snapshot(f2, "temple"))
  finish(job2, g2)
  assert(#f2.calls == 1 and job2.succeeded == 1 and job2.skipped == 0 and job2.failed == 0)
end)

test("reserve mode skips expensive provinces that would breach X and builds cheaper ones", function()
  local f, g = fixture({
    treasury = 600,
    provinces = {
      { province = 1, resolved_building = "manufactory_a", cost = 200000, benefit_per_cost = 9000, development = 20000 }, -- 600 - 200 = 400 < 500 -> skip
      { province = 2, resolved_building = "manufactory_b", cost = 100000, benefit_per_cost = 5000, development = 15000 }, -- 600 - 100 = 500 >= 500 -> build
      { province = 3, resolved_building = "manufactory_c", cost = 50000,  benefit_per_cost = 4000, development = 10000 }, -- 500 - 50 = 450 < 500 -> skip
    },
  })
  local job = build_batch.new("reserve", "manufactory", "Manufactory", false, 500, g.session.get(), make_snapshot(f, "manufactory"))
  finish(job, g)
  assert(#f.calls == 1 and f.calls[1][1] == 2 and f.calls[1][2] == "manufactory_b")
  assert(job.succeeded == 1 and job.skipped == 2 and job.reasons.CT_BUILD_BELOW_RESERVE == 2)
  assert(f.treasury == 500)
end)

test("post-build treasury anomalies stop immediately without reverting", function()
  -- Unchanged treasury after positive cost
  local f1, g1 = fixture({
    treasury = 500,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 100000, actual_deduct = 0, benefit_per_cost = 6000, development = 10000 },
      { province = 2, resolved_building = "temple", cost = 100000, benefit_per_cost = 5000, development = 10000 },
    },
  })
  local j1 = build_batch.new("max", "temple", "Temple", false, nil, g1.session.get(), make_snapshot(f1, "temple"))
  finish(j1, g1)
  assert(#f1.calls == 1 and j1.succeeded == 1 and j1.reasons.CT_BUILD_TREASURY_UNCHANGED == 1)

  -- Reserve breached unexpectedly
  local f2, g2 = fixture({
    treasury = 600,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 100000, actual_deduct = 150000, benefit_per_cost = 6000, development = 10000 },
      { province = 2, resolved_building = "temple", cost = 50000, benefit_per_cost = 5000, development = 10000 },
    },
  })
  local j2 = build_batch.new("reserve", "temple", "Temple", false, 500, g2.session.get(), make_snapshot(f2, "temple"))
  finish(j2, g2)
  assert(#f2.calls == 1 and j2.succeeded == 1 and j2.reasons.CT_BUILD_RESERVE_BREACHED == 1)

  -- Deduction mismatch without reserve breach
  local f3, g3 = fixture({
    treasury = 600,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 100000, actual_deduct = 110000, benefit_per_cost = 6000, development = 10000 },
      { province = 2, resolved_building = "temple", cost = 100000, benefit_per_cost = 5000, development = 10000 },
    },
  })
  local j3 = build_batch.new("max", "temple", "Temple", false, nil, g3.session.get(), make_snapshot(f3, "temple"))
  finish(j3, g3)
  assert(#f3.calls == 1 and j3.succeeded == 1 and j3.reasons.CT_BUILD_TREASURY_CHANGED == 1)
end)

test("individual command failure continues, session change aborts, and empty candidates report CT_BUILD_NO_CANDIDATES", function()
  local f, g = fixture({
    treasury = 500,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 100000, fail = "refused", benefit_per_cost = 6000, development = 10000 },
      { province = 2, resolved_building = "temple", cost = 100000, benefit_per_cost = 5000, development = 10000 },
      { province = 3, resolved_building = "temple", cost = 100000, benefit_per_cost = 4000, development = 10000 },
    },
  })
  local job = build_batch.new("max", "temple", "Temple", false, nil, g.session.get(), make_snapshot(f, "temple"))
  build_batch.step(job, g) -- province 1 fails
  build_batch.step(job, g) -- province 2 builds
  f.player = "BYZ"
  finish(job, g)           -- province 3 aborted by session change
  assert(#f.calls == 2 and job.failed == 1 and job.succeeded == 1 and job.reasons.CT_SESSION_CHANGED == 1)

  local fe, ge = fixture({ treasury = 500, provinces = {} })
  local je = build_batch.new("max", "temple", "Temple", false, nil, ge.session.get(), make_snapshot(fe, "temple"))
  finish(je, ge)
  assert(#fe.calls == 0 and je.empty_reason == "CT_BUILD_NO_CANDIDATES")
end)

test("skip loop is bounded per frame and reuses live treasury read across skips within the same frame", function()
  local provinces = {}
  for id = 1, 6 do
    provinces[id] = { province = id, resolved_building = "temple", cost = 200000, benefit_per_cost = 7000 - id * 100, development = 10000 }
  end
  local f, g = fixture({ treasury = 50, provinces = provinces })
  local country_reads = 0
  local orig_get = g.country.get
  g.country.get = function(tag)
    country_reads = country_reads + 1
    return orig_get(tag)
  end

  local job = build_batch.new("max", "temple", "Temple", false, nil, g.session.get(), make_snapshot(f, "temple"))
  local done1 = build_batch.step(job, g)
  assert(not done1, "6 skips should span more than 1 frame with a 4-skip per-frame budget")
  assert(job.skipped == 4 and country_reads == 1, "first frame skips 4 provinces with 1 treasury read")

  local done2 = build_batch.step(job, g)
  assert(done2 and job.skipped == 6 and job.reasons.CT_BUILD_NO_TREASURY == 6 and country_reads == 2)

  -- Zero treasury is cached as truthy across skips, and mixed skips + 1 build stops immediately after the build.
  local fz, gz = fixture({
    treasury = 0,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 100000, benefit_per_cost = 6000, development = 10000 },
      { province = 2, resolved_building = "temple", cost = 100000, benefit_per_cost = 5000, development = 10000 },
      { province = 3, resolved_building = "temple", cost = 100000, benefit_per_cost = 4000, development = 10000 },
    },
  })
  local zero_reads = 0
  local orig_zero = gz.country.get
  gz.country.get = function(tag)
    zero_reads = zero_reads + 1
    return orig_zero(tag)
  end
  local jz = build_batch.new("max", "temple", "Temple", false, nil, gz.session.get(), make_snapshot(fz, "temple"))
  assert(build_batch.step(jz, gz) and jz.skipped == 3 and zero_reads == 1, "zero treasury should still cache within a skip frame")

  local fm, gm = fixture({
    treasury = 150,
    provinces = {
      { province = 1, resolved_building = "temple", cost = 200000, benefit_per_cost = 7000, development = 10000 }, -- skip
      { province = 2, resolved_building = "temple", cost = 200000, benefit_per_cost = 6000, development = 10000 }, -- skip
      { province = 3, resolved_building = "temple", cost = 100000, benefit_per_cost = 5000, development = 10000 }, -- build
      { province = 4, resolved_building = "temple", cost = 50000,  benefit_per_cost = 4000, development = 10000 }, -- deferred to next frame
    },
  })
  local mixed_reads = 0
  local orig_mixed = gm.country.get
  gm.country.get = function(tag)
    mixed_reads = mixed_reads + 1
    return orig_mixed(tag)
  end
  local jm = build_batch.new("max", "temple", "Temple", false, nil, gm.session.get(), make_snapshot(fm, "temple"))
  assert(not build_batch.step(jm, gm), "frame should stop after 1 build and leave province 4 for the next frame")
  assert(jm.skipped == 2 and jm.succeeded == 1 and #fm.calls == 1 and fm.calls[1][1] == 3)
  assert(mixed_reads == 2, "1 pre-build cached read + 1 post-build live verification read, got " .. tostring(mixed_reads))
  finish(jm, gm)
  assert(jm.succeeded == 2 and #fm.calls == 2 and fm.calls[2][1] == 4)
end)
