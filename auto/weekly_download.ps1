# 주간보고 PPT + 주간 엑셀 자동 저장 (작업 스케줄러 'Realigner Weekly Report'가 일요일 23:59에 실행)
# 전용 크롬 프로필(마스터 로그인)로 앱을 #auto-weekly 로 열면 앱이 두 파일을 내려받음
$ErrorActionPreference = 'Stop'
$Url = 'https://bkimmmmm-kor.github.io/todo-kanban/#auto-weekly'
$ProfileDir = Join-Path $env:LOCALAPPDATA 'RealignerWeekly'
$OutDir = 'C:\Users\servi\Desktop\Realigner_sales\weekend sales report'
$LogFile = Join-Path $OutDir '자동다운로드_기록.txt'
$Chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'

function Write-Log($msg) {
  "$(Get-Date -Format 'yyyy-MM-dd HH:mm') $msg" | Out-File -FilePath $LogFile -Append -Encoding utf8
}

# 이 프로필로 띄운 크롬만 (평소 쓰는 크롬은 건드리지 않음)
function Get-WeeklyChrome {
  Get-CimInstance Win32_Process -Filter "Name = 'chrome.exe'" |
    Where-Object { $_.CommandLine -like "*$ProfileDir*" }
}

try {
  $start = Get-Date
  Start-Process $Chrome -ArgumentList @(
    "--user-data-dir=`"$ProfileDir`"", '--start-minimized', '--no-first-run',
    '--no-default-browser-check', '--hide-crash-restore-bubble', $Url
  )

  # 새 .pptx 와 .xlsx 가 모두 생기거나 앱이 실패를 알릴 때까지 최대 3분
  $title = ''
  for ($i = 0; $i -lt 90; $i++) {
    Start-Sleep -Seconds 2
    $new = Get-ChildItem $OutDir -File | Where-Object { $_.LastWriteTime -ge $start -and $_.Extension -in '.pptx', '.xlsx' }
    $title = (Get-Process chrome -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like 'AUTO-*' } |
      Select-Object -First 1).MainWindowTitle
    $busy = Get-ChildItem $OutDir -Filter '*.crdownload' -File
    if ((@($new.Extension) -contains '.pptx') -and (@($new.Extension) -contains '.xlsx') -and -not $busy) { break }
    if ($title -like 'AUTO-FAIL*' -and -not $busy) { Start-Sleep -Seconds 3; break }
  }
  Start-Sleep -Seconds 2

  $new = @(Get-ChildItem $OutDir -File | Where-Object { $_.LastWriteTime -ge $start -and $_.Extension -in '.pptx', '.xlsx' })
  if ($new.Count -ge 2) {
    Write-Log "성공: $(($new | ForEach-Object Name) -join ', ')"
  } else {
    $why = if ($title -like 'AUTO-FAIL*') { $title -replace '^AUTO-FAIL:\s*', '' -replace ' - Google Chrome$', '' } else { '시간 초과 (인터넷·로그인 확인)' }
    $got = if ($new.Count) { " / 받은 파일: $(($new | ForEach-Object Name) -join ', ')" } else { '' }
    Write-Log "실패: $why$got"
  }
} catch {
  Write-Log "실패: $($_.Exception.Message)"
} finally {
  Get-WeeklyChrome | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}

