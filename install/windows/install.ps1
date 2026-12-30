param([switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
$ErrorView = 'NormalView'
$utf8 = New-Object System.Text.UTF8Encoding($false)
$src = Join-Path $PSScriptRoot 'skills\feishu-dida-weekly'
$parts = @('SKILL.md','agents\openai.yaml')
$homePath = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME '.codex' }
$dst = Join-Path $homePath 'skills\feishu-dida-weekly'
foreach ($part in $parts) {
    if (!(Test-Path -LiteralPath (Join-Path $src $part) -PathType Leaf)) {throw '请先完整解压安装包。'}
}
$prompt = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'cloud-setup.md'),$utf8)
$skill = [IO.File]::ReadAllText((Join-Path $src 'SKILL.md'),$utf8)
if (!$prompt.EndsWith($skill) -or !$skill.StartsWith('---') -or $prompt.Length -gt 24000) { throw '安装文件不完整或版本不一致。' }
$cli = Get-Command 'codex.exe' -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if ($CheckOnly) {
    Write-Host '安装文件检查通过。本次未安装或联网。'
    if ($cli) { Write-Host '已找到 Codex。' } else { Write-Host '未找到 Codex CLI，请使用 Start.html。' }
    exit 0
}
if (Test-Path -LiteralPath $dst) {
    foreach ($part in $parts) {
        $p = Join-Path $dst $part
        if (!(Test-Path -LiteralPath $p -PathType Leaf) -or ((Get-FileHash -LiteralPath $p).Hash -ne (Get-FileHash -LiteralPath (Join-Path $src $part)).Hash)) {
            throw '保留已有版本。请打开 Start.html 点「升级云端规则」，在原对话继续。'
        }
    }
    Write-Host '相同技能已存在，未重复安装。若已开通，请回到原云端对话。'
} else {
    $parent = Split-Path -Parent $dst
    [void][IO.Directory]::CreateDirectory($parent)
    $stage = Join-Path $parent ('.feishu-dida-install-' + [guid]::NewGuid().ToString('N'))
    [void][IO.Directory]::CreateDirectory((Join-Path $stage 'agents'))
    foreach ($part in $parts) { [IO.File]::Copy((Join-Path $src $part),(Join-Path $stage $part),$false) }
    [IO.Directory]::Move($stage,$dst)
    Write-Host '已安装个人 Codex 技能。下一步在你自己的云端会话配置。'
}
function Open-SetupGuide {
    Write-Host '请打开安装包中的 Start.html，按页面提示继续。'
    Invoke-Item -LiteralPath (Join-Path $PSScriptRoot 'Start.html')
}
if (!$cli) { Open-SetupGuide;exit 0 }
$helpLines = & $cli.Source --help
if ($LASTEXITCODE -ne 0 -or !(($helpLines -join ' ') -match '--cloud\b')) { Open-SetupGuide;exit 0 }
Write-Host '正在启动 Codex 云端向导。需要登录时请用自己的账号，已有配置请在原对话继续。'
Set-Location -LiteralPath $homePath
& $cli.Source --cloud $prompt
if ($LASTEXITCODE -ne 0) { Open-SetupGuide }
