function global:prompt {
  $lastExit = $global:LASTEXITCODE
  $path = $PWD.ProviderPath
  if ($path.StartsWith($HOME, [StringComparison]::OrdinalIgnoreCase)) {
    $path = '~' + $path.Substring($HOME.Length)
  }
  $line = "`e[38;2;104;157;106m[$($path.Replace('\', '/'))]`e[0m"

  $status = git status --porcelain=v2 --branch --untracked-files=no 2>$null
  if ($LASTEXITCODE -eq 0) {
    $ref = ''; $sync = ''; $dirty = $false
    foreach ($s in $status) {
      if ($s -match '^# branch\.oid (\w{8})') { $ref = "@$($Matches[1])" }
      elseif ($s -match '^# branch\.head (.+)$' -and $Matches[1] -ne '(detached)') { $ref = $Matches[1] }
      elseif ($s -match '^# branch\.ab \+(\d+) -(\d+)') {
        if ($Matches[1] -ne '0') { $sync += "↑$($Matches[1])" }
        if ($Matches[2] -ne '0') { $sync += "↓$($Matches[2])" }
      }
      elseif ($s -match '^[12u] ') { $dirty = $true }
    }
    $mark = $dirty ? "`e[38;2;204;36;29m*`e[0m" : ''
    $line = "$mark`e[38;2;152;151;26m[$ref$sync]`e[0m$line"
  }

  $global:LASTEXITCODE = $lastExit
  "$line`n`e[1;38;2;235;219;178m$`e[0m "
}
Set-PSReadLineOption -ExtraPromptLineCount 1

# Prefix a red [sudo] when running elevated.
$isElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if ($isElevated -and "${function:prompt}" -notmatch '__basePrompt') {
  $global:__basePrompt = ${function:prompt}
  function global:prompt {
    "`e[31m[sudo]`e[0m " + (& $global:__basePrompt)
  }
}

# Shows pending package changes in the prompt. Needs `make pkgsync`.
# The repo root is found from this file's real path (the profile is a symlink).
$profileFile = Get-Item $PSCommandPath
$env:PKGSYNC_ROOT ??= Split-Path (Split-Path (Split-Path ($profileFile.LinkTarget ?? $profileFile.FullName)))
$pkgsyncPs1 = Join-Path $env:PKGSYNC_ROOT 'tools\pkgsync\pkgsync.ps1'
if (Test-Path $pkgsyncPs1) { . $pkgsyncPs1 }

Set-Alias -Name v -Value nvim
Set-Alias -Name c -Value claude
function cr { claude --resume @args }
Remove-Alias -Name gcm -Force -ErrorAction SilentlyContinue
function gcm { Get-Command @args | Format-Table -AutoSize -Wrap }

function reload {
  & $PROFILE.CurrentUserAllHosts
}

function config {
  code $PROFILE.CurrentUserAllHosts
}

function touch {
  param (
    [string]$path
  )
  New-Item -ItemType File -Path $path
}

function Set-Env {
  param (
    [Parameter(Mandatory)][string]$Name,
    [Parameter(Mandatory)][string]$Value
  )
  if (-not (Test-Path "Env:$Name")) {
    Set-Item -Path "Env:$Name" -Value $Value
  }
}

Set-Env CMAKE_GENERATOR "Ninja"
Set-Env BAT_PAGER "less -RF --mouse"

Remove-Item Function:\Set-Env

# Machine-local overrides.
$localProfile = Join-Path (Split-Path $PROFILE.CurrentUserAllHosts) 'profile.local.ps1'
if (Test-Path $localProfile) { . $localProfile }
