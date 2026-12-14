# Dữ liệu CSV (P2.07)

Dữ liệu mô phỏng do Thùy sinh (seed 2627, mốc D = 30/11/2026), UTF-8. Số dòng mục tiêu: 18 bảng, tổng 1.304.717 dòng.

- `CHECKIN.csv` nặng khoảng 60 MB nên được nén thành `CHECKIN.zip`. Giải nén ra cùng thư mục trước khi nạp.
- `QUYTAC_HANG` không có file CSV vì đã nạp sẵn trong `ddl/03_ddl_hoivien.sql`.
- Phải tạo bảng trước bằng `ddl/01_...` đến `ddl/06_...` (chạy theo số thứ tự). File 01 tự tạo CSDL `CSDLNC_FITLIFE_HUB` nếu chưa có, mỗi file DDL tự chạy `USE CSDLNC_FITLIFE_HUB`. Khi nạp CSV, nhớ chọn đúng CSDL này (ô thả xuống phía trên SSMS hoặc `USE CSDLNC_FITLIFE_HUB;`), không phải `master`.
- Thứ tự nạp (theo khóa ngoại), cả hai cách đều dùng thứ tự này:
  CHINHANH, DICHVU, CUNGCAP_DICHVU, GOIDICHVU, GOI_DICHVU, SANPHAM, TONKHO, NHANVIEN, LICHSU_CONGTAC, HOIVIEN, HOADON, CHITIET_HOADON, DIEUKIEN_CAPGOI, SOHUU_GOI, QUYEN_DICHVU, LICHHEN, CHECKIN.

Chọn một trong hai cách, tùy SQL Server của bạn chạy ở đâu.

## Cách 1: SQL Server cài trực tiếp trên Windows (bình thường)

Dùng `BULK INSERT`. Đường dẫn file là đường dẫn trên máy chạy SQL Server, và tài khoản dịch vụ SQL Server phải đọc được thư mục đó (đặt repo ở ổ đĩa của chính máy mình là dễ nhất).

Chọn CSDL của dự án, sửa `@Thu_muc` (có dấu `\` ở cuối) rồi chạy:

```sql
SET NOCOUNT ON;
DECLARE @Thu_muc NVARCHAR(400) = N'D:\...\FitLife_Hub\sql\data\csv\';  -- SỬA dòng này

DECLARE @ds TABLE (stt INT IDENTITY, bang SYSNAME);
INSERT @ds(bang) VALUES
 (N'CHINHANH'),(N'DICHVU'),(N'CUNGCAP_DICHVU'),(N'GOIDICHVU'),(N'GOI_DICHVU'),(N'SANPHAM'),(N'TONKHO'),
 (N'NHANVIEN'),(N'LICHSU_CONGTAC'),(N'HOIVIEN'),(N'HOADON'),(N'CHITIET_HOADON'),
 (N'DIEUKIEN_CAPGOI'),(N'SOHUU_GOI'),(N'QUYEN_DICHVU'),(N'LICHHEN'),(N'CHECKIN');

DECLARE @i INT = 1, @n INT = (SELECT COUNT(*) FROM @ds), @b SYSNAME, @sql NVARCHAR(MAX);
WHILE @i <= @n
BEGIN
    SELECT @b = bang FROM @ds WHERE stt = @i;
    SET @sql = N'BULK INSERT dbo.' + QUOTENAME(@b) + N' FROM N''' + @Thu_muc + @b + N'.csv'' WITH ('
             + N'FORMAT=''CSV'', FIRSTROW=2, CODEPAGE=''65001'', FIELDTERMINATOR='','', ROWTERMINATOR=''0x0a'', '
             + N'KEEPNULLS, CHECK_CONSTRAINTS, TABLOCK);';
    PRINT N'Nạp ' + @b;
    EXEC sys.sp_executesql @sql;
    SET @i += 1;
END;
```

`CODEPAGE='65001'` là bắt buộc để đọc đúng tiếng Việt (UTF-8).

## Cách 2: SQL Server chạy trong Docker (hoặc Linux)

SQL Server trên Linux **không hỗ trợ** `CODEPAGE`. Bỏ tùy chọn này thì chữ tiếng Việt bị đọc sai, các bảng có `CHECK` bằng chữ có dấu (`ChucVu`, `PhuongThucThanhToan`, `TrangThai`) sẽ báo lỗi `Msg 547`. Container cũng không thấy ổ đĩa Windows. Vì vậy nạp từ máy Windows qua cổng 1433 bằng `SqlBulkCopy` trong PowerShell, không cần copy file vào container.

Điều kiện: container đang chạy và mở cổng `1433`, đã tạo CSDL và chạy xong 6 file DDL, đã giải nén `CHECKIN.zip`. Sửa `$thuMuc` và `$tenCSDL` cho đúng (mặc định `CSDLNC_FITLIFE_HUB`), rồi chạy trong PowerShell (không phải SSMS). Script hỏi mật khẩu `sa`, không lưu lại.

```powershell
Add-Type -AssemblyName Microsoft.VisualBasic
$thuMuc = 'D:\...\FitLife_Hub\sql\data\csv'      # SỬA dòng này
$tenCSDL = 'CSDLNC_FITLIFE_HUB'
$mk = Read-Host 'Mat khau sa' -AsSecureString
$mkText = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($mk))
$cs = "Server=localhost,1433;Database=$tenCSDL;User Id=sa;Password=$mkText;TrustServerCertificate=True"

$bangs = 'CHINHANH','DICHVU','CUNGCAP_DICHVU','GOIDICHVU','GOI_DICHVU','SANPHAM','TONKHO','NHANVIEN','LICHSU_CONGTAC','HOIVIEN','HOADON','CHITIET_HOADON','DIEUKIEN_CAPGOI','SOHUU_GOI','QUYEN_DICHVU','LICHHEN','CHECKIN'
$conn = New-Object System.Data.SqlClient.SqlConnection $cs
$conn.Open()
foreach ($b in $bangs) {
  $p = New-Object Microsoft.VisualBasic.FileIO.TextFieldParser("$thuMuc\$b.csv", [Text.Encoding]::UTF8)
  $p.TextFieldType = 'Delimited'; $p.SetDelimiters(','); $p.HasFieldsEnclosedInQuotes = $true
  $head = $p.ReadFields()
  $opt = [System.Data.SqlClient.SqlBulkCopyOptions]::CheckConstraints -bor [System.Data.SqlClient.SqlBulkCopyOptions]::KeepNulls -bor [System.Data.SqlClient.SqlBulkCopyOptions]::TableLock
  $bc = New-Object System.Data.SqlClient.SqlBulkCopy($conn, $opt, $null)
  $bc.DestinationTableName = "dbo.$b"; $bc.BulkCopyTimeout = 0; $bc.BatchSize = 50000
  for ($i = 0; $i -lt $head.Count; $i++) { [void]$bc.ColumnMappings.Add($i, $i) }
  $dt = New-Object System.Data.DataTable
  foreach ($h in $head) { [void]$dt.Columns.Add($h, [string]) }
  $n = 0
  while (-not $p.EndOfData) {
    $f = $p.ReadFields()
    $r = $dt.NewRow()
    for ($i = 0; $i -lt $f.Count; $i++) { if ($f[$i] -eq '') { $r[$i] = [DBNull]::Value } else { $r[$i] = $f[$i] } }
    $dt.Rows.Add($r); $n++
    if ($dt.Rows.Count -ge 50000) { $bc.WriteToServer($dt); $dt.Clear() }
  }
  if ($dt.Rows.Count -gt 0) { $bc.WriteToServer($dt); $dt.Clear() }
  $p.Close(); $bc.Close()
  "Nap $b : $n dong"
}
$conn.Close()
```

Chạy mất vài phút vì `CHECKIN` có 750.000 dòng. Cách này cũng dùng được cho SQL Server trên Windows nếu `BULK INSERT` gặp lỗi quyền đọc file.

## Nạp lại từ đầu

Nếu cần nạp lại, xóa dữ liệu theo thứ tự ngược lại (bảng con trước), giữ nguyên `QUYTAC_HANG`:

```sql
DELETE FROM dbo.CHECKIN;         DELETE FROM dbo.LICHHEN;
DELETE FROM dbo.QUYEN_DICHVU;    DELETE FROM dbo.SOHUU_GOI;
DELETE FROM dbo.DIEUKIEN_CAPGOI; DELETE FROM dbo.CHITIET_HOADON;
DELETE FROM dbo.HOADON;          DELETE FROM dbo.HOIVIEN;
DELETE FROM dbo.LICHSU_CONGTAC;  DELETE FROM dbo.NHANVIEN;
DELETE FROM dbo.TONKHO;          DELETE FROM dbo.SANPHAM;
DELETE FROM dbo.GOI_DICHVU;      DELETE FROM dbo.GOIDICHVU;
DELETE FROM dbo.CUNGCAP_DICHVU;  DELETE FROM dbo.DICHVU;
DELETE FROM dbo.CHINHANH;
```

## Kiểm tra sau khi nạp

```sql
SELECT t.name, SUM(p.rows) AS SoDong
FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY t.name ORDER BY t.name;
```

Tổng phải là 1.304.717 dòng (`CHECKIN` 750.000, `CHITIET_HOADON` 129.600, `QUYEN_DICHVU` 90.000, `HOADON` và `LICHHEN` mỗi bảng 72.000, `HOIVIEN` 70.000, `DIEUKIEN_CAPGOI` và `SOHUU_GOI` mỗi bảng 60.000). Xem thử `SELECT TOP 5 * FROM dbo.CHINHANH;`, chữ tiếng Việt phải đọc được.

Sau đó:
1. Trước mọi ca ghi, chạy [03_P207_DoiChieu_KB01_KB07.sql](../../tests/03_P207_DoiChieu_KB01_KB07.sql): kỳ vọng 40/40 ca KB01, 3/3 lịch KB07 và phân bổ CN01/CN02/CN03 = 1/2/0 buổi. Xem [FIXTURE_HUONG_DAN.md](FIXTURE_HUONG_DAN.md) để chọn đúng dịch vụ đầu vào KB01 và hiểu ba lịch cố ý của NV007. Đây là kiểm chứng dữ liệu, chưa phải đo hiệu năng.
2. Chạy `solutions/KB10_01_proc.sql` rồi `EXEC dbo.usp_KB10_KhoiTao '2026-11-30';`.
3. Chạy `tests/kiem_tra_du_lieu_co_ban.sql` (mọi dòng "Đạt") và `tests/kiem_tra_du_lieu_tinh_huong.sql`.
