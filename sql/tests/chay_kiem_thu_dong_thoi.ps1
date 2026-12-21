<#
  Kiểm thử đồng thời tự động cho KB08 (phantom read) và KB10 (hai thanh toán cùng lúc), bằng hai kết nối.
  Điều kiện: đã chạy DDL 01 đến 06, KB08_01_proc.sql, KB10_01_proc.sql trên CSDL CHỈ DÙNG ĐỂ THỬ.
  Dữ liệu thử dùng mã lớn (MaHoiVien 9905xx, MaHoaDon 99050xxx, MaCN 'KT_CN'), được xóa ở đầu và cuối.
  Chạy:  powershell -File chay_kiem_thu_dong_thoi.ps1 -Server "localhost" -Db CSDLNC_FITLIFE_HUB
  (LocalDB: -Server "(localdb)\MSSQLLocalDB"). Không cần SSMS; bản SSMS hai tab xem KB08_phien_A_baocao.sql, KB08_phien_B_thanhtoan.sql.
  Không đo hiệu năng. Thời gian chờ chỉ để thấy phiên B có bị chặn hay không.
#>
param([string]$Server = "(localdb)\MSSQLLocalDB", [string]$Db = "CSDLNC_FITLIFE_HUB", [int]$GiayCho = 4)
$ErrorActionPreference = "Stop"
$cs = "Server=$Server;Database=$Db;Integrated Security=True;TrustServerCertificate=True;Connect Timeout=15"
function Mo { $c = New-Object System.Data.SqlClient.SqlConnection($cs); $c.Open(); $c }
function Lenh($c, $sql) { $m = $c.CreateCommand(); $m.CommandText = $sql; $m.CommandTimeout = 120; $m }
function Chay($c, $sql) { (Lenh $c $sql).ExecuteNonQuery() | Out-Null }
function Lay($c, $sql) { (Lenh $c $sql).ExecuteScalar() }
$KQ = New-Object System.Collections.ArrayList
function Ghi($nhom, $ca, $kyvong, $thucte) {
    $ketqua = if ("$kyvong" -eq "$thucte") { "PASS" } else { "FAIL" }
    [void]$KQ.Add([pscustomobject]@{ Nhom = $nhom; Ca = $ca; KyVong = $kyvong; ThucTe = $thucte; KetQua = $ketqua })
}

$a = Mo; $b = Mo; $z = Mo   # a, b: hai phiên; z: dựng và đọc kết quả

$don = @"
DELETE FROM dbo.CHITIET_HOADON WHERE MaHoaDon >= 99050000;
DELETE FROM dbo.HOADON WHERE MaHoaDon >= 99050000;
DELETE FROM dbo.HOIVIEN WHERE MaHoiVien >= 990500;
DELETE FROM dbo.SANPHAM WHERE MaSP = 'KT_SP';
DELETE FROM dbo.NHANVIEN WHERE MaNhanVien = 'KT_NV';
DELETE FROM dbo.CHINHANH WHERE MaCN = 'KT_CN';
"@
Chay $z $don
Chay $z @"
INSERT INTO dbo.CHINHANH (MaCN, TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChuaToiDa) VALUES ('KT_CN', N'Chi nhánh thử', N'Địa chỉ thử', '0900000000', '06:00', '22:00', 100);
INSERT INTO dbo.NHANVIEN (MaNhanVien, HoTen, SDT, ChucVu, LuongCoBan) VALUES ('KT_NV', N'Nhân viên thử', '0900000001', N'Bán hàng', 0);
INSERT INTO dbo.SANPHAM (MaSP, TenSP, Loai, GiaTien) VALUES ('KT_SP', N'Sản phẩm thử', N'Thử', 1000);
INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, NgayDangKy, SDT, MocCapNhatLoyalty) VALUES
  (990501, N'Hội viên thử 1', '2025-01-01', '0905000501', '2026-11-30'),
  (990502, N'Hội viên thử 2', '2025-01-01', '0905000502', '2026-11-30');
"@

function ThemHDDaTra($ma, $mahv, $tien, $luc) {
    Chay $z "INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon) VALUES ($ma, '$luc', 'KT_NV', $mahv, 'KT_CN', N'Tiền mặt', '$luc', N'Thành công', 'KT-$ma'); INSERT INTO dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia) VALUES ($ma, $ma, NULL, 'KT_SP', 1, $tien, 0);"
}
function ThemHDChua($ma, $mahv, $tien) {
    Chay $z "INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, KetQuaThanhToan) VALUES ($ma, '2026-11-30 09:00', 'KT_NV', $mahv, 'KT_CN', N'Chưa thanh toán'); INSERT INTO dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia) VALUES ($ma, $ma, NULL, 'KT_SP', 1, $tien, 0);"
}

<# ============ KB08: phantom read ở từng mức cô lập ============ #>
for ($i = 1; $i -le 3; $i++) { ThemHDDaTra (99050000 + $i) 990501 100000 "2026-11-10 10:00:00" }  # 3 hóa đơn nền, mỗi hóa đơn 100.000 đồng

$muc = @("READ UNCOMMITTED", "READ COMMITTED", "REPEATABLE READ", "SERIALIZABLE", "SNAPSHOT")
$demSQL = "SELECT COUNT(*) FROM dbo.HOADON WHERE MaCN = 'KT_CN' AND KetQuaThanhToan = N'Thành công' AND ThoiDiemThanhToan >= '2026-11-01' AND ThoiDiemThanhToan < '2026-12-01'"
$stt = 0
foreach ($m in $muc) {
    $stt++
    $maMoi = 99050100 + $stt
    $sqlA = "SET TRANSACTION ISOLATION LEVEL $m; BEGIN TRANSACTION; $demSQL; WAITFOR DELAY '00:00:0$GiayCho'; $demSQL; COMMIT TRANSACTION;"
    $ma = Lenh $a $sqlA; $ma.CommandTimeout = 120
    $taskA = $ma.ExecuteReaderAsync()
    Start-Sleep -Milliseconds 1500
    $t0 = Get-Date
    Chay $b "SET LOCK_TIMEOUT 30000; INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon) VALUES ($maMoi, '2026-11-20 10:00:00', 'KT_NV', 990501, 'KT_CN', N'Tiền mặt', '2026-11-20 10:00:00', N'Thành công', 'KT-$maMoi')"
    $choB = [int]((Get-Date) - $t0).TotalMilliseconds
    $r = $taskA.Result
    $r.Read() | Out-Null; $l1 = $r[0]; $r.NextResult() | Out-Null; $r.Read() | Out-Null; $l2 = $r[0]; $r.Close()
    $phantom = if ($l1 -ne $l2) { "có phantom" } else { "không phantom" }
    $kyvong = if ($m -eq "SERIALIZABLE" -or $m -eq "SNAPSHOT") { "không phantom" } else { "có phantom" }
    Ghi "KB08 mức cô lập" "$m (lần 1 = $l1, lần 2 = $l2; B chờ $choB ms)" $kyvong $phantom
    if ($m -eq "SERIALIZABLE") { Ghi "KB08 mức cô lập" "SERIALIZABLE chặn phiên B tới khi A kết thúc" "B chờ >= 1500 ms" $(if ($choB -ge 1500) { "B chờ >= 1500 ms" } else { "B chờ $choB ms" }) }
    if ($m -eq "SNAPSHOT") { Ghi "KB08 mức cô lập" "SNAPSHOT không chặn phiên B" "B chờ < 1000 ms" $(if ($choB -lt 1000) { "B chờ < 1000 ms" } else { "B chờ $choB ms" }) }
    Chay $z "DELETE FROM dbo.HOADON WHERE MaHoaDon = $maMoi"
}

# Thủ tục: Q02 so với tổng Q03 trong cùng một lần chạy, B chèn hóa đơn 500.000 đồng ở giữa
function ChayKB08($tenProc, $maMoi) {
    $ma = Lenh $a "EXEC dbo.$tenProc @MaCN = 'KT_CN', @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @ChoGiay = $GiayCho"
    $ma.CommandTimeout = 120
    $taskA = $ma.ExecuteReaderAsync()
    Start-Sleep -Milliseconds 1500
    Chay $b "BEGIN TRANSACTION; INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon) VALUES ($maMoi, '2026-11-20 10:00:00', 'KT_NV', 990501, 'KT_CN', N'Tiền mặt', '2026-11-20 10:00:00', N'Thành công', 'KT-$maMoi'); INSERT INTO dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia) VALUES ($maMoi, $maMoi, NULL, 'KT_SP', 1, 500000, 0); COMMIT TRANSACTION;"
    $r = $taskA.Result
    $r.Read() | Out-Null; $so2 = [int]$r["SoHoaDon"]; $dt2 = [long]$r["DoanhThu"]
    $r.NextResult() | Out-Null
    $so3 = 0; $dt3 = [long]0
    while ($r.Read()) { $so3 += [int]$r["SoHoaDon"]; $dt3 += [long]$r["DoanhThu"] }
    $r.Close()
    Chay $z "DELETE FROM dbo.CHITIET_HOADON WHERE MaHoaDon = $maMoi; DELETE FROM dbo.HOADON WHERE MaHoaDon = $maMoi"
    return "Q02: $so2 HĐ, $dt2 đ; Q03: $so3 HĐ, $dt3 đ; lệch $($so3 - $so2) HĐ, $($dt3 - $dt2) đ"
}
Ghi "KB08 thủ tục" "usp_KB08_Base (READ COMMITTED): Q03 lệch Q02 đúng hóa đơn chen vào" "Q02: 3 HĐ, 300000 đ; Q03: 4 HĐ, 800000 đ; lệch 1 HĐ, 500000 đ" (ChayKB08 "usp_KB08_Base" 99050201)
Ghi "KB08 thủ tục" "usp_KB08_Opt (SNAPSHOT): Q02 và Q03 khớp nhau" "Q02: 3 HĐ, 300000 đ; Q03: 3 HĐ, 300000 đ; lệch 0 HĐ, 0 đ" (ChayKB08 "usp_KB08_Opt" 99050202)

<# ============ KB10: hai thanh toán đồng thời ============ #>
function ChayHaiPhien($sqlA, $sqlB, $troB) {
    $ma = Lenh $a $sqlA; $ma.CommandTimeout = 120
    $taskA = $ma.ExecuteNonQueryAsync()
    Start-Sleep -Milliseconds $troB
    $t0 = Get-Date
    $mb = Lenh $b $sqlB; $mb.CommandTimeout = 120
    $rb = $mb.ExecuteReader(); $rb.Read() | Out-Null; $da = $rb["DaApDung"]; $rb.Close()
    $choB = [int]((Get-Date) - $t0).TotalMilliseconds
    $taskA.Wait()
    return @{ DaApDung = $da; ChoB = $choB }
}

# Ca 1: hai hóa đơn khác nhau của cùng một hội viên, A giữ khóa dòng hội viên trong GiayCho giây
ThemHDChua 99050301 990502 500000
ThemHDChua 99050302 990502 300000
$sqlA = "SET XACT_ABORT ON; BEGIN TRANSACTION; EXEC dbo.usp_KB10_Opt 99050301, N'VNPay', 'KT-C1-A', '2026-11-30 12:00:00'; WAITFOR DELAY '00:00:0$GiayCho'; COMMIT TRANSACTION;"
$sqlB = "EXEC dbo.usp_KB10_Opt 99050302, N'VNPay', 'KT-C1-B', '2026-11-30 12:00:00'"
$k = ChayHaiPhien $sqlA $sqlB 1000
Ghi "KB10 đồng thời" "Hai hóa đơn cùng hội viên: B được áp dụng (DaApDung = 1)" "1" "$($k.DaApDung)"
Ghi "KB10 đồng thời" "Hai hóa đơn cùng hội viên: B phải chờ A (UPDLOCK trên dòng HOIVIEN)" "B chờ >= 1500 ms" $(if ($k.ChoB -ge 1500) { "B chờ >= 1500 ms" } else { "B chờ $($k.ChoB) ms" })
Ghi "KB10 đồng thời" "Hai hóa đơn cùng hội viên: cộng đủ cả hai, không mất cập nhật" "8|800000" (Lay $z "SELECT CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990502")

# Ca 2: cùng một hóa đơn gửi hai lần đồng thời (hai tham chiếu nguồn khác nhau), chỉ một lần được cộng
ThemHDChua 99050303 990501 400000
$sqlA = "SET XACT_ABORT ON; BEGIN TRANSACTION; EXEC dbo.usp_KB10_Opt 99050303, N'VNPay', 'KT-C2-A', '2026-11-30 12:00:00'; WAITFOR DELAY '00:00:0$GiayCho'; COMMIT TRANSACTION;"
$sqlB = "EXEC dbo.usp_KB10_Opt 99050303, N'VNPay', 'KT-C2-B', '2026-11-30 12:00:00'"
$k = ChayHaiPhien $sqlA $sqlB 1000
Ghi "KB10 đồng thời" "Cùng một hóa đơn gửi hai lần đồng thời: lần hai không áp dụng (DaApDung = 0)" "0" "$($k.DaApDung)"
Ghi "KB10 đồng thời" "Cùng một hóa đơn gửi hai lần: chỉ cộng một lần" "4|400000" (Lay $z "SELECT CONCAT(DiemLoyalty, '|', TongChiTieu12Thang) FROM dbo.HOIVIEN WHERE MaHoiVien = 990501")
Ghi "KB10 đồng thời" "Cùng một hóa đơn: tham chiếu nguồn ghi nhận là của phiên đến trước" "KT-C2-A" (Lay $z "SELECT ThamChieuNguon FROM dbo.HOADON WHERE MaHoaDon = 99050303")

Chay $z $don
$a.Close(); $b.Close(); $z.Close()
$KQ | Format-Table -AutoSize -Wrap | Out-String -Width 250
$KQ | Group-Object KetQua | ForEach-Object { "$($_.Name): $($_.Count)" }
