param(
    [string]$Server='localhost', [string]$Database='CSDLNC_FITLIFE_HUB',
    [string]$ConnectionString=$env:FITLIFE_SQL_CONNECTION_STRING
)
# Tạo chu trình khóa CỐ Ý trong dữ liệu demo để kiểm tra nhánh retry 1205.
# Phiên đối chứng đi ngược thứ tự chuẩn: TONKHO -> HOADON. Không chạy cùng driver tải.
$ErrorActionPreference='Stop'
if ([string]::IsNullOrWhiteSpace($ConnectionString)) {
    $b=New-Object System.Data.SqlClient.SqlConnectionStringBuilder
    $b['Data Source']=$Server; $b['Initial Catalog']=$Database
    $b['Integrated Security']=$true; $b['Encrypt']=$false
    $ConnectionString=$b.ConnectionString
}
$connection=New-Object System.Data.SqlClient.SqlConnection $ConnectionString
$ready=New-Object System.Threading.ManualResetEventSlim $false
$gate=New-Object System.Threading.ManualResetEventSlim $false
$ps=[powershell]::Create()
$blocker={
    param($cs,$readyEvent,$gateEvent)
    $ErrorActionPreference='Stop'
    $c=New-Object System.Data.SqlClient.SqlConnection $cs
    try {
        $c.Open(); $q=$c.CreateCommand(); $q.CommandTimeout=60
        $q.CommandText="SET DEADLOCK_PRIORITY HIGH; BEGIN TRANSACTION; UPDATE dbo.TONKHO WITH (UPDLOCK,HOLDLOCK) SET SoLuongHienCo=SoLuongHienCo WHERE MaCN='KBTEST_CN' AND MaSP='KB03_TEST_SP';"
        $null=$q.ExecuteNonQuery(); $readyEvent.Set(); $gateEvent.Wait()
        $q.CommandText="WAITFOR DELAY '00:00:01'; UPDATE dbo.HOADON SET NgayLapHoaDon=NgayLapHoaDon WHERE MaHoaDon=930030001; COMMIT TRANSACTION;"
        $null=$q.ExecuteNonQuery(); $q.Dispose()
    } finally { $readyEvent.Set(); $c.Dispose() }
}
try {
    $connection.Open()
    $q=$connection.CreateCommand(); $q.CommandTimeout=60
    $q.CommandText="DECLARE @r int; EXEC @r=sys.sp_getapplock @Resource='KB0304_Benchmark',@LockMode='Exclusive',@LockOwner='Session',@LockTimeout=0; SELECT @r;"
    if([int]$q.ExecuteScalar() -lt 0){throw 'Đang có driver tải chạy; chưa được reset ca deadlock.'}
    $q.CommandText="EXEC dbo.usp_KB0304_ChuanBi 'KB03',2,1; SET DEADLOCK_PRIORITY LOW;"
    $null=$q.ExecuteNonQuery()
    $null=$ps.AddScript($blocker.ToString()).AddArgument($ConnectionString).AddArgument($ready).AddArgument($gate)
    $handle=$ps.BeginInvoke()
    if(-not $ready.Wait(15000)){throw 'Phiên đối chứng chưa lấy được khóa tồn.'}
    $q.CommandText="EXEC dbo.usp_KB03_Opt 930030001,N'VNPay','DEADLOCK-RETRY',160000,'2026-12-01T10:00:00',0;"
    $pending=$q.ExecuteReaderAsync(); $gate.Set()
    $r=$pending.GetAwaiter().GetResult()
    try {
        if(-not $r.Read()){throw 'Không có kết quả thanh toán.'}
        $status=[string]$r['TrangThai']; $retries=[int]$r['SoLanThuLai']
        while($r.NextResult()){while($r.Read()){}}
    } finally {$r.Dispose()}
    $null=$ps.EndInvoke($handle)
    if($ps.HadErrors){throw 'Phiên đối chứng gặp lỗi; chưa kiểm chứng được retry.'}
    if($status -ne 'THANH_CONG' -or $retries -lt 1 -or $retries -gt 3){
        throw "Chưa kiểm chứng được retry: status=$status, retries=$retries."
    }
    $q.CommandText="EXEC dbo.usp_KB0304_DoiChieu 'KB03',1;"
    $null=$q.ExecuteNonQuery(); $q.Dispose()
    [pscustomobject]@{Test='Deadlock 1205 retry'; Status=$status; Retries=$retries; Result='PASS'}
} finally {
    $gate.Set(); $ps.Dispose(); $connection.Dispose(); $ready.Dispose(); $gate.Dispose()
}
