# 주간보고 PPT + 주간 엑셀 + 할일보드 전체 백업 자동 저장 (작업 스케줄러 'Realigner Weekly Report'가 일요일 23:59에 실행)
# 전용 크롬 프로필(마스터 로그인)로 앱을 #auto-weekly 로 열면 앱이 세 파일을 내려받음
# 백업 파일은 받은 뒤 Clinic dashboard\할일보드백업 으로 옮김
# 주간보고 PPT·엑셀은 보고일(주 시작 + 7일) 이름으로 바꿈 — 정리본 extract.py가 이 이름을 읽음
$ErrorActionPreference = 'Stop'
$Url = 'https://bkimmmmm-kor.github.io/todo-kanban/#auto-weekly'
$ProfileDir = Join-Path $env:LOCALAPPDATA 'RealignerWeekly'
$OutDir = 'C:\Users\servi\Desktop\Realigner_sales\weekend sales report'
$BackupDir = 'C:\Users\servi\Desktop\Realigner_sales\Clinic dashboard\할일보드백업'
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

# 이번에 새로 받은 파일 (종류별)
function Get-NewFiles($start) {
  $all = @(Get-ChildItem $OutDir -File | Where-Object { $_.LastWriteTime -ge $start -and $_.Extension -in '.pptx', '.xlsx' })
  @{
    ppt    = @($all | Where-Object { $_.Extension -eq '.pptx' })
    excel  = @($all | Where-Object { $_.Name -like '주간보고_*.xlsx' })
    backup = @($all | Where-Object { $_.Name -like '할일보드_전체백업_*.xlsx' })
    all    = $all
  }
}

# 앱은 보고하는 주의 월요일로 이름을 지음 → 보고일(그다음 월요일 = 보통 받은 날)로 바꿈
# 주간보고_2026-12-07.pptx → 주간보고_2026-12-14.pptx, 주간보고_2026-12-07_2026-12-12.xlsx → 주간보고_2026-12-14.xlsx
function Rename-ToReportDate($file) {
  if ($file.Name -notmatch '^주간보고_(\d{4}-\d{2}-\d{2})') { return $file }
  $day = [datetime]::ParseExact($Matches[1], 'yyyy-MM-dd', $null).AddDays(7).ToString('yyyy-MM-dd')
  $dest = Join-Path $OutDir "주간보고_$day$($file.Extension)"
  Move-Item -LiteralPath $file.FullName -Destination $dest -Force
  Get-Item -LiteralPath $dest
}

try {
  $start = Get-Date
  Start-Process $Chrome -ArgumentList @(
    "--user-data-dir=`"$ProfileDir`"", '--start-minimized', '--no-first-run',
    '--no-default-browser-check', '--hide-crash-restore-bubble', $Url
  )

  # PPT · 주간 엑셀 · 백업 세 개가 모두 생기거나 앱이 실패를 알릴 때까지 최대 4분
  $title = ''
  for ($i = 0; $i -lt 120; $i++) {
    Start-Sleep -Seconds 2
    $f = Get-NewFiles $start
    $title = (Get-Process chrome -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowTitle -like 'AUTO-*' } |
      Select-Object -First 1).MainWindowTitle
    $busy = Get-ChildItem $OutDir -Filter '*.crdownload' -File
    if ($f.ppt.Count -and $f.excel.Count -and $f.backup.Count -and -not $busy) { break }
    if ($title -like 'AUTO-FAIL*' -and -not $busy) { Start-Sleep -Seconds 3; break }
  }
  Start-Sleep -Seconds 2

  $f = Get-NewFiles $start
  # 백업은 Clinic dashboard\할일보드백업 으로
  $moved = @()
  if ($f.backup.Count) {
    New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
    foreach ($b in $f.backup) {
      Move-Item -LiteralPath $b.FullName -Destination (Join-Path $BackupDir $b.Name) -Force
      $moved += $b.Name
    }
  }
  $f.ppt = @($f.ppt | ForEach-Object { Rename-ToReportDate $_ })
  $f.excel = @($f.excel | ForEach-Object { Rename-ToReportDate $_ })
  $names = @($f.ppt + $f.excel | ForEach-Object Name) + @($moved | ForEach-Object { "$_(→할일보드백업)" })
  if ($f.ppt.Count -and $f.excel.Count -and $f.backup.Count) {
    Write-Log "성공: $($names -join ', ')"
  } else {
    $missing = @()
    if (-not $f.ppt.Count) { $missing += 'PPT' }
    if (-not $f.excel.Count) { $missing += '주간 엑셀' }
    if (-not $f.backup.Count) { $missing += '백업' }
    $why = if ($title -like 'AUTO-FAIL*') { $title -replace '^AUTO-FAIL:\s*', '' -replace ' - Google Chrome$', '' }
           elseif ($title -like 'AUTO-DONE*') { '앱은 끝났다고 했지만 파일이 없음' }
           else { '시간 초과 (인터넷·로그인 확인)' }
    $got = if ($names.Count) { " / 받은 파일: $($names -join ', ')" } else { '' }
    Write-Log "실패($($missing -join '·') 없음): $why$got"
  }
} catch {
  Write-Log "실패: $($_.Exception.Message)"
} finally {
  Get-WeeklyChrome | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
}
