/* P3.09 / P3.19 - Điểm, chi tiêu đang lưu phải khớp cách tính lại từ hóa đơn.
   Kết quả đúng: SoHoiVienLech = 0. Chạy sau usp_KB10_LamMoiHangNgay của ngày xét. */
DECLARE @D DATE = SYSDATETIME();

;WITH Tien AS
(
    SELECT h.MaHoaDon, h.MaHoiVien, h.ThoiDiemThanhToan,
           SUM(c.SoLuong * c.DonGia
               - ROUND(c.SoLuong * c.DonGia * c.TyLeGiamGia / 100.0, 0)) AS ThanhTien
    FROM dbo.HOADON h JOIN dbo.CHITIET_HOADON c ON c.MaHoaDon = h.MaHoaDon
    WHERE h.KetQuaThanhToan = N'Thành công'
      AND h.ThoiDiemThanhToan < DATEADD(DAY, 1, CAST(@D AS DATETIME2(0)))
    GROUP BY h.MaHoaDon, h.MaHoiVien, h.ThoiDiemThanhToan
),
TongHop AS
(
    SELECT MaHoiVien,
           SUM(CAST(FLOOR(ThanhTien / 100000) AS BIGINT)) AS Diem,
           SUM(CASE WHEN ThoiDiemThanhToan >= DATEADD(DAY, 1, CAST(DATEADD(MONTH, -12, @D) AS DATETIME2(0)))
                    THEN ThanhTien ELSE 0 END) AS ChiTieu
    FROM Tien GROUP BY MaHoiVien
)
SELECT COUNT(*) AS SoHoiVienLech
FROM dbo.HOIVIEN v
LEFT JOIN TongHop t ON t.MaHoiVien = v.MaHoiVien
WHERE v.DiemLoyalty <> ISNULL(t.Diem, 0)
   OR v.TongChiTieu12Thang <> ISNULL(t.ChiTieu, 0);
