-- Batch building selection, ordering, and treasury-verified execution.
local M = {}

M.VANILLA_GRID = {
  -- Trade (frame 1)
  "marketplace", "trade_depot", "stock_exchange",
  -- Government (frame 2)
  "courthouse", "town_hall", "university",
  -- Navy (frame 3)
  "dock", "drydock", "shipyard", "grand_shipyard",
  -- Production (frame 4)
  "workshop", "counting_house",
  -- Army (frame 5)
  "barracks", "training_fields", "regimental_camp", "conscription_center",
  -- Taxation (frame 6)
  "temple", "cathedral",
  -- Defense (frame 7)
  "fort_15th", "fort_16th", "fort_17th", "fort_18th",
  -- Coastal defense (frame 9)
  "coastal_defence", "naval_battery",
  -- Manufactories (frame 8)
  "manufactory", "ramparts", "impressment_offices", "state_house", "soldier_households", "furnace",
}

M.VANILLA_SLOTS = {}
for _, key in ipairs(M.VANILLA_GRID) do M.VANILLA_SLOTS[key] = true end

-- Vanilla generic goods manufactories are represented by the single "manufactory" slot.
M.VANILLA_GOODS_MANUFACTORIES = {
  wharf = true,
  weapons = true,
  textile = true,
  plantations = true,
  tradecompany = true,
  farm_estate = true,
  mills = true,
}

-- Vanilla native tribal buildings live in their own separate native panel,
-- not the standard province building grid, so pure vanilla hides the Mod list.
M.VANILLA_NATIVE_BUILDINGS = {
  native_earthwork = true,
  native_palisade = true,
  native_fortified_house = true,
  native_ceremonial_fire_pit = true,
  native_irrigation = true,
  native_storehouse = true,
  native_longhouse = true,
  native_sweat_lodge = true,
  native_great_trail = true,
  native_three_sisters_field = true,
}

local function must(value, err)
  if err then error(err.message or tostring(err), 0) end
  return value
end

local function reason(job, message)
  message = tostring(message):match("^[^\r\n]*"):gsub("^runtime error: ", "")
  job.reasons[message] = (job.reasons[message] or 0) + 1
end

local function skip(job, why)
  job.skipped = job.skipped + 1
  reason(job, why)
end

local function to_thousandths(value)
  if value == nil then return nil end
  if value >= 0 then return math.floor(value * 1000 + 0.5) end
  return -math.floor((-value) * 1000 + 0.5)
end

local function live_treasury(game, player)
  local c = must(game.country.get(player))
  if c.treasury == nil then error("CT_TREASURY_UNKNOWN", 0) end
  return to_thousandths(c.treasury)
end

local function find_build_option(options, key)
  for _, opt in ipairs(options.options or {}) do
    if opt.action == "build" and opt.building == key then return opt end
  end
  return nil
end

local function option_ducat_cost(opt)
  for _, item in ipairs(opt.cost or {}) do
    if item.resource == "ducats" then return to_thousandths(item.amount) end
  end
  return 0
end

-- Extract custom mod buildings outside the vanilla panel, goods manufactories, and native buildings.
function M.extra_buildings(catalog)
  local out = {}
  for _, def in ipairs(catalog or {}) do
    if not M.VANILLA_SLOTS[def.building]
      and not M.VANILLA_GOODS_MANUFACTORIES[def.building]
      and not M.VANILLA_NATIVE_BUILDINGS[def.building]
    then
      out[#out + 1] = def
    end
  end
  return out
end

-- Rank strictly by benefit_per_cost descending, total development descending, province ID ascending.
function M.sort_candidates(list)
  table.sort(list, function(a, b)
    if a.benefit_per_cost ~= b.benefit_per_cost then return a.benefit_per_cost > b.benefit_per_cost end
    if a.development ~= b.development then return a.development > b.development end
    return a.province < b.province
  end)
end

function M.count_buildable(snapshot)
  local structural, affordable = 0, 0
  for _, c in ipairs((snapshot and snapshot.candidates) or {}) do
    if c.can_ignore_treasury then structural = structural + 1 end
    if c.can then affordable = affordable + 1 end
  end
  return structural, affordable
end

function M.new(mode, building, building_name, include_subjects, param, session, snapshot)
  local list = {}
  for _, c in ipairs((snapshot and snapshot.candidates) or {}) do
    if c.can_ignore_treasury then
      list[#list + 1] = {
        province = c.province,
        owner = c.owner,
        resolved_building = c.resolved_building,
        cost = c.cost,
        benefit = c.benefit,
        benefit_per_cost = c.benefit_per_cost,
        development = c.development,
      }
    end
  end
  M.sort_candidates(list)
  return {
    action = "build_" .. mode,
    mode = mode,
    building = building,
    building_name = building_name or building,
    include_subjects = include_subjects == true,
    limit = mode == "count" and math.max(1, math.floor(param or 1)) or nil,
    reserve = mode == "reserve" and math.max(0, math.floor(param or 0)) * 1000 or nil,
    session = session.number,
    player = session.player,
    candidates = list,
    next = 1,
    phase = "run",
    reasons = {},
    empty_reason = #list == 0 and "CT_BUILD_NO_CANDIDATES" or nil,
    succeeded = 0,
    skipped = 0,
    failed = 0,
  }
end

local function step_one(job, game, frame_state)
  if job.mode == "count" and job.succeeded >= job.limit then
    job.phase = "done"
    return false
  end
  local cand = job.candidates[job.next]
  if not cand then
    job.phase = "done"
    return false
  end
  job.next = job.next + 1

  local opts = must(game.building.options(cand.province))
  local opt = find_build_option(opts, cand.resolved_building)
  if not opt then
    skip(job, "CT_BUILD_ALREADY_BUILT")
    return false
  end

  local cost = option_ducat_cost(opt)
  local before = frame_state and frame_state.treasury or nil
  if before == nil then
    before = live_treasury(game, job.player)
    if frame_state then frame_state.treasury = before end
  end
  if job.mode == "reserve" and (before - cost) < job.reserve then
    skip(job, "CT_BUILD_BELOW_RESERVE")
    return false
  end
  if cost > before then
    skip(job, "CT_BUILD_NO_TREASURY")
    return false
  end
  if not opt.can then
    local why = table.concat(opt.reasons or {}, "\n")
    skip(job, why ~= "" and why or "CT_NOT_ALLOWED")
    return false
  end

  if frame_state then frame_state.treasury = nil end
  local _, err = game.building.build(cand.province, cand.resolved_building)
  if err then
    job.failed = job.failed + 1
    reason(job, err.message or tostring(err))
    return true
  end

  job.succeeded = job.succeeded + 1
  local after = live_treasury(game, job.player)
  if cost > 0 and after >= before then
    reason(job, "CT_BUILD_TREASURY_UNCHANGED")
    job.phase = "done"
  elseif job.mode == "reserve" and after < job.reserve then
    reason(job, "CT_BUILD_RESERVE_BREACHED")
    job.phase = "done"
  elseif (before - after) ~= cost then
    reason(job, "CT_BUILD_TREASURY_CHANGED")
    job.phase = "done"
  elseif job.mode == "count" and job.succeeded >= job.limit then
    job.phase = "done"
  end
  return true
end

-- Execute up to one build command per frame (skipping ineligible candidates
-- quickly without wasting frames, bounded to stay well within task time limit).
function M.step(job, game)
  if job.phase == "done" then return true end
  local session, session_err = game.session.get()
  if session_err or not session or session.number ~= job.session or session.player ~= job.player then
    reason(job, "CT_SESSION_CHANGED")
    job.phase = "done"
    return true
  end
  local time = must(game.time.get())
  if not time.paused then
    must(game.time.pause())
    if not must(game.time.get()).paused then error("CT_PAUSE_FAILED", 0) end
  end

  local frame_state = {}
  for _ = 1, 4 do
    local ok, acted = pcall(step_one, job, game, frame_state)
    if not ok then
      job.failed = job.failed + 1
      reason(job, acted)
      -- Stop immediately if live treasury verification itself failed.
      if tostring(acted):find("CT_TREASURY_UNKNOWN", 1, true) then
        job.phase = "done"
      end
      break
    end
    if acted or job.phase == "done" then break end
  end
  return job.phase == "done"
end

return M
