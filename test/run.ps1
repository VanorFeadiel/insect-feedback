# Builds the mod and tests it with the game's own classes in its own data folders, once per map mod, all at the same time.
$p = 'C:\llm\local-llm-setup\insect-feedback'; $t = "$p\test"; $py = 'C:\llm\venv\Scripts\python.exe'; $other = 'C:\llm\local-llm-setup\project-capitalism\test'
$g = 'C:\Program Files (x86)\Steam\steamapps\common\ProjectZomboid'; $ws = 'C:\Program Files (x86)\Steam\steamapps\workshop\content\108600'; $id = 'InsectFeedback'; $jobs = @()
$maps = @{ isle = '3683274299\mods\Isolated Isle'; waters = '3807554391\mods\Restless Waters'; province = '3815128534\mods\Lost Province' }
& $py "$p\tools\pack.py"; if ($LASTEXITCODE) { exit 1 }
$w = [Diagnostics.Stopwatch]::StartNew()
foreach ($m in $maps.Keys) {
  $c = "$t\data_$m"; if (Test-Path $c) { Remove-Item $c -Recurse -Force }
  New-Item -ItemType Directory -Force "$c\mods", "$c\harness" | Out-Null
  Copy-Item "$p\$id" "$c\mods\$id" -Recurse
  $lua = "$c\mods\$id\42\media\lua"; $z = "$lua\server\zz"; New-Item -ItemType Directory -Force $z, "$lua\client\Insects" | Out-Null
  Copy-Item "$ws\$($maps[$m])\common\media\lua\client\Insects\BitingInsectsSystem.lua" "$lua\client\Insects\"
  if ($m -eq 'isle') { Copy-Item "$env:USERPROFILE\Zomboid\mods\RealWeightsNutrition\42\media\scripts\RealWeightsNutrition_items.txt" "$c\mods\$id\42\media\scripts\" }      # this run also with the real herb weights
  Copy-Item "$other\before.lua" "$z\zz_before.lua"; Copy-Item "$t\test.lua" "$z\zz_test.lua"
  & $py "$other\make_harness.py" 'C:\llm\local-llm-setup\pz-real-calories\test-tools\work\harness_player.py' "$c\harness\harness.py"
  # clothes need their models loaded, or they have no holes
  $h = [IO.File]::ReadAllText("$c\harness\harness.py"); $tr = 'stat(Z + "core/Translator", "loadFiles", "()V")'
  if (-not $h.Contains($tr)) { 'harness has changed: cannot load clothes'; exit 1 }
  $pop = 'Z + "core/skinnedmodel/population/'; $fs = 'getst(Z + "GameWindow", "fileSystem", "Lzombie/fileSystem/FileSystem;"); call(Z + "fileSystem/FileSystem", '
  $h = $h.Replace($tr, $tr + '; getst(' + $pop + 'ClothingItemAssetManager", "instance", "Lzombie/core/skinnedmodel/population/ClothingItemAssetManager;"); getst(' + $pop + 'ClothingItem", "ASSET_TYPE", "Lzombie/asset/AssetType;"); getst(Z + "GameWindow", "assetManagers", "Lzombie/asset/AssetManagers;"); call(' + $pop + 'ClothingItemAssetManager", "create", "(Lzombie/asset/AssetType;Lzombie/asset/AssetManagers;)V"); stat(' + $pop + 'OutfitManager", "init", "()V"); lab("wait"); ' + $fs + '"updateAsyncTransactions", "()V"); ' + $fs + '"hasWork", "()Z"); jmp(0x9a, "wait")')
  [IO.File]::WriteAllText("$c\harness\harness.py", $h, (New-Object Text.UTF8Encoding $false))
  & $py -I "$c\harness\harness.py" "$c\harness\Harness.class" sandbox
  $a = @('--enable-native-access=ALL-UNNAMED', '--add-exports=java.base/jdk.internal.misc=ALL-UNNAMED', '-Xms64m', '-Xmx1500m', '-XX:+UseSerialGC', '-XX:ActiveProcessorCount=2', '-Djava.library.path=./natives/;./natives/win64/;./',
    '-cp', "`"./;projectzomboid.jar;$c\harness`"", 'Harness', "`"$c`"", "`"$c\items.txt`"", $id, "`"$z\zz_before.lua`"", "`"$z\zz_test.lua`"")
  $j = Start-Process -FilePath "$g\jre64\bin\java.exe" -ArgumentList $a -WorkingDirectory $g -PassThru -WindowStyle Hidden -RedirectStandardOutput "$c\run.log" -RedirectStandardError "$c\run.err"
  $null = $j.Handle; $jobs += [pscustomobject]@{ part = $m; java = $j; folder = $c }
}
foreach ($x in $jobs) {
  if ($x.java.WaitForExit([Math]::Max(1000, 90000 - $w.ElapsedMilliseconds))) { "== $($x.part): exit $($x.java.ExitCode), $([int]$w.Elapsed.TotalSeconds) s" } else { $x.java.Kill(); "== $($x.part): timed out" }
  $r = Get-ChildItem $x.folder -Recurse -Filter if_test.txt | Select-Object -First 1
  if ($r) { [IO.File]::ReadAllText($r.FullName) } else { 'no result file'; Get-Content "$($x.folder)\run.err" -Tail 15; Get-Content "$($x.folder)\run.log" -Tail 25 }
  Select-String -Path "$($x.folder)\run.log" -Pattern 'InsectFeedback.*(error|exception|failed)|(error|exception).*InsectFeedback' | Select-Object -First 5 | ForEach-Object { $_.Line }
}
