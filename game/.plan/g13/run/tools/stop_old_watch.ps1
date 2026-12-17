# Stops meter/guard processes left over from earlier watches of THIS run's board only (they outlive the Monitor on Windows).
param([string]$Board, [int[]]$Keep = @())
$b = $Board.Replace('\','/')
Get-CimInstance Win32_Process -Filter "name='node.exe'" | Where-Object {
  $_.CommandLine -and $_.CommandLine.Replace('\','/').Contains($b) -and
  ($_.CommandLine -match 'tools/meter\.mjs' -or ($_.CommandLine -match 'agent-board-v2/guard\.mjs' -and $_.CommandLine -notmatch '--audit|--fit')) -and $Keep -notcontains $_.ProcessId
} | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; "stopped $($_.ProcessId)" }
