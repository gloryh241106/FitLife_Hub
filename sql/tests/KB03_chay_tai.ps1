param(
    [ValidateSet('KB03', 'KB04')][string]$KB = 'KB03',
    [ValidateSet('Base', 'Opt')][string]$Version = 'Opt',
    [ValidateRange(1, 40)][int]$Sessions = 40,
    [ValidateRange(1, 1000)][int]$Requests = 40,
    [ValidateRange(0, 100000)][int]$Stock = 30,
    [ValidateRange(1, 20)][int]$Runs = 2,
    [ValidateRange(0, 10000)][int]$DelayMs = 0,
    [ValidateSet(1, 2)][int]$ProductPairs = 1,
    [ValidateSet('AsIs', 'Warm', 'Cold')][string]$Cache = 'AsIs',
    [switch]$AllowInstanceCacheFlush,
    [switch]$ValidateOnly,
    [switch]$RequireNoCoveringIndex,
    [string]$Server = 'localhost',
    [string]$Database = 'CSDLNC_FITLIFE_HUB',
    [string]$ConnectionString = $env:FITLIFE_SQL_CONNECTION_STRING,
    [string]$OutputDirectory
)

# Windows PowerShell 5.1 / PowerShell 7, System.Data.SqlClient; không cần module SqlServer.
# RESET vùng demo của KB đã chọn trước mỗi lượt. Không chạy hai driver trên cùng DB.
# Cold chỉ dành cho instance test riêng: DBCC DROPCLEANBUFFERS tác động toàn instance.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
if ($Sessions -gt $Requests) { throw 'Sessions không được lớn hơn Requests.' }
if ($KB -eq 'KB04' -and ($Sessions -ne 2 -or $Requests -ne 2 -or $Stock -ne 1 -or $ProductPairs -ne 1)) {
    throw 'KB04 cần -Sessions 2 -Requests 2 -Stock 1 -ProductPairs 1.'
}
if ($Cache -eq 'Cold' -and -not $AllowInstanceCacheFlush) {
    throw 'Cold cần -AllowInstanceCacheFlush và instance test riêng: DROPCLEANBUFFERS ảnh hưởng toàn instance.'
}
if ($RequireNoCoveringIndex -and $Version -ne 'Base') { throw 'RequireNoCoveringIndex chỉ dùng cho phép đo Base trước index.' }
if (!$OutputDirectory) { $OutputDirectory = Join-Path $PSScriptRoot '../../docs/ket_qua_do/KB03' }
Add-Type -AssemblyName System.Data
if ([string]::IsNullOrWhiteSpace($ConnectionString)) {
    $builder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
    $builder['Data Source'] = $Server
    $builder['Initial Catalog'] = $Database
    $builder['Integrated Security'] = $true
    $builder['Encrypt'] = $false
    $builder['TrustServerCertificate'] = $true
    $ConnectionString = $builder.ConnectionString
}

function Invoke-Table([System.Data.SqlClient.SqlConnection]$Connection, [string]$Sql) {
    $command = $Connection.CreateCommand()
    $command.CommandText = $Sql
    $command.CommandTimeout = 120
    $adapter = New-Object System.Data.SqlClient.SqlDataAdapter $command
    $table = New-Object System.Data.DataTable
    try { $null = $adapter.Fill($table); return ,$table }
    finally { $adapter.Dispose(); $command.Dispose() }
}
function Get-Percentile([double[]]$Values, [double]$P) {
    $sorted = @($Values | Sort-Object)
    if ($sorted.Count -eq 0) { return $null }
    return [math]::Round($sorted[[math]::Max(0, [math]::Ceiling($P * $sorted.Count) - 1)], 3)
}

$worker = {
    param($ConnString, $Scenario, $Variant, $WorkerId, $WorkerCount, $Count, $Delay, $Ready, $Gate, $Cancel, $BatchClock, $Failures)
    $ErrorActionPreference = 'Stop'
    $connection = New-Object System.Data.SqlClient.SqlConnection $ConnString
    $rows = New-Object System.Collections.Generic.List[object]
    $signalled = $false
    $waitBefore = $null; $waitAfter = $null; $fatal = $null
    function Get-LockWait {
        $c = $connection.CreateCommand()
        $c.CommandText = "SELECT COALESCE(SUM(wait_time_ms), 0) FROM sys.dm_exec_session_wait_stats WHERE session_id = @@SPID AND wait_type LIKE 'LCK[_]M[_]%';"
        try { return [long]$c.ExecuteScalar() } catch { return $null } finally { $c.Dispose() }
    }
    try {
        $connection.Open()
        $waitBefore = Get-LockWait
        $null = $Ready.Signal(); $signalled = $true
        $Gate.Wait()
        if ($Cancel.IsCancellationRequested) { return }
        $baseId = if ($Scenario -eq 'KB03') { [long]930030000 } else { [long]930040000 }
        for ($i = $WorkerId + 1; $i -le $Count; $i += $WorkerCount) {
            $command = $connection.CreateCommand()
            $command.CommandType = [System.Data.CommandType]::StoredProcedure
            $command.CommandText = "dbo.usp_${Scenario}_${Variant}"
            $command.CommandTimeout = 120
            $null = $command.Parameters.Add('@MaHoaDon', [System.Data.SqlDbType]::BigInt)
            $command.Parameters['@MaHoaDon'].Value = $baseId + $i
            $null = $command.Parameters.Add('@PhuongThuc', [System.Data.SqlDbType]::NVarChar, 20)
            $command.Parameters['@PhuongThuc'].Value = 'VNPay'
            $null = $command.Parameters.Add('@ThamChieuNguon', [System.Data.SqlDbType]::VarChar, 128)
            $command.Parameters['@ThamChieuNguon'].Value = "DEMO-$Scenario-$i"
            $money = $command.Parameters.Add('@SoTienThanhToan', [System.Data.SqlDbType]::Decimal)
            $money.Precision = 19; $money.Scale = 0
            $money.Value = if ($Scenario -eq 'KB03') { [decimal]160000 } else { [decimal]200000 }
            $null = $command.Parameters.Add('@ThoiDiem', [System.Data.SqlDbType]::DateTime2)
            $command.Parameters['@ThoiDiem'].Value = [datetime]'2026-12-01T10:00:00'
            $null = $command.Parameters.Add('@DoTreMs', [System.Data.SqlDbType]::Int)
            $command.Parameters['@DoTreMs'].Value = $Delay
            $watch = [System.Diagnostics.Stopwatch]::StartNew()
            $status = 'ERROR'; $applied = 0; $retry = 0; $errorNo = 0; $errorText = ''
            $reader = $null
            try {
                $reader = $command.ExecuteReader()
                if (-not $reader.Read()) { throw 'Procedure không trả kết quả.' }
                $applied = [int]$reader['DaApDung']
                $status = [string]$reader['TrangThai']
                $retry = [int]$reader['SoLanThuLai']
                while ($reader.NextResult()) { while ($reader.Read()) { } }
            } catch {
                $exception = $_.Exception.GetBaseException()
                if ($exception -is [System.Data.SqlClient.SqlException]) { $errorNo = $exception.Number }
                $status = 'ERROR'; $applied = 0; $errorText = $exception.Message
            } finally {
                $watch.Stop()
                if ($null -ne $reader) { $reader.Dispose() }
                $command.Dispose()
            }
            $completedMs = $BatchClock.Elapsed.TotalMilliseconds
            $rows.Add([pscustomobject]@{ Request = $i; Invoice = $baseId + $i; Worker = $WorkerId + 1
                Status = $status; Applied = $applied; Retries = $retry; ErrorNumber = $errorNo
                ResponseMs = $watch.Elapsed.TotalMilliseconds; CompletedMs = $completedMs; ErrorMessage = $errorText })
        }
        $waitAfter = Get-LockWait
    } catch { $fatal = $_.Exception.GetBaseException().Message; $Failures.Enqueue($fatal) }
    finally {
        if (-not $signalled) { $null = $Ready.Signal() }
        $connection.Dispose()
    }
    $lockMs = if ($null -ne $waitBefore -and $null -ne $waitAfter) { $waitAfter - $waitBefore } else { $null }
    [pscustomobject]@{ Rows = $rows.ToArray(); LockWaitMs = $lockMs; Fatal = $fatal }
}

$control = New-Object System.Data.SqlClient.SqlConnection $ConnectionString
$summary = New-Object System.Collections.Generic.List[object]
$allRows = New-Object System.Collections.Generic.List[object]
$metadata = $null
$batchId = [guid]::NewGuid().ToString('N')
try {
    $control.Open()
    # Khóa driver cùng DB; không cho hai benchmark tự reset dữ liệu của nhau.
    $lock = Invoke-Table $control "DECLARE @r int; EXEC @r = sys.sp_getapplock @Resource='KB0304_Benchmark', @LockMode='Exclusive', @LockOwner='Session', @LockTimeout=0; SELECT @r AS Result;"
    if ([int]$lock.Rows[0].Result -lt 0) { throw 'Đã có driver KB03/04 đang chạy trên CSDL này.' }
    $required = Invoke-Table $control "SELECT OBJECT_ID(N'dbo.usp_${KB}_${Version}',N'P') AS PaymentProc, OBJECT_ID(N'dbo.usp_KB04_ThanhToanSanPham',N'P') AS CoreProc, OBJECT_ID(N'dbo.usp_KB0304_ChuanBi',N'P') AS FixtureProc, OBJECT_ID(N'dbo.usp_KB0304_DoiChieu',N'P') AS CheckProc, OBJECT_ID(N'dbo.usp_KB10_CongLoyalty',N'P') AS LoyaltyProc, OBJECT_ID(N'dbo.fn_ThanhTienHoaDon') AS MoneyFunction;"
    foreach ($column in $required.Columns) {
        if ($required.Rows[0][$column.ColumnName] -is [DBNull]) { throw "Thiếu $($column.ColumnName); cài procedure theo docs/ket_qua_do/KB03/README.md trước khi chạy." }
    }
    $null = Invoke-Table $control @'
IF EXISTS(SELECT 1 FROM sys.foreign_keys WHERE is_disabled=1 OR is_not_trusted=1)
 OR EXISTS(SELECT 1 FROM sys.check_constraints WHERE is_disabled=1 OR is_not_trusted=1)
 THROW 51100,N'Có FK/CHECK bị tắt hoặc không trusted; chưa đủ điều kiện đo.',1;
'@
    $metadataSql = @'
SELECT DB_NAME() AS DatabaseName, CAST(SERVERPROPERTY('ProductVersion') AS nvarchar(128)) AS SqlVersion,
       CAST(SERVERPROPERTY('ServerName') AS nvarchar(128)) AS ServerName,
       snapshot_isolation_state_desc AS SnapshotIsolation, is_read_committed_snapshot_on AS RCSI,
       (SELECT COUNT(*) FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.CHITIET_HOADON')
        AND name=N'IX_CHITIET_HOADON_MaHoaDon' AND is_disabled=0) AS CoveringIndex,
       (SELECT COUNT(*) FROM dbo.HOADON) AS InvoiceRows,
       (SELECT COUNT(*) FROM dbo.CHITIET_HOADON) AS DetailRows,
       (SELECT STRING_AGG(CONVERT(nvarchar(max),OBJECT_NAME(i.object_id)+N'.'+i.name),N'; ')
        WITHIN GROUP(ORDER BY i.object_id,i.index_id)
        FROM sys.indexes i WHERE i.index_id>0 AND i.is_disabled=0 AND i.object_id IN
        (OBJECT_ID(N'dbo.TONKHO'),OBJECT_ID(N'dbo.HOADON'),OBJECT_ID(N'dbo.CHITIET_HOADON'),OBJECT_ID(N'dbo.HOIVIEN'))) AS IndexNames
FROM sys.databases WHERE database_id=DB_ID();
'@
    $metaTable = Invoke-Table $control $metadataSql
    $metadata = $metaTable.Rows[0]
    if ($RequireNoCoveringIndex -and [int]$metadata.CoveringIndex -ne 0) {
        throw 'Index phủ đã có. Không được ghi kết quả này là Base trước index; driver không tự xóa index dùng chung.'
    }
    if ($metadata.SnapshotIsolation -ne 'ON') { throw 'ALLOW_SNAPSHOT_ISOLATION cần ON giống cấu hình KB08 trong cả Base và Opt.' }
    if ($ValidateOnly) { $metadata | Format-List | Out-Host; Write-Host 'PASS preflight; chưa reset hoặc chạy thanh toán.'; return }
    $firstRun = if ($Cache -eq 'Warm') { 0 } else { 1 }
    for ($run = $firstRun; $run -le $Runs; $run++) {
        $null = Invoke-Table $control "EXEC dbo.usp_KB0304_ChuanBi '$KB', $Requests, $Stock, $ProductPairs;"
        $metaTable = Invoke-Table $control $metadataSql
        $metadata = $metaTable.Rows[0]
        $ready = New-Object System.Threading.CountdownEvent $Sessions
        $gate = New-Object System.Threading.ManualResetEventSlim $false
        $cancel = New-Object System.Threading.CancellationTokenSource
        $failures = New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
        $clock = New-Object System.Diagnostics.Stopwatch
        $pool = [runspacefactory]::CreateRunspacePool($Sessions, $Sessions)
        $pool.Open()
        $jobs = @()
        try {
            for ($workerId = 0; $workerId -lt $Sessions; $workerId++) {
                $ps = [powershell]::Create(); $ps.RunspacePool = $pool
                $null = $ps.AddScript($worker.ToString()).AddArgument($ConnectionString).AddArgument($KB).AddArgument($Version).
                    AddArgument($workerId).AddArgument($Sessions).AddArgument($Requests).AddArgument($DelayMs).
                    AddArgument($ready).AddArgument($gate).AddArgument($cancel).AddArgument($clock).AddArgument($failures)
                $jobs += [pscustomobject]@{ PowerShell = $ps; Handle = $ps.BeginInvoke() }
            }
            if (-not $ready.Wait(30000)) { throw 'Không mở đủ phiên trong 30 giây.' }
            if ($failures.Count -gt 0) { throw 'Có phiên không mở được kết nối; hủy phát tải trước khi bắt đầu.' }
            if ($Cache -eq 'Cold') {
                $null = Invoke-Table $control 'CHECKPOINT; DBCC DROPCLEANBUFFERS WITH NO_INFOMSGS; ALTER DATABASE SCOPED CONFIGURATION CLEAR PROCEDURE_CACHE;'
            }
            $clock.Start()
            $gate.Set()
            $outputs = @()
            foreach ($job in $jobs) {
                $outputs += @($job.PowerShell.EndInvoke($job.Handle))
                if ($job.PowerShell.HadErrors) { throw 'Worker gặp lỗi PowerShell; kiểm tra kết nối hoặc procedure.' }
            }
            $clock.Stop()
            foreach ($output in $outputs) { if ($output.Fatal) { throw $output.Fatal } }
            $rows = @($outputs | ForEach-Object { $_.Rows })
            if ($rows.Count -ne $Requests) { throw 'Số kết quả không bằng số yêu cầu.' }
            $elapsedMs = [double](($rows | Measure-Object CompletedMs -Maximum).Maximum)
            if ($elapsedMs -le 0) { throw 'Không đo được thời gian hoàn tất cả đợt.' }
            $success = @($rows | Where-Object { $_.Status -eq 'THANH_CONG' }).Count
            $soldOut = @($rows | Where-Object { $_.Status -eq 'HET_HANG' }).Count
            $deadlockFinal = @($rows | Where-Object { $_.Status -eq 'DEADLOCK' -or $_.ErrorNumber -eq 1205 }).Count
            $retries = [int](($rows | Measure-Object Retries -Sum).Sum)
            $errors = @($rows | Where-Object { $_.Status -notin @('THANH_CONG', 'HET_HANG') }).Count
            $waitKnown = @($outputs | Where-Object { $null -ne $_.LockWaitMs }).Count -eq $Sessions
            $waitMs = if ($waitKnown) { ($outputs | Measure-Object LockWaitMs -Sum).Sum } else { $null }
            $check = Invoke-Table $control "EXEC dbo.usp_KB0304_DoiChieu '$KB', $Stock, 1;"
            $check.Rows | Format-Table KB, DonThanhCong, TonCuoi, DoanhThu, DiemDaLuu, KetQua | Out-Host
            if ($run -eq 0) {
                if ($errors -gt 0 -or ($check.Rows[0].KetQua -ne 'PASS' -and -not ($KB -eq 'KB04' -and $Version -eq 'Base'))) { throw 'Warmup không đạt; chưa thực hiện các lượt đo chính thức.' }
                Write-Host 'Warmup hoàn tất; dữ liệu sẽ được reset, lượt này không tính vào kết quả.'; continue
            }
            $record = [pscustomobject]@{
                BatchId=$batchId; RecordedAtUtc=[datetime]::UtcNow.ToString('o')
                KB=$KB; Version=$Version; Run=$run; Sessions=$Sessions; Requests=$Requests; InitialStock=$Stock; ProductPairs=$ProductPairs
                Cache=$Cache; DelayMs=$DelayMs; Success=$success; SoldOut=$soldOut; Errors=$errors
                ElapsedMs=[math]::Round($elapsedMs, 3)
                SuccessPerSecond=[math]::Round($success * 1000 / $elapsedMs, 3)
                RequestsPerSecond=[math]::Round($Requests * 1000 / $elapsedMs, 3)
                P50Ms=(Get-Percentile @($rows.ResponseMs) 0.50); P95Ms=(Get-Percentile @($rows.ResponseMs) 0.95)
                LockWaitMs=$waitMs; Deadlocks=$retries+$deadlockFinal; Retries=$retries
                FinalStock=$check.Rows[0].TonCuoi; Revenue=$check.Rows[0].DoanhThu
                Loyalty=$check.Rows[0].DiemDaLuu; Check=$check.Rows[0].KetQua
                Server=$metadata.ServerName; Database=$metadata.DatabaseName; SqlVersion=$metadata.SqlVersion
                SnapshotIsolation=$metadata.SnapshotIsolation; RCSI=$metadata.RCSI
                CoveringIndex=$metadata.CoveringIndex; InvoiceRows=$metadata.InvoiceRows; DetailRows=$metadata.DetailRows
                IndexNames=$metadata.IndexNames
            }
            $summary.Add($record)
            foreach ($row in $rows) {
                $row | Add-Member -NotePropertyName Run -NotePropertyValue $run
                $row | Add-Member -NotePropertyName BatchId -NotePropertyValue $batchId
                $allRows.Add($row)
            }
            $record | Format-List | Out-Host
        } finally {
            $cancel.Cancel()
            $gate.Set()
            foreach ($job in $jobs) { $job.PowerShell.Dispose() }
            $pool.Dispose(); $gate.Dispose(); $ready.Dispose(); $cancel.Dispose()
        }
    }
} finally { $control.Dispose() }

$null = New-Item -ItemType Directory -Path $OutputDirectory -Force
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss_fff'
$prefix = Join-Path $OutputDirectory "${KB}_${Version}_${Sessions}sessions_${ProductPairs}pairs_${Cache}_$stamp"
$summary | Export-Csv -LiteralPath "${prefix}_summary.csv" -NoTypeInformation -Encoding UTF8
$allRows | Export-Csv -LiteralPath "${prefix}_requests.csv" -NoTypeInformation -Encoding UTF8
$average = [ordered]@{ KB=$KB; Version=$Version; Sessions=$Sessions; ProductPairs=$ProductPairs; Cache=$Cache; Runs=$Runs; DelayMs=$DelayMs }
foreach ($field in @('Success','SoldOut','Errors','ElapsedMs','SuccessPerSecond','RequestsPerSecond','P50Ms','P95Ms','Deadlocks','Retries')) {
    $average[$field] = [math]::Round(($summary | Measure-Object -Property $field -Average).Average, 3)
}
$knownWaits = @($summary | Where-Object { $null -ne $_.LockWaitMs }).Count -eq $Runs
$average['LockWaitMs'] = if ($knownWaits) { [math]::Round(($summary | Measure-Object LockWaitMs -Average).Average, 3) } else { $null }
[pscustomobject]$average | Export-Csv -LiteralPath "${prefix}_average.csv" -NoTypeInformation -Encoding UTF8
$summary | Format-Table Run, Success, SoldOut, Errors, SuccessPerSecond, P50Ms, P95Ms, LockWaitMs, Deadlocks, Retries | Out-Host
Write-Host "Đã lưu ${prefix}_summary.csv, _requests.csv và _average.csv (trung bình các lượt)."
if (@($summary | Where-Object { $_.Errors -gt 0 }).Count -gt 0) { throw 'Có lỗi kỹ thuật; không coi lượt này là đạt.' }
if (-not ($KB -eq 'KB04' -and $Version -eq 'Base') -and @($summary | Where-Object { $_.Check -ne 'PASS' }).Count -gt 0) {
    throw 'Đối chiếu tồn/doanh thu/Loyalty không đạt.'
}
if (-not ($KB -eq 'KB04' -and $Version -eq 'Base') -and @($summary | Where-Object {
    $_.Success -ne [math]::Min($Stock, $Requests) -or $_.SoldOut -ne $Requests - [math]::Min($Stock, $Requests)
}).Count -gt 0) { throw 'Số đơn thành công/hết hàng chưa đạt kỳ vọng.' }
