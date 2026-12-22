param(
    [Parameter(Mandatory)][ValidateSet('Base','Opt')][string]$Version,
    [Parameter(Mandatory)][ValidateSet('KB03','KB04')][string]$KB,
    [string]$Server = 'localhost',
    [string]$OutputDirectory
)
# Local demo only. Reset the selected fixture before each pass. Never flush caches.
$ErrorActionPreference = 'Stop'
if (!$OutputDirectory) { $OutputDirectory = Join-Path $PSScriptRoot ("../../docs/evidence/KB0304_IO_" + (Get-Date -Format 'yyyyMMdd_HHmmss')) }
$db = New-Object System.Data.SqlClient.SqlConnection "Server=$Server;Database=CSDLNC_FITLIFE_HUB;Integrated Security=true;Pooling=false"
$messages = New-Object Text.StringBuilder
$db.add_InfoMessage({param($sender,$eventArgs) [void]$messages.AppendLine($eventArgs.Message)})
$dir = (New-Item -ItemType Directory -Force -Path $OutputDirectory).FullName
function Save-Measurement($Name, $Sql) {
    $path = Join-Path $dir "${KB}_${Version}_L${run}_$Name"
    $null = $messages.Clear()
    $cmd.CommandText = "SET STATISTICS IO ON; SET STATISTICS TIME ON; SET STATISTICS XML ON; $Sql"
    $reader = $cmd.ExecuteReader()
    $plans = @()
    $status = $null
    try {
        do {
            while ($reader.Read()) {
                if ($reader.GetName(0) -like '*Showplan*') { $plans += $reader.GetString(0) }
                elseif ($Name -eq 'Q08-Q13') { $status = $reader['TrangThai'] }
            }
        } while ($reader.NextResult())
    } finally { $reader.Dispose() }
    $log = $messages.ToString()
    $cmd.CommandText = 'SET STATISTICS XML OFF; SET STATISTICS TIME OFF; SET STATISTICS IO OFF;'
    $null = $cmd.ExecuteNonQuery()
    if ($Name -eq 'Q08-Q13' -and $status -ne 'THANH_CONG') { throw "Payment: $status" }
    if (!$plans.Count -or $log -notmatch 'logical reads') { throw "Missing actual plan or IO: $path" }
    Set-Content "$path.rpt" -Encoding UTF8 -Value "$Sql`r`n$status`r`n$log"
    $i = 0
    foreach ($plan in $plans) {
        if ($plan -notmatch 'RunTimeCountersPerThread') { throw "No runtime counters: $path" }
        $i++
        Set-Content "$path-$i.sqlplan" -Encoding UTF8 -Value $plan
    }
    Write-Output "$KB $Version $run $Name $i plans $status"
}
try {
    $db.Open()
    $cmd = $db.CreateCommand()
    $cmd.CommandTimeout = 120
    $cmd.CommandText = "DECLARE @r int; EXEC @r=sys.sp_getapplock @Resource='KB0304_Benchmark',@LockMode='Exclusive',@LockOwner='Session',@LockTimeout=0; SELECT @r;"
    if ($cmd.ExecuteScalar() -lt 0) { throw 'Benchmark already running.' }
    $cmd.CommandText = "SELECT COUNT(*) FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.CHITIET_HOADON') AND name='IX_CHITIET_HOADON_MaHoaDon' AND is_disabled=0"
    $ix = $cmd.ExecuteScalar()
    if ($KB -eq 'KB03' -and $ix -ne [int]($Version -eq 'Opt')) { throw 'Unexpected KB03 covering index state.' }
    $id,$last,$stock,$discount,$amount = if ($KB -eq 'KB03') {930030001,930030040,30,20,160000} else {930040001,930040002,1,0,200000}
    foreach ($run in 1,2) {
        $cmd.CommandText = "SET LANGUAGE us_english; SET XACT_ABORT ON; EXEC dbo.usp_KB0304_ChuanBi '$KB';
            BEGIN TRAN;
            DELETE dbo.CHITIET_HOADON WHERE MaHoaDon=$last;
            DELETE dbo.HOADON WHERE MaHoaDon=$last AND MaCN='KBTEST_CN';
            IF @@ROWCOUNT<>1 THROW 51100,'Unexpected fixture',1;
            COMMIT;"
        $null = $cmd.ExecuteNonQuery()
        Save-Measurement 'Q01-Q07' "EXEC dbo.usp_KB0304_LapHoaDonSanPham $last,$last,$last,'KBTEST_NV','KBTEST_CN','${KB}_TEST_SP',1,200000,$discount,'2026-12-01T09:00:00';"
        Save-Measurement 'Q09' "SELECT MaHoaDon,KetQuaThanhToan FROM dbo.HOADON WHERE PhuongThucThanhToan=N'VNPay' AND ThamChieuNguon='DEMO-$KB-1';"
        Save-Measurement 'Q10' "SELECT MaSP,MaGoi,SoLuong,DonGia,TyLeGiamGia FROM dbo.CHITIET_HOADON WHERE MaHoaDon=$id;"
        Save-Measurement 'Q08-Q13' "EXEC dbo.usp_${KB}_$Version $id,N'VNPay','DEMO-$KB-1',$amount,'2026-12-01T10:00:00',0;"
        $cmd.CommandText = "EXEC dbo.usp_KB0304_DoiChieu '$KB',$stock;"
        $null = $cmd.ExecuteNonQuery()
    }
} finally { $db.Dispose() }
