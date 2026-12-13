local batch = require("batch")
local build_batch = require("build_batch")

local running
local status = { key = "CT_READY" }
local details = ""
local action_text = {
  make_territory = "CT_ABANDON",
  make_state = "CT_STATE",
  raze = "CT_RAZE",
  divert_trade = "CT_DIVERT_TRADE",
  cancel_divert_trade = "CT_CANCEL_DIVERT_TRADE",
  tribute_none = "CT_TRIBUTE_NONE",
  tribute_cash = "CT_TRIBUTE_CASH",
  tribute_adm = "CT_TRIBUTE_ADM",
  tribute_dip = "CT_TRIBUTE_DIP",
  tribute_mil = "CT_TRIBUTE_MIL",
  tribute_manpower = "CT_TRIBUTE_MANPOWER",
}
local subject_action = { divert_trade = true, cancel_divert_trade = true }
local tribute_action = {
  tribute_none = "none",
  tribute_cash = "cash",
  tribute_adm = "adm",
  tribute_dip = "dip",
  tribute_mil = "mil",
  tribute_manpower = "manpower",
}
local TRIBUTE_BUTTONS = { "tribute_none", "tribute_cash", "tribute_adm", "tribute_dip", "tribute_mil", "tribute_manpower" }

-- Session-scoped state for the tool and batch building windows (reset on new session).
local tools_open = false
local build_open = false
local build_defined = false
local last_enabled = nil
local written = { tools = {}, build = {} }
local NIL_SENTINEL = {}
local selected_building = nil
local build_count_n = 5
local build_reserve_x = 500
local include_subjects = false
local build_status = { key = "CT_READY" }
local build_details = ""
local catalog_loaded = false
local catalog_by_key = {}
local has_generic_manufactory = false
local panel_slots = {}      -- { building, sprite, page }
local page_decor = {}       -- { name, page } when #pages > 1
local total_pages = 1
local current_page = 1
local counts = {}
local scan_queue = {}
local scan_index = 1

local LEFT_X = 20
local LEFT_Y = 66
local MAX_PAGE_H = 496
local CARD_W = 308
local CARD_H = 72
local CARD_GAP = 18

-- Fallback vanilla province-view layout (matches provinceview.gui new_buildings_entry2)
-- used only if building.panel() is unavailable in a minimal test environment.
local function fallback_vanilla_panel()
  return {
    width = 396,
    height = 488,
    icons = {
      { sprite = "GFX_banner_left_3", frame = 1, x = 4, y = 0 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 1, x = 15, y = 3 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 53, y = 41 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 105, y = 41 },
      { sprite = "GFX_banner_right_3", frame = 1, x = 196, y = 0 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 2, x = 213, y = 3 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 260, y = 41 },
      { sprite = "GFX_banner_left_4", frame = 1, x = 4, y = 97 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 3, x = 15, y = 100 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 53, y = 138 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 157, y = 138 },
      { sprite = "GFX_banner_right_2", frame = 1, x = 248, y = 97 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 4, x = 265, y = 100 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 312, y = 138 },
      { sprite = "GFX_banner_left_4", frame = 1, x = 4, y = 194 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 5, x = 15, y = 197 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 53, y = 235 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 157, y = 235 },
      { sprite = "GFX_banner_right_2", frame = 1, x = 248, y = 194 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 6, x = 265, y = 197 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 312, y = 235 },
      { sprite = "GFX_banner_left_4", frame = 1, x = 4, y = 291 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 7, x = 15, y = 294 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 53, y = 332 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 105, y = 332 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 157, y = 332 },
      { sprite = "GFX_banner_right_2", frame = 1, x = 248, y = 291 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 9, x = 265, y = 294 },
      { sprite = "GFX_building_upgrade_icon", frame = 1, x = 312, y = 332 },
      { sprite = "GFX_banner_left_5L", frame = 1, x = 4, y = 388 },
      { sprite = "GFX_macro_buildings_category_strip", frame = 8, x = 15, y = 391 },
    },
    labels = {},
    slots = {
      { building = "marketplace", sprite = "GFX_marketplace", x = 9, y = 32 },
      { building = "trade_depot", sprite = "GFX_trade_depot", x = 61, y = 32 },
      { building = "stock_exchange", sprite = "GFX_stock_exchange", x = 113, y = 32 },
      { building = "courthouse", sprite = "GFX_courthouse", x = 216, y = 32 },
      { building = "town_hall", sprite = "GFX_town_hall", x = 268, y = 32 },
      { building = "university", sprite = "GFX_university", x = 320, y = 32 },
      { building = "dock", sprite = "GFX_dock", x = 9, y = 129 },
      { building = "drydock", sprite = "GFX_drydock", x = 61, y = 129 },
      { building = "shipyard", sprite = "GFX_shipyard", x = 113, y = 129 },
      { building = "grand_shipyard", sprite = "GFX_grand_shipyard", x = 165, y = 129 },
      { building = "workshop", sprite = "GFX_workshop", x = 268, y = 129 },
      { building = "counting_house", sprite = "GFX_counting_house", x = 320, y = 129 },
      { building = "barracks", sprite = "GFX_barracks", x = 9, y = 226 },
      { building = "training_fields", sprite = "GFX_training_fields", x = 61, y = 226 },
      { building = "regimental_camp", sprite = "GFX_regimental_camp", x = 113, y = 226 },
      { building = "conscription_center", sprite = "GFX_conscription_center", x = 165, y = 226 },
      { building = "temple", sprite = "GFX_temple", x = 268, y = 226 },
      { building = "cathedral", sprite = "GFX_cathedral", x = 320, y = 226 },
      { building = "fort_15th", sprite = "GFX_fort_15th", x = 9, y = 323 },
      { building = "fort_16th", sprite = "GFX_fort_16th", x = 61, y = 323 },
      { building = "fort_17th", sprite = "GFX_fort_17th", x = 113, y = 323 },
      { building = "fort_18th", sprite = "GFX_fort_18th", x = 165, y = 323 },
      { building = "coastal_defence", sprite = "GFX_coastal_defence", x = 268, y = 323 },
      { building = "naval_battery", sprite = "GFX_naval_battery", x = 320, y = 323 },
      { building = "manufactory", sprite = "GFX_manufactory", x = 9, y = 420 },
      { building = "ramparts", sprite = "GFX_ramparts", x = 61, y = 420 },
      { building = "impressment_offices", sprite = "GFX_impressment_offices", x = 113, y = 420 },
      { building = "state_house", sprite = "GFX_state_house", x = 165, y = 420 },
      { building = "soldier_households", sprite = "GFX_soldier_households", x = 217, y = 420 },
      { building = "furnace", sprite = "GFX_furnace", x = 269, y = 420 },
    },
  }
end

-- Split a tall mod building panel into pages along natural category-row bands so
-- no banner or icon is ever clipped. Pure vanilla fits on a single page.
local function compute_pages(panel)
  local slot_ys = {}
  for _, s in ipairs(panel.slots or {}) do slot_ys[#slot_ys + 1] = s.y end
  table.sort(slot_ys)
  if #slot_ys == 0 or (panel.height or 0) <= MAX_PAGE_H then
    return { { top = 0, bottom = math.max(panel.height or 488, 488) } }
  end

  local bands = {}
  for _, y in ipairs(slot_ys) do
    local last = bands[#bands]
    if not last or (y - last.slot_y) > 28 then
      bands[#bands + 1] = { slot_y = y, top = math.max(0, y - 34), bottom = y + 68 }
    else
      last.bottom = math.max(last.bottom, y + 68)
    end
  end
  bands[1].top = 0

  local pages = {}
  local cur_top = bands[1].top
  local cur_bottom = bands[1].bottom
  for i = 2, #bands do
    local b = bands[i]
    if (b.bottom - cur_top) <= MAX_PAGE_H then
      cur_bottom = b.bottom
    else
      pages[#pages + 1] = { top = cur_top, bottom = cur_bottom }
      cur_top = b.top
      cur_bottom = b.bottom
    end
  end
  pages[#pages + 1] = { top = cur_top, bottom = cur_bottom }
  return pages
end

local function page_for_y(pages, y)
  for idx, p in ipairs(pages) do
    if y >= p.top and y < p.bottom then return idx end
  end
  for idx, p in ipairs(pages) do
    if y < p.bottom then return idx end
  end
  return #pages
end

local function clamp(v, lo, hi)
  if v < lo then return lo end
  if v > hi then return hi end
  return v
end

-- Build the complete dynamic `build` window specification from the active game/mod
-- building panel layout, plus the right-side summary and three framed mode cards.
local function make_build_window_spec(panel)
  local pages = compute_pages(panel)
  total_pages = #pages
  current_page = clamp(current_page, 1, total_pages)
  panel_slots = {}
  page_decor = {}

  local left_w = clamp(panel.width or 396, 396, 600)
  local max_page_h = 488
  for _, p in ipairs(pages) do
    max_page_h = math.max(max_page_h, math.min(MAX_PAGE_H, p.bottom - p.top))
  end

  local right_x = LEFT_X + left_w + 22
  local win_w = right_x + CARD_W + 24
  local pager_h = total_pages > 1 and 28 or 0
  local result_y = LEFT_Y + max_page_h + pager_h + 10
  local win_h = result_y + 86
  local items = {}

  local decor_idx = 0
  local function add_decor(item, page_idx)
    if total_pages > 1 then
      decor_idx = decor_idx + 1
      local dname = "d_" .. decor_idx
      item.name = dname
      item.visible = (page_idx == current_page)
      page_decor[#page_decor + 1] = { name = dname, page = page_idx }
    end
    items[#items + 1] = item
  end

  -- 1. Decorative icons (category banners, category icons, upgrade arrows)
  for _, ic in ipairs(panel.icons or {}) do
    local p = page_for_y(pages, ic.y)
    local x = LEFT_X + ic.x
    local y = LEFT_Y + (ic.y - pages[p].top)
    if x >= 0 and y >= 0 and x + 16 <= win_w and y + 16 <= win_h then
      add_decor({
        type = "icon",
        sprite = ic.sprite,
        frame = ic.frame or 1,
        size = { 16, 16 },
        at = { x, y },
      }, p)
    end
  end

  -- 2. Localized category titles on banners
  for _, lbl in ipairs(panel.labels or {}) do
    local p = page_for_y(pages, lbl.y)
    local x = LEFT_X + lbl.x
    local y = LEFT_Y + (lbl.y - pages[p].top)
    local max_w = (LEFT_X + left_w) - x
    if x >= 0 and y >= 0 and max_w >= 20 and y + 18 <= win_h then
      add_decor({
        type = "text",
        text = { text = lbl.text },
        align = lbl.align or "left",
        size = { clamp(math.max(lbl.width or 100, 110), 20, max_w), clamp(lbl.height or 18, 18, 24) },
        at = { x, y },
      }, p)
    end
  end

  -- 3. Clickable building slots + buildable count right beneath each icon
  for _, slot in ipairs(panel.slots or {}) do
    local p = page_for_y(pages, slot.y)
    local x = LEFT_X + slot.x
    local y = LEFT_Y + (slot.y - pages[p].top)
    if x >= 0 and y >= 0 and x + 48 <= win_w and y + 67 <= win_h then
      local idx = #panel_slots + 1
      panel_slots[idx] = { building = slot.building, sprite = slot.sprite, page = p }
      items[#items + 1] = {
        type = "button",
        name = "b_" .. idx,
        sprite = slot.sprite,
        size = { 48, 48 },
        at = { x, y },
        visible = (p == current_page),
      }
      local lx = math.max(0, x - 2)
      local lw = math.min(52, win_w - lx)
      items[#items + 1] = {
        type = "text",
        name = "n_" .. idx,
        text = { key = "CT_READY" },
        align = "center",
        size = { lw, 18 },
        at = { lx, y + 49 },
        visible = (p == current_page),
      }
    end
  end

  -- 4. Optional page switcher below left pane (only for tall mods with >1 page)
  if total_pages > 1 then
    local py = LEFT_Y + max_page_h + 4
    local px = LEFT_X + math.floor((left_w - 116) / 2)
    items[#items + 1] = { type = "button", name = "page_prev", sprite = "GFX_decrease_button_left", size = { 22, 22 }, at = { px, py } }
    items[#items + 1] = { type = "text", name = "page_label", text = { text = current_page .. " / " .. total_pages }, align = "center", size = { 64, 22 }, at = { px + 26, py + 2 } }
    items[#items + 1] = { type = "button", name = "page_next", sprite = "GFX_increase_button", size = { 22, 22 }, at = { px + 94, py } }
  end

  -- 5. Right column: clean summary (no affordable/treasury), native checkbox, and 3 distinct framed mode cards
  local card1_y = 160
  local card2_y = card1_y + CARD_H + CARD_GAP
  local card3_y = card2_y + CARD_H + CARD_GAP

  local right = {
    { type = "text", name = "summary_title", font = "heading", text = { key = "CT_BUILD_PICK_PROMPT" }, size = { CARD_W, 26 }, at = { right_x, 66 } },
    { type = "text", name = "summary_info", text = { key = "CT_READY" }, size = { CARD_W, 22 }, at = { right_x, 94 } },
    { type = "button", name = "toggle_subjects", sprite = "GFX_checkbox_gold_24", frame = include_subjects and 2 or 1, size = { 24, 24 }, at = { right_x, 121 } },
    { type = "text", text = { key = "CT_BUILD_TOGGLE_SUBJECTS" }, size = { CARD_W - 34, 22 }, at = { right_x + 30, 124 } },

    -- Mode 1 card: Build to max
    { type = "icon", sprite = "GFX_policy_entry_bg", size = { CARD_W, CARD_H }, at = { right_x, card1_y } },
    { type = "text", text = { key = "CT_BUILD_CARD_MAX" }, size = { CARD_W - 28, 20 }, at = { right_x + 14, card1_y + 9 } },
    { type = "button", name = "build_max", text = { key = "CT_BUILD_EXEC" }, size = { 109, 31 }, at = { right_x + 185, card1_y + 32 } },

    -- Mode 2 card: Build fixed count (native peace-treaty stepper)
    { type = "icon", sprite = "GFX_policy_entry_bg", size = { CARD_W, CARD_H }, at = { right_x, card2_y } },
    { type = "text", text = { key = "CT_BUILD_CARD_COUNT" }, size = { CARD_W - 28, 20 }, at = { right_x + 14, card2_y + 9 } },
    { type = "text", name = "count_value", text = { key = "CT_BUILD_COUNT_VAL", values = { N = build_count_n } }, align = "right", size = { 76, 22 }, at = { right_x + 14, card2_y + 38 } },
    { type = "button", name = "count_dec", sprite = "GFX_decrease_button_left", size = { 22, 22 }, at = { right_x + 98, card2_y + 36 }, tooltip = { key = "CT_BUILD_COUNT_STEP_TIP" } },
    { type = "button", name = "count_inc", sprite = "GFX_increase_button", size = { 22, 22 }, at = { right_x + 123, card2_y + 36 }, tooltip = { key = "CT_BUILD_COUNT_STEP_TIP" } },
    { type = "button", name = "build_count", text = { key = "CT_BUILD_EXEC" }, size = { 109, 31 }, at = { right_x + 185, card2_y + 32 } },

    -- Mode 3 card: Keep treasury reserve (native peace-treaty gold stepper)
    { type = "icon", sprite = "GFX_policy_entry_bg", size = { CARD_W, CARD_H }, at = { right_x, card3_y } },
    { type = "text", text = { key = "CT_BUILD_CARD_RESERVE" }, size = { CARD_W - 28, 20 }, at = { right_x + 14, card3_y + 9 } },
    { type = "icon", sprite = "GFX_icon_gold", size = { 27, 27 }, at = { right_x + 12, card3_y + 33 } },
    { type = "text", name = "reserve_value", text = { text = tostring(build_reserve_x) }, align = "right", size = { 50, 22 }, at = { right_x + 40, card3_y + 38 } },
    { type = "button", name = "reserve_dec", sprite = "GFX_decrease_button_left", size = { 22, 22 }, at = { right_x + 98, card3_y + 36 }, tooltip = { key = "CT_BUILD_RESERVE_STEP_TIP" } },
    { type = "button", name = "reserve_inc", sprite = "GFX_increase_button", size = { 22, 22 }, at = { right_x + 123, card3_y + 36 }, tooltip = { key = "CT_BUILD_RESERVE_STEP_TIP" } },
    { type = "button", name = "build_reserve", text = { key = "CT_BUILD_EXEC" }, size = { 109, 31 }, at = { right_x + 185, card3_y + 32 } },

    -- Bottom status line
    { type = "text", name = "build_result", text = { key = "CT_READY" }, size = { win_w - 40, 22 }, at = { LEFT_X, result_y } },
  }
  for _, item in ipairs(right) do items[#items + 1] = item end

  return {
    size = { win_w, win_h },
    title = { key = "CT_BUILD_TITLE" },
    ribbon = "blue",
    close = true,
    moveable = true,
    items = items,
  }
end

local function must(value, err)
  if err then error(err.message or tostring(err), 0) end
  return value
end

local function translated(message)
  if message:sub(1, 3) == "CT_" then return text.get(message) end
  return message
end

local function building_display_name(key)
  if key == "manufactory" then return text.get("CT_BUILD_MANUFACTORY_NAME") end
  local def = catalog_by_key[key]
  if def and def.name and def.name ~= "" then return def.name end
  return key
end

local function building_exists_in_game(key)
  if key == "manufactory" then return has_generic_manufactory end
  return catalog_by_key[key] ~= nil
end

local function load_catalog(game)
  local cat, err = game.building.catalog()
  if err or not cat then return false end
  catalog_by_key = {}
  has_generic_manufactory = false
  for _, def in ipairs(cat) do
    catalog_by_key[def.building] = def
    if def.is_manufactory then has_generic_manufactory = true end
  end
  catalog_loaded = true
  return true
end

local function same_value(a, b)
  if a == b then return true end
  if a == NIL_SENTINEL or b == NIL_SENTINEL then return false end
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  if a.key ~= b.key or a.text ~= b.text then return false end
  local av, bv = a.values, b.values
  if av == bv then return true end
  if type(av) ~= "table" or type(bv) ~= "table" then return false end
  for k, v in pairs(av) do
    if bv[k] ~= v then return false end
  end
  for k in pairs(bv) do
    if av[k] == nil then return false end
  end
  return true
end

local function set_prop(win, win_name, widget, prop, value)
  local wcache = written[win_name]
  local pcache = wcache[widget]
  if not pcache then
    pcache = {}
    wcache[widget] = pcache
  end
  local encoded = value == nil and NIL_SENTINEL or value
  if same_value(pcache[prop], encoded) then return end
  win[widget][prop] = value
  pcache[prop] = encoded
end

local function ensure_build_window_defined(game)
  if build_defined then return end
  if not catalog_loaded then load_catalog(game) end
  local panel, err = game.building.panel()
  if err or not panel or not panel.slots or #panel.slots == 0 then
    panel = fallback_vanilla_panel()
  end
  game.window.define("build", make_build_window_spec(panel))
  written.build = {}
  build_defined = true
end

local function scan_one(game, key)
  if not building_exists_in_game(key) then
    counts[key] = { eligible = 0 }
    return nil
  end
  local snap, err = game.building.candidates(key, { include_subjects = include_subjects })
  if err or not snap then return nil end
  local eligible = build_batch.count_buildable(snap)
  counts[key] = { eligible = eligible }
  return snap
end

local function queue_scan(game)
  counts = {}
  scan_queue = {}
  scan_index = 1
  if not catalog_loaded then load_catalog(game) end
  if selected_building then
    scan_one(game, selected_building)
  end
  -- Prioritize slots on the current page first, then remaining pages.
  for _, pass in ipairs({ true, false }) do
    for _, slot in ipairs(panel_slots) do
      local on_page = (slot.page == current_page)
      if on_page == pass and slot.building ~= selected_building then
        if building_exists_in_game(slot.building) then
          scan_queue[#scan_queue + 1] = slot.building
        else
          counts[slot.building] = { eligible = 0 }
        end
      end
    end
  end
end

local function reset_session_ui()
  tools_open = false
  build_open = false
  build_defined = false
  last_enabled = nil
  written.tools = {}
  written.build = {}
  selected_building = nil
  build_count_n = 5
  build_reserve_x = 500
  include_subjects = false
  build_status = { key = "CT_READY" }
  build_details = ""
  catalog_loaded = false
  catalog_by_key = {}
  has_generic_manufactory = false
  panel_slots = {}
  page_decor = {}
  total_pages = 1
  current_page = 1
  counts = {}
  scan_queue = {}
  scan_index = 1
end

local function paint_build(game, enabled)
  if not build_defined then return end
  local w = game.window.build

  if total_pages > 1 then
    for _, d in ipairs(page_decor) do
      set_prop(w, "build", d.name, "visible", d.page == current_page)
    end
    set_prop(w, "build", "page_label", "text", { text = current_page .. " / " .. total_pages })
    set_prop(w, "build", "page_prev", "enabled", enabled and current_page > 1)
    set_prop(w, "build", "page_next", "enabled", enabled and current_page < total_pages)
  end

  for idx, slot in ipairs(panel_slots) do
    local visible = (slot.page == current_page)
    local key = slot.building
    local btn_name = "b_" .. idx
    local lbl_name = "n_" .. idx
    set_prop(w, "build", btn_name, "visible", visible)
    set_prop(w, "build", lbl_name, "visible", visible)
    if visible then
      local c = counts[key]
      local is_selected = (selected_building == key)
      local name = building_display_name(key)
      if c == nil then
        set_prop(w, "build", btn_name, "enabled", enabled)
        set_prop(w, "build", btn_name, "tooltip", { text = name })
        set_prop(w, "build", lbl_name, "text", is_selected and { text = "§G[*]§!" } or { key = "CT_READY" })
      elseif c.eligible > 0 then
        set_prop(w, "build", btn_name, "enabled", enabled)
        set_prop(w, "build", btn_name, "tooltip", { key = "CT_BUILD_SLOT_TIP", values = { NAME = name, ELIGIBLE = c.eligible } })
        if is_selected then
          set_prop(w, "build", lbl_name, "text", { text = "§G[" .. c.eligible .. "]§!" })
        else
          set_prop(w, "build", lbl_name, "text", { text = tostring(c.eligible) })
        end
      else
        set_prop(w, "build", btn_name, "enabled", false)
        set_prop(w, "build", btn_name, "tooltip", { key = "CT_BUILD_SLOT_UNAVAILABLE", values = { NAME = name } })
        set_prop(w, "build", lbl_name, "text", is_selected and { text = "§Y[0]§!" } or { key = "CT_READY" })
      end
    end
  end

  if selected_building then
    set_prop(w, "build", "summary_title", "text", { text = building_display_name(selected_building) })
    local c = counts[selected_building]
    if c then
      set_prop(w, "build", "summary_info", "text", { key = "CT_BUILD_SUMMARY", values = { ELIGIBLE = c.eligible } })
    else
      set_prop(w, "build", "summary_info", "text", { key = "CT_BUILD_LOADING" })
    end
  else
    set_prop(w, "build", "summary_title", "text", { key = "CT_BUILD_PICK_PROMPT" })
    set_prop(w, "build", "summary_info", "text", { key = "CT_READY" })
  end

  set_prop(w, "build", "toggle_subjects", "enabled", enabled)
  set_prop(w, "build", "toggle_subjects", "frame", include_subjects and 2 or 1)

  set_prop(w, "build", "count_value", "text", { key = "CT_BUILD_COUNT_VAL", values = { N = build_count_n } })
  set_prop(w, "build", "reserve_value", "text", { text = tostring(build_reserve_x) })
  set_prop(w, "build", "count_dec", "enabled", enabled and build_count_n > 1)
  set_prop(w, "build", "count_inc", "enabled", enabled)
  set_prop(w, "build", "reserve_dec", "enabled", enabled and build_reserve_x > 0)
  set_prop(w, "build", "reserve_inc", "enabled", enabled)

  local can_go = enabled and selected_building ~= nil
  local go_tip = selected_building == nil and { key = "CT_BUILD_NO_SELECTION" } or nil
  set_prop(w, "build", "build_max", "enabled", can_go)
  set_prop(w, "build", "build_count", "enabled", can_go)
  set_prop(w, "build", "build_reserve", "enabled", can_go)
  set_prop(w, "build", "build_max", "tooltip", go_tip)
  set_prop(w, "build", "build_count", "tooltip", go_tip)
  set_prop(w, "build", "build_reserve", "tooltip", go_tip)

  set_prop(w, "build", "build_result", "text", build_status)
  set_prop(w, "build", "build_result", "tooltip", { text = build_details })
end

local function paint(game, enabled_override)
  local w = game.window.tools
  local enabled = enabled_override
  if enabled == nil then
    local session = game.session.get()
    enabled = running == nil and session ~= nil and session.player ~= nil
  end
  last_enabled = enabled
  set_prop(w, "tools", "make_territory", "enabled", enabled)
  set_prop(w, "tools", "make_state", "enabled", enabled)
  set_prop(w, "tools", "raze", "enabled", enabled)
  set_prop(w, "tools", "divert_trade", "enabled", enabled)
  set_prop(w, "tools", "cancel_divert_trade", "enabled", enabled)
  for _, btn in ipairs(TRIBUTE_BUTTONS) do
    set_prop(w, "tools", btn, "enabled", enabled)
  end
  set_prop(w, "tools", "open_build", "enabled", enabled)
  set_prop(w, "tools", "result", "text", status)
  set_prop(w, "tools", "result", "tooltip", { text = details })
  if build_open then
    paint_build(game, enabled)
  end
end

local function format_reasons(job)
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
  local detail_text
  if #lines == 0 and job.empty_reason then
    detail_text = translated(job.empty_reason)
  else
    detail_text = table.concat(lines, "\n")
  end
  return reasons, detail_text
end

local function finish(job)
  status = { key = "CT_RESULT", values = {
    ACTION = text.get(action_text[job.action]),
    SUCCESS = job.succeeded, SKIPPED = job.skipped, FAILED = job.failed,
  } }
  local reasons, detail_text = format_reasons(job)
  details = detail_text
  log("batch " .. job.action .. ": " .. job.succeeded .. " succeeded, " .. job.skipped .. " skipped, " .. job.failed .. " failed")
  if #reasons == 0 and job.empty_reason then log(job.empty_reason) end
  for _, entry in ipairs(reasons) do log(entry[1] .. ": " .. entry[2]) end
end

local function mode_label(job)
  if job.mode == "count" then
    return text.get("CT_BUILD_MODE_COUNT", { N = job.limit })
  elseif job.mode == "reserve" then
    return text.get("CT_BUILD_MODE_RESERVE", { X = math.floor(job.reserve / 1000) })
  end
  return text.get("CT_BUILD_MODE_MAX")
end

local function finish_build(job, game)
  build_status = {
    key = "CT_BUILD_ACTION_RESULT",
    values = {
      BUILDING = job.building_name,
      MODE = mode_label(job),
      SUCCESS = job.succeeded,
      SKIPPED = job.skipped,
      FAILED = job.failed,
    },
  }
  local reasons, detail_text = format_reasons(job)
  build_details = detail_text
  log("batch " .. job.action .. " (" .. job.building .. "): " .. job.succeeded .. " succeeded, " .. job.skipped .. " skipped, " .. job.failed .. " failed")
  if #reasons == 0 and job.empty_reason then log(job.empty_reason) end
  for _, entry in ipairs(reasons) do log(entry[1] .. ": " .. entry[2]) end
  if build_open then
    queue_scan(game)
  end
end

local function start_build(game, mode, param)
  build_details = ""
  local ok, why = pcall(function()
    local session = must(game.session.get())
    if not session.player then error("CT_NO_COUNTRY", 0) end
    if not selected_building then error("CT_BUILD_NO_SELECTION", 0) end
    must(game.time.pause())
    if not must(game.time.get()).paused then error("CT_PAUSE_FAILED", 0) end
    local snap = must(game.building.candidates(selected_building, { include_subjects = include_subjects }))
    local eligible = build_batch.count_buildable(snap)
    counts[selected_building] = { eligible = eligible }
    local job = build_batch.new(mode, selected_building, building_display_name(selected_building), include_subjects, param, session, snap)
    job.kind = "build"
    running = job
    build_status = { key = "CT_RUNNING" }
  end)
  if not ok then build_status = { text = translated(tostring(why)) } end
end

return {
  windows = {
    tools = {
      size = { 508, 572 }, title = { key = "CT_TITLE" }, ribbon = "blue",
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
        { type = "text", text = { key = "CT_TRIBUTE_LABEL" }, size = { 460, 22 }, at = { 24, 323 } },
        { type = "row", at = { 24, 347 }, spacing = 6, items = {
          { type = "button", name = "tribute_none", sprite = "GFX_subject_tribute", frame = 1, size = { 42, 42 }, tooltip = { key = "CT_TRIBUTE_NONE_TIP" } },
          { type = "button", name = "tribute_cash", sprite = "GFX_subject_tribute", frame = 2, size = { 42, 42 }, tooltip = { key = "CT_TRIBUTE_CASH_TIP" } },
          { type = "button", name = "tribute_adm", sprite = "GFX_subject_tribute", frame = 3, size = { 42, 42 }, tooltip = { key = "CT_TRIBUTE_ADM_TIP" } },
          { type = "button", name = "tribute_dip", sprite = "GFX_subject_tribute", frame = 4, size = { 42, 42 }, tooltip = { key = "CT_TRIBUTE_DIP_TIP" } },
          { type = "button", name = "tribute_mil", sprite = "GFX_subject_tribute", frame = 5, size = { 42, 42 }, tooltip = { key = "CT_TRIBUTE_MIL_TIP" } },
          { type = "button", name = "tribute_manpower", sprite = "GFX_subject_tribute", frame = 6, size = { 42, 42 }, tooltip = { key = "CT_TRIBUTE_MANPOWER_TIP" } },
        } },
        { type = "row", at = { 24, 405 }, spacing = 8, align = "center", items = {
          { type = "icon", sprite = "GFX_macro_buildings_category_strip", frame = 4, size = { 26, 26 } },
          { type = "text", text = { key = "CT_ECONOMY" }, font = "heading", size = { 360, 28 } },
        } },
        { type = "button", name = "open_build", text = { key = "CT_OPEN_BUILD" }, size = { 224, 31 }, at = { 24, 443 } },
        { type = "text", name = "result", text = { key = "CT_READY" }, size = { 460, 22 }, at = { 24, 488 } },
      },
    },
    build = {
      size = { 770, 644 }, title = { key = "CT_BUILD_TITLE" }, ribbon = "blue",
      close = true, moveable = true,
      items = {},
    },
  },

  on_session = function(game)
    running, status, details = nil, { key = "CT_READY" }, ""
    reset_session_ui()
    paint(game)
  end,

  on_window = function(game, name, open)
    if name == "tools" then
      tools_open = open
      if open then
        paint(game)
      end
    elseif name == "build" then
      local was_open = build_open
      build_open = open
      if open and not was_open then
        ensure_build_window_defined(game)
        queue_scan(game)
      end
      if open then
        paint(game)
      end
    end
  end,

  on_day = function(game)
    if build_open and not running and selected_building then
      scan_one(game, selected_building)
      paint(game)
    end
  end,

  on_button = function(game, name, click)
    if running then return end

    local widget = name:match("^build%.(.*)$")
    -- Native peace-treaty steppers accept both left-click and right-click (larger step).
    if widget == "count_dec" or widget == "count_inc" then
      local step = (click.right or click.ctrl) and 10 or (click.shift and 5 or 1)
      if widget == "count_dec" then step = -step end
      build_count_n = math.max(1, build_count_n + step)
      paint(game)
      return
    end
    if widget == "reserve_dec" or widget == "reserve_inc" then
      local step = (click.right or click.ctrl) and 1000 or (click.shift and 10 or 100)
      if widget == "reserve_dec" then step = -step end
      build_reserve_x = math.max(0, build_reserve_x + step)
      paint(game)
      return
    end

    if click.right then return end

    if name == "tools.open_build" then
      local session = game.session.get()
      if not session or not session.player then return end
      ensure_build_window_defined(game)
      game.window.open("build")
      if not build_open then
        build_open = true
        queue_scan(game)
      end
      paint(game)
      return
    end

    local action = name:match("^tools%.(.*)$")
    if action and action_text[action] then
      details = ""
      local ok, why = pcall(function()
        local session = must(game.session.get())
        if not session.player then error("CT_NO_COUNTRY", 0) end
        must(game.time.pause())
        if not must(game.time.get()).paused then error("CT_PAUSE_FAILED", 0) end
        if tribute_action[action] then
          running = batch.new_tribute(tribute_action[action], session, must(game.country.get(session.player)))
        elseif subject_action[action] then
          running = batch.new_subjects(action, session, must(game.country.get(session.player)))
        else
          running = batch.new(action, session, must(game.province.list()))
        end
        status = { key = "CT_RUNNING" }
      end)
      if not ok then status = { text = translated(tostring(why)) } end
      paint(game)
      return
    end

    if not widget then return end

    if widget == "page_prev" and current_page > 1 then
      current_page = current_page - 1
      paint(game)
      return
    end
    if widget == "page_next" and current_page < total_pages then
      current_page = current_page + 1
      paint(game)
      return
    end

    local slot_idx = tonumber(widget:match("^b_(%d+)$"))
    if slot_idx and panel_slots[slot_idx] then
      selected_building = panel_slots[slot_idx].building
      scan_one(game, selected_building)
      paint(game)
      return
    end

    if widget == "toggle_subjects" then
      include_subjects = not include_subjects
      queue_scan(game)
      paint(game)
      return
    end

    if widget == "build_max" then
      start_build(game, "max", nil)
      paint(game)
    elseif widget == "build_count" then
      start_build(game, "count", build_count_n)
      paint(game)
    elseif widget == "build_reserve" then
      start_build(game, "reserve", build_reserve_x)
      paint(game)
    end
  end,

  on_frame = function(game)
    if running then
      local job = running
      local step_fn = job.kind == "build" and build_batch.step or batch.step
      local ok, done = pcall(step_fn, job, game)
      if not ok then
        job.failed = job.failed + 1
        job.reasons[tostring(done)] = (job.reasons[tostring(done)] or 0) + 1
        done = true
      end
      if done then
        running = nil
        if job.kind == "build" then
          finish_build(job, game)
        else
          finish(job)
        end
        paint(game)
      end
      return
    end
    if build_open and scan_index <= #scan_queue then
      while scan_index <= #scan_queue do
        local key = scan_queue[scan_index]
        scan_index = scan_index + 1
        if key and not counts[key] then
          scan_one(game, key)
          paint(game)
          return
        end
      end
    end
    if tools_open or build_open then
      local session = game.session.get()
      local enabled = session ~= nil and session.player ~= nil
      if enabled ~= last_enabled then
        paint(game, enabled)
      end
    end
  end,
}
