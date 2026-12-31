# Builds the mods and tests them with the game's own classes in data folders of their own, all parts at the same time.
# plain, year: the normal map. isle: an Acadian Odyssey map with the add-on, alone: without it. cleanup, both: the Cleanup without and with the main mod.
# acadian_*: the add-on on each of its maps. heat (only when asked for): measures body temperature.
param([string[]]$Parts = @('plain', 'isle', 'alone', 'year', 'cleanup', 'both', 'acadian_isle', 'acadian_waters', 'acadian_province'))
$p = Split-Path $PSScriptRoot; $t = "$p\test"; $mods = "$p\mods"; $py = 'C:\llm\venv\Scripts\python.exe'
$near = Split-Path $p; $other = "$near\project-capitalism\test"      # the harness is borrowed from projects next to this one
$g = 'C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid'; $ws = 'C:\Program Files (x86)\Steam\steamapps\workshop\content\108600'; $jobs = @()
$isle = '3683274299\mods\Isolated Isle'
$maps = @{ isle = $isle; alone = $isle; acadian_isle = $isle; acadian_waters = '3807554391\mods\Restless Waters'; acadian_province = '3815128534\mods\Lost Province' }
& $py "$p\tools\pack.py"; if ($LASTEXITCODE) { exit 1 }
$w = [Diagnostics.Stopwatch]::StartNew()
$Parts = $Parts -split ','; foreach ($m in $Parts) { if ($m -notin 'plain', 'isle', 'alone', 'year', 'cleanup', 'both', 'heat', 'acadian_isle', 'acadian_waters', 'acadian_province') { "unknown part: $m"; exit 1 } }
foreach ($m in $Parts) {
  $acadian = $m -like 'acadian_*'
  $id = if ($m -in 'cleanup', 'both') { 'KnoxInsectsCleanup' } elseif ($acadian -or $m -eq 'isle') { 'InsectFeedback' } else { 'KnoxInsects' }      # loaded last
  $before = @(if ($acadian -or $m -in 'isle', 'both') { 'KnoxInsects' })
  $script = if ($acadian) { 'acadian' } elseif ($m -in 'cleanup', 'both') { 'cleanup' } elseif ($m -eq 'heat') { 'heat' } else { 'knox' }
  $c = "$t\data_$m"; if (Test-Path $c) { Remove-Item $c -Recurse -Force }
  New-Item -ItemType Directory -Force "$c\mods", "$c\harness" | Out-Null
  foreach ($x in @($before) + $id) { Copy-Item "$mods\$x" "$c\mods\$x" -Recurse }
  $lua = "$c\mods\$id\42\media\lua"; $z = "$lua\server\zz"; New-Item -ItemType Directory -Force $z, "$lua\client\Insects" | Out-Null
  if ($maps[$m]) { Copy-Item "$ws\$($maps[$m])\common\media\lua\client\Insects\BitingInsectsSystem.lua" "$lua\client\Insects\" }
  if ($m -eq 'acadian_isle') { Copy-Item "$env:USERPROFILE\Zomboid\mods\RealWeightsNutrition\42\media\scripts\RealWeightsNutrition_items.txt" "$c\mods\KnoxInsects\42\media\scripts\" }      # this part also with the real herb weights
  Copy-Item "$other\before.lua" "$z\zz_before.lua"; [IO.File]::WriteAllText("$z\zz_test.lua", "local PART = '$($m -replace 'alone', 'isle')'`n" + [IO.File]::ReadAllText("$t\$script.lua"))
  & $py "$other\make_harness.py" "$near\pz-real-calories\test-tools\work\harness_player.py" "$c\harness\harness.py"
  # clothes need their models loaded, or they have no holes
  $h = [IO.File]::ReadAllText("$c\harness\harness.py"); $tr = 'stat(Z + "core/Translator", "loadFiles", "()V")'
  if (-not $h.Contains($tr)) { 'harness has changed: cannot load clothes'; exit 1 }
  $pop = 'Z + "core/skinnedmodel/population/'; $fs = 'getst(Z + "GameWindow", "fileSystem", "Lzombie/fileSystem/FileSystem;"); call(Z + "fileSystem/FileSystem", '
  $h = $h.Replace($tr, $tr + '; getst(' + $pop + 'ClothingItemAssetManager", "instance", "Lzombie/core/skinnedmodel/population/ClothingItemAssetManager;"); getst(' + $pop + 'ClothingItem", "ASSET_TYPE", "Lzombie/asset/AssetType;"); getst(Z + "GameWindow", "assetManagers", "Lzombie/asset/AssetManagers;"); call(' + $pop + 'ClothingItemAssetManager", "create", "(Lzombie/asset/AssetType;Lzombie/asset/AssetManagers;)V"); stat(' + $pop + 'OutfitManager", "init", "()V"); lab("wait"); ' + $fs + '"updateAsyncTransactions", "()V"); ' + $fs + '"hasWork", "()Z"); jmp(0x9a, "wait")')
  $one = 'aload(5); arg(2); call(AL, "add", f"(L{J}Object;)Z"); op(0x57)'      # the mod it needs is loaded first
  if (-not $h.Contains($one)) { 'harness has changed: cannot load a second mod'; exit 1 }
  $h = $h.Replace($one, (($before | ForEach-Object { 'aload(5); ldc("' + $_ + '"); call(AL, "add", f"(L{J}Object;)Z"); op(0x57); ' }) -join '') + $one)
  [IO.File]::WriteAllText("$c\harness\harness.py", $h, (New-Object Text.UTF8Encoding $false))
  & $py -I "$c\harness\harness.py" "$c\harness\Harness.class" sandbox
  $a = @('--enable-native-access=ALL-UNNAMED', '--add-exports=java.base/jdk.internal.misc=ALL-UNNAMED', '-Xms64m', '-Xmx1500m', '-XX:+UseSerialGC', '-XX:ActiveProcessorCount=2', '-Djava.library.path=./natives/;./natives/win64/;./',
    '-cp', "`"./;projectzomboid.jar;$c\harness`"", 'Harness', "`"$c`"", "`"$c\items.txt`"", $id, "`"$z\zz_before.lua`"", "`"$z\zz_test.lua`"")
  $j = Start-Process -FilePath "$g\jre64\bin\java.exe" -ArgumentList $a -WorkingDirectory $g -PassThru -WindowStyle Hidden -RedirectStandardOutput "$c\run.log" -RedirectStandardError "$c\run.err"
  $null = $j.Handle; $jobs += [pscustomobject]@{ part = $m; java = $j; folder = $c }
}
foreach ($x in $jobs) {
  if ($x.java.WaitForExit([Math]::Max(1000, 90000 - $w.ElapsedMilliseconds))) { "== $($x.part): exit $($x.java.ExitCode), $([int]$w.Elapsed.TotalSeconds) s" } else { $x.java.Kill(); "== $($x.part): timed out" }
  $r = Get-ChildItem $x.folder -Recurse -Filter '*_test.txt' | Select-Object -First 1
  if ($r) { [IO.File]::ReadAllText($r.FullName) } else { 'no result file'; Get-Content "$($x.folder)\run.err" -Tail 15; Get-Content "$($x.folder)\run.log" -Tail 25 }
  Select-String -Path "$($x.folder)\run.log" -Pattern '(InsectFeedback|KnoxInsects).*(error|exception|failed)|(error|exception).*(InsectFeedback|KnoxInsects)' | Select-Object -First 5 | ForEach-Object { $_.Line }
}
