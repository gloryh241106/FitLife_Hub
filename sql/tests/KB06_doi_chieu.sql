USE CSDLNC_FITLIFE_HUB;
GO
/* P3.07 - Đối chiếu usp_KB06_Opt / usp_KB06_BanChay_Opt với Base, kiểm TH_DOANHTHU_NGAY. Người làm: Hoang. Review: Son.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12 (cần KB06_01..03; chạy được cả khi đã hoàn tác partition bằng KB05_07_go_giai_phap.sql).
   Phần A (dữ liệu thật, GHI vào TH_DOANHTHU_NGAY): Opt = Base (EXCEPT hai chiều) cho các kỳ, từng chi nhánh + toàn công ty, gom tháng/ngày,
     ba biến thể Opt: V1 mặc định, V2 @HomNay = 15/11/2026, V3 @DungBangTongHop = 0; cửa sổ thanh toán 0..31 ngày; bảng = tính trực tiếp;
     làm mới 2 lần không đổi; bảng chưa làm mới tới gần đây / thiếu đầu.
   Phần B (BEGIN TRAN ... ROLLBACK, dữ liệu mẫu năm 2030, mã 'TKB6'/96xxxxxxxx): hóa đơn lập 31/10 trả 01/11, mốc 30/11 23:59:59 và
     01/12 00:00:00, làm tròn 0,5, hóa đơn hỗn hợp, Thất bại, hôm nay chưa đóng, đổi trạng thái hồi tố.
   Phần C in STATISTICS IO/TIME (P3.18) cho Base, Opt và Opt chỉ partition + index; không có PASS/FAIL.
   GIẢ ĐỊNH: cột/ràng buộc các bảng đúng GĐ1 (cùng giả định với KB05_07_kiem_tay.sql); nếu DDL thật khác thì sửa các câu INSERT phần B. */
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.usp_KB06_Opt') IS NULL OR OBJECT_ID(N'dbo.TH_DOANHTHU_NGAY') IS NULL OR OBJECT_ID(N'dbo.usp_KB06_Base') IS NULL
    THROW 50090, N'KB06_doi_chieu: thiếu usp_KB06_Base/usp_KB06_Opt/TH_DOANHTHU_NGAY (chạy baseline và KB06_03 trước).', 1;
GO

CREATE TABLE #KQ (Ca NVARCHAR(160), KyVong NVARCHAR(80), ThucTe NVARCHAR(80));
CREATE TABLE #R  (TuNgay DATE, DenNgayThucTe DATE, SoDongXoa INT, SoDongChen INT);
CREATE TABLE #B  (Ky DATE, MaCN VARCHAR(20), TenCN NVARCHAR(150), DoanhThu DECIMAL(19,0), SoHoaDon INT);
CREATE TABLE #O  (Ky DATE, MaCN VARCHAR(20), TenCN NVARCHAR(150), DoanhThu DECIMAL(19,0), SoHoaDon INT);
CREATE TABLE #BB (Loai NVARCHAR(20), Ma VARCHAR(20), Ten NVARCHAR(150), SoLuong INT, DoanhThu DECIMAL(19,0));
CREATE TABLE #BO (Loai NVARCHAR(20), Ma VARCHAR(20), Ten NVARCHAR(150), SoLuong INT, DoanhThu DECIMAL(19,0));

DECLARE @Err INT;
DECLARE @Min DATE, @Max DATE;
SELECT @Min = CAST(MIN(ThoiDiemThanhToan) AS DATE), @Max = CAST(MAX(ThoiDiemThanhToan) AS DATE)
FROM dbo.HOADON WHERE KetQuaThanhToan = N'Thành công';
IF @Min IS NULL THROW 50091, N'KB06_doi_chieu: HOADON chưa có hóa đơn Thành công (sinh dữ liệu trước).', 1;

------------------------------------------------------------------------------
-- A1. Cửa sổ thanh toán và làm mới toàn bộ
------------------------------------------------------------------------------
INSERT #KQ SELECT N'A1 cửa sổ thanh toán: MAX(DATEDIFF(DAY, lập, trả)) <= 31 và MIN >= 0', N'OK',
       CASE WHEN MAX(DATEDIFF(DAY, NgayLapHoaDon, ThoiDiemThanhToan)) <= 31 AND MIN(DATEDIFF(DAY, NgayLapHoaDon, ThoiDiemThanhToan)) >= 0
            THEN N'OK' ELSE CONCAT(N'MAX=', MAX(DATEDIFF(DAY, NgayLapHoaDon, ThoiDiemThanhToan)), N' MIN=', MIN(DATEDIFF(DAY, NgayLapHoaDon, ThoiDiemThanhToan))) END
FROM dbo.HOADON WHERE KetQuaThanhToan = N'Thành công';

DECLARE @DenLam DATE = DATEADD(DAY, 1, @Max);
INSERT #R EXEC dbo.usp_KB06_CapNhatTongHop @TuNgay = @Min, @DenNgay = @DenLam;
DECLARE @Ck1 BIGINT = (SELECT CHECKSUM_AGG(CHECKSUM(Ngay, MaCN, DoanhThu, SoHoaDon)) FROM dbo.TH_DOANHTHU_NGAY);
DECLARE @N1 INT = (SELECT COUNT(*) FROM dbo.TH_DOANHTHU_NGAY);
DELETE #R;
INSERT #R EXEC dbo.usp_KB06_CapNhatTongHop @TuNgay = @Min, @DenNgay = @DenLam;
INSERT #KQ SELECT N'A2 làm mới 2 lần liên tiếp: số dòng và checksum không đổi', N'1',
       CASE WHEN @Ck1 = (SELECT CHECKSUM_AGG(CHECKSUM(Ngay, MaCN, DoanhThu, SoHoaDon)) FROM dbo.TH_DOANHTHU_NGAY)
             AND @N1 = (SELECT COUNT(*) FROM dbo.TH_DOANHTHU_NGAY) THEN N'1' ELSE N'0' END;

INSERT #KQ SELECT N'A3 TH_DOANHTHU_NGAY = tính trực tiếp từ nguồn (EXCEPT hai chiều)', N'0',
       CAST((SELECT COUNT(*) FROM (SELECT Ngay, MaCN, DoanhThu, SoHoaDon FROM dbo.TH_DOANHTHU_NGAY
                                    EXCEPT SELECT Ngay, MaCN, DoanhThu, SoHoaDon FROM dbo.fn_KB06_DoanhThuNgay(@Min, @DenLam, NULL, NULL)) a)
          + (SELECT COUNT(*) FROM (SELECT Ngay, MaCN, DoanhThu, SoHoaDon FROM dbo.fn_KB06_DoanhThuNgay(@Min, @DenLam, NULL, NULL)
                                    EXCEPT SELECT Ngay, MaCN, DoanhThu, SoHoaDon FROM dbo.TH_DOANHTHU_NGAY) b) AS NVARCHAR(20));
INSERT #KQ SELECT N'A3b tổng TH_DOANHTHU_NGAY = tổng doanh thu tính trực tiếp toàn kỳ', N'0',
       CAST((SELECT SUM(DoanhThu) FROM dbo.TH_DOANHTHU_NGAY) - (SELECT SUM(DoanhThu) FROM dbo.fn_KB06_DoanhThuNgay(@Min, @DenLam, NULL, NULL)) AS NVARCHAR(30));

------------------------------------------------------------------------------
-- A4. Opt = Base cho mọi (tháng, chi nhánh, gom) và 3 biến thể
------------------------------------------------------------------------------
CREATE TABLE #Ky (Tu DATE, Den DATE);
INSERT #Ky VALUES ('2025-11-01','2025-12-01'), ('2025-12-01','2026-01-01'), ('2026-08-01','2026-09-01'), ('2026-09-01','2026-10-01'),
                  ('2026-10-01','2026-11-01'), ('2026-11-01','2026-12-01'), ('2025-11-01','2026-12-01');
CREATE TABLE #PhamVi (MaCN VARCHAR(20) NULL);
INSERT #PhamVi VALUES (NULL);
INSERT #PhamVi SELECT MaCN FROM dbo.CHINHANH;

DECLARE @V INT = 1, @Tu DATE, @Den DATE, @CN VARCHAR(20), @G CHAR(1), @Lech INT, @TongLech INT, @SoCa INT, @SoDongBase INT;
WHILE @V <= 3
BEGIN
    SET @TongLech = 0; SET @SoCa = 0; SET @SoDongBase = 0;
    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT k.Tu, k.Den, p.MaCN, g.G FROM #Ky k CROSS JOIN #PhamVi p CROSS JOIN (VALUES ('M'), ('D')) g(G);
    OPEN cur; FETCH NEXT FROM cur INTO @Tu, @Den, @CN, @G;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        DELETE #B; DELETE #O;
        INSERT #B EXEC dbo.usp_KB06_Base @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @CN, @MucGom = @G;
        IF @V = 1 INSERT #O EXEC dbo.usp_KB06_Opt @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @CN, @MucGom = @G;
        IF @V = 2 INSERT #O EXEC dbo.usp_KB06_Opt @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @CN, @MucGom = @G, @HomNay = '2026-11-15';
        IF @V = 3 INSERT #O EXEC dbo.usp_KB06_Opt @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @CN, @MucGom = @G, @DungBangTongHop = 0;
        SET @Lech = (SELECT COUNT(*) FROM (SELECT * FROM #B EXCEPT SELECT * FROM #O) a) + (SELECT COUNT(*) FROM (SELECT * FROM #O EXCEPT SELECT * FROM #B) b);
        -- EXCEPT bỏ qua thứ tự và trùng lặp nên so thêm số dòng
        IF (SELECT COUNT(*) FROM #B) <> (SELECT COUNT(*) FROM #O) SET @Lech += 1;
        SET @TongLech += @Lech; SET @SoCa += 1; SET @SoDongBase += (SELECT COUNT(*) FROM #B);
        FETCH NEXT FROM cur INTO @Tu, @Den, @CN, @G;
    END
    CLOSE cur; DEALLOCATE cur;
    INSERT #KQ VALUES (CONCAT(N'A4 usp_KB06_Opt biến thể V', @V, N' = Base: ', @SoCa, N' ca (kỳ x chi nhánh x gom), 0 dòng lệch'), N'0', CAST(@TongLech AS NVARCHAR(20)));
    INSERT #KQ VALUES (CONCAT(N'A4 V', @V, N': các ca không rỗng (Base có dữ liệu)'), N'1', CASE WHEN @SoDongBase > 0 THEN N'1' ELSE N'0' END);
    SET @V += 1;
END

-- Bán chạy
SET @TongLech = 0; SET @SoCa = 0;
DECLARE @Top INT;
DECLARE cur3 CURSOR LOCAL FAST_FORWARD FOR
    SELECT k.Tu, k.Den, p.MaCN, t.T FROM #Ky k CROSS JOIN #PhamVi p CROSS JOIN (VALUES (1), (5), (1000)) t(T);
OPEN cur3; FETCH NEXT FROM cur3 INTO @Tu, @Den, @CN, @Top;
WHILE @@FETCH_STATUS = 0
BEGIN
    DELETE #BB; DELETE #BO;
    INSERT #BB EXEC dbo.usp_KB06_BanChay_Base @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @CN, @Top = @Top;
    INSERT #BO EXEC dbo.usp_KB06_BanChay_Opt  @TuNgay = @Tu, @DenNgay = @Den, @MaCN = @CN, @Top = @Top;
    SET @Lech = (SELECT COUNT(*) FROM (SELECT * FROM #BB EXCEPT SELECT * FROM #BO) a) + (SELECT COUNT(*) FROM (SELECT * FROM #BO EXCEPT SELECT * FROM #BB) b);
    IF (SELECT COUNT(*) FROM #BB) <> (SELECT COUNT(*) FROM #BO) SET @Lech += 1;
    SET @TongLech += @Lech; SET @SoCa += 1;
    FETCH NEXT FROM cur3 INTO @Tu, @Den, @CN, @Top;
END
CLOSE cur3; DEALLOCATE cur3;
INSERT #KQ VALUES (CONCAT(N'A5 usp_KB06_BanChay_Opt = Base: ', @SoCa, N' ca (kỳ x chi nhánh x Top), 0 dòng lệch'), N'0', CAST(@TongLech AS NVARCHAR(20)));

-- Thứ tự dòng giống Base (so sánh tuần tự một ca lớn)
DELETE #B; DELETE #O;
INSERT #B EXEC dbo.usp_KB06_Base @TuNgay = '2026-08-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';
INSERT #O EXEC dbo.usp_KB06_Opt  @TuNgay = '2026-08-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';
INSERT #KQ SELECT N'A6 thứ tự kết quả giống Base (so từng hàng theo thứ tự trả về)', N'0',
       CAST((SELECT COUNT(*) FROM (SELECT ROW_NUMBER() OVER (ORDER BY (SELECT 1)) rn, * FROM #B) b
             JOIN (SELECT ROW_NUMBER() OVER (ORDER BY (SELECT 1)) rn, * FROM #O) o ON o.rn = b.rn
             WHERE ISNULL(b.Ky, '1900-01-01') <> ISNULL(o.Ky, '1900-01-01') OR ISNULL(b.MaCN, '') <> ISNULL(o.MaCN, '')) AS NVARCHAR(20));

-- Tổng các chi nhánh = tổng công ty
INSERT #KQ SELECT N'A7 hàng Toàn công ty = tổng các chi nhánh (Opt, toàn kỳ gom tháng)', N'0',
       CAST((SELECT SUM(DoanhThu) FROM #O WHERE MaCN IS NULL) - (SELECT SUM(DoanhThu) FROM #O WHERE MaCN IS NOT NULL) AS NVARCHAR(30));

------------------------------------------------------------------------------
-- A8. Bảng chưa làm mới tới gần đây / thiếu đầu: Opt vẫn = Base
------------------------------------------------------------------------------
DECLARE @Cut DATE = '2026-11-20';
DELETE dbo.TH_DOANHTHU_NGAY WHERE Ngay >= @Cut;
DELETE #B; DELETE #O;
INSERT #B EXEC dbo.usp_KB06_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'D';
INSERT #O EXEC dbo.usp_KB06_Opt  @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'D';
INSERT #KQ SELECT N'A8 bảng chưa làm mới từ 20/11: Opt tháng 11 (gom ngày) = Base', N'0',
       CAST((SELECT COUNT(*) FROM (SELECT * FROM #B EXCEPT SELECT * FROM #O) a) + (SELECT COUNT(*) FROM (SELECT * FROM #O EXCEPT SELECT * FROM #B) b) AS NVARCHAR(20));
DELETE dbo.TH_DOANHTHU_NGAY WHERE Ngay < '2026-08-10';
DELETE #B; DELETE #O;
INSERT #B EXEC dbo.usp_KB06_Base @TuNgay = '2026-08-01', @DenNgay = '2026-09-01', @MaCN = NULL, @MucGom = 'D';
INSERT #O EXEC dbo.usp_KB06_Opt  @TuNgay = '2026-08-01', @DenNgay = '2026-09-01', @MaCN = NULL, @MucGom = 'D';
INSERT #KQ SELECT N'A8 bảng thiếu trước 10/08 và sau 20/11: Opt tháng 8 (gom ngày) = Base', N'0',
       CAST((SELECT COUNT(*) FROM (SELECT * FROM #B EXCEPT SELECT * FROM #O) a) + (SELECT COUNT(*) FROM (SELECT * FROM #O EXCEPT SELECT * FROM #B) b) AS NVARCHAR(20));
DELETE #R;
INSERT #R EXEC dbo.usp_KB06_CapNhatTongHop @TuNgay = @Min, @DenNgay = @DenLam;     -- khôi phục
INSERT #KQ SELECT N'A8 sau làm mới lại: TH_DOANHTHU_NGAY = nguồn', N'1',
       CASE WHEN @N1 = (SELECT COUNT(*) FROM dbo.TH_DOANHTHU_NGAY) AND @Ck1 = (SELECT CHECKSUM_AGG(CHECKSUM(Ngay, MaCN, DoanhThu, SoHoaDon)) FROM dbo.TH_DOANHTHU_NGAY) THEN N'1' ELSE N'0' END;

------------------------------------------------------------------------------
-- B. Ca tay (năm 2030) trong giao dịch, ROLLBACK cuối
------------------------------------------------------------------------------
-- ROLLBACK cuốn theo bảng tạm: ca phần B ghi vào biến bảng rồi chép sang #KQ sau ROLLBACK.
DECLARE @KQB TABLE (Ca NVARCHAR(160), KyVong NVARCHAR(80), ThucTe NVARCHAR(80));
BEGIN TRY
BEGIN TRAN;

INSERT INTO dbo.CHINHANH (MaCN, TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChuaToiDa) VALUES ('TKB6', N'CN thử KB06', N'1 Đường thử', '0900000096', '05:00', '22:00', 10);
INSERT INTO dbo.NHANVIEN (MaNhanVien, HoTen, SDT, ChucVu, LuongCoBan) VALUES ('TKB6NV', N'Bán hàng thử KB06', '0910000096', N'Bán hàng', 8000000);
INSERT INTO dbo.HOIVIEN (MaHoiVien, CCCD, HoTen, GioiTinh, NgaySinh, NgayDangKy, SDT, Email, DiemLoyalty, TongChiTieu12Thang, MocCapNhatLoyalty)
VALUES (9600000001, NULL, N'HV thử KB06', NULL, NULL, '2030-01-01', '0920000096', NULL, 0, 0, '2030-01-01');
INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, Loai, GiaTriThoiHan, DonViThoiHan, SoBuoi, GiaTien) VALUES ('TKG6', N'Gói thử KB06', N'PT', 3, 'THANG', 10, 1000000);
INSERT INTO dbo.SANPHAM (MaSP, TenSP, Loai, GiaTien) VALUES ('TKS6', N'SP thử KB06', N'Dinh dưỡng', 55555);

INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon) VALUES
 (9600000001, '2030-10-31 23:50:00', 'TKB6NV', 9600000001, 'TKB6', N'Tiền mặt', '2030-11-01 00:10:00', N'Thành công', 'K6-HA'),   -- lập 31/10, trả 01/11; 5 x 10% -> 4
 (9600000002, '2030-11-30 23:00:00', 'TKB6NV', 9600000001, 'TKB6', N'Thẻ',      '2030-11-30 23:59:59', N'Thành công', 'K6-HB'),   -- 300.000, cuối tháng 11
 (9600000003, '2030-11-30 23:30:00', 'TKB6NV', 9600000001, 'TKB6', N'Thẻ',      '2030-12-01 00:00:00', N'Thành công', 'K6-HC'),   -- 200.000, thuộc tháng 12
 (9600000004, '2030-11-05 10:00:00', 'TKB6NV', 9600000001, 'TKB6', NULL,         NULL,                  N'Thất bại',   NULL),      -- không tính
 (9600000005, '2030-11-10 09:00:00', 'TKB6NV', 9600000001, 'TKB6', N'VNPay',    '2030-11-10 10:00:00', N'Thành công', 'K6-HE');   -- hỗn hợp: 900.000 + 149.998
INSERT INTO dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia) VALUES
 (9610000001, 9600000001, NULL,   'TKS6', 1,       5, 10),
 (9610000002, 9600000002, 'TKG6', NULL,   1,  300000,  0),
 (9610000003, 9600000003, 'TKG6', NULL,   1,  200000,  0),
 (9610000004, 9600000004, 'TKG6', NULL,   1, 1000000,  0),
 (9610000005, 9600000005, 'TKG6', NULL,   1, 1000000, 10),
 (9610000006, 9600000005, NULL,   'TKS6', 3,   55555, 10);

-- B1. Hôm nay = 10/11/2030: làm mới chỉ ghi ngày < 10/11 (ở đây chỉ 01/11), không ghi ngày chưa đóng
DELETE #R;
INSERT #R EXEC dbo.usp_KB06_CapNhatTongHop @TuNgay = '2030-10-01', @DenNgay = '2031-01-01', @HomNay = '2030-11-10';
INSERT @KQB SELECT N'B1 làm mới khi hôm nay = 10/11/2030: chỉ ghi ngày < hôm nay (TKB6: 1 dòng, ngày 01/11)', N'1|2030-11-01',
       CAST(COUNT(*) AS NVARCHAR(10)) + N'|' + CONVERT(NVARCHAR(10), MAX(Ngay), 120) FROM dbo.TH_DOANHTHU_NGAY WHERE MaCN = 'TKB6';
DELETE #B; DELETE #O;
INSERT #B EXEC dbo.usp_KB06_Base @TuNgay = '2030-11-01', @DenNgay = '2030-12-01', @MaCN = 'TKB6', @MucGom = 'D';
INSERT #O EXEC dbo.usp_KB06_Opt  @TuNgay = '2030-11-01', @DenNgay = '2030-12-01', @MaCN = 'TKB6', @MucGom = 'D', @HomNay = '2030-11-10';
INSERT @KQB SELECT N'B1 Opt (hôm nay = 10/11, phần 10/11-30/11 tính trực tiếp) = Base', N'0',
       CAST((SELECT COUNT(*) FROM (SELECT * FROM #B EXCEPT SELECT * FROM #O) a) + (SELECT COUNT(*) FROM (SELECT * FROM #O EXCEPT SELECT * FROM #B) b) AS NVARCHAR(20));

-- B2. Làm mới đủ rồi kiểm số tay
DELETE #R;
INSERT #R EXEC dbo.usp_KB06_CapNhatTongHop @TuNgay = '2030-10-01', @DenNgay = '2031-01-01', @HomNay = '2031-01-01';
DELETE #O;
INSERT #O EXEC dbo.usp_KB06_Opt @TuNgay = '2030-10-01', @DenNgay = '2031-01-01', @MaCN = 'TKB6', @MucGom = 'M', @HomNay = '2031-01-01';
INSERT @KQB SELECT N'B2 tháng 10/2030: không có doanh thu (HA lập 31/10 trả 01/11)', N'0', CAST(COUNT(*) AS NVARCHAR(10)) FROM #O WHERE Ky = '2030-10-01';
INSERT @KQB SELECT N'B2 tháng 11/2030: 4 + 300.000 + 1.049.998 = 1.350.002 (3 hóa đơn; làm tròn 0,5 -> 4; Thất bại không tính)', N'1350002|3',
       CAST(DoanhThu AS NVARCHAR(20)) + N'|' + CAST(SoHoaDon AS NVARCHAR(10)) FROM #O WHERE Ky = '2030-11-01';
INSERT @KQB SELECT N'B2 tháng 12/2030: 200.000 (trả đúng 01/12 00:00:00, 1 hóa đơn)', N'200000|1',
       CAST(DoanhThu AS NVARCHAR(20)) + N'|' + CAST(SoHoaDon AS NVARCHAR(10)) FROM #O WHERE Ky = '2030-12-01';
INSERT @KQB SELECT N'B2 TH_DOANHTHU_NGAY ngày 30/11 = 300.000 (23:59:59)', N'300000|1',
       CAST(DoanhThu AS NVARCHAR(20)) + N'|' + CAST(SoHoaDon AS NVARCHAR(10)) FROM dbo.TH_DOANHTHU_NGAY WHERE Ngay = '2030-11-30' AND MaCN = 'TKB6';
DELETE #B;
INSERT #B EXEC dbo.usp_KB06_Base @TuNgay = '2030-10-01', @DenNgay = '2031-01-01', @MaCN = 'TKB6', @MucGom = 'M';
INSERT @KQB SELECT N'B2 Opt = Base (TKB6, quý 4/2030, gom tháng)', N'0',
       CAST((SELECT COUNT(*) FROM (SELECT * FROM #B EXCEPT SELECT * FROM #O) a) + (SELECT COUNT(*) FROM (SELECT * FROM #O EXCEPT SELECT * FROM #B) b) AS NVARCHAR(20));

-- B3. Đổi hồi tố HB: không còn Thành công. Chưa làm mới -> Opt lệch Base (kỳ vọng: bắt buộc làm mới); làm mới ngày cũ -> khớp
UPDATE dbo.HOADON SET KetQuaThanhToan = N'Thất bại', ThoiDiemThanhToan = NULL, PhuongThucThanhToan = NULL, ThamChieuNguon = NULL WHERE MaHoaDon = 9600000002;
DELETE #B; DELETE #O;
INSERT #B EXEC dbo.usp_KB06_Base @TuNgay = '2030-11-01', @DenNgay = '2030-12-01', @MaCN = 'TKB6', @MucGom = 'M';
INSERT #O EXEC dbo.usp_KB06_Opt  @TuNgay = '2030-11-01', @DenNgay = '2030-12-01', @MaCN = 'TKB6', @MucGom = 'M', @HomNay = '2031-01-01';
INSERT @KQB SELECT N'B3 đổi HB sang Thất bại, CHƯA làm mới: Opt lệch Base (bảng còn số cũ) - cho thấy phải gọi làm mới', N'1',
       CASE WHEN (SELECT DoanhThu FROM #O) > (SELECT DoanhThu FROM #B) THEN N'1' ELSE N'0' END;
DELETE #R;
INSERT #R EXEC dbo.usp_KB06_CapNhatTongHop @TuNgay = '2030-11-30', @DenNgay = '2030-12-01', @HomNay = '2031-01-01';
INSERT @KQB SELECT N'B3 làm mới ngày 30/11: xóa 1 dòng, chèn 0', N'1|0', CAST(SoDongXoa AS NVARCHAR(10)) + N'|' + CAST(SoDongChen AS NVARCHAR(10)) FROM #R;
DELETE #O;
INSERT #O EXEC dbo.usp_KB06_Opt @TuNgay = '2030-11-01', @DenNgay = '2030-12-01', @MaCN = 'TKB6', @MucGom = 'M', @HomNay = '2031-01-01';
INSERT @KQB SELECT N'B3 sau làm mới: Opt = Base (1.049.998 + 4 = 1.050.002, 2 hóa đơn)', N'1050002|2',
       CAST((SELECT DoanhThu FROM #O) AS NVARCHAR(20)) + N'|' + CAST((SELECT SoHoaDon FROM #O) AS NVARCHAR(10));
INSERT @KQB SELECT N'B3 sau làm mới: EXCEPT hai chiều 0 dòng', N'0',
       CAST((SELECT COUNT(*) FROM (SELECT * FROM #B EXCEPT SELECT * FROM #O) a) + (SELECT COUNT(*) FROM (SELECT * FROM #O EXCEPT SELECT * FROM #B) b) AS NVARCHAR(20));

-- B4. Lỗi tham số
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB06_Opt @TuNgay = '2030-11-01', @DenNgay = '2030-11-01'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT @KQB VALUES (N'B4 Opt: @TuNgay >= @DenNgay bị từ chối (50064)', N'50064', CAST(@Err AS NVARCHAR(10)));
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB06_Opt @TuNgay = '2030-11-01', @DenNgay = '2030-12-01', @MucGom = 'X'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT @KQB VALUES (N'B4 Opt: @MucGom sai bị từ chối (50065)', N'50065', CAST(@Err AS NVARCHAR(10)));
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB06_CapNhatTongHop @TuNgay = '2030-11-02', @DenNgay = '2030-11-01'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT @KQB VALUES (N'B4 CapNhatTongHop: khoảng sai bị từ chối (50064)', N'50064', CAST(@Err AS NVARCHAR(10)));
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB06_BanChay_Opt @TuNgay = '2030-11-01', @DenNgay = '2030-12-01', @Top = 0; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT @KQB VALUES (N'B4 BanChay_Opt: @Top = 0 bị từ chối (50063)', N'50063', CAST(@Err AS NVARCHAR(10)));

ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    INSERT #KQ VALUES (N'Phần B: LỖI ' + ERROR_MESSAGE() + N' (dòng ' + CAST(ERROR_LINE() AS NVARCHAR(10)) + N')', N'OK', N'LỖI');
END CATCH

INSERT #KQ SELECT Ca, KyVong, ThucTe FROM @KQB;
INSERT #KQ SELECT N'B5 sau ROLLBACK: không còn dữ liệu TKB6', N'0|0|0',
       CAST((SELECT COUNT(*) FROM dbo.HOADON WHERE MaCN = 'TKB6') AS NVARCHAR(10)) + N'|' +
       CAST((SELECT COUNT(*) FROM dbo.CHINHANH WHERE MaCN = 'TKB6') AS NVARCHAR(10)) + N'|' +
       CAST((SELECT COUNT(*) FROM dbo.TH_DOANHTHU_NGAY WHERE MaCN = 'TKB6') AS NVARCHAR(10));

------------------------------------------------------------------------------
-- Kết quả
------------------------------------------------------------------------------
SELECT CASE WHEN KyVong = ThucTe THEN 'PASS' ELSE 'FAIL' END AS KetQua, Ca, KyVong, ThucTe
FROM #KQ ORDER BY CASE WHEN KyVong = ThucTe THEN 1 ELSE 0 END, Ca;
DECLARE @Fail INT = (SELECT COUNT(*) FROM #KQ WHERE KyVong <> ThucTe OR ThucTe IS NULL OR KyVong IS NULL);
DECLARE @Tong INT = (SELECT COUNT(*) FROM #KQ);
DECLARE @SoCaDuKien INT = 32;   -- cập nhật khi thêm/bớt ca
IF @Tong <> @SoCaDuKien SET @Fail += 1;
PRINT CONCAT(N'TỔNG KẾT: ', @Tong - @Fail, N'/', @Tong, N' ca PASS, ', @Fail, N' ca FAIL.');

------------------------------------------------------------------------------
-- C. P3.18: STATISTICS IO/TIME (chỉ in, không PASS/FAIL). Tháng 11/2026, toàn công ty và một chi nhánh.
------------------------------------------------------------------------------
DECLARE @CN1 VARCHAR(20) = (SELECT MIN(MaCN) FROM dbo.CHINHANH);
SET STATISTICS IO ON; SET STATISTICS TIME ON;
PRINT N'--- C1 Base toàn công ty tháng 11/2026';
EXEC dbo.usp_KB06_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';
PRINT N'--- C2 Opt (bảng tổng hợp) toàn công ty tháng 11/2026';
EXEC dbo.usp_KB06_Opt  @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';
PRINT N'--- C3 Opt (chỉ partition + index) toàn công ty tháng 11/2026';
EXEC dbo.usp_KB06_Opt  @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M', @DungBangTongHop = 0;
PRINT N'--- C4 Base một chi nhánh tháng 11/2026';
EXEC dbo.usp_KB06_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = @CN1, @MucGom = 'M';
PRINT N'--- C5 Opt (bảng tổng hợp) một chi nhánh tháng 11/2026';
EXEC dbo.usp_KB06_Opt  @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = @CN1, @MucGom = 'M';
PRINT N'--- C6 Opt (chỉ partition + index) một chi nhánh tháng 11/2026';
EXEC dbo.usp_KB06_Opt  @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = @CN1, @MucGom = 'M', @DungBangTongHop = 0;
PRINT N'--- C7 Bán chạy Base một chi nhánh tháng 11/2026';
EXEC dbo.usp_KB06_BanChay_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = @CN1, @Top = 10;
PRINT N'--- C8 Bán chạy Opt một chi nhánh tháng 11/2026';
EXEC dbo.usp_KB06_BanChay_Opt  @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = @CN1, @Top = 10;
SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
GO
DROP TABLE IF EXISTS #KQ, #R, #B, #O, #BB, #BO, #Ky, #PhamVi;
GO
