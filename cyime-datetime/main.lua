-- 当前时间插件：快捷栏点开面板，点时间上屏；长按进设置选格式
-- 宿主沙箱无时钟 API，时间取自 HTTPS 响应头 Date（GMT）换算北京时间。
local plugin = {}
local items = {}
local errText = ""
local KEY_FORMAT = "format"
local FORMATS = {
  "2026-12-27 01:05",
  "2026年12月27日 01:05",
  "2026/12/27 01:05",
  "202612270105",
  "2026-12-27",
  "01:05",
}
local MONTHS = {Jan=1,Feb=2,Mar=3,Apr=4,May=5,Jun=6,Jul=7,Aug=8,Sep=9,Oct=10,Nov=11,Dec=12}
local DAYS = {31,28,31,30,31,30,31,31,30,31,30,31}
local function leap(y) return (y%4==0 and y%100~=0) or y%400==0 end

local function fetchNow()
  local resp = host.http.request("HEAD", "https://www.baidu.com/", {}, nil, 5000)
  if resp == nil or resp.headers == nil then return nil end
  local date = resp.headers["Date"] or resp.headers["date"]
  if date == nil then return nil end
  local d, mon, y, hh, mm = date:match("(%d+) (%a+) (%d+) (%d+):(%d+)")
  if d == nil then return nil end
  d, y, hh, mm = tonumber(d), tonumber(y), tonumber(hh), tonumber(mm)
  local m = MONTHS[mon]
  hh = hh + 8
  if hh >= 24 then
    hh = hh - 24; d = d + 1
    local dim = DAYS[m] + ((m == 2 and leap(y)) and 1 or 0)
    if d > dim then d = 1; m = m + 1; if m > 12 then m = 1; y = y + 1 end end
  end
  return y, m, d, hh, mm
end

local function render(y, m, d, hh, mm, fmt)
  if fmt == FORMATS[2] then return string.format("%04d年%02d月%02d日 %02d:%02d", y, m, d, hh, mm) end
  if fmt == FORMATS[3] then return string.format("%04d/%02d/%02d %02d:%02d", y, m, d, hh, mm) end
  if fmt == FORMATS[4] then return string.format("%04d%02d%02d%02d%02d", y, m, d, hh, mm) end
  if fmt == FORMATS[5] then return string.format("%04d-%02d-%02d", y, m, d) end
  if fmt == FORMATS[6] then return string.format("%02d:%02d", hh, mm) end
  return string.format("%04d-%02d-%02d %02d:%02d", y, m, d, hh, mm)
end

local function refresh()
  items = {}; errText = ""
  local y, m, d, hh, mm = fetchNow()
  if y == nil then errText = "取不到时间，检查网络后点刷新"; return end
  local fmt = host.config.get(KEY_FORMAT) or FORMATS[1]
  items[1] = { id = "1", text = render(y, m, d, hh, mm, fmt) }
end

function plugin.getSettingsSchema()
  return {
    { type = "section", label = "输出格式" },
    { key = KEY_FORMAT, label = "格式", type = "select", options = FORMATS,
      defaultValue = FORMATS[1], helpText = "面板里点时间按这个格式上屏" },
  }
end

function plugin.getPanelState(_)
  refresh()
  local ui = {
    { type = "section", label = "当前时间（北京时间）" },
    { type = "text", value = errText ~= "" and errText or "点时间发到输入框，长按快捷栏按钮进设置", style = "caption" },
    { type = "button", label = "刷新", key = "refresh" },
    { type = "button", label = "设置", key = "host:settings" },
  }
  return { items = items, loading = false, ui = ui }
end

function plugin.onPanelInput(_) end
function plugin.onPanelAction(actionId) if actionId == "refresh" then refresh() end end
function plugin.onPanelItemClick(_) items = {}; errText = "" end
return plugin
