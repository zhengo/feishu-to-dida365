$ErrorActionPreference='Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..\..')).Path
$version = (Get-Content -LiteralPath (Join-Path $root 'VERSION') -Raw).Trim()
$dir=Join-Path $root 'build'
[void][IO.Directory]::CreateDirectory($dir)
$lab=Join-Path $dir ('QA-'+[Guid]::NewGuid().ToString('N').Substring(0,6))
[void][IO.Directory]::CreateDirectory($lab)
Expand-Archive -LiteralPath (Join-Path $root "dist\feishu-to-dida365-$version.zip") -DestinationPath $lab
$dist = Join-Path $lab "feishu-to-dida365-$version"
$env:CODEX_HOME=Join-Path $lab '个人目录 空格'
$env:PATH="$lab;$env:SystemRoot\System32;$env:SystemRoot\System32\WindowsPowerShell\v1.0;$env:SystemRoot"
$env:EXPECTED_SETUP=Join-Path $dist 'cloud-setup.md'
$env:QA_RESULT=Join-Path $lab 'passed.txt'
$stub='using System; using System.IO; public class MockCli { public static int Main(string[] a) { if (a.Length==1 && a[0]=="--help") {Console.WriteLine("--cloud"); return 0;} var raw=File.ReadAllText(Environment.GetEnvironmentVariable("EXPECTED_SETUP")); var result=(a.Length==2 && a[0]=="--cloud" && a[1]==raw) ? "pass" : "FAIL"; File.AppendAllText(Environment.GetEnvironmentVariable("QA_RESULT"),result+Environment.NewLine); return 0;} }'
Add-Type -TypeDefinition $stub -OutputAssembly (Join-Path $lab 'codex.exe') -OutputType ConsoleApplication
if ((Get-Command codex.exe).Source -ne (Join-Path $lab 'codex.exe')) { throw 'Unexpected test command' }
$installer=Join-Path $dist 'Install-Windows.cmd'
$script=Join-Path $dist 'install.ps1'
& $installer -CheckOnly
if ($LASTEXITCODE -ne 0 -or (Test-Path -LiteralPath $env:CODEX_HOME)) {throw "Check mode has side effects"}
& $installer
if($LASTEXITCODE -ne 0) {throw 'First install failed'}
$target=Join-Path $env:CODEX_HOME 'skills\feishu-dida-weekly\SKILL.md'
if((Get-FileHash -LiteralPath $target).Hash -ne (Get-FileHash -LiteralPath (Join-Path $dist 'skills\feishu-dida-weekly\SKILL.md')).Hash){throw 'Incomplete copy'}
& $installer
if ($LASTEXITCODE -ne 0 -or (Get-Content -LiteralPath $env:QA_RESULT) -join ',' -ne 'pass,pass'){throw 'Second install or prompt failed'}
[IO.File]::AppendAllText($target,'CUSTOM-TEST')
$hash=(Get-FileHash -LiteralPath $target).Hash
$errPref=$ErrorActionPreference
$ErrorActionPreference='Continue'
$ignored=(& powershell.exe -NoLogo -NoProfile -File $script 2>&1 | Out-String)
$ErrorActionPreference=$errPref
if($LASTEXITCODE -eq 0 -or $hash -ne (Get-FileHash -LiteralPath $target).Hash -or (Get-Content -LiteralPath $env:QA_RESULT).Length -ne 2){throw 'Overwrote local customization'}
Write-Output 'PASS Windows initial, repeat, full argument matching, existing changes preserved'
