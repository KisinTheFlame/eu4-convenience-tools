local batch = require("batch")
local running
local status = { key = "CT_READY" }
local details = ""
local action_text = {
  make_territory = "CT_ABANDON",
  make_state = "CT_STATE",
  raze = "CT_RAZE",
  divert_trade = "CT_DIVERT_TRADE",
  cancel_divert_trade = "CT_CANCEL_DIVERT_TRADE",
}
local subject_action = { divert_trade = true, cancel_divert_trade = true }

local function must(value, err)
  if err then error(err.message or tostring(err), 0) end
  return value
end

local function translated(message)
  if message:sub(1, 3) == "CT_" then return text.get(message) end
  return message
end

local function paint(game)
  local w = game.window.tools
  local session = game.session.get()
  local enabled = running == nil and session ~= nil and session.player ~= nil
  w.make_territory.enabled = enabled
  w.make_state.enabled = enabled
  w.raze.enabled = enabled
  w.divert_trade.enabled = enabled
  w.cancel_divert_trade.enabled = enabled
  w.result.text = status
  w.result.tooltip = { text = details }
end

local function finish(job)
  status = { key = "CT_RESULT", values = {
    ACTION = text.get(action_text[job.action]),
    SUCCESS = job.succeeded, SKIPPED = job.skipped, FAILED = job.failed,
  } }
  local reasons = {}
  for message, count in pairs(job.reasons) do reasons[#reasons + 1] = { message, count } end
  table.sort(reasons, function(a, b)
    if a[2] ~= b[2] then return a[2] > b[2] end
    return a[1] < b[1]
  end)
  local lines = {}
  for _, entry in ipairs(reasons) do
    lines[#lines + 1] = translated(entry[1]) .. " (" .. entry[2] .. ")"
  end
  if #lines == 0 and job.empty_reason then
    details = translated(job.empty_reason)
  else
    details = table.concat(lines, "\n")
  end
  log("batch " .. job.action .. ": " .. job.succeeded .. " succeeded, " .. job.skipped .. " skipped, " .. job.failed .. " failed")
  if #reasons == 0 and job.empty_reason then log(job.empty_reason) end
  for _, entry in ipairs(reasons) do log(entry[1] .. ": " .. entry[2]) end
end

return {
  windows = {
    tools = {
      size = { 508, 408 }, title = { key = "CT_TITLE" }, ribbon = "blue",
      entry = { image = "gfx/interface/convenience_tools_entry.dds", tooltip = { key = "CT_TITLE" } },
      items = {
        { type = "row", at = { 24, 66 }, spacing = 8, align = "center", items = {
          { type = "icon", sprite = "GFX_in_state_icon", size = { 34, 34 } },
          { type = "text", text = { key = "CT_STATES" }, font = "heading", size = { 360, 28 } },
        } },
        { type = "row", at = { 24, 106 }, spacing = 12, items = {
          { type = "button", name = "make_state", text = { key = "CT_STATE" }, size = { 224, 31 } },
          { type = "button", name = "make_territory", text = { key = "CT_ABANDON" }, size = { 224, 31 } },
        } },
        { type = "row", at = { 24, 153 }, spacing = 6, align = "center", items = {
          { type = "icon", sprite = "GFX_development_button_raze", size = { 36, 36 } },
          { type = "text", text = { key = "CT_CONQUEST" }, font = "heading", size = { 360, 28 } },
        } },
        { type = "button", name = "raze", text = { key = "CT_RAZE" }, size = { 224, 31 }, at = { 24, 195 } },
        { type = "row", at = { 24, 242 }, spacing = 8, align = "center", items = {
          { type = "icon", sprite = "GFX_diplomacy_leadvassal", size = { 34, 34 } },
          { type = "text", text = { key = "CT_SUBJECTS" }, font = "heading", size = { 360, 28 } },
        } },
        { type = "row", at = { 24, 282 }, spacing = 12, items = {
          { type = "button", name = "divert_trade", text = { key = "CT_DIVERT_TRADE" }, size = { 224, 31 } },
          { type = "button", name = "cancel_divert_trade", text = { key = "CT_CANCEL_DIVERT_TRADE" }, size = { 224, 31 } },
        } },
        { type = "text", name = "result", text = { key = "CT_READY" }, size = { 460, 22 }, at = { 24, 325 } },
      },
    },
  },

  on_session = function(game)
    running, status, details = nil, { key = "CT_READY" }, ""
    paint(game)
  end,

  on_button = function(game, name, click)
    if running or click.right then return end
    local action = name:match("^tools%.(.*)$")
    if not action_text[action] then return end
    details = ""
    local ok, why = pcall(function()
      local session = must(game.session.get())
      if not session.player then error("CT_NO_COUNTRY", 0) end
      must(game.time.pause())
      if not must(game.time.get()).paused then error("CT_PAUSE_FAILED", 0) end
      if subject_action[action] then
        running = batch.new_subjects(action, session, must(game.country.get(session.player)))
      else
        running = batch.new(action, session, must(game.province.list()))
      end
      status = { key = "CT_RUNNING" }
    end)
    if not ok then status = { text = translated(tostring(why)) } end
    paint(game)
  end,

  on_frame = function(game)
    if running then
      local job = running
      local ok, done = pcall(batch.step, job, game)
      if not ok then
        job.failed = job.failed + 1
        job.reasons[tostring(done)] = (job.reasons[tostring(done)] or 0) + 1
        done = true
      end
      if done then finish(job); running = nil end
    end
    paint(game)
  end,
}
