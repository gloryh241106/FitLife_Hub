# Windows PowerShell 5.1, local SQL Server. Creates a NEW test database only.
param([ValidatePattern('^FitLifeHub_Demo_[A-Za-z0-9_]+$')][string]$Database='FitLifeHub_Demo_P407',
    [switch]$DuGiaiPhap)  # cài thêm chỉ mục, phân vùng và nạp bảng tổng hợp tháng 08-11/2026
$ErrorActionPreference='Stop'
Add-Type -AssemblyName Microsoft.VisualBasic
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = Split-Path $PSScriptRoot -Parent
$db = New-Object System.Data.SqlClient.SqlConnection 'Server=localhost;Database=master;Integrated Security=true;Pooling=false'
function Invoke-DemoBatch([string]$Text) {
    $cmd = $db.CreateCommand()
    $cmd.CommandTimeout = 300
    $cmd.CommandText = $Text
    try { [void]$cmd.ExecuteNonQuery() } finally { $cmd.Dispose() }
}
function Install-DemoFile([string]$RelativePath) {
    Write-Output $RelativePath
    $content = (Get-Content -Raw -Encoding UTF8 -LiteralPath (Join-Path $root $RelativePath)).Replace('CSDLNC_FITLIFE_HUB',$Database)
    foreach ($batch in ($content -split '(?im)^\s*GO\s*(?:--[^\r\n]*)?$')) {
        if ($batch.Trim()) { Invoke-DemoBatch $batch }
    }
}
function Import-DemoTable([string]$Table) {
    $zip = $null
    if ($Table -eq 'CHECKIN') {
        $zip = [IO.Compression.ZipFile]::OpenRead((Join-Path $root 'data/csv/CHECKIN.zip'))
        $stream = $zip.GetEntry('CHECKIN.csv').Open()
    } else { $stream = [IO.File]::OpenRead((Join-Path $root "data/csv/$Table.csv")) }
    $parser = [Microsoft.VisualBasic.FileIO.TextFieldParser]::new($stream,[Text.Encoding]::UTF8)
    $parser.SetDelimiters(',')
    $options = [Data.SqlClient.SqlBulkCopyOptions]'KeepNulls,CheckConstraints,TableLock'
    $copy = [Data.SqlClient.SqlBulkCopy]::new($db,$options,$null)
    try {
        $copy.DestinationTableName = "dbo.$Table"
        $copy.BulkCopyTimeout = 180
        $rows = [Data.DataTable]::new()
        foreach ($field in $parser.ReadFields()) {
            [void]$rows.Columns.Add($field,[string])
            [void]$copy.ColumnMappings.Add($field,$field)
        }
        $count = 0
        while (!$parser.EndOfData) {
            # Copy String[] to Object[] so DBNull is not coerced back to an empty string.
            $values = @($parser.ReadFields())
            for ($i=0; $i -lt $values.Length; $i++) { if ($values[$i] -eq '') { $values[$i]=[DBNull]::Value } }
            [void]$rows.Rows.Add($values)
            $count++
            if ($rows.Rows.Count -ge 20000) { $copy.WriteToServer($rows); $rows.Clear() }
        }
        if ($rows.Rows.Count) { $copy.WriteToServer($rows) }
        Write-Output "$Table $count"
    } finally {
        $copy.Close(); $parser.Close(); $stream.Dispose()
        if ($zip) { $zip.Dispose() }
    }
}
try {
    $db.Open()
    # CREATE fails on an existing database. Never reuse, drop or truncate it.
    Invoke-DemoBatch "CREATE DATABASE [$Database];"
    $db.ChangeDatabase($Database)
    Write-Output "New demo database $Database"
    foreach ($file in (Get-ChildItem "$root/ddl/0[1-6]_*.sql" | Sort-Object Name)) { Install-DemoFile "ddl/$($file.Name)" }
    foreach ($table in 'CHINHANH','DICHVU','CUNGCAP_DICHVU','GOIDICHVU','GOI_DICHVU','SANPHAM','TONKHO','NHANVIEN','LICHSU_CONGTAC','HOIVIEN','HOADON','CHITIET_HOADON','DIEUKIEN_CAPGOI','SOHUU_GOI','QUYEN_DICHVU','LICHHEN','CHECKIN') { Import-DemoTable $table }
    Invoke-DemoBatch "IF (SELECT SUM(rows) FROM sys.partitions WHERE index_id IN (0,1) AND OBJECTPROPERTY(object_id,'IsUserTable')=1)<>1304717 THROW 51100,'Unexpected row count',1;"
    Install-DemoFile 'tests/03_P207_DoiChieu_KB01_KB07.sql'
    foreach ($file in 'KB10_01_proc','KB08_01_proc','KB03_00_lap_hoa_don','KB04_01_proc','KB03_01_proc','KB01_01_proc','KB02_01_proc') { Install-DemoFile "solutions/$file.sql" }
    Invoke-DemoBatch "EXEC dbo.usp_KB10_KhoiTao '2026-11-30';"
    foreach ($file in (Get-ChildItem "$root/baseline/KB0[567]_01_proc_base.sql")) { Install-DemoFile "baseline/$($file.Name)" }
    foreach ($file in 'KB05_02_proc_opt','KB06_03_proc_opt','KB07_02_proc_opt','KB03_02_index') { Install-DemoFile "solutions/$file.sql" }
    if ($DuGiaiPhap) {
        foreach ($file in 'KB01_02_partition','KB01_03_index','KB05_01_index','KB02_02_index','KB06_01_partition_hoadon','KB06_02_index','KB07_01_index','KB08_02_index','KB10_02_index') { Install-DemoFile "solutions/$file.sql" }
        # Nạp bảng tổng hợp KB05-07; để trống thì Opt phải tính trực tiếp, không nhanh hơn Base.
        Invoke-DemoBatch "EXEC dbo.usp_KB05_CapNhatTongHop '2026-08-01','2026-12-01'; EXEC dbo.usp_KB06_CapNhatTongHop '2026-08-01','2026-12-01';"
        foreach ($thang in '2026-08-01','2026-09-01','2026-10-01','2026-11-01') { Invoke-DemoBatch "EXEC dbo.usp_KB07_TinhThang '$thang';" }
    }
    Install-DemoFile 'tests/KB03_KB04_fixture.sql'
    Invoke-DemoBatch "EXEC dbo.usp_KB0304_ChuanBi 'KB03'; EXEC dbo.usp_KB0304_ChuanBi 'KB04';"
    Write-Output "READY SQL_DATABASE=$Database"
} finally { $db.Dispose() }
