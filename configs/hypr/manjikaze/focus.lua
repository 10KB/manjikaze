-- Windows that ask for focus get it and the cursor follows (misc.focus_on_activate), and new
-- windows take focus when they open. Two patterns would trap you, so they don't:
--
-- * An app that asks for focus right after you left one of its windows, like a dialog that
--   pulls itself to the front whenever it loses focus, only gets marked urgent. As long as it
--   keeps asking, it stays that way until it has been quiet for a while.
-- * An app that opens a window shortly after closing one while you work in another app, like a
--   browser under test opening a window per test, opens it without focus on the workspace of
--   the window it closed.
--
-- Turn this off with manjikaze_focus_guard = false before require("manjikaze").

local M = {
  -- An app asking for focus this soon after you left it is pulling you back.
  bounce_ms = 1000,
  -- An app that pulled you back only marks itself urgent until it has been quiet this long.
  quiet_seconds = 10,
  -- A window opening this soon after the same app closed one belongs to a series.
  reopen_seconds = 10,
}

-- Focus reasons that mean you moved focus yourself: following the mouse, a keyboard shortcut,
-- a focus dispatcher (such as the app shortcuts) or a click.
local USER_REASONS = { [1] = true, [2] = true, [4] = true, [16] = true }

local focused -- the focused window: { address, pid }
local left_pid -- the app you just left, for bounce_ms
local quiet_until = {} -- pid -> os.time() until which its focus requests only mark it urgent
local vetoed = {} -- address -> true while focus_on_activate is switched off for that window
local closed = {} -- pid -> { time, workspace } of the last window that app closed

-- One timer, armed again on every move: a oneshot timer stays allocated until it fires.
local left_timer
left_timer = hl.timer(function()
  left_pid = nil
  left_timer:set_enabled(false)
end, { timeout = M.bounce_ms, type = "repeat" })
left_timer:set_enabled(false)

local function set_prop(address, prop, value)
  hl.dispatch(hl.dsp.window.set_prop({ prop = prop, value = value, window = "address:" .. address }))
end

hl.on("window.active", function(window, reason)
  if window and focused and window.address ~= focused.address and USER_REASONS[reason] then
    left_pid = focused.pid
    left_timer:set_enabled(true)
  end
  focused = window and { address = window.address, pid = window.pid } or nil
end)

-- Hyprland marks a window urgent first and then decides whether its request gets focus, so a
-- request can still be turned into just the urgent mark here.
hl.on("window.urgent", function(window)
  local now = os.time()
  local pid = window.pid
  local quiet = quiet_until[pid] and now < quiet_until[pid]
  if pid == left_pid or quiet then
    quiet_until[pid] = now + M.quiet_seconds
    vetoed[window.address] = true
    set_prop(window.address, "focus_on_activate", "0")
  elseif vetoed[window.address] then
    vetoed[window.address] = nil
    set_prop(window.address, "focus_on_activate", "unset")
  end
end)

hl.on("window.close", function(window)
  vetoed[window.address] = nil
  if window.workspace then
    closed[window.pid] = { time = os.time(), workspace = window.workspace.id }
  end
end)

-- window.open_early runs before Hyprland gives the new window focus; window.open runs after.
hl.on("window.open_early", function(window)
  -- Keyed by process: an app you quit and start again is a new process and opens normally.
  local last = closed[window.pid]
  if not last or os.time() - last.time >= M.reopen_seconds then
    return
  end
  local active = hl.get_active_window()
  if not active or active.class == window.class then
    return
  end

  -- Browsers ask for focus right after their window appears, using the cursor entering it as
  -- permission; that request mustn't bring the window back to the front either.
  quiet_until[window.pid] = os.time() + M.quiet_seconds
  local address = window.address
  set_prop(address, "no_focus", "1")
  hl.timer(function()
    set_prop(address, "no_focus", "unset")
    local target = hl.get_workspace(last.workspace)
    local current = hl.get_window("address:" .. address)
    if target and current and current.workspace and current.workspace.id ~= target.id then
      hl.dispatch(hl.dsp.window.move({ workspace = target, follow = false, window = "address:" .. address }))
    end
  end, { timeout = 1, type = "oneshot" })
end)

return M
