param(
    [string]$InputDirectory,
    [string]$OutputPath
)
# Chỉ đọc CSV kết quả thật và ghi Markdown; không kết nối SQL Server.
$ErrorActionPreference='Stop'
Set-StrictMode -Version 2.0
if (!$InputDirectory) { $InputDirectory=Join-Path $PSScriptRoot '../../docs/ket_qua_do/KB03' }
if (!$OutputPath) { $OutputPath=Join-Path $InputDirectory 'KB03_TONG_HOP.md' }
$culture=[Globalization.CultureInfo]::InvariantCulture
function Number([object]$Value) {
    return [double]::Parse([string]$Value,[Globalization.NumberStyles]::Float,$culture)
}
function Mean($Rows,[string]$Field) {
    $values=@($Rows | ForEach-Object { Number $_.$Field })
    return [double](($values | Measure-Object -Average).Average)
}
function Format-Number([double]$Value) { return $Value.ToString('0.###',$culture) }
$files=@(Get-ChildItem -LiteralPath $InputDirectory -Filter '*_summary.csv' -File -Recurse)
if($files.Count -eq 0){throw 'Chưa có *_summary.csv. Chạy KB03_chay_tai.ps1 trước.'}
$records=New-Object System.Collections.Generic.List[object]
$seen=New-Object 'System.Collections.Generic.HashSet[string]'
$fields=@('BatchId','Run','KB','Version','Sessions','Requests','InitialStock','ProductPairs','Cache','DelayMs',
    'Success','SoldOut','Errors','SuccessPerSecond','P50Ms','P95Ms','LockWaitMs','Deadlocks','Retries',
    'Check','Server','Database','SqlVersion','SnapshotIsolation','RCSI','CoveringIndex','InvoiceRows','DetailRows','IndexNames')
foreach($file in $files){
    foreach($row in @(Import-Csv -LiteralPath $file.FullName)){
        if($row.KB -ne 'KB03'){continue}
        foreach($field in $fields){
            if($row.PSObject.Properties.Name -notcontains $field){throw "CSV thiếu cột $field : $($file.Name). Dùng driver hiện tại để đo lại."}
        }
        $key=$row.BatchId+':'+$row.Run
        if(-not $seen.Add($key)){throw "Có CSV bị sao chép/trùng lượt $key; chọn thư mục đầu vào không trùng."}
        $records.Add($row)
    }
}
if($records.Count -eq 0){throw 'Không có kết quả KB03 trong thư mục đầu vào.'}
$groupFields=@('Server','Database','SqlVersion','SnapshotIsolation','RCSI','Version','Sessions','Requests',
    'InitialStock','ProductPairs','Cache','DelayMs','CoveringIndex','InvoiceRows','DetailRows','IndexNames')
$groups=@($records | Group-Object -Property $groupFields)
$lines=New-Object System.Collections.Generic.List[string]
$lines.Add('# P3.05 – KB03: tổng hợp từ CSV thực nghiệm')
$lines.Add('')
$lines.Add('Các dòng dưới được tính từ *_summary.csv. Mỗi cấu hình được tách theo máy chủ, CSDL, phiên bản, index, quy mô, cache, độ trễ và số cặp sản phẩm.')
$lines.Add('')
$lines.Add('| Nhóm | Bản | Phiên | Cache | Trễ ms | Cặp SP | Index phủ | Lượt | TB thành công/hết hàng | TB TC/giây | TB p50 ms | TB p95 ms | TB chờ khóa ms | Tổng deadlock/retry | Lỗi kỹ thuật | Đối chiếu |')
$lines.Add('|---:|---|---:|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|---:|---|')
$details=New-Object System.Collections.Generic.List[string]
$id=0
foreach($group in @($groups | Sort-Object @{Expression={$_.Group[0].Cache}},@{Expression={[int]$_.Group[0].DelayMs}},@{Expression={[int]$_.Group[0].ProductPairs}},@{Expression={[int]$_.Group[0].Sessions}},@{Expression={$_.Group[0].Version}})){
    $id++; $rows=@($group.Group); $first=$rows[0]
    $lockWait=if(@($rows | Where-Object {$_.LockWaitMs -eq ''}).Count){'Chưa thu đủ'}else{Format-Number (Mean $rows 'LockWaitMs')}
    $deadlocks=($rows | ForEach-Object {Number $_.Deadlocks} | Measure-Object -Sum).Sum
    $retries=($rows | ForEach-Object {Number $_.Retries} | Measure-Object -Sum).Sum
    $errors=($rows | ForEach-Object {Number $_.Errors} | Measure-Object -Sum).Sum
    $bad=@($rows | Where-Object {
        $_.Check -ne 'PASS' -or (Number $_.Errors) -ne 0 -or
        (Number $_.Success) -ne [math]::Min((Number $_.InitialStock),(Number $_.Requests)) -or
        (Number $_.SoldOut) -ne (Number $_.Requests)-[math]::Min((Number $_.InitialStock),(Number $_.Requests))
    }).Count
    $result=if($bad){'FAIL'}else{'PASS'}
    $lines.Add("| $id | $($first.Version) | $($first.Sessions) | $($first.Cache) | $($first.DelayMs) | $($first.ProductPairs) | $($first.CoveringIndex) | $($rows.Count) | $(Format-Number (Mean $rows 'Success')) / $(Format-Number (Mean $rows 'SoldOut')) | $(Format-Number (Mean $rows 'SuccessPerSecond')) | $(Format-Number (Mean $rows 'P50Ms')) | $(Format-Number (Mean $rows 'P95Ms')) | $lockWait | $deadlocks / $retries | $errors | $result |")
    $details.Add("- Nhóm $id : $($first.Server) / $($first.Database); SQL $($first.SqlVersion); Snapshot $($first.SnapshotIsolation), RCSI $($first.RCSI); HOADON $($first.InvoiceRows), CHITIET_HOADON $($first.DetailRows); $($first.Requests) yêu cầu, tồn đầu $($first.InitialStock). Index: $($first.IndexNames).")
}
$lines.Add('')
$lines.Add('TB là trung bình cộng giữa các lượt của cùng cấu hình. TB p50/p95 là trung bình percentile từng lượt, không phải percentile của dữ liệu gộp. Chờ khóa là tổng thời gian chờ của các session, có thể lớn hơn thời gian cả đợt; trống nghĩa là chưa thu đủ, không thay bằng 0.')
$lines.Add('')
$lines.Add('So Base/Opt với cùng số phiên, dữ liệu, cache, độ trễ, số cặp sản phẩm và tùy chọn CSDL; ghi rõ thay đổi index. Các lượt có lỗi vẫn hiện trong bảng, không loại bỏ âm thầm. Kết quả dùng độ trễ mô phỏng phải trình bày riêng với DelayMs=0.')
$lines.Add('')
$lines.Add('## Cấu hình từng nhóm')
$lines.Add('')
foreach($detail in $details){$lines.Add($detail)}
$lines.Add('')
$lines.Add('## Tệp nguồn')
$lines.Add('')
foreach($file in $files){$lines.Add('- '+$file.Name)}
$parent=Split-Path -Parent ([IO.Path]::GetFullPath($OutputPath))
$null=New-Item -ItemType Directory -Path $parent -Force
[IO.File]::WriteAllLines([IO.Path]::GetFullPath($OutputPath),$lines,(New-Object Text.UTF8Encoding($true)))
Write-Host "Đã tổng hợp $($records.Count) lượt thành $($groups.Count) cấu hình: $OutputPath"
