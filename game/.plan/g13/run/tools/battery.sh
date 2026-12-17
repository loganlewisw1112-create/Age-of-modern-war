#!/bin/bash
# prints a line when the charger state changes and at low levels
last=""; warned=100
while true; do
  r=$(powershell.exe -NoProfile -Command '$b=Get-CimInstance Win32_Battery; "$($b.BatteryStatus) $($b.EstimatedChargeRemaining)"' 2>/dev/null | tr -d '\r'); s=${r% *}; p=${r#* }
  [ -n "$last" ] && [ "$s" != "$last" ] && echo "BATTERY status $last -> $s at ${p}% (1 = on battery, 2 = charger)"
  if [ "$s" = 1 ]; then for l in 35 20 12; do if [ "$p" -le $l ] && [ $warned -gt $l ]; then echo "BATTERY LOW ${p}%"; warned=$l; fi; done; else warned=100; fi
  last=$s; sleep 60
done
