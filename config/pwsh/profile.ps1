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

Set-Alias -Name v -Value nvim -Scope Global
Set-Alias -Name c -Value claude -Scope Global
function global:cr { claude --resume @args }
Remove-Alias -Name gcm -Force -ErrorAction SilentlyContinue
function global:gcm { Get-Command @args | Format-Table -AutoSize -Wrap }

Remove-Alias -Name rm -Force -ErrorAction SilentlyContinue
function global:rm {
  [CmdletBinding(PositionalBinding = $false)]
  param (
    [Parameter(ValueFromRemainingArguments)][object[]]$__arguments,
    [Parameter(ValueFromPipeline)][object]$__pipeline
  )
  begin {
    $targets = [Collections.Generic.List[object]]::new()
    $force = $false
    $valid = $true
    $writeError = {
      param([string]$message)
      $PSCmdlet.WriteError([Management.Automation.ErrorRecord]::new([Exception]::new("rm: $message"), 'RmFailed', 'NotSpecified', $null))
    }
    # Numeric-looking names keep their original text (010, 1kb) only through foreach and [string].
    foreach ($group in $__arguments) {
      foreach ($value in $group) {
        $arg = $value -is [IO.FileSystemInfo] ? $value : [string]$value
        if ($arg -is [string] -and $arg.StartsWith('-')) {
          if ($arg -notmatch '^-(r|f|rf|fr|recurse|force)$') {
            $valid = $false
            & $writeError "unsupported option: $arg"
          }
          elseif ($arg -match '^-(f|rf|fr|force)$') { $force = $true }
        }
        elseif ($arg) { $targets.Add($arg) }
      }
    }
  }
  process {
    foreach ($target in $__pipeline) { if ($target) { $targets.Add($target) } }
  }
  end {
    if (-not $valid) { return }
    $protected = (Get-Location -PSProvider FileSystem).ProviderPath, $HOME | ForEach-Object { $_.TrimEnd('\') + '\' }

    # Windows drops trailing dots and spaces, so "foo." would remove "foo".
    $unsafeName = '(^|[\\/])(?!\.{1,2}([\\/]|$))[^\\/]*[. ]([\\/]|$)'

    foreach ($target in $targets) {
      if ("$target" -match $unsafeName) {
        & $writeError "name ends with a dot or space: $target"
        continue
      }
      $items = if ($target -is [IO.FileSystemInfo]) { $target }
      else {
        try {
          (Get-Item -LiteralPath $target -Force -ErrorAction Ignore) ?? (Get-Item -Path $target -ErrorAction Stop)
        }
        catch { if (-not $force) { & $writeError $_.Exception.Message } }
      }
      foreach ($item in $items) {
        if ($item -is [IO.FileSystemInfo] -and $item.FullName -match $unsafeName) {
          & $writeError "name ends with a dot or space: $($item.FullName)"
          continue
        }
        try {
          if ($item -is [IO.DirectoryInfo]) {
            $prefix = $item.FullName.TrimEnd('\') + '\'
            if (-not $item.Parent -or ($protected | Where-Object { $_.StartsWith($prefix, 'OrdinalIgnoreCase') })) {
              & $writeError "refusing to remove: $($item.FullName)"
              continue
            }
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($item.FullName, 'AllDialogs', 'SendToRecycleBin')
          }
          elseif ($item -is [IO.FileInfo]) {
            [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($item.FullName, 'AllDialogs', 'SendToRecycleBin')
          }
          else { & $writeError "not a file or directory: $target" }
        }
        catch { & $writeError "$($item.FullName): $($_.Exception.InnerException.Message ?? $_.Exception.Message)" }
      }
    }
  }
}

function global:reload {
  & $PROFILE.CurrentUserAllHosts
}

function global:touch {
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
