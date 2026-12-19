# Builds the Waybar and swaync configuration from Manjikaze's defaults and the bar.d extensions.
# Input:  {bar, swaync, extensions: [{name, file, data}]}, the extensions in the order they apply.
# Output: {bar, swaync, warnings}
include "bar-common";

def warn($text): .warnings += [$text];

def unknown_keys($object; $allowed; $prefix; $at):
  reduce ($object | keys_unsorted[] | select(IN($allowed[]) | not)) as $key (.;
    warn($at + "unknown key \($prefix)\($key)"));

def remove_module($module):
  reduce containers as $path (.; setpath($path; getpath($path) | map(select(. != $module))));

# $spec is "<container>" or "<container> before|after <module>".
def place($module; $spec; $at):
  ($spec
    | if type == "string"
      then (capture("^\\s*(?<container>\\S+)(\\s+(?<where>before|after)\\s+(?<anchor>\\S+))?\\s*$") // null)
      else null
      end) as $p
  | if $p == null then
      warn($at + "waybar.place.\($module): write \"<container>\" or \"<container> before|after <module>\", not \($spec | tojson)")
    else
      container_path($p.container) as $path
      | if (try (.bar | getpath($path) | type == "array") catch false) | not then
          warn($at + "waybar.place.\($module): the bar has no \($p.container)")
        else
          .bar |= remove_module($module)
          | (.bar | getpath($path)) as $list
          | (if $p.anchor == null then null else $list | index($p.anchor) end) as $i
          | if $p.anchor == null then
              .bar |= setpath($path; $list + [$module])
            elif $i == null then
              .bar |= setpath($path; $list + [$module])
              | warn($at + "waybar.place.\($module): \($p.anchor) is not in \($p.container), so it went at the end")
            elif $p.where == "before" then
              .bar |= setpath($path; $list[:$i] + [$module] + $list[$i:])
            else
              .bar |= setpath($path; $list[:$i + 1] + [$module] + $list[$i + 1:])
            end
        end
    end;

def apply_waybar($waybar; $at):
  if ($waybar | type) != "object" then
    warn($at + "waybar must be an object")
  else
    unknown_keys($waybar; ["config", "place", "remove"]; "waybar."; $at)
    | if $waybar.config == null then .
      elif ($waybar.config | type) == "object" then .bar *= $waybar.config
      else warn($at + "waybar.config must be an object")
      end
    | if ($waybar.remove // [] | type) != "array" then
        warn($at + "waybar.remove must be a list of modules")
      else
        reduce ($waybar.remove // [])[] as $module (.; .bar |= remove_module($module))
      end
    | if ($waybar.place // {} | type) != "object" then
        warn($at + "waybar.place must be an object")
      else
        reduce ($waybar.place // {} | to_entries[]) as $entry (.; place($entry.key; $entry.value; $at))
      end
  end;

# swaync runs a command as /bin/sh -c "<command>", so a double quote or backslash breaks it.
def quick_setting($button; $at):
  if ($button | type) != "object" or ($button.label | type) != "string" then
    warn($at + "every quick setting needs a label")
  else
    [$button | to_entries[] | select((.key | IN("command", "update-command")) and (.value | type == "string") and (.value | test("[\"\\\\]")))] as $broken
    | if $broken != [] then
        warn($at + "quick setting \($button.label | tojson) left out: swaync runs \($broken[0].key) as /bin/sh -c \"...\", so use no double quotes or backslashes")
      elif $button.type == "toggle" then
        .toggles += [$button]
      else
        .buttons += [$button]
      end
  end;

def apply_swaync($swaync; $at):
  if ($swaync | type) != "object" then
    warn($at + "swaync must be an object")
  else
    unknown_keys($swaync; ["config", "quick-settings"]; "swaync."; $at)
    | if $swaync.config == null then .
      elif ($swaync.config | type) == "object" then
        .swaync *= $swaync.config
        | if (try ($swaync.config | getpath(per_row_path)) catch null) != null then .per_row_fixed = true else . end
      else warn($at + "swaync.config must be an object")
      end
    | if ($swaync["quick-settings"] // [] | type) != "array" then
        warn($at + "swaync.quick-settings must be a list of buttons")
      else
        reduce ($swaync["quick-settings"] // [])[] as $button (.; quick_setting($button; $at))
      end
  end;

def apply($extension):
  $extension.data as $data
  | "\($extension.file): " as $at
  | if ($data | type) != "object" then
      warn($at + "expected an object")
    else
      unknown_keys($data; ["description", "waybar", "swaync"]; ""; $at)
      | apply_waybar($data.waybar // {}; $at)
      | apply_swaync($data.swaync // {}; $at)
    end;

def finish:
  if .toggles + .buttons == [] then .
  elif (try (.swaync | getpath(quick_settings_path) | type == "array") catch false) | not then
    warn("quick settings from extensions need the buttons-grid widget in the swaync configuration")
  else
    .toggles as $toggles
    | .buttons as $buttons
    | .swaync |= setpath(quick_settings_path; getpath(quick_settings_path) | with_quick_settings($toggles; $buttons))
    | if .per_row_fixed then .
      else .swaync |= setpath(per_row_path; fitting_per_row(getpath(per_row_path) // 4; getpath(quick_settings_path) | length))
      end
  end
  | {bar, swaync, warnings};

reduce .extensions[] as $extension (
  {bar, swaync, warnings: [], toggles: [], buttons: [], per_row_fixed: false};
  apply($extension))
| finish
