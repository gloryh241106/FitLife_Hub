/* P4.04: dữ liệu thử nhỏ cho màn hình hội viên, KB08, KB10 của ứng dụng chạy với SQL Server thật.
   CHỈ chạy trên CSDL thử (đã chạy DDL 01 đến 06, KB10_01_proc.sql, KB08_01_proc.sql). Không phải dữ liệu 1,3 triệu dòng, không dùng để đo hiệu năng.
   Mã dùng vùng riêng: MaHoiVien 990001 trở lên, MaHoaDon 9300xxxxx, MaCN 'CN01', MaNhanVien 'NV_APP', MaSP 'SP_APP'.
   Chạy lại được: xóa dữ liệu thử cũ rồi dựng lại. */
SET NOCOUNT ON;
DELETE FROM dbo.CHITIET_HOADON WHERE MaHoaDon BETWEEN 930000000 AND 939999999;
DELETE FROM dbo.HOADON         WHERE MaHoaDon BETWEEN 930000000 AND 939999999;
DELETE FROM dbo.HOIVIEN        WHERE MaHoiVien >= 990001;
DELETE FROM dbo.SANPHAM        WHERE MaSP = 'SP_APP';
DELETE FROM dbo.NHANVIEN       WHERE MaNhanVien = 'NV_APP';
DELETE FROM dbo.CHINHANH       WHERE MaCN = 'CN01';

INSERT INTO dbo.CHINHANH (MaCN, TenCN, DiaChi, SDT, GioMoCua, GioDongCua, SucChuaToiDa) VALUES ('CN01', N'Chi nhánh thử', N'Địa chỉ thử', '0200000001', '06:00', '22:00', 100);
INSERT INTO dbo.NHANVIEN (MaNhanVien, HoTen, SDT, ChucVu, LuongCoBan) VALUES ('NV_APP', N'Nhân viên thử', '0900000001', N'Bán hàng', 0);
INSERT INTO dbo.SANPHAM (MaSP, TenSP, Loai, GiaTien) VALUES ('SP_APP', N'Sản phẩm thử', N'Thử', 1000);

-- 990001, 990002 cùng trạng thái ban đầu: một hóa đơn 9.800.000 đồng ngày 01/06/2026 (98 điểm, Silver; Gold từ 10.000.000).
-- Điểm, chi tiêu, mốc để mặc định; cuối script gọi usp_KB10_KhoiTao để tính từ hóa đơn (tránh giá trị lưu lệch hóa đơn).
INSERT INTO dbo.HOIVIEN (MaHoiVien, HoTen, GioiTinh, NgayDangKy, SDT) VALUES
 (990001, N'Hội viên thử Base', N'Nữ',  '2026-01-01', '0900990001'),
 (990002, N'Hội viên thử Opt',  N'Nam', '2026-01-01', '0900990002'),
 (990003, N'Hội viên thử KB08', N'Nữ',  '2026-01-01', '0900990003');
INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon) VALUES
 (930010001, '2026-06-01', 'NV_APP', 990001, 'CN01', N'VNPay', '2026-06-01 10:00:00', N'Thành công', 'APP-LS-1'),
 (930010002, '2026-06-01', 'NV_APP', 990002, 'CN01', N'VNPay', '2026-06-01 10:00:00', N'Thành công', 'APP-LS-2');
-- Hai hóa đơn chưa thanh toán 450.000 đồng: 930040001 thanh toán bằng Base, 930040002 bằng Opt
INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, KetQuaThanhToan) VALUES
 (930040001, '2026-12-01', 'NV_APP', 990001, 'CN01', N'Chưa thanh toán'),
 (930040002, '2026-12-01', 'NV_APP', 990002, 'CN01', N'Chưa thanh toán');
-- Ba hóa đơn thành công trong tháng 11/2026 tại CN01 cho báo cáo KB08: 100.000 + 200.000 + 300.000 đồng
INSERT INTO dbo.HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, PhuongThucThanhToan, ThoiDiemThanhToan, KetQuaThanhToan, ThamChieuNguon) VALUES
 (930080001, '2026-11-05', 'NV_APP', 990003, 'CN01', N'VNPay',    '2026-11-05 09:00:00', N'Thành công', 'APP-K8-1'),
 (930080002, '2026-11-12', 'NV_APP', 990003, 'CN01', N'Tiền mặt', '2026-11-12 09:00:00', N'Thành công', 'APP-K8-2'),
 (930080003, '2026-11-20', 'NV_APP', 990003, 'CN01', N'VNPay',    '2026-11-20 09:00:00', N'Thành công', 'APP-K8-3');
INSERT INTO dbo.CHITIET_HOADON (MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia) VALUES
 (930010001, 930010001, NULL, 'SP_APP', 1, 9800000, 0), (930010002, 930010002, NULL, 'SP_APP', 1, 9800000, 0),
 (930040001, 930040001, NULL, 'SP_APP', 1, 450000, 0),  (930040002, 930040002, NULL, 'SP_APP', 1, 450000, 0),
 (930080001, 930080001, NULL, 'SP_APP', 1, 100000, 0),  (930080002, 930080002, NULL, 'SP_APP', 1, 200000, 0), (930080003, 930080003, NULL, 'SP_APP', 1, 300000, 0);

EXEC dbo.usp_KB10_KhoiTao '2026-11-30';
SELECT MaHoiVien, DiemLoyalty, TongChiTieu12Thang, MocCapNhatLoyalty FROM dbo.HOIVIEN WHERE MaHoiVien >= 990001 ORDER BY MaHoiVien;
