#requires -Version 5.1
[CmdletBinding()]
param(
    [string]$RuntimeRoot = (Join-Path (Get-Location).Path 'work/douyin-open-cli'),
    [switch]$InstallLatest
)

$ErrorActionPreference = 'Stop'

function Assert-LocalPath([string]$Path) {
    if ($Path -notmatch '^[A-Za-z]:[\\/]') {
        throw "Use an absolute Windows path on a fixed local drive: $Path"
    }
    $current = [IO.Path]::GetFullPath($Path)
    $volume = [IO.Path]::GetPathRoot($current)
    $mappedVolume = $substitutedDrives | Where-Object {
        $_.StartsWith(($volume + ':'), [StringComparison]::OrdinalIgnoreCase)
    }
    if ([IO.DriveInfo]::new($volume).DriveType -ne [IO.DriveType]::Fixed -or $mappedVolume) {
        throw "Choose a fixed local drive for the runtime: $volume"
    }
    while ($current) {
        $item = Get-Item -LiteralPath $current -Force -ErrorAction SilentlyContinue
        if ($item -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Choose a runtime path without redirected folders: $current"
        }
        $current = [IO.Path]::GetDirectoryName($current)
    }
}

function Get-CliVersion([string]$Executable) {
    if ($Executable -and (Test-Path -LiteralPath $Executable -PathType Leaf)) {
        $line = & $Executable --version
        if ($LASTEXITCODE -eq 0 -and "$line" -match '^douyin-open-cli version (\S+)$') {
            return $Matches[1]
        }
    }
}

$substitutedDrives = & (Join-Path $env:SystemRoot 'System32\subst.exe')
Assert-LocalPath $RuntimeRoot
$RuntimeRoot = [IO.Path]::GetFullPath($RuntimeRoot)
$bin = Join-Path $RuntimeRoot 'bin'
$vendorSkills = Join-Path $RuntimeRoot 'official-skills'
$config = Join-Path $RuntimeRoot 'config'
$temp = Join-Path $RuntimeRoot 'temp'
$managed = Join-Path $bin 'douyin-open-cli.exe'
foreach ($path in @($managed, (Join-Path $vendorSkills 'douyin-open-cli'), $config, $temp)) {
    Assert-LocalPath $path
}

$exe = $null
$version = $null
if (-not $InstallLatest) {
    $fromPath = Get-Command douyin-open-cli.exe -CommandType Application -ErrorAction SilentlyContinue
    $officialDefault = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'douyin-open-cli\bin\douyin-open-cli.exe'
    foreach ($candidate in @($managed, $officialDefault, ($fromPath | Select-Object -First 1 -ExpandProperty Source)) | Select-Object -Unique) {
        $version = Get-CliVersion $candidate
        if ($version) {
            $exe = $candidate
            break
        }
    }
}

New-Item -ItemType Directory -Force -Path $config, $temp | Out-Null
if (-not $exe) {
    $base = 'https://lf-aihub.douyinpic.com/obj/developer/douyin-open-cli'
    $installer = Join-Path $temp ("install-{0}.ps1" -f [Guid]::NewGuid().ToString('N'))
    $previousTemp = $env:TEMP
    $previousTmp = $env:TMP
    try {
        $env:TEMP = $temp
        $env:TMP = $temp
        Invoke-WebRequest -UseBasicParsing -Uri "$base/install.ps1" -OutFile $installer -TimeoutSec 30 -MaximumRedirection 0
        $installOptions = @{
            BaseUrl = $base
            BinDir = $bin
            SkillsDir = $vendorSkills
            ConfigDir = $config
        }
        if ($InstallLatest) { $installOptions.Force = $true }
        & $installer @installOptions | Out-Host
        $exe = $managed
        $version = Get-CliVersion $exe
        if (-not $version) { throw 'The official installer did not produce a working CLI.' }
    } finally {
        $env:TEMP = $previousTemp
        $env:TMP = $previousTmp
        if (Test-Path -LiteralPath $installer -PathType Leaf) {
            Remove-Item -LiteralPath $installer
        }
    }
}

$officialSkill = Join-Path $vendorSkills 'douyin-open-cli\SKILL.md'
if (-not (Test-Path -LiteralPath $officialSkill -PathType Leaf)) {
    $officialSkill = $null
}
[ordered]@{
    executable = $exe
    version = $version
    config_dir = $config
    temp_dir = $temp
    official_skill = $officialSkill
} | ConvertTo-Json -Compress
