/* P2.08 (phần b) - Kiểm dữ liệu có đúng các tình huống cố ý cho kịch bản không (Bảng 4 của Kế hoạch sinh dữ liệu).
   Chạy sau kiem_tra_du_lieu_co_ban.sql và sau khi chạy usp_KB10_KhoiTao. Chỉ đọc, không sửa dữ liệu.
   Mốc dữ liệu D = 30/11/2026 (theo kế hoạch sinh dữ liệu). */
SET NOCOUNT ON;

/* 1. KB01, KB09: lượt check-in không có quyền hợp lệ (phải bằng 0).
      Quyền hợp lệ = có gói còn hạn tại ThoiGianVao và có dịch vụ mà chi nhánh cung cấp. */
SELECT N'KB01: lượt check-in không có quyền hợp lệ' AS KiemTra, COUNT(*) AS SoViPham
FROM dbo.CHECKIN ci
WHERE NOT EXISTS (
    SELECT 1
    FROM dbo.HOADON h
    JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon AND c.MaGoi IS NOT NULL
    JOIN dbo.SOHUU_GOI s ON s.MaChiTiet = c.MaChiTiet
    JOIN dbo.DIEUKIEN_CAPGOI d ON d.MaChiTiet = c.MaChiTiet
    JOIN dbo.QUYEN_DICHVU q ON q.MaSoHuuGoi = s.MaSoHuuGoi
    JOIN dbo.CUNGCAP_DICHVU cc ON cc.MaCN = ci.MaCN AND cc.MaDV = q.MaDV
    WHERE h.MaHoiVien = ci.MaHoiVien AND h.KetQuaThanhToan = N'Thành công'
      AND ci.ThoiGianVao BETWEEN d.ThoiDiemBatDau AND d.ThoiDiemHetHan);

/* 2. KB01: số hội viên theo nhóm tình huống tại 30/11/2026 (mỗi nhóm cần >= 10). */
;WITH G AS (
    SELECT h.MaHoiVien,
           MAX(CASE WHEN d.ThoiDiemBatDau <= '2026-11-30 23:59:59' AND d.ThoiDiemHetHan >= '2026-11-30 23:59:59' THEN 1 ELSE 0 END) AS ConHan,
           COUNT(d.MaChiTiet) AS SoGoi
    FROM dbo.HOADON h
    JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon AND c.MaGoi IS NOT NULL
    JOIN dbo.DIEUKIEN_CAPGOI d ON d.MaChiTiet = c.MaChiTiet
    WHERE h.KetQuaThanhToan = N'Thành công'
    GROUP BY h.MaHoiVien)
SELECT N'Chưa mua gói nào' AS Nhom, COUNT(*) AS SoHoiVien
FROM dbo.HOIVIEN v WHERE NOT EXISTS (SELECT 1 FROM G WHERE G.MaHoiVien = v.MaHoiVien)
UNION ALL SELECT N'Có gói nhưng đã hết hạn hết', COUNT(*) FROM G WHERE ConHan = 0
UNION ALL SELECT N'Có gói còn hạn', COUNT(*) FROM G WHERE ConHan = 1
UNION ALL SELECT N'Đang mở lượt check-in', COUNT(DISTINCT MaHoiVien) FROM dbo.CHECKIN WHERE TrangThaiLuot = N'Đang mở';

/* 3. KB01: "sai chi nhánh" xét đúng dịch vụ yêu cầu, không xét mọi dịch vụ trong gói.
      CN12 thiếu DV03 (GroupX), nhưng có DV01/DV02; không tự đổi dịch vụ để cho qua.
      Xem data/csv/FIXTURE_HUONG_DAN.md và tests/03_P207_DoiChieu_KB01_KB07.sql
      để kiểm chứng đủ 40 ca, gồm cả nhóm không có quyền Gym ("sai dịch vụ"). */
SELECT cn.MaCN, dv.MaDV AS MaDVYeuCau, dv.TenDV AS DichVuChiNhanhKhongCungCap
FROM dbo.CHINHANH cn CROSS JOIN dbo.DICHVU dv
WHERE EXISTS (SELECT 1 FROM dbo.GOI_DICHVU gd WHERE gd.MaDV = dv.MaDV)
  AND NOT EXISTS (SELECT 1 FROM dbo.CUNGCAP_DICHVU cc WHERE cc.MaCN = cn.MaCN AND cc.MaDV = dv.MaDV);

DECLARE @MocKB01 datetime2(0) = '2026-12-01T07:00:00';
DECLARE @CNKB01 varchar(20) = 'CN12', @DVKB01 varchar(20) = 'DV03';
SELECT N'KB01: có quyền dịch vụ yêu cầu nhưng chi nhánh không cung cấp' AS KiemTra,
       h.MaHoiVien, s.MaSoHuuGoi, @CNKB01 AS MaCN, q.MaDV AS MaDVYeuCau
FROM dbo.HOADON h
JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
JOIN dbo.DIEUKIEN_CAPGOI d ON d.MaChiTiet = c.MaChiTiet
JOIN dbo.SOHUU_GOI s ON s.MaChiTiet = d.MaChiTiet
JOIN dbo.QUYEN_DICHVU q ON q.MaSoHuuGoi = s.MaSoHuuGoi
WHERE h.MaHoiVien IN (1,6,8,9,31,32,33,36,38,40)
  AND h.KetQuaThanhToan = N'Thành công' AND q.MaDV = @DVKB01
  AND d.ThoiDiemBatDau <= @MocKB01 AND @MocKB01 < d.ThoiDiemHetHan
  AND d.SoBuoiDuocCap IS NULL
  AND NOT EXISTS (SELECT 1 FROM dbo.CUNGCAP_DICHVU cc
                  WHERE cc.MaCN = @CNKB01 AND cc.MaDV = @DVKB01)
ORDER BY h.MaHoiVien, s.MaSoHuuGoi;

/* 4. KB05: lượt thiếu giờ ra mà thời điểm xử lý thủ công sau lần check-in kế tiếp của cùng hội viên. */
;WITH X AS (
    SELECT MaHoiVien, ThoiGianRa, ThoiDiemXuLyThuCong,
           LEAD(ThoiGianVao) OVER (PARTITION BY MaHoiVien ORDER BY ThoiGianVao) AS VaoKeTiep
    FROM dbo.CHECKIN)
SELECT N'KB05: xử lý thủ công sau lần vào kế tiếp' AS KiemTra, COUNT(*) AS SoTruongHop
FROM X WHERE ThoiGianRa IS NULL AND ThoiDiemXuLyThuCong IS NOT NULL AND VaoKeTiep IS NOT NULL AND ThoiDiemXuLyThuCong > VaoKeTiep;

/* 5. KB07: nơi dạy thực tế có thể khác nơi công tác lúc bắt đầu dạy.
      Ảnh nền có đúng 3 ca cố ý NV007: 61869, 62496, 63123; không sửa LICHHEN.MaCN.
      Mỗi lịch phải khớp đúng một khoảng công tác [bắt đầu, kết thúc).
      Script 03_P207_DoiChieu_KB01_KB07.sql kiểm chứng chi tiết và phân bổ 1/2/0 buổi. */
SELECT l.MaLichHen, l.MaPT, l.ThoiGianBatDau, l.MaCN AS CN_TrenLich,
       ct.MaCN AS CN_TheoLichSuCongTac, ct.SoKhoangKhop,
       CASE WHEN ct.SoKhoangKhop <> 1 THEN N'Lỗi: không khớp đúng một khoảng công tác'
            WHEN e.MaLichHen IS NOT NULL THEN N'Fixture cố ý: nơi dạy khác nơi công tác'
            ELSE N'Cần đối chiếu: khác fixture đã mô tả' END AS GhiChu
FROM dbo.LICHHEN l
OUTER APPLY (
    SELECT COUNT(*) AS SoKhoangKhop, MIN(ls.MaCN) AS MaCN
    FROM dbo.LICHSU_CONGTAC ls
    WHERE ls.MaNhanVien = l.MaPT AND ls.ThoiDiemBatDau <= l.ThoiGianBatDau
      AND (ls.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < ls.ThoiDiemKetThuc)
) ct
LEFT JOIN (VALUES
    (61869, CONVERT(datetime2(0),'2026-11-15T10:00:00'), 'CN02', 'CN01'),
    (62496, CONVERT(datetime2(0),'2026-11-16T10:00:00'), 'CN03', 'CN02'),
    (63123, CONVERT(datetime2(0),'2026-11-17T10:00:00'), 'CN03', 'CN02')
) e(MaLichHen, ThoiGianBatDau, NoiDay, NoiCongTac)
    ON e.MaLichHen = l.MaLichHen AND l.MaPT = 'NV007'
   AND e.ThoiGianBatDau = l.ThoiGianBatDau AND e.NoiDay = l.MaCN AND e.NoiCongTac = ct.MaCN
WHERE l.TrangThai = N'Đã hoàn thành' AND (ct.SoKhoangKhop <> 1 OR ct.MaCN <> l.MaCN)
ORDER BY l.MaPT, l.ThoiGianBatDau;

/* 6. KB07: các PT chuyển chi nhánh trong tháng 11/2026 và số buổi hoàn thành trước, sau mốc chuyển. */
SELECT ct.MaNhanVien, ct.ThoiDiemBatDau AS MocChuyen, ct.MaCN AS CNMoi,
       SUM(CASE WHEN l.ThoiGianBatDau <  ct.ThoiDiemBatDau THEN 1 ELSE 0 END) AS BuoiTruocMoc,
       SUM(CASE WHEN l.ThoiGianBatDau >= ct.ThoiDiemBatDau THEN 1 ELSE 0 END) AS BuoiTuMoc
FROM dbo.LICHSU_CONGTAC ct
JOIN dbo.LICHHEN l ON l.MaPT = ct.MaNhanVien AND l.TrangThai = N'Đã hoàn thành'
                  AND l.ThoiGianBatDau >= '2026-11-01' AND l.ThoiGianBatDau < '2026-12-01'
WHERE ct.ThoiDiemBatDau >= '2026-11-01' AND ct.ThoiDiemBatDau < '2026-12-01'
GROUP BY ct.MaNhanVien, ct.ThoiDiemBatDau, ct.MaCN;

/* 7. KB02: lịch PT vượt số buổi được cấp, hoặc nằm ngoài hạn của quyền (phải bằng 0). */
SELECT N'KB02: lịch vượt số buổi được cấp' AS KiemTra, COUNT(*) AS SoQuyen
FROM (SELECT l.MaSoHuuGoi FROM dbo.LICHHEN l
      JOIN dbo.SOHUU_GOI s ON s.MaSoHuuGoi = l.MaSoHuuGoi
      JOIN dbo.DIEUKIEN_CAPGOI d ON d.MaChiTiet = s.MaChiTiet
      WHERE l.TrangThai <> N'Hủy'
      GROUP BY l.MaSoHuuGoi, d.SoBuoiDuocCap
      HAVING COUNT(*) > ISNULL(d.SoBuoiDuocCap, 0)) x
UNION ALL
SELECT N'KB02: lịch ngoài hạn của quyền', COUNT(*)
FROM dbo.LICHHEN l
JOIN dbo.SOHUU_GOI s ON s.MaSoHuuGoi = l.MaSoHuuGoi
JOIN dbo.DIEUKIEN_CAPGOI d ON d.MaChiTiet = s.MaChiTiet
WHERE l.ThoiGianBatDau < d.ThoiDiemBatDau OR l.ThoiGianKetThuc > d.ThoiDiemHetHan;

/* 8. KB10 (sau usp_KB10_KhoiTao): số hội viên theo hạng và số sát ngưỡng. */
SELECT CASE WHEN TongChiTieu12Thang >= 20000000 THEN N'Platinum'
            WHEN TongChiTieu12Thang >= 10000000 THEN N'Gold' ELSE N'Silver' END AS Hang,
       COUNT(*) AS SoHoiVien,
       SUM(CASE WHEN ABS(TongChiTieu12Thang - 10000000) <= 500000 THEN 1 ELSE 0 END) AS SatNguong10Tr,
       SUM(CASE WHEN ABS(TongChiTieu12Thang - 20000000) <= 500000 THEN 1 ELSE 0 END) AS SatNguong20Tr
FROM dbo.HOIVIEN GROUP BY CASE WHEN TongChiTieu12Thang >= 20000000 THEN N'Platinum'
                               WHEN TongChiTieu12Thang >= 10000000 THEN N'Gold' ELSE N'Silver' END;
