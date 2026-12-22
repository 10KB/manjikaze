-- Manjikaze Hyprland defaults. Loaded from ~/.config/hypr/hyprland.lua; don't edit these
-- files in place, override them there so updates keep working.

require("manjikaze.env")
require("manjikaze.input")
require("manjikaze.looknfeel")
require("manjikaze.windows")
if manjikaze_focus_guard ~= false then
  require("manjikaze.focus")
end
require("manjikaze.monitors")
require("manjikaze.layouts")
require("manjikaze.autostart")

if manjikaze_default_bindings ~= false then
  require("manjikaze.bindings")
end
