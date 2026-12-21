<#
  KB01: đo tải check-in. KB02, KB09: hai phiên bắt đầu cùng lúc, mỗi ca lặp 20 vòng. Người làm: Hoàng.
  Điều kiện: đã chạy KB01_01_proc.sql, KB02_01_proc.sql và nạp dữ liệu mô phỏng. CHỈ chạy trên CSDL thử.
  Dòng thử có MaCheckIn, MaLichHen từ 990000001 và được xóa trước mỗi vòng, sau khi xong.
  Chạy:  powershell -ExecutionPolicy Bypass -File KB01_02_09_dong_thoi.ps1 -CSDL <CSDL thử> -Ban Base
  -Ban Base|Opt; -Giay: số giây mỗi lượt đo tải. Đo Base trước khi tạo chỉ mục.
#>
param([Parameter(Mandatory)][string]$CSDL, [ValidateSet('Base','Opt')][string]$Ban = 'Opt', [string]$Server = 'localhost', [int]$Giay = 6, [int]$Vong = 20)
$ErrorActionPreference = 'Stop'
$cs = "Server=$Server;Database=$CSDL;Integrated Security=True;TrustServerCertificate=True"
Add-Type -ReferencedAssemblies System.Data, System.Xml @'
using System; using System.Collections.Generic; using System.Data.SqlClient; using System.Diagnostics; using System.Threading;
public class KetQua { public double Ms; public string Kq; }
public static class ThuTai {
  static KetQua Goi(SqlConnection c, string sql) {
    var k = new KetQua(); var s = Stopwatch.StartNew();
    try { using (var m = new SqlCommand(sql, c)) { m.CommandTimeout = 15; using (var r = m.ExecuteReader()) while (r.Read()) k.Kq = Convert.ToString(r[r.FieldCount - 1]); } }
    catch (SqlException e) { k.Kq = "Lỗi " + e.Number; }
    k.Ms = s.Elapsed.TotalMilliseconds; return k;
  }
  // giay = 0: mỗi phiên chạy đúng một lệnh, cùng bắt đầu. giay > 0: các luồng lấy lần lượt lệnh tới khi hết giờ.
  public static List<KetQua> Chay(string cs, string[] sql, int luong, double giay) {
    var kq = new List<KetQua>(); int n = -1; var cho = new Barrier(luong); var th = new List<Thread>();
    for (int i = 0; i < luong; i++) { int phien = i; var x = new Thread(() => { using (var c = new SqlConnection(cs)) { c.Open(); cho.SignalAndWait(); var l = new List<KetQua>(); var s = Stopwatch.StartNew();
      if (giay == 0) l.Add(Goi(c, sql[phien]));
      else while (s.Elapsed.TotalSeconds < giay) { int j = Interlocked.Increment(ref n); if (j >= sql.Length) break; l.Add(Goi(c, sql[j])); }
      lock (kq) kq.AddRange(l); } }); x.Start(); th.Add(x); }
    foreach (var x in th) x.Join(); return kq;
  }
}
'@
function Hoi($sql) { $c = New-Object Data.SqlClient.SqlConnection $cs; $c.Open(); $m = $c.CreateCommand(); $m.CommandText = $sql; $m.CommandTimeout = 120; $d = New-Object Data.DataTable; $d.Load($m.ExecuteReader()); $c.Close(); , $d }
function Don { [void](Hoi 'DELETE FROM dbo.CHECKIN WHERE MaCheckIn > 990000000; DELETE FROM dbo.LICHHEN WHERE MaLichHen > 990000000') }
function PhanVi($a, $p) { $s = @($a | Sort-Object); [math]::Round($s[[math]::Max(0, [math]::Ceiling($p * $s.Count) - 1)], 2) }
function Gom($k) { ($k | Group-Object Kq | ForEach-Object { "$($_.Count) x $($_.Name)" }) -join '; ' }

# KB01: hội viên có quyền DV01 hoặc DV02 lúc 01/12/2026 07:00 và chưa có lượt mở; thứ tự xáo trộn cố định
$hv = Hoi @'
SELECT x.MaHoiVien, MIN(x.MaDV) AS MaDV
FROM (SELECT h.MaHoiVien, q.MaDV FROM dbo.HOADON h JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon JOIN dbo.DIEUKIEN_CAPGOI d ON d.MaChiTiet = c.MaChiTiet
      JOIN dbo.SOHUU_GOI s ON s.MaChiTiet = c.MaChiTiet JOIN dbo.QUYEN_DICHVU q ON q.MaSoHuuGoi = s.MaSoHuuGoi
      WHERE d.ThoiDiemBatDau <= '2026-12-01T07:00:00' AND d.ThoiDiemHetHan > '2026-12-01T07:00:00' AND q.MaDV IN ('DV01', 'DV02')) x
WHERE NOT EXISTS (SELECT 1 FROM dbo.CHECKIN k WHERE k.MaHoiVien = x.MaHoiVien AND k.TrangThaiLuot = N'Đang mở')
GROUP BY x.MaHoiVien ORDER BY HASHBYTES('MD5', CAST(x.MaHoiVien AS VARCHAR(20)))
'@
$ma = 990000000
$lenh = @($hv.Rows | ForEach-Object { $ma++; "EXEC dbo.usp_KB01_$Ban $ma, $($_.MaHoiVien), 'CN01', '$($_.MaDV)', 'GATE01', NULL, '2026-12-01T07:00:00'" })
foreach ($lan in 1, 2) { foreach ($luong in 1, 4) {
    Don; $k = [ThuTai]::Chay($cs, $lenh, $luong, $Giay); $ms = $k | ForEach-Object Ms
    "KB01 $Ban, lần $lan, $luong luồng: $($k.Count) lượt, $([math]::Round($k.Count / $Giay)) lượt/giây, P50 $(PhanVi $ms .5) ms, P95 $(PhanVi $ms .95) ms, P99 $(PhanVi $ms .99) ms | $(Gom $k)" } }

function HaiPhien($ten, $lenh, $dem) {
    $trung = 0; $k = @()
    for ($v = 1; $v -le $Vong; $v++) { Don; $k += [ThuTai]::Chay($cs, $lenh, 2, 0); if ((Hoi $dem).Rows[0][0] -gt 1) { $trung++ } }
    "$ten`: ghi trùng $trung/$Vong vòng | $(Gom $k)"
}
$d9 = "SELECT COUNT(*) FROM dbo.CHECKIN WHERE MaHoiVien = 1 AND TrangThaiLuot = N'Đang mở'"
$d2 = "SELECT COUNT(*) FROM dbo.LICHHEN WHERE MaLichHen > 990000000"
$lich = "'NV007', 'CN02', '2026-12-02T"
foreach ($tre in 0, 200) {
    HaiPhien "KB09 $Ban, trễ $tre ms" @("EXEC dbo.usp_KB09_$Ban 990000001, 1, 'CN12', 'DV01', 'GATE01', NULL, '2026-12-01T07:00:00', $tre", "EXEC dbo.usp_KB09_$Ban 990000002, 1, 'CN01', 'DV01', 'GATE02', NULL, '2026-12-01T07:00:00', $tre") $d9
    HaiPhien "KB02 $Ban, cùng giờ, trễ $tre ms" @("EXEC dbo.usp_KB02_$Ban 990000001, 42004, 63, ${lich}10:00:00', '2026-12-02T11:00:00', $tre", "EXEC dbo.usp_KB02_$Ban 990000002, 42005, 74, ${lich}10:00:00', '2026-12-02T11:00:00', $tre") $d2
    HaiPhien "KB02 $Ban, lệch 30 phút, trễ $tre ms" @("EXEC dbo.usp_KB02_$Ban 990000001, 42004, 63, ${lich}10:00:00', '2026-12-02T11:00:00', $tre", "EXEC dbo.usp_KB02_$Ban 990000002, 42005, 74, ${lich}10:30:00', '2026-12-02T11:30:00', $tre") $d2
}
Don
