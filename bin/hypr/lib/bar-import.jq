# Turns changes made by hand to the Waybar and swaync configuration into a bar.d extension, so that
# building from the defaults with that extension gives the same configuration again.
# Input:  {bar_default, bar, swaync_default, swaync, description}; bar and swaync are null when
#         they hold no changes of their own.
# Output: the extension, without the parts that have no changes.
include "bar-common";

# What a recursive merge (*) needs to turn $base into the input: new keys and changed values.
# Keys that are missing from the input can't be expressed that way and are left out.
def changes($base):
  . as $value
  | if ($value | type) == "object" and ($base | type) == "object" then
      reduce ($value | keys_unsorted[]) as $key ({};
        if ($base | has($key)) | not then .[$key] = $value[$key]
        elif $value[$key] == $base[$key] then .
        else
          ($value[$key] | changes($base[$key])) as $change
          | if $change == {} then . else .[$key] = $change end
        end)
    else $value
    end;

def without_empty:
  with_entries(select(.value != {} and .value != [] and .value != null));

# Modules added to a list are placed next to a neighbour and removed ones are removed, as long as
# the modules both lists share keep their order. Otherwise the list is replaced as a whole.
def list_changes($base; $bar):
  reduce ($base | containers) as $path ({place: {}, remove: [], replace: []};
    ($base | getpath($path)) as $before
    | (try ($bar | getpath($path)) catch null) as $after
    | if ($after | type) != "array" or $after == $before then .
      else
        ($after - $before) as $added
        | ($before - $after) as $removed
        | if ($after - $added) == ($before - $removed) and ($added | length) == ($added | unique | length) then
            .remove += $removed
            | reduce range(0; $after | length) as $j (.;
                $after[$j] as $module
                | if ($added | index($module)) == null then .
                  elif $j > 0 then .place[$module] = "\($path[0]) after \($after[$j - 1])"
                  else
                    ([$after[1:][] | select(. as $m | $added | index($m) == null)] | first) as $next
                    | .place[$module] = (if $next == null then $path[0] else "\($path[0]) before \($next)" end)
                  end)
          else .replace += [[$path, $after]]
          end
      end);

def waybar_extension($base; $bar):
  list_changes($base; $bar) as $lists
  | (reduce ($base | containers) as $path ($bar;
      if (try (getpath($path) | type == "array") catch false) then setpath($path; $base | getpath($path)) else . end)
    | changes($base)) as $config
  | (reduce $lists.replace[] as $list ($config; setpath($list[0]; $list[1]))) as $config
  | {config: $config, place: $lists.place, remove: ($lists.remove | unique)} | without_empty;

def swaync_extension($base; $swaync):
  (try ($base | getpath(quick_settings_path)) catch null) as $before
  | (try ($swaync | getpath(quick_settings_path)) catch null) as $after
  | (if ($before | type) == "array" and ($after | type) == "array" then
      ($after - $before) as $added
      | if ($before | with_quick_settings([$added[] | select(.type == "toggle")]; [$added[] | select(.type != "toggle")])) == $after
        then {buttons: $added, swaync: ($swaync | setpath(quick_settings_path; $before))}
        else {buttons: [], swaync: $swaync}
        end
    else {buttons: [], swaync: $swaync}
    end) as $split
  | ($split.swaync | changes($base)) as $config
  # The build picks this row width by itself for the added buttons.
  | (if $split.buttons != []
       and (try ($config | getpath(per_row_path)) catch null) == fitting_per_row($base | getpath(per_row_path) // 4; $after | length)
     then
       $config
       | delpaths([per_row_path])
       | if .["widget-config"]["buttons-grid"] == {} then del(.["widget-config"]["buttons-grid"]) else . end
       | if .["widget-config"] == {} then del(.["widget-config"]) else . end
     else $config
     end) as $config
  | {config: $config, "quick-settings": $split.buttons} | without_empty;

{
  description: .description,
  waybar: (if .bar == null then {} else waybar_extension(.bar_default; .bar) end),
  swaync: (if .swaync == null then {} else swaync_extension(.swaync_default; .swaync) end)
}
| without_empty
