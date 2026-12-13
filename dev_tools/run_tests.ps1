# Offline checks for the CombatAwareness Lua files in the source package (the game is not needed):
#   1. syntax: every file is compiled (not run) with a Lua 5.3 library that is already on this PC
#      (C:\Windows\Installer\Razer\Razer Synapse\lua5.3.dll, 32-bit, hence the 32-bit PowerShell);
#   2. mock run: the real files run against stand-ins for the game's API (mock_*.lua); the report says
#      what text the HUD would write and where it would put things.
# It cannot show what the HUD looks like. usage: powershell -File run_tests.ps1
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
# (2026-12-13) the HUD module's source, or the union ngo.py test builds
$pkg = Join-Path (Split-Path -Parent $here) "mods\NGO - System Reaper HUD\bin\x64\plugins\cyber_engine_tweaks\mods\CombatAwareness"
if ($env:LF_PKG) { $pkg = Join-Path $env:LF_PKG "bin\x64\plugins\cyber_engine_tweaks\mods\CombatAwareness" }
$ps32 = "C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
$run = Join-Path $env:TEMP "lf_combatawareness_test"
New-Item -ItemType Directory -Force $run | Out-Null
Remove-Item -LiteralPath (Join-Path $run "combat_awareness.log"), (Join-Path $run "config.json"), (Join-Path $run "report.txt") -ErrorAction SilentlyContinue

"--- syntax ---"
$files = Get-ChildItem -LiteralPath $pkg -Filter *.lua | ForEach-Object { $_.FullName }
& $ps32 -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "luacheck32.ps1") @files
if ($LASTEXITCODE -ne 0) { "syntax errors: stopping"; exit 1 }

"--- mock run ---"
$env:LF_MOD_DIR = $pkg
$env:LF_OUT = Join-Path $run "report.txt"
$env:LF_TOOLS = $here
Push-Location $run
& $ps32 -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here "luarun32.ps1") (Join-Path $here "mock_harness.lua")
Pop-Location
if (Test-Path $env:LF_OUT) { Get-Content -LiteralPath $env:LF_OUT } else { "no report written" }
