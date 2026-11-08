# 주간보고 자동 저장 처음 설정 (미니PC에서 한 번만, 로그인이 풀렸을 때 다시 실행)
# 1) 전용 크롬 프로필 다운로드 설정  2) 작업 스케줄러 등록  3) 크롬을 열어 마스터 로그인
$ErrorActionPreference = 'Stop'
$ProfileDir = Join-Path $env:LOCALAPPDATA 'RealignerWeekly'
$OutDir = 'C:\Users\servi\Desktop\Realigner_sales\weekend sales report'
$Chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$Script = Join-Path $PSScriptRoot 'weekly_download.ps1'
$Site = 'https://bkimmmmm-kor.github.io:443,*'

# 크롬이 열려 있으면 설정 파일을 덮어쓰므로 먼저 닫음
Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe'" |
  Where-Object { $_.CommandLine -like "*$ProfileDir*" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Seconds 2

# 다운로드 폴더 지정, 저장 위치 묻지 않기, 이 사이트의 여러 파일 자동 다운로드 허용
$prefFile = Join-Path $ProfileDir 'Default\Preferences'
New-Item -ItemType Directory -Force (Split-Path $prefFile) | Out-Null
$pref = if (Test-Path $prefFile) { Get-Content $prefFile -Raw -Encoding utf8 | ConvertFrom-Json } else { [pscustomobject]@{} }
function Set-Path($obj, [string[]]$keys, $value) {
  for ($i = 0; $i -lt $keys.Count - 1; $i++) {
    if (-not $obj.PSObject.Properties[$keys[$i]]) { $obj | Add-Member -NotePropertyName $keys[$i] -NotePropertyValue ([pscustomobject]@{}) }
    $obj = $obj.($keys[$i])
  }
  $obj | Add-Member -NotePropertyName $keys[-1] -NotePropertyValue $value -Force
}
Set-Path $pref @('download', 'default_directory') $OutDir
Set-Path $pref @('download', 'prompt_for_download') $false
Set-Path $pref @('download', 'directory_upgrade') $true
Set-Path $pref @('savefile', 'default_directory') $OutDir
Set-Path $pref @('profile', 'content_settings', 'exceptions', 'automatic_downloads', $Site) ([pscustomobject]@{ setting = 1 })
[IO.File]::WriteAllText($prefFile, ($pref | ConvertTo-Json -Depth 50 -Compress), (New-Object Text.UTF8Encoding $false))

# 매주 일요일 23:59, 놓치면 켜졌을 때 바로, 절전 중이면 깨워서
$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
  -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Script`""
$trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Sunday -At '23:59'
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -WakeToRun -AllowStartIfOnBatteries `
  -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 10)
Register-ScheduledTask -TaskName 'Realigner Weekly Report' -Action $action -Trigger $trigger -Settings $settings `
  -Description '할일보드 주간보고 PPT + 주간 엑셀을 weekend sales report 폴더에 저장' -Force | Out-Null
Write-Host "작업 스케줄러 등록 완료: 매주 일요일 23:59"

# 마스터 계정으로 로그인 (한 번 하면 유지됨). 로그인 후 이 크롬 창은 닫아도 됨
Start-Process $Chrome -ArgumentList @("--user-data-dir=`"$ProfileDir`"", '--no-first-run', '--no-default-browser-check',
  'https://bkimmmmm-kor.github.io/todo-kanban/')
Write-Host "열린 크롬 창에서 마스터 계정으로 로그인한 뒤 창을 닫아 주세요."

