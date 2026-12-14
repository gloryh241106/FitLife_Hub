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

/* 3. KB01: ca "sai dịch vụ" và "sai chi nhánh".
      3a. Hội viên chỉ có gói thuộc đúng một loại dịch vụ (ví dụ chỉ Spa) -> thử vào dịch vụ khác.
      3b. Dịch vụ có trong gói nhưng có chi nhánh không cung cấp (cần > 0 thì mới dựng được ca sai chi nhánh). */
SELECT N'Cặp (gói, chi nhánh) mà chi nhánh không cung cấp dịch vụ nào trong gói' AS KiemTra, COUNT(*) AS SoCap
FROM dbo.GOIDICHVU g CROSS JOIN dbo.CHINHANH cn
WHERE NOT EXISTS (SELECT 1 FROM dbo.GOI_DICHVU gd
                  JOIN dbo.CUNGCAP_DICHVU cc ON cc.MaDV = gd.MaDV AND cc.MaCN = cn.MaCN
                  WHERE gd.MaGoi = g.MaGoi);
SELECT cn.MaCN, dv.TenDV AS DichVuTrongGoiNhungChiNhanhKhongCoSan
FROM dbo.CHINHANH cn CROSS JOIN dbo.DICHVU dv
WHERE EXISTS (SELECT 1 FROM dbo.GOI_DICHVU gd WHERE gd.MaDV = dv.MaDV)
  AND NOT EXISTS (SELECT 1 FROM dbo.CUNGCAP_DICHVU cc WHERE cc.MaCN = cn.MaCN AND cc.MaDV = dv.MaDV);

/* 4. KB05: lượt thiếu giờ ra mà thời điểm xử lý thủ công sau lần check-in kế tiếp của cùng hội viên. */
;WITH X AS (
    SELECT MaHoiVien, ThoiGianRa, ThoiDiemXuLyThuCong,
           LEAD(ThoiGianVao) OVER (PARTITION BY MaHoiVien ORDER BY ThoiGianVao) AS VaoKeTiep
    FROM dbo.CHECKIN)
SELECT N'KB05: xử lý thủ công sau lần vào kế tiếp' AS KiemTra, COUNT(*) AS SoTruongHop
FROM X WHERE ThoiGianRa IS NULL AND ThoiDiemXuLyThuCong IS NOT NULL AND VaoKeTiep IS NOT NULL AND ThoiDiemXuLyThuCong > VaoKeTiep;

/* 5. KB07: buổi hoàn thành mà chi nhánh trên LICHHEN khác nơi công tác lúc dạy (kỳ vọng 0). */
SELECT l.MaLichHen, l.MaPT, l.ThoiGianBatDau, l.MaCN AS CN_TrenLich, ct.MaCN AS CN_TheoLichSuCongTac
FROM dbo.LICHHEN l
LEFT JOIN dbo.LICHSU_CONGTAC ct ON ct.MaNhanVien = l.MaPT AND ct.ThoiDiemBatDau <= l.ThoiGianBatDau
     AND (ct.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < ct.ThoiDiemKetThuc)
WHERE l.TrangThai = N'Đã hoàn thành' AND (ct.MaCN IS NULL OR ct.MaCN <> l.MaCN)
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
