USE CSDLNC_FITLIFE_HUB;
GO
/* P2.09 - Kiểm tay usp_KB05_Base, usp_KB06_Base, usp_KB06_BanChay_Base, usp_KB07_*, fn_NoiCongTacTaiThoiDiem. Người làm: Hoang.
   Chạy SAU DDL (sql/ddl/00_chay_tat_ca.sql) và 3 file proc Base. Toàn bộ trong BEGIN TRAN ... ROLLBACK, dữ liệu mẫu năm 2030 (mã 'T'/9xxx), in PASS/FAIL và tổng kết.
   GIẢ ĐỊNH: cột/ràng buộc của các bảng khác đúng GĐ1 mục 4.3; nếu DDL thật khác thì sửa các câu INSERT.
   Dữ liệu: TCN1 (sức chứa 10) và TCN2 (20), mở 05:00-22:00.
     KB05 (05/11/2030, TCN1): A 16:30-17:30, B 17:15-17:45, C 17:50-19:10, D Đang mở vào 17:20 -> 17h: 4.200 s = 11,67% (thiếu giờ ra 1);
       18h: 10,00% (C); 19h: 1,67% (C); 16h: 5,00% (A). TCN2: 8h 5,00%; lượt 21:30 31/10 - 06:30 01/11 chỉ tính 5h (5,00%), 6h (2,50%) của 01/11.
     KB06 (TCN1): H1 lập 31/10 trả 01/11 1.000.000; H2 Thất bại; H3 giảm 10%: 900.000 + 149.998 (166.665 - ROUND(16.666,5)); H4 400.000
       -> tháng 11 = 2.449.998 (3 hóa đơn); TCN2 H5 500.000.
     KB07: TPT1 chuyển TCN1 -> TCN2 lúc 15/11/2030 09:00 (qua usp_KB07_DieuChuyen); TPT2 ở TCN1; TPT3 chưa có khoảng công tác. */
SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;

CREATE TABLE #KQ (Ca NVARCHAR(120), KyVong NVARCHAR(60), ThucTe NVARCHAR(60));

BEGIN TRY
BEGIN TRAN;

------------------------------------------------------------------------------
-- 1. Dữ liệu mẫu
------------------------------------------------------------------------------
INSERT INTO dbo.CHINHANH (MaCN, TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChuaToiDa) VALUES
 ('TCN1', N'Chi nhánh thử 1', N'1 Đường thử', '0900000001', '05:00', '22:00', 10),
 ('TCN2', N'Chi nhánh thử 2', N'2 Đường thử', '0900000002', '05:00', '22:00', 20);

INSERT INTO dbo.NHANVIEN (MaNhanVien, HoTen, SDT, ChucVu, LuongCoBan) VALUES
 ('TBH1', N'Bán hàng thử', '0910000000', N'Bán hàng', 8000000),
 ('TPT1', N'PT thử 1 (chuyển CN)', '0910000001', N'PT', 10000000),
 ('TPT2', N'PT thử 2', '0910000002', N'PT', 10000000),
 ('TPT3', N'PT thử 3 (chưa có công tác)', '0910000003', N'PT', 10000000);

INSERT INTO dbo.LICHSU_CONGTAC (MaNhanVien, ThoiDiemBatDau, ThoiDiemKetThuc, MaCN) VALUES
 ('TBH1', '2030-01-01', NULL, 'TCN1'),
 ('TPT1', '2030-01-01', NULL, 'TCN1'),
 ('TPT2', '2030-01-01', NULL, 'TCN1');

INSERT INTO dbo.HOIVIEN (MaHoiVien, CCCD, HoTen, GioiTinh, NgaySinh, NgayDangKy, SDT, Email, DiemLoyalty, TongChiTieu12Thang, MocCapNhatLoyalty) VALUES
 (9000000001, NULL, N'HV thử 1', NULL, NULL, '2030-01-01', '0920000001', NULL, 0, 0, '2030-01-01'),
 (9000000002, NULL, N'HV thử 2', NULL, NULL, '2030-01-01', '0920000002', NULL, 0, 0, '2030-01-01'),
 (9000000003, NULL, N'HV thử 3', NULL, NULL, '2030-01-01', '0920000003', NULL, 0, 0, '2030-01-01'),
 (9000000004, NULL, N'HV thử 4', NULL, NULL, '2030-01-01', '0920000004', NULL, 0, 0, '2030-01-01'),
 (9000000005, NULL, N'HV thử 5', NULL, NULL, '2030-01-01', '0920000005', NULL, 0, 0, '2030-01-01'),
 (9000000006, NULL, N'HV thử 6', NULL, NULL, '2030-01-01', '0920000006', NULL, 0, 0, '2030-01-01');

INSERT INTO dbo.GOIDICHVU (MaGoi, TenGoi, Loai, GiaTriThoiHan, DonViThoiHan, SoBuoi, GiaTien) VALUES
 ('TG1', N'Gói PT thử', N'PT', 3, 'THANG', 10, 1000000);
INSERT INTO dbo.SANPHAM (MaSP, TenSP, Loai, GiaTien) VALUES
 ('TSP1', N'Sản phẩm thử', N'Dinh dưỡng', 55555);

-- Hóa đơn (KB06)
INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon) VALUES
 (9000000001, '2030-10-31 23:50:00', 'TBH1', 9000000001, 'TCN1', N'Tiền mặt', '2030-11-01 00:10:00', N'Thành công', 'REF-H1'),
 (9000000002, '2030-11-03 10:00:00', 'TBH1', 9000000001, 'TCN1', NULL,         NULL,                  N'Thất bại',   NULL),
 (9000000003, '2030-11-10 10:00:00', 'TBH1', 9000000002, 'TCN1', N'VNPay',    '2030-11-10 10:05:00', N'Thành công', 'REF-H3'),
 (9000000004, '2030-11-20 10:00:00', 'TBH1', 9000000003, 'TCN1', N'Thẻ',      '2030-11-20 10:02:00', N'Thành công', 'REF-H4'),
 (9000000005, '2030-11-15 10:00:00', 'TBH1', 9000000004, 'TCN2', N'Tiền mặt', '2030-11-15 10:01:00', N'Thành công', 'REF-H5');

INSERT INTO dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia) VALUES
 (9100000001, 9000000001, 'TG1', NULL,   1, 1000000,  0),
 (9100000002, 9000000002, 'TG1', NULL,   1, 1000000,  0),
 (9100000003, 9000000003, 'TG1', NULL,   1, 1000000, 10),
 (9100000004, 9000000003, NULL,  'TSP1', 3,   55555, 10),
 (9100000005, 9000000004, NULL,  'TSP1', 2,  200000,  0),
 (9100000006, 9000000005, 'TG1', NULL,   1,  500000,  0);

-- Quyền gói PT cho các buổi (KB07)
INSERT INTO dbo.DIEUKIEN_CAPGOI (MaChiTiet, ThoiDiemBatDau, ThoiDiemHetHan, SoBuoiDuocCap) VALUES
 (9100000001, '2030-11-01', '2031-02-01', 10);
INSERT INTO dbo.SOHUU_GOI (MaSoHuuGoi, MaChiTiet) VALUES (9200000001, 9100000001);

-- Check-in (KB05)
INSERT INTO dbo.CHECKIN (MaCheckIn, MaHoiVien, MaCN, ThoiGianVao, ThoiGianRa, MaThietBi, TrangThaiLuot, MaNhanVienXuLy, ThoiDiemXuLyThuCong, MaSoHuuSpa) VALUES
 (9400000001, 9000000001, 'TCN1', '2030-11-05 16:30:00', '2030-11-05 17:30:00', 'TB-01', N'Đã đóng', NULL, NULL, NULL),
 (9400000002, 9000000002, 'TCN1', '2030-11-05 17:15:00', '2030-11-05 17:45:00', 'TB-02', N'Đã đóng', NULL, NULL, NULL),
 (9400000003, 9000000003, 'TCN1', '2030-11-05 17:50:00', '2030-11-05 19:10:00', 'TB-03', N'Đã đóng', NULL, NULL, NULL),
 (9400000004, 9000000004, 'TCN1', '2030-11-05 17:20:00', NULL,                  'TB-04', N'Đang mở', NULL, NULL, NULL),
 (9400000005, 9000000005, 'TCN2', '2030-11-05 08:00:00', '2030-11-05 09:00:00', 'TB-05', N'Đã đóng', NULL, NULL, NULL),
 (9400000006, 9000000006, 'TCN2', '2030-10-31 21:30:00', '2030-11-01 06:30:00', 'TB-06', N'Đã đóng', NULL, NULL, NULL);

-- Lịch hẹn PT (KB07)
INSERT INTO dbo.LICHHEN (MaLichHen, MaPT, MaCN, MaSoHuuGoi, ThoiGianBatDau, ThoiGianKetThuc, TrangThai, MocXacNhanKQ) VALUES
 (9300000001, 'TPT1', 'TCN1', 9200000001, '2030-11-14 10:00:00', '2030-11-14 11:00:00', N'Đã hoàn thành', '2030-11-14 11:00:00'),
 (9300000002, 'TPT1', 'TCN1', 9200000001, '2030-11-15 08:59:00', '2030-11-15 09:59:00', N'Đã hoàn thành', '2030-11-15 09:59:00'), -- trước mốc chuyển
 (9300000003, 'TPT1', 'TCN2', 9200000001, '2030-11-15 09:00:00', '2030-11-15 10:00:00', N'Đã hoàn thành', '2030-11-15 10:00:00'), -- đúng mốc chuyển
 (9300000004, 'TPT1', 'TCN1', 9200000001, '2030-11-20 10:00:00', '2030-11-20 11:00:00', N'Đã hoàn thành', '2030-11-20 11:00:00'), -- dạy ở TCN1, công tác TCN2
 (9300000005, 'TPT1', 'TCN2', 9200000001, '2030-11-21 10:00:00', '2030-11-21 11:00:00', N'Hủy',            NULL),
 (9300000006, 'TPT1', 'TCN2', 9200000001, '2030-11-22 10:00:00', '2030-11-22 11:00:00', N'Đã đặt',        NULL),
 (9300000007, 'TPT2', 'TCN1', 9200000001, '2030-11-01 00:00:00', '2030-11-01 01:00:00', N'Đã hoàn thành', '2030-11-01 01:00:00'), -- đúng @Tu: có tính
 (9300000008, 'TPT2', 'TCN1', 9200000001, '2030-11-30 23:00:00', '2030-11-30 23:59:00', N'Đã hoàn thành', '2030-11-30 23:59:00'),
 (9300000009, 'TPT2', 'TCN1', 9200000001, '2030-12-01 00:00:00', '2030-12-01 01:00:00', N'Đã hoàn thành', '2030-12-01 01:00:00'), -- đúng @Den: không tính
 (9300000010, 'TPT3', 'TCN1', 9200000001, '2030-11-10 10:00:00', '2030-11-10 11:00:00', N'Đã hoàn thành', '2030-11-10 11:00:00'); -- thiếu căn cứ

------------------------------------------------------------------------------
-- 2. KB07: điều chuyển TPT1 tại 15/11/2030 09:00 bằng usp_KB07_DieuChuyen
------------------------------------------------------------------------------
EXEC dbo.usp_KB07_DieuChuyen @MaNhanVien = 'TPT1', @ThoiDiem = '2030-11-15 09:00:00', @MaCNMoi = 'TCN2';

INSERT #KQ SELECT N'DieuChuyen: khoảng cũ đóng đúng mốc', '2030-11-15 09:00:00',
       CONVERT(VARCHAR(19), ThoiDiemKetThuc, 120) FROM dbo.LICHSU_CONGTAC WHERE MaNhanVien='TPT1' AND ThoiDiemBatDau='2030-01-01';
INSERT #KQ SELECT N'DieuChuyen: khoảng mới mở tại TCN2, kết thúc NULL', 'TCN2|NULL',
       MaCN + '|' + ISNULL(CONVERT(VARCHAR(19), ThoiDiemKetThuc, 120), 'NULL')
       FROM dbo.LICHSU_CONGTAC WHERE MaNhanVien='TPT1' AND ThoiDiemBatDau='2030-11-15 09:00:00';

DECLARE @Err INT;
-- không hồi tố (cùng mốc bắt đầu khoảng đang mở)
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB07_DieuChuyen 'TPT1', '2030-11-15 09:00:00', 'TCN1'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'DieuChuyen: hồi tố bị từ chối (50032)', '50032', CAST(@Err AS VARCHAR(10)));
-- trùng chi nhánh hiện tại
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB07_DieuChuyen 'TPT1', '2030-11-25 09:00:00', 'TCN2'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'DieuChuyen: trùng chi nhánh bị từ chối (50033)', '50033', CAST(@Err AS VARCHAR(10)));
-- không có khoảng đang mở
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB07_DieuChuyen 'TPT3', '2030-11-25 09:00:00', 'TCN1'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'DieuChuyen: không có khoảng mở bị từ chối (50031)', '50031', CAST(@Err AS VARCHAR(10)));
-- chi nhánh mới không tồn tại
SET @Err = 0; BEGIN TRY EXEC dbo.usp_KB07_DieuChuyen 'TPT2', '2030-11-25 09:00:00', 'TCN9'; END TRY BEGIN CATCH SET @Err = ERROR_NUMBER(); END CATCH
INSERT #KQ VALUES (N'DieuChuyen: chi nhánh không tồn tại (50034)', '50034', CAST(@Err AS VARCHAR(10)));
INSERT #KQ SELECT N'DieuChuyen: các ca lỗi không ghi thêm dòng nào', '2|1|0',
       CAST((SELECT COUNT(*) FROM dbo.LICHSU_CONGTAC WHERE MaNhanVien='TPT1') AS VARCHAR(5)) + '|' +
       CAST((SELECT COUNT(*) FROM dbo.LICHSU_CONGTAC WHERE MaNhanVien='TPT2') AS VARCHAR(5)) + '|' +
       CAST((SELECT COUNT(*) FROM dbo.LICHSU_CONGTAC WHERE MaNhanVien='TPT3') AS VARCHAR(5));

-- fn_NoiCongTacTaiThoiDiem
INSERT #KQ SELECT N'fn: TPT1 lúc 15/11 08:59 -> TCN1', 'TCN1', (SELECT MaCN FROM dbo.fn_NoiCongTacTaiThoiDiem('TPT1', '2030-11-15 08:59:00'));
INSERT #KQ SELECT N'fn: TPT1 đúng mốc 15/11 09:00 -> TCN2 (khoảng mới)', 'TCN2', (SELECT MaCN FROM dbo.fn_NoiCongTacTaiThoiDiem('TPT1', '2030-11-15 09:00:00'));
INSERT #KQ SELECT N'fn: TPT3 không có dòng (thiếu căn cứ)', '0', CAST((SELECT COUNT(*) FROM dbo.fn_NoiCongTacTaiThoiDiem('TPT3', '2030-11-10 10:00:00')) AS VARCHAR(5));

------------------------------------------------------------------------------
-- 3. KB07: usp_KB07_Base và cách tính sai
------------------------------------------------------------------------------
CREATE TABLE #K7a (MaPT VARCHAR(20), HoTen NVARCHAR(100), MaCNCongTac VARCHAR(20), TenCN NVARCHAR(150),
                   SoBuoi INT, SoBuoiDayNoiKhac INT, TienHoaHong DECIMAL(19,0));
CREATE TABLE #K7b (MaLichHen BIGINT, MaPT VARCHAR(20), MaCNDay VARCHAR(20), ThoiGianBatDau DATETIME2(0), SoKhoangKhop INT);
CREATE TABLE #K7s (MaPT VARCHAR(20), HoTen NVARCHAR(100), MaCNHienTai VARCHAR(20), SoBuoi INT, TienHoaHong DECIMAL(19,0));

INSERT #K7a EXEC dbo.usp_KB07_Base @TuThoiDiem='2030-11-01', @DenThoiDiem='2030-12-01', @KetQua=1;
INSERT #K7b EXEC dbo.usp_KB07_Base @TuThoiDiem='2030-11-01', @DenThoiDiem='2030-12-01', @KetQua=2;
INSERT #K7s EXEC dbo.usp_KB07_SaiChiNhanhHienTai @TuThoiDiem='2030-11-01', @DenThoiDiem='2030-12-01';

INSERT #KQ SELECT N'KB07 TPT1/TCN1: 2 buổi (trước và sát trước mốc), 200.000', '2|0|200000',
  CAST(SoBuoi AS VARCHAR(5))+'|'+CAST(SoBuoiDayNoiKhac AS VARCHAR(5))+'|'+CAST(TienHoaHong AS VARCHAR(20)) FROM #K7a WHERE MaPT='TPT1' AND MaCNCongTac='TCN1';
INSERT #KQ SELECT N'KB07 TPT1/TCN2: 2 buổi (đúng mốc + 1 buổi dạy ở TCN1), 200.000', '2|1|200000',
  CAST(SoBuoi AS VARCHAR(5))+'|'+CAST(SoBuoiDayNoiKhac AS VARCHAR(5))+'|'+CAST(TienHoaHong AS VARCHAR(20)) FROM #K7a WHERE MaPT='TPT1' AND MaCNCongTac='TCN2';
INSERT #KQ SELECT N'KB07 TPT2/TCN1: 2 buổi (mốc @Tu tính, mốc @Den không)', '2',
  CAST(SoBuoi AS VARCHAR(5)) FROM #K7a WHERE MaPT='TPT2' AND MaCNCongTac='TCN1';
INSERT #KQ SELECT N'KB07 result set 1 có đúng 3 dòng (TPT3 không bị gán chi nhánh)', '3', CAST(COUNT(*) AS VARCHAR(5)) FROM #K7a WHERE MaPT LIKE 'TPT%';
INSERT #KQ SELECT N'KB07 result set 2: 1 buổi thiếu căn cứ của TPT3, 0 khoảng khớp', '1|TPT3|0',
  CAST(COUNT(*) AS VARCHAR(5)) + '|' + MIN(MaPT) + '|' + CAST(MIN(SoKhoangKhop) AS VARCHAR(5)) FROM #K7b WHERE MaPT LIKE 'TPT%';
INSERT #KQ SELECT N'KB07 tổng buổi theo CN công tác + thiếu căn cứ = tổng buổi hoàn thành trong kỳ', '7',
  CAST((SELECT SUM(SoBuoi) FROM #K7a WHERE MaPT LIKE 'TPT%') + (SELECT COUNT(*) FROM #K7b WHERE MaPT LIKE 'TPT%') AS VARCHAR(5));
INSERT #KQ SELECT N'KB07 tổng đó khớp COUNT trực tiếp LICHHEN', '7',
  CAST(COUNT(*) AS VARCHAR(5)) FROM dbo.LICHHEN WHERE MaPT LIKE 'TPT%' AND TrangThai=N'Đã hoàn thành' AND ThoiGianBatDau>='2030-11-01' AND ThoiGianBatDau<'2030-12-01';
INSERT #KQ SELECT N'KB07 đối chứng SAI: TPT1 bị gán cả 4 buổi cho TCN2', '4|TCN2',
  CAST(SoBuoi AS VARCHAR(5)) + '|' + MaCNHienTai FROM #K7s WHERE MaPT='TPT1';
INSERT #KQ SELECT N'KB07 đối chứng SAI khác cách đúng ở TPT1/TCN1 (đúng 2, sai 0)', '2|0',
  CAST(ISNULL((SELECT SoBuoi FROM #K7a WHERE MaPT='TPT1' AND MaCNCongTac='TCN1'),0) AS VARCHAR(5)) + '|' +
  CAST(ISNULL((SELECT SoBuoi FROM #K7s WHERE MaPT='TPT1' AND MaCNHienTai='TCN1'),0) AS VARCHAR(5));
CREATE TABLE #K7c (MaPT VARCHAR(20), HoTen NVARCHAR(100), MaCNCongTac VARCHAR(20), TenCN NVARCHAR(150),
                   SoBuoi INT, SoBuoiDayNoiKhac INT, TienHoaHong DECIMAL(19,0));
INSERT #K7c EXEC dbo.usp_KB07_Base @TuThoiDiem='2030-11-01', @DenThoiDiem='2030-12-01', @MaPT='TPT2', @DonGiaBuoi=150000, @KetQua=1;
INSERT #KQ SELECT N'KB07 lọc @MaPT=TPT2, đơn giá 150.000: 1 dòng, 2 buổi, 300.000', '1|TPT2|300000',
  CAST(COUNT(*) AS VARCHAR(5)) + '|' + MIN(MaPT) + '|' + CAST(SUM(TienHoaHong) AS VARCHAR(20)) FROM #K7c;

------------------------------------------------------------------------------
-- 4. KB05
------------------------------------------------------------------------------
CREATE TABLE #K5 (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT,
                  SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
CREATE TABLE #K5b (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT,
                   SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
INSERT #K5  EXEC dbo.usp_KB05_Base @TuNgay='2030-11-01', @DenNgay='2030-12-01', @MaCN='TCN1';
INSERT #K5b EXEC dbo.usp_KB05_Base @TuNgay='2030-11-01', @DenNgay='2030-12-01', @MaCN='TCN2';

INSERT #KQ SELECT N'KB05 TCN1: lưới 30 ngày x 17 khung (05-21h) = 510 dòng', '510', CAST(COUNT(*) AS VARCHAR(8)) FROM #K5;
INSERT #KQ SELECT N'KB05 TCN1 17-18h: 4.200 s, 11,67%, 1 lượt thiếu giờ ra', '4200|11.67|1',
  CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10))+'|'+CAST(SoLuotThieuGioRa AS VARCHAR(5)) FROM #K5 WHERE Ngay='2030-11-05' AND Gio=17;
INSERT #KQ SELECT N'KB05 TCN1 16-17h: 1.800 s, 5,00% (lượt bắt đầu trước khung)', '1800|5.00',
  CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10)) FROM #K5 WHERE Ngay='2030-11-05' AND Gio=16;
INSERT #KQ SELECT N'KB05 TCN1 18-19h: 3.600 s, 10,00% (lượt vắt qua khung)', '3600|10.00|0',
  CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10))+'|'+CAST(SoLuotThieuGioRa AS VARCHAR(5)) FROM #K5 WHERE Ngay='2030-11-05' AND Gio=18;
INSERT #KQ SELECT N'KB05 TCN1 19-20h: 600 s, 1,67%', '600|1.67',
  CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10)) FROM #K5 WHERE Ngay='2030-11-05' AND Gio=19;
INSERT #KQ SELECT N'KB05 TCN1 khung không ai (06/11 17h) vẫn hiện, tỷ lệ 0', '0|0.00|0',
  CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10))+'|'+CAST(SoLuotThieuGioRa AS VARCHAR(5)) FROM #K5 WHERE Ngay='2030-11-06' AND Gio=17;
INSERT #KQ SELECT N'KB05 TCN1 không có khung ngoài giờ mở cửa (04h, 22h)', '0', CAST(COUNT(*) AS VARCHAR(5)) FROM #K5 WHERE Gio IN (4, 22);
INSERT #KQ SELECT N'KB05 TCN2 8-9h: 3.600 s, 5,00% (sức chứa 20)', '3600|5.00',
  CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10)) FROM #K5b WHERE Ngay='2030-11-05' AND Gio=8;
INSERT #KQ SELECT N'KB05 TCN2 01/11 05h và 06h: lượt vào từ 31/10 chỉ tính phần giao kỳ', '3600|5.00;1800|2.50',
  (SELECT CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10)) FROM #K5b WHERE Ngay='2030-11-01' AND Gio=5) + ';' +
  (SELECT CAST(TongGiayCoMat AS VARCHAR(10))+'|'+CAST(TyLeLapDay AS VARCHAR(10)) FROM #K5b WHERE Ngay='2030-11-01' AND Gio=6);
INSERT #KQ SELECT N'KB05 kỳ bắt đầu 01/11: không có dòng ngày 31/10', '0', CAST(COUNT(*) AS VARCHAR(5)) FROM #K5b WHERE Ngay < '2030-11-01';
-- @MaCN NULL cho cùng kết quả ở TCN1 17h
CREATE TABLE #K5n (MaCN VARCHAR(20), TenCN NVARCHAR(150), Ngay DATE, Gio TINYINT, TongGiayCoMat INT,
                   SucChuaToiDa INT, TyLeLapDay DECIMAL(6,2), SoLuotThieuGioRa INT);
INSERT #K5n EXEC dbo.usp_KB05_Base @TuNgay='2030-11-05', @DenNgay='2030-11-06', @MaCN=NULL;
INSERT #KQ SELECT N'KB05 @MaCN NULL: TCN1 17h vẫn 11,67%', '11.67',
  CAST(TyLeLapDay AS VARCHAR(10)) FROM #K5n WHERE MaCN='TCN1' AND Gio=17;

------------------------------------------------------------------------------
-- 5. KB06
------------------------------------------------------------------------------
CREATE TABLE #K6 (Ky DATE, MaCN VARCHAR(20), TenCN NVARCHAR(150), DoanhThu DECIMAL(19,0), SoHoaDon INT);
CREATE TABLE #K6a (Ky DATE, MaCN VARCHAR(20), TenCN NVARCHAR(150), DoanhThu DECIMAL(19,0), SoHoaDon INT);
CREATE TABLE #K6d (Ky DATE, MaCN VARCHAR(20), TenCN NVARCHAR(150), DoanhThu DECIMAL(19,0), SoHoaDon INT);
CREATE TABLE #K6o (Ky DATE, MaCN VARCHAR(20), TenCN NVARCHAR(150), DoanhThu DECIMAL(19,0), SoHoaDon INT);
INSERT #K6  EXEC dbo.usp_KB06_Base @TuNgay='2030-11-01', @DenNgay='2030-12-01', @MaCN=NULL,   @MucGom='M';
INSERT #K6a EXEC dbo.usp_KB06_Base @TuNgay='2030-11-01', @DenNgay='2030-12-01', @MaCN='TCN1', @MucGom='M';
INSERT #K6d EXEC dbo.usp_KB06_Base @TuNgay='2030-11-01', @DenNgay='2030-12-01', @MaCN='TCN1', @MucGom='D';
INSERT #K6o EXEC dbo.usp_KB06_Base @TuNgay='2030-10-01', @DenNgay='2030-11-01', @MaCN=NULL,   @MucGom='M';

INSERT #KQ SELECT N'KB06 TCN1 tháng 11: 2.449.998 (3 hóa đơn; H1 lập 31/10 vào tháng trả; Thất bại không tính; giảm 10% đúng)', '2449998|3',
  CAST(DoanhThu AS VARCHAR(20))+'|'+CAST(SoHoaDon AS VARCHAR(5)) FROM #K6 WHERE MaCN='TCN1';
INSERT #KQ SELECT N'KB06 TCN2 tháng 11: 500.000 (1 hóa đơn)', '500000|1',
  CAST(DoanhThu AS VARCHAR(20))+'|'+CAST(SoHoaDon AS VARCHAR(5)) FROM #K6 WHERE MaCN='TCN2';
INSERT #KQ SELECT N'KB06 dòng Toàn công ty = tổng các chi nhánh = 2.949.998 (4 hóa đơn)', N'Toàn công ty|2949998|4',
  TenCN+'|'+CAST(DoanhThu AS VARCHAR(20))+'|'+CAST(SoHoaDon AS VARCHAR(5)) FROM #K6 WHERE MaCN IS NULL;
INSERT #KQ SELECT N'KB06 tổng công ty bằng tổng các chi nhánh', '0',
  CAST((SELECT DoanhThu FROM #K6 WHERE MaCN IS NULL) - (SELECT SUM(DoanhThu) FROM #K6 WHERE MaCN IS NOT NULL) AS VARCHAR(20));
INSERT #KQ SELECT N'KB06 @MaCN=TCN1: một dòng, không có dòng tổng', '1', CAST(COUNT(*) AS VARCHAR(5)) FROM #K6a;
INSERT #KQ SELECT N'KB06 gom ngày: 01/11 TCN1 = 1.000.000 (H1)', '1000000|1',
  CAST(DoanhThu AS VARCHAR(20))+'|'+CAST(SoHoaDon AS VARCHAR(5)) FROM #K6d WHERE Ky='2030-11-01';
INSERT #KQ SELECT N'KB06 gom ngày: 3 ngày có doanh thu (01/11, 10/11, 20/11)', '3', CAST(COUNT(*) AS VARCHAR(5)) FROM #K6d;
INSERT #KQ SELECT N'KB06 tháng 10/2030: không có doanh thu (H1 trả sang tháng 11)', '0', CAST(COUNT(*) AS VARCHAR(5)) FROM #K6o;

CREATE TABLE #K6b (Loai NVARCHAR(20), Ma VARCHAR(20), Ten NVARCHAR(150), SoLuong INT, DoanhThu DECIMAL(19,0));
CREATE TABLE #K6c (Loai NVARCHAR(20), Ma VARCHAR(20), Ten NVARCHAR(150), SoLuong INT, DoanhThu DECIMAL(19,0));
INSERT #K6b EXEC dbo.usp_KB06_BanChay_Base @TuNgay='2030-11-01', @DenNgay='2030-12-01', @MaCN=NULL, @Top=10;
INSERT #K6c EXEC dbo.usp_KB06_BanChay_Base @TuNgay='2030-11-01', @DenNgay='2030-12-01', @MaCN='TCN1', @Top=1;
INSERT #KQ SELECT N'KB06 bán chạy toàn hệ thống: Gói TG1 3 lượt 2.400.000', N'Gói|TG1|3|2400000',
  Loai+'|'+Ma+'|'+CAST(SoLuong AS VARCHAR(5))+'|'+CAST(DoanhThu AS VARCHAR(20)) FROM #K6b WHERE Ma='TG1';
INSERT #KQ SELECT N'KB06 bán chạy: SP TSP1 5 cái 549.998', N'Sản phẩm|TSP1|5|549998',
  Loai+'|'+Ma+'|'+CAST(SoLuong AS VARCHAR(5))+'|'+CAST(DoanhThu AS VARCHAR(20)) FROM #K6b WHERE Ma='TSP1';
INSERT #KQ SELECT N'KB06 bán chạy TCN1 Top 1: gói TG1 2 lượt 1.900.000 (không có hóa đơn H2 thất bại)', N'1|TG1|2|1900000',
  CAST((SELECT COUNT(*) FROM #K6c) AS VARCHAR(5))+'|'+Ma+'|'+CAST(SoLuong AS VARCHAR(5))+'|'+CAST(DoanhThu AS VARCHAR(20)) FROM #K6c;

------------------------------------------------------------------------------
-- 6. Kết quả
------------------------------------------------------------------------------
SELECT CASE WHEN KyVong = ThucTe THEN 'PASS' ELSE 'FAIL' END AS KetQua, Ca, KyVong, ThucTe FROM #KQ ORDER BY CASE WHEN KyVong = ThucTe THEN 1 ELSE 0 END, Ca;
DECLARE @Fail INT = (SELECT COUNT(*) FROM #KQ WHERE KyVong <> ThucTe OR ThucTe IS NULL OR KyVong IS NULL);
DECLARE @Tong INT = (SELECT COUNT(*) FROM #KQ);
DECLARE @SoCaDuKien INT = 42;  -- cập nhật khi thêm/bớt ca; thiếu ca (INSERT ... SELECT không ra dòng) cũng là FAIL
IF @Tong <> @SoCaDuKien SET @Fail = @Fail + 1;
PRINT CONCAT(N'TỔNG KẾT: ', @Tong - @Fail, N'/', @Tong, N' ca PASS, ', @Fail, N' ca FAIL.');

ROLLBACK TRAN;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRAN;
    PRINT CONCAT(N'LỖI khi chạy kiểm tay: [', ERROR_NUMBER(), N'] ', ERROR_MESSAGE(), N' (dòng ', ERROR_LINE(), N')');
    THROW;
END CATCH
DROP TABLE IF EXISTS #KQ;
GO
