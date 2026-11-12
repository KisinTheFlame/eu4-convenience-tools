local batch = require("batch")

local function copy(t)
  if type(t) ~= "table" then return t end
  local out = {}; for k, v in pairs(t) do out[k] = copy(v) end; return out
end

local function fixture()
  local f = { player = "CAS", number = 1, paused = false, used = 70000, max = 100000, calls = {}, blocked = {} }
  f.areas = {
    high = { area = "high", provinces = { 1, 2 }, development = 80, make_state_cost = 40000 },
    low = { area = "low", provinces = { 3 }, development = 30, make_state_cost = 20000 },
    company = { area = "company", provinces = { 4, 5 }, development = 100, make_state_cost = nil, trade_company = true },
    cheap = { area = "cheap", provinces = { 6 }, development = 30, make_state_cost = 10000 },
  }
  local owned = {}
  for _, a in pairs(f.areas) do
    a.owner, a.state = "CAS", "territory"
    for _, id in ipairs(a.provinces) do owned[id] = a end
  end
  local function command(action, id)
    f.calls[#f.calls + 1] = { action, id }
    if f.fail == id then return nil, { message = "refused at execution" } end
    if action == "make_state" then f.used = f.used + owned[id].make_state_cost; owned[id].state = "state" end
    if action == "make_territory" then owned[id].state = "territory" end
    return true
  end
  local g = {
    session = { get = function() return { player = f.player, number = f.number } end },
    time = {
      get = function() return { paused = f.paused } end,
      pause = function() f.paused = true; return true end,
    },
    country = { governing_capacity = function()
      f.capacity_reads = (f.capacity_reads or 0) + 1
      return { used = f.used, max = f.max }
    end },
    province = {
      list = function(options)
        local ids = options and options.provinces
        local out = {}
        for _, id in ipairs(ids or { 1, 2, 3, 4, 5, 6, 7 }) do
          out[#out + 1] = { id = id, owner = id == 7 and "POR" or "CAS" }
        end
        return out
      end,
      area = function(id)
        return copy(owned[id])
      end,
      options = function(id)
        local out = {}
        for _, action in ipairs({ "make_state", "make_territory", "raze" }) do
          out[#out + 1] = { action = action, can = not f.blocked[id], reasons = { "ineligible" } }
        end
        return out
      end,
      make_state = function(id) return command("make_state", id) end,
      make_territory = function(id) return command("make_territory", id) end,
      raze = function(id) return command("raze", id) end,
    },
  }
  return f, g
end

local function start(action, g)
  return batch.new(action, g.session.get(), g.province.list())
end

local function finish(job, g)
  for _ = 1, 100 do if batch.step(job, g) then return end end
  error("batch did not finish")
end

test("state selection skips an oversized area and trade companies, breaks development ties by cost, and exactly fills capacity", function()
  local f, g = fixture()
  local job = start("make_state", g)
  finish(job, g)
  assert(#f.calls == 2 and f.calls[1][2] == 6 and f.calls[2][2] == 3)
  assert(f.used == f.max and job.succeeded == 2 and job.skipped == 2)
  assert(f.capacity_reads == 5, "only three eligible prechecks and two successful postchecks sum country capacity")
  assert(f.paused, "completion must not resume the game")
end)

test("abandonment deduplicates an area and keeps going after the capital check refuses one", function()
  local f, g = fixture()
  for _, a in pairs(f.areas) do a.state = "state" end
  f.blocked[1] = true
  local job = start("make_territory", g)
  finish(job, g)
  assert(job.succeeded == 3 and job.skipped == 1 and #f.calls == 3)
  assert(f.capacity_reads == nil, "abandonment does not sum country capacity")
end)

test("raze checks ownership and eligibility and continues after a command fails", function()
  local f, g = fixture()
  f.blocked[2], f.fail = true, 3
  local job = start("raze", g)
  finish(job, g)
  assert(job.succeeded == 4 and job.failed == 1 and job.skipped == 1)
  assert(#f.calls == 5, "another country's province must not be ordered")
end)

test("a country switch stops a pending batch before any further order", function()
  local f, g = fixture()
  local job = start("raze", g)
  batch.step(job, g)
  f.player = "POR"
  finish(job, g)
  assert(#f.calls == 1 and job.reasons.CT_SESSION_CHANGED == 1)
end)

test("an unknown projected capacity stops state creation instead of guessing", function()
  local f, g = fixture()
  f.areas.high.make_state_cost = nil
  local job = start("make_state", g)
  finish(job, g)
  assert(#f.calls == 0 and job.reasons.CT_CAPACITY_UNKNOWN == 1)
end)

test("each state uses fresh capacity rather than the initial scan's value", function()
  local f, g = fixture()
  f.areas.high.make_state_cost = 20000
  local job = start("make_state", g)
  while job.phase == "scan" do batch.step(job, g) end
  assert(f.capacity_reads == nil, "area scanning never sums country capacity")
  f.used = 95000
  finish(job, g)
  assert(#f.calls == 0 and job.skipped == 4)
end)

test("a country already over capacity does not add a state", function()
  local f, g = fixture()
  f.used = f.max + 1
  local job = start("make_state", g)
  finish(job, g)
  assert(#f.calls == 0)
end)

test("a failed area read does not stop unrelated abandonment", function()
  local f, g = fixture()
  for _, a in pairs(f.areas) do a.state = "state" end
  local read = g.province.area
  g.province.area = function(id)
    if id == 3 then return nil, { message = "unavailable" } end
    return read(id)
  end
  local job = start("make_territory", g)
  finish(job, g)
  assert(job.succeeded == 3 and job.failed == 1 and #f.calls == 3)
end)

test("a required live capacity read failing before or after a command stops further states", function()
  for _, fail_after in ipairs({ false, true }) do
    local f, g = fixture()
    f.areas.high.make_state_cost = 20000
    local reads = 0
    g.country.governing_capacity = function()
      reads = reads + 1
      if reads == (fail_after and 2 or 1) then return nil, { message = "capacity unavailable" } end
      return { used = f.used, max = f.max }
    end
    local job = start("make_state", g)
    finish(job, g)
    assert(#f.calls == (fail_after and 1 or 0), "no further state may follow a failed live read")
    assert(job.failed == 1 and job.reasons["capacity unavailable"] == 1)
  end
end)

test("the same development and cost use a stable area key", function()
  local areas = {
    { area = "z", development = 10, make_state_cost = 2500 },
    { area = "a", development = 10, make_state_cost = 2500 },
  }
  batch.sort(areas)
  assert(areas[1].area == "a")
end)
