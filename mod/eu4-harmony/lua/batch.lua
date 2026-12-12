-- Finite batches. All reads and commands come from Harmony capabilities.
local M = {}

local function must(value, err)
  if err then error(err.message or tostring(err), 0) end
  return value
end

local function reason(job, message)
  local cleaned = tostring(message or ""):match("^[^\r\n]*"):gsub("^runtime error: ", "")
  cleaned = cleaned:match("^%s*(.-)%s*$")
  if cleaned == "" then cleaned = "CT_NOT_ALLOWED" end
  job.reasons[cleaned] = (job.reasons[cleaned] or 0) + 1
end

local function first_reason(reasons)
  for _, line in ipairs(reasons or {}) do
    for part in tostring(line):gmatch("[^\r\n]+") do
      local trimmed = part:match("^%s*(.-)%s*$")
      if trimmed ~= "" then return trimmed end
    end
  end
  return nil
end

local function allowed(game, province, action)
  for _, option in ipairs(must(game.province.options(province))) do
    if option.action == action then
      return option.can, table.concat(option.reasons or {}, "\n")
    end
  end
  error("the game did not return " .. action .. " eligibility", 0)
end

function M.sort(areas)
  table.sort(areas, function(a, b)
    if a.development ~= b.development then return a.development > b.development end
    local ac, bc = a.make_state_cost, b.make_state_cost
    if ac ~= bc then
      if ac == nil then return false end
      if bc == nil then return true end
      return ac < bc
    end
    return a.area < b.area
  end)
end

function M.new(action, session, provinces)
  local owned = {}
  for _, p in ipairs(provinces) do
    if p.owner == session.player then owned[#owned + 1] = p.id end
  end
  table.sort(owned)
  return {
    action = action, kind = "province", session = session.number, player = session.player,
    source = owned, scan = 1, seen = {}, candidates = {}, next = 1,
    phase = action == "raze" and "run" or "scan", reasons = {},
    succeeded = 0, skipped = 0, failed = 0,
  }
end

function M.new_subjects(action, session, country)
  local seen, subjects = {}, {}
  for _, r in ipairs(country.relations or {}) do
    if r.kind == "subject" and not seen[r.country] then
      seen[r.country] = true
      subjects[#subjects + 1] = r.country
    end
  end
  table.sort(subjects)
  return {
    action = action, kind = "subject", session = session.number, player = session.player,
    candidates = subjects, next = 1, phase = "run", reasons = {},
    empty_reason = #subjects == 0 and "CT_NO_SUBJECTS" or nil,
    succeeded = 0, skipped = 0, failed = 0,
  }
end

function M.new_tribute(tribute_type, session, country)
  local seen, subjects = {}, {}
  for _, r in ipairs(country.relations or {}) do
    if r.kind == "subject" and not seen[r.country] then
      seen[r.country] = true
      subjects[#subjects + 1] = r.country
    end
  end
  table.sort(subjects)
  return {
    action = "tribute_" .. tribute_type,
    tribute_type = tribute_type,
    kind = "tribute",
    session = session.number,
    player = session.player,
    candidates = subjects,
    next = 1,
    phase = "run",
    reasons = {},
    saw_tributary = false,
    empty_reason = #subjects == 0 and "CT_NO_TRIBUTARIES" or nil,
    succeeded = 0, skipped = 0, failed = 0,
  }
end

local function skip(job, why)
  job.skipped = job.skipped + 1
  reason(job, why)
end

local function find_interaction(options, key)
  for _, option in ipairs(options) do
    if option.interaction == key then return option end
  end
  return nil
end

local function run_subject(job, game)
  local tag = job.candidates[job.next]
  if not tag then job.phase = "done"; return end
  job.next = job.next + 1
  local country = must(game.country.get(job.player))
  local still_subject = false
  for _, r in ipairs(country.relations or {}) do
    if r.kind == "subject" and r.country == tag then still_subject = true; break end
  end
  if not still_subject then skip(job, "CT_NO_LONGER_SUBJECT"); return end
  local option = find_interaction(must(game.subject.options(tag)), "divert_trade")
  if not option then skip(job, "CT_DIVERT_TRADE_UNAVAILABLE"); return end
  local why = table.concat(option.reasons or {}, "\n")
  if job.action == "divert_trade" then
    if option.active then skip(job, "CT_ALREADY_DIVERTING_TRADE"); return end
    if not option.can then skip(job, why ~= "" and why or "CT_NOT_ALLOWED"); return end
    local delta = option.liberty_desire_change
    if delta == nil then skip(job, "CT_LIBERTY_DESIRE_UNKNOWN"); return end
    local ld = must(game.subject.liberty_desire(tag))
    local projected_raw = ld.raw + delta
    if projected_raw >= ld.disloyal_at or (ld.disloyal and delta >= 0) then
      skip(job, "CT_LIBERTY_DESIRE_TOO_HIGH")
      return
    end
    local _, err = game.subject.interact(tag, "divert_trade")
    if err then
      job.failed = job.failed + 1
      reason(job, err.message or tostring(err))
      return
    end
    job.succeeded = job.succeeded + 1
    local after, after_err = game.subject.liberty_desire(tag)
    if after_err then
      reason(job, after_err.message or tostring(after_err))
    elseif after.disloyal then
      reason(job, "CT_LIBERTY_DESIRE_DISLOYAL_AFTER")
    elseif after.raw ~= projected_raw then
      reason(job, "CT_LIBERTY_DESIRE_CHANGED")
    end
  else
    if not option.active then skip(job, "CT_NOT_DIVERTING_TRADE"); return end
    if not option.can then skip(job, why ~= "" and why or "CT_NOT_ALLOWED"); return end
    local _, err = game.subject.interact(tag, "divert_trade")
    if err then
      job.failed = job.failed + 1
      reason(job, err.message or tostring(err))
    else
      job.succeeded = job.succeeded + 1
    end
  end
end

local function find_tribute_option(options, key)
  for _, option in ipairs(options or {}) do
    if option.tribute_type == key then return option end
  end
  return nil
end

local function run_tribute(job, game)
  local tag = job.candidates[job.next]
  if not tag then
    if not job.saw_tributary and job.succeeded == 0 and job.skipped == 0 and job.failed == 0 and not job.empty_reason then
      job.empty_reason = "CT_NO_TRIBUTARIES"
    end
    job.phase = "done"
    return
  end
  job.next = job.next + 1
  local country = must(game.country.get(job.player))
  local still_subject = false
  for _, r in ipairs(country.relations or {}) do
    if r.kind == "subject" and r.country == tag then still_subject = true; break end
  end
  if not still_subject then skip(job, "CT_NO_LONGER_SUBJECT"); return end
  local info = must(game.subject.tribute_options(tag))
  if not info.can_send_tribute then return end
  job.saw_tributary = true
  if info.current == job.tribute_type then
    skip(job, "CT_ALREADY_TRIBUTE_TYPE")
    return
  end
  local option = find_tribute_option(info.options, job.tribute_type)
  if not option then skip(job, "CT_NOT_ALLOWED"); return end
  if option.active then skip(job, "CT_ALREADY_TRIBUTE_TYPE"); return end
  if not option.can then
    skip(job, first_reason(option.reasons) or "CT_NOT_ALLOWED")
    return
  end
  local _, err = game.subject.set_tribute(tag, job.tribute_type)
  if err then
    job.failed = job.failed + 1
    reason(job, err.message or tostring(err))
  else
    job.succeeded = job.succeeded + 1
  end
end

local function run_one(job, game)
  local candidate = job.candidates[job.next]
  if not candidate then job.phase = "done"; return end
  job.next = job.next + 1
  local id = type(candidate) == "table" and candidate.province or candidate
  local listed = must(game.province.list({ provinces = { id } }))
  if not listed[1] or listed[1].owner ~= job.player then
    skip(job, "CT_NO_LONGER_OWNED")
    return
  end
  local capacity_before, expected_cost
  if job.action ~= "raze" then
    local area = must(game.province.area(id))
    if area.owner ~= job.player or area.area ~= candidate.area then
      skip(job, "CT_AREA_CHANGED")
      return
    end
    if job.action == "make_state" then
      if area.state == "state" then skip(job, "CT_ALREADY_STATE"); return end
      if area.trade_company then skip(job, "CT_TRADE_COMPANY"); return end
      if area.make_state_cost == nil then
        reason(job, area.unavailable_reason or "CT_CAPACITY_UNKNOWN")
        job.phase = "done"
        return
      end
      local capacity = must(game.country.governing_capacity())
      capacity_before, expected_cost = capacity.used, area.make_state_cost
      -- Values are whole thousandths, so the boundary has no float epsilon.
      if capacity.used > capacity.max or capacity.used + expected_cost > capacity.max then
        skip(job, "CT_CAPACITY_FULL")
        return
      end
    elseif area.state ~= "state" then
      skip(job, "CT_ALREADY_TERRITORY")
      return
    end
  end
  local can, why = allowed(game, id, job.action)
  if not can then skip(job, why ~= "" and why or "CT_NOT_ALLOWED"); return end
  local _, err = game.province[job.action](id)
  if err then
    job.failed = job.failed + 1
    reason(job, err.message or tostring(err))
  else
    job.succeeded = job.succeeded + 1
    if job.action == "make_state" then
      local after = must(game.country.governing_capacity())
      if after.used ~= capacity_before + expected_cost or after.used > after.max then
        reason(job, "CT_CAPACITY_CHANGED")
        job.phase = "done"
      end
    end
  end
end

-- One bounded piece, called every frame even while paused. A fresh session
-- and country check precedes every piece, including the initial scan.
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
  if job.kind == "subject" then
    local ok, why = pcall(run_subject, job, game)
    if not ok then
      job.failed = job.failed + 1
      reason(job, why)
    end
    return job.phase == "done"
  end
  if job.kind == "tribute" then
    local ok, why = pcall(run_tribute, job, game)
    if not ok then
      job.failed = job.failed + 1
      reason(job, why)
    end
    return job.phase == "done"
  end
  if job.action == "raze" and #job.candidates == 0 then job.candidates = job.source end
  if job.phase == "scan" then
    local id = job.source[job.scan]
    job.scan = job.scan + 1
    if not id then
      if job.action == "make_state" then M.sort(job.candidates) end
      job.phase = "run"
    elseif not job.seen[id] then
      job.seen[id] = true
      local ok, area = pcall(function() return must(game.province.area(id)) end)
      if not ok then
        job.failed = job.failed + 1
        reason(job, area)
        if job.action == "make_state" then job.phase = "done" end
      else
        for _, p in ipairs(area.provinces) do job.seen[p] = true end
        if area.owner ~= job.player then
          skip(job, "CT_NO_LONGER_OWNED")
        elseif job.action == "make_state" and area.state == "state" then
          skip(job, "CT_ALREADY_STATE")
        elseif job.action == "make_state" and area.trade_company then
          skip(job, "CT_TRADE_COMPANY")
        elseif job.action == "make_territory" and area.state ~= "state" then
          skip(job, "CT_ALREADY_TERRITORY")
        else
          area.province = id
          job.candidates[#job.candidates + 1] = area
        end
      end
    end
  else
    local ok, why = pcall(run_one, job, game)
    if not ok then
      job.failed = job.failed + 1
      reason(job, why)
      -- An uncertain capacity read must stop state creation, never guess.
      if job.action == "make_state" then job.phase = "done" end
    end
  end
  return job.phase == "done"
end

return M
