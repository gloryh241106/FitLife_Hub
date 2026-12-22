# P3.18: compare stock updates only, on an isolated table in tempdb.
# Connection A starts first. A short delay deliberately widens the conflict window.
$ErrorActionPreference = 'Stop'
$cs = 'Server=localhost;Initial Catalog=tempdb;Integrated Security=true;Pooling=false'
$table = '##KB04_' + [guid]::NewGuid().ToString('N')
$a = New-Object Data.SqlClient.SqlConnection $cs
$b = New-Object Data.SqlClient.SqlConnection $cs
try {
    $a.Open(); $b.Open()
    $x = $a.CreateCommand(); $y = $b.CreateCommand()
    $x.CommandText = "CREATE TABLE $table(id int PRIMARY KEY, qty int NOT NULL CHECK(qty>=0)); INSERT $table VALUES(1,1);"
    $null = $x.ExecuteNonQuery()
    foreach ($method in 'ReadWrite','UpdateLock','Atomic') {
        foreach ($run in 1..5) {
            $x.CommandText = "UPDATE $table SET qty=1 WHERE id=1"
            $null = $x.ExecuteNonQuery()
            $hint = if ($method -eq 'UpdateLock') { 'WITH (UPDLOCK,HOLDLOCK)' } else { '' }
            $body = if ($method -eq 'Atomic') {
                "WAITFOR DELAY '00:00:00.200';
                 UPDATE $table SET qty=qty-1 WHERE id=1 AND qty>=1;
                 SET @sold=@@ROWCOUNT;"
            } else {
                "SELECT @qty=qty FROM $table $hint WHERE id=1;
                 WAITFOR DELAY '00:00:00.200';
                 UPDATE $table SET qty=@qty-1 WHERE id=1 AND @qty>=1;
                 SET @sold=@@ROWCOUNT;"
            }
            $x.CommandText = $y.CommandText = "SET XACT_ABORT ON; SET NOCOUNT ON;
                DECLARE @sold int,@qty int; BEGIN TRANSACTION; $body COMMIT; SELECT @sold;"
            $clock = [Diagnostics.Stopwatch]::StartNew()
            $p = $x.ExecuteScalarAsync()
            $q = $y.ExecuteScalarAsync()
            $sold = $p.GetAwaiter().GetResult() + $q.GetAwaiter().GetResult()
            $clock.Stop()
            $x.CommandText = "SELECT qty FROM $table WHERE id=1"
            $stock = $x.ExecuteScalar()
            $ok = ($sold -eq 1 -and $stock -eq 0)
            [pscustomobject]@{Method=$method;Run=$run;Sold=$sold;FinalStock=$stock;LG35=$ok;ElapsedMs=$clock.ElapsedMilliseconds}
            if (!$ok -and $method -ne 'ReadWrite') { throw 'LG35 failed' }
        }
    }
} finally { $b.Dispose(); $a.Dispose() }
