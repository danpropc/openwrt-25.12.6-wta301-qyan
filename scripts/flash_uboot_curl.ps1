param(
    [Parameter(Mandatory = $true)]
    [string]$ImagePath,
    [string]$BoardIp = "192.168.1.1",
    [switch]$DryRun
)

if (-not (Test-Path -LiteralPath $ImagePath)) {
    Write-Host "ERROR: Khong tim thay file: $ImagePath" -ForegroundColor Red
    exit 1
}

$info = curl.exe -s --max-time 5 "http://$BoardIp/sysinfo/tplink"
Write-Host "SYSINFO: $info"
if ($info -notmatch '"status"\s*:\s*"success"') {
    Write-Host "STOP: Khong ket noi duoc toi U-Boot p21c tai http://$BoardIp" -ForegroundColor Red
    exit 2
}

Write-Host "`n[1/3] Dang tai len & kiem tra (POST /upload)..." -ForegroundColor Cyan
$up = curl.exe -sS -m 600 -F "firmware=@$ImagePath" "http://$BoardIp/upload"
Write-Host "UPLOAD: $up"
if ($up -notmatch '"status"\s*:\s*"success"') {
    Write-Host "STOP: /upload khong hop le. Chua ghi gi vao Flash." -ForegroundColor Red
    exit 3
}

if ($DryRun) {
    Write-Host "`n[DryRun] Kiem tra hop le, dung truoc khi ghi Flash." -ForegroundColor Yellow
    exit 0
}

Write-Host "`n[2/3] Dang ghi vao Flash (POST /result) - TUYET DOI KHONG RUT DIEN..." -ForegroundColor Yellow
$res = curl.exe -sS -m 600 -X POST "http://$BoardIp/result"
Write-Host "RESULT: $res"
if ($res -notmatch '"status"\s*:\s*"success"') {
    Write-Host "STOP: /result bao loi! Chua khoi dong lai." -ForegroundColor Red
    exit 4
}

Write-Host "`n[3/3] Ghi xong 100%! Dang gui lenh khoi dong lai (POST /reboot)..." -ForegroundColor Green
curl.exe -s --max-time 10 -X POST "http://$BoardIp/reboot" | Out-Null
Write-Host "`nHoan tat! Cho 60-90 giay de thiet bi khoi dong." -ForegroundColor Green
