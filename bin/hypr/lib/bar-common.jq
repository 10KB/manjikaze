# Definitions shared by bar-build.jq and bar-import.jq.

# Paths of the module lists in a Waybar config: the three sides of the bar and every group.
def containers:
  . as $bar
  | (["modules-left"], ["modules-center"], ["modules-right"],
     (keys_unsorted[] | select(startswith("group/")) | [., "modules"]))
  | select(. as $path | try ($bar | getpath($path) | type == "array") catch false);

def container_path($name):
  if $name | startswith("group/") then [$name, "modules"] else [$name] end;

def quick_settings_path: ["widget-config", "buttons-grid", "actions"];

def per_row_path: ["widget-config", "buttons-grid", "buttons-per-row"];

# One button less per row when the last row would otherwise hold a single button.
def fitting_per_row($per_row; $count):
  if $count > $per_row and $count % $per_row == 1 and $per_row > 2 and $count % ($per_row - 1) != 1
  then $per_row - 1
  else $per_row
  end;

# Index of the last toggle among the quick settings, or -1 without toggles.
def last_toggle:
  [to_entries[] | select(.value.type == "toggle") | .key] | last // -1;

# Extension toggles follow the last toggle, other buttons follow those.
def with_quick_settings($toggles; $buttons):
  last_toggle as $i
  | .[:$i + 1] + $toggles + $buttons + .[$i + 1:];
