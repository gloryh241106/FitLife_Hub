/* P2.08 - Chạy sau khi đã tạo bảng và sinh dữ liệu trên CSDL sạch.
   Chỉ đọc, không sửa dữ liệu. Chụp lại 4 kết quả làm minh chứng. */
SET NOCOUNT ON;

/* 1. Số dòng từng bảng so với quy mô mục tiêu (sheet 'Quy mô dữ liệu') */
;WITH MucTieu (Bang, SoDongMucTieu) AS
(
    SELECT * FROM (VALUES
        ('CHINHANH', 12), ('DICHVU', 10), ('CUNGCAP_DICHVU', 100), ('GOIDICHVU', 24),
        ('GOI_DICHVU', 40), ('SANPHAM', 40), ('TONKHO', 480), ('QUYTAC_HANG', 3),
        ('NHANVIEN', 168), ('LICHSU_CONGTAC', 240), ('HOIVIEN', 70000), ('HOADON', 72000),
        ('CHITIET_HOADON', 129600), ('DIEUKIEN_CAPGOI', 60000), ('SOHUU_GOI', 60000),
        ('QUYEN_DICHVU', 90000), ('LICHHEN', 72000), ('CHECKIN', 750000)
    ) v (Bang, SoDong)
),
ThucTe AS
(
    SELECT t.name AS Bang, SUM(p.rows) AS SoDong
    FROM sys.tables t
    JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0, 1)
    GROUP BY t.name
)
SELECT m.Bang, m.SoDongMucTieu, t.SoDong AS SoDongThucTe,
       CASE WHEN t.SoDong IS NULL THEN N'THIẾU BẢNG'
            WHEN t.SoDong = m.SoDongMucTieu THEN N'Đạt'
            ELSE N'Lệch' END AS KetQua
FROM MucTieu m LEFT JOIN ThucTe t ON t.Bang = m.Bang
ORDER BY m.Bang;

/* 2. Khóa ngoại / CHECK bị tắt hoặc không tin cậy (phải trả về 0 dòng) */
SELECT OBJECT_NAME(parent_object_id) AS Bang, name AS RangBuoc, is_disabled, is_not_trusted
FROM sys.foreign_keys WHERE is_disabled = 1 OR is_not_trusted = 1
UNION ALL
SELECT OBJECT_NAME(parent_object_id), name, is_disabled, is_not_trusted
FROM sys.check_constraints WHERE is_disabled = 1 OR is_not_trusted = 1;

/* 3. Dò bản ghi vi phạm khóa ngoại / CHECK (không có kết quả = đạt) */
DBCC CHECKCONSTRAINTS WITH ALL_CONSTRAINTS;

/* 4. Ràng buộc nghiệp vụ trong dữ liệu (cột SoViPham phải bằng 0) */
SELECT N'Hóa đơn không có chi tiết (LG09)' AS KiemTra, COUNT(*) AS SoViPham
FROM dbo.HOADON h
WHERE NOT EXISTS (SELECT 1 FROM dbo.CHITIET_HOADON c WHERE c.MaHoaDon = h.MaHoaDon)
UNION ALL
SELECT N'Dòng bán không đúng một loại (LG07)', COUNT(*)
FROM dbo.CHITIET_HOADON
WHERE (MaGoi IS NULL AND MaSP IS NULL) OR (MaGoi IS NOT NULL AND MaSP IS NOT NULL)
UNION ALL
SELECT N'Thành công nhưng thiếu thông tin thanh toán (LG11)', COUNT(*)
FROM dbo.HOADON
WHERE KetQuaThanhToan = N'Thành công'
  AND (PhuongThucThanhToan IS NULL OR ThoiDiemThanhToan IS NULL OR ThamChieuNguon IS NULL
       OR ThoiDiemThanhToan < NgayLapHoaDon)
UNION ALL
SELECT N'Điều kiện cấp từ dòng chưa hợp lệ (LG14)', COUNT(*)
FROM dbo.DIEUKIEN_CAPGOI d
JOIN dbo.CHITIET_HOADON c ON c.MaChiTiet = d.MaChiTiet
JOIN dbo.HOADON h ON h.MaHoaDon = c.MaHoaDon
WHERE c.MaGoi IS NULL OR h.KetQuaThanhToan <> N'Thành công'
UNION ALL
SELECT N'Số quyền cấp khác số lượng mua (LG15)', COUNT(*)
FROM (SELECT c.MaChiTiet
      FROM dbo.CHITIET_HOADON c
      JOIN dbo.HOADON h ON h.MaHoaDon = c.MaHoaDon AND h.KetQuaThanhToan = N'Thành công'
      LEFT JOIN dbo.SOHUU_GOI s ON s.MaChiTiet = c.MaChiTiet
      WHERE c.MaGoi IS NOT NULL
      GROUP BY c.MaChiTiet, c.SoLuong
      HAVING COUNT(s.MaSoHuuGoi) <> c.SoLuong) x
UNION ALL
SELECT N'Quyền không có dịch vụ (LG17)', COUNT(*)
FROM dbo.SOHUU_GOI s
WHERE NOT EXISTS (SELECT 1 FROM dbo.QUYEN_DICHVU q WHERE q.MaSoHuuGoi = s.MaSoHuuGoi)
UNION ALL
SELECT N'Tồn kho âm', COUNT(*) FROM dbo.TONKHO WHERE SoLuongHienCo < 0;
