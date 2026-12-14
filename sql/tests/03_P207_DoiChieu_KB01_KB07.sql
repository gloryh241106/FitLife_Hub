-- P2.07 | Kiểm chứng fixture sau review KB01 / KB07.
-- Chạy trên DB đã nạp ảnh V2, trước mọi ca ghi; không phải procedure nghiệp vụ.
-- Chỉ đọc bảng dbo; ghi vào biến bảng cục bộ. Không tạo index/trigger, không đo hiệu năng.
USE CSDLNC_FITLIFE_HUB;
GO
SET NOCOUNT ON;

-- KB01: 10 HV có DV03 và một dịch vụ Gym/Yoga khác còn hiệu lực.
DECLARE @T datetime2(0) = '2026-12-01T07:00:00';
DECLARE @Core TABLE (MaHoiVien bigint PRIMARY KEY, MaDVKhac varchar(20) NOT NULL);
INSERT @Core VALUES (1,'DV01'),(6,'DV02'),(8,'DV01'),(9,'DV01'),
 (31,'DV02'),(32,'DV01'),(33,'DV01'),(36,'DV01'),(38,'DV01'),(40,'DV02');
DECLARE @Cases TABLE (
    Nhom varchar(24), MaHoiVien bigint, MaCN varchar(20), MaDV varchar(20),
    CoQuyenKyVong bit, CungCapKyVong bit, PRIMARY KEY(Nhom,MaHoiVien)
);
INSERT @Cases SELECT 'SAI_CHI_NHANH',MaHoiVien,'CN12','DV03',1,0 FROM @Core;
INSERT @Cases SELECT 'DUNG_GROUPX',MaHoiVien,'CN01','DV03',1,1 FROM @Core;
INSERT @Cases SELECT 'DUNG_DV_KHAC',MaHoiVien,'CN12',MaDVKhac,1,1 FROM @Core;
INSERT @Cases VALUES
 ('SAI_DICH_VU',42006,'CN01','DV01',0,1),('SAI_DICH_VU',42007,'CN01','DV01',0,1),
 ('SAI_DICH_VU',42011,'CN01','DV01',0,1),('SAI_DICH_VU',42024,'CN01','DV01',0,1),
 ('SAI_DICH_VU',42025,'CN01','DV01',0,1),('SAI_DICH_VU',42030,'CN01','DV01',0,1),
 ('SAI_DICH_VU',42033,'CN01','DV01',0,1),('SAI_DICH_VU',42034,'CN01','DV01',0,1),
 ('SAI_DICH_VU',42035,'CN01','DV01',0,1),('SAI_DICH_VU',42036,'CN01','DV01',0,1);
DECLARE @R1 TABLE (
    Nhom varchar(24), MaHoiVien bigint, MaCN varchar(20), MaDV varchar(20),
    CoQuyen bit, CoCungCap bit, HoiVienHopLe bit, CoLuotMo bit,
    CoQuyenKyVong bit, CungCapKyVong bit, Dat bit
);
-- Join đến hóa đơn nguồn để đối chiếu quyền thuộc HV theo lược đồ hiện tại.
-- Chỉ kiểm chứng DV01/02/03 trên ảnh này (quyền Gym/Yoga không giới hạn buổi).
-- Không dùng truy vấn này làm procedure chung cho PT hoặc vé Spa.
;WITH Evidence AS (
    SELECT c.*,
      CONVERT(bit,CASE WHEN EXISTS (
        SELECT 1 FROM dbo.HOADON h
        JOIN dbo.CHITIET_HOADON ct ON ct.MaHoaDon=h.MaHoaDon
        JOIN dbo.DIEUKIEN_CAPGOI dk ON dk.MaChiTiet=ct.MaChiTiet
        JOIN dbo.SOHUU_GOI sh ON sh.MaChiTiet=dk.MaChiTiet
        JOIN dbo.QUYEN_DICHVU q ON q.MaSoHuuGoi=sh.MaSoHuuGoi
        WHERE h.MaHoiVien=c.MaHoiVien AND h.KetQuaThanhToan=N'Thành công'
          AND q.MaDV=c.MaDV AND dk.ThoiDiemBatDau<=@T AND @T<dk.ThoiDiemHetHan
          AND dk.SoBuoiDuocCap IS NULL
      ) THEN 1 ELSE 0 END) AS CoQuyen,
      CONVERT(bit,CASE WHEN EXISTS (
        SELECT 1 FROM dbo.CUNGCAP_DICHVU cc WHERE cc.MaCN=c.MaCN AND cc.MaDV=c.MaDV
      ) THEN 1 ELSE 0 END) AS CoCungCap,
      CONVERT(bit,CASE WHEN EXISTS (
        SELECT 1 FROM dbo.HOIVIEN hv WHERE hv.MaHoiVien=c.MaHoiVien AND hv.NgayDangKy<=CONVERT(date,@T)
      ) THEN 1 ELSE 0 END) AS HoiVienHopLe,
      CONVERT(bit,CASE WHEN EXISTS (
        SELECT 1 FROM dbo.CHECKIN ci WHERE ci.MaHoiVien=c.MaHoiVien AND ci.TrangThaiLuot=N'Đang mở'
      ) THEN 1 ELSE 0 END) AS CoLuotMo
    FROM @Cases c
)
INSERT @R1
SELECT Nhom,MaHoiVien,MaCN,MaDV,CoQuyen,CoCungCap,HoiVienHopLe,CoLuotMo,
       CoQuyenKyVong,CungCapKyVong,
       CONVERT(bit,CASE WHEN CoQuyen=CoQuyenKyVong AND CoCungCap=CungCapKyVong
                         AND HoiVienHopLe=1 AND CoLuotMo=0 THEN 1 ELSE 0 END)
FROM Evidence;

SELECT Nhom,MaHoiVien,MaCN,MaDV,CoQuyen,CoCungCap,HoiVienHopLe,CoLuotMo,
       CoQuyenKyVong,CungCapKyVong,
       CASE WHEN CoQuyen=1 AND CoCungCap=1 AND HoiVienHopLe=1 AND CoLuotMo=0
            THEN N'Đủ điều kiện kiểm tra fixture' ELSE N'Từ chối' END AS XacThucKyVongTuDuLieu,
       CASE WHEN Dat=1 THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @R1 ORDER BY Nhom,MaHoiVien;
SELECT Nhom,COUNT(*) AS TongCa,SUM(CONVERT(int,Dat)) AS Dat
FROM @R1 GROUP BY Nhom ORDER BY Nhom;

-- KB07: đối chiếu lịch tại mốc trước, đúng và sau điều chuyển theo GT12/RB23.
DECLARE @Expected TABLE (
    MaLichHen bigint PRIMARY KEY, T datetime2(0), NoiDay varchar(20), NoiCongTac varchar(20)
);
INSERT @Expected VALUES
 (61869,'2026-11-15T10:00:00','CN02','CN01'),
 (62496,'2026-11-16T10:00:00','CN03','CN02'),
 (63123,'2026-11-17T10:00:00','CN03','CN02');
DECLARE @R7 TABLE (
    MaLichHen bigint PRIMARY KEY, MaPT varchar(20), T datetime2(0), TrangThai nvarchar(30),
    NoiDay varchar(20), NoiCongTac varchar(20), SoKhoangKhop int,
    NoiDayKyVong varchar(20), NoiCongTacKyVong varchar(20), Dat bit
);
INSERT @R7
SELECT e.MaLichHen,l.MaPT,l.ThoiGianBatDau,l.TrangThai,l.MaCN,
       CASE WHEN k.SoKhoang=1 THEN k.NoiCongTac END,k.SoKhoang,e.NoiDay,e.NoiCongTac,
       CONVERT(bit,CASE WHEN l.MaPT='NV007' AND l.ThoiGianBatDau=e.T
           AND l.TrangThai=N'Đã hoàn thành' AND l.MaCN=e.NoiDay
           AND k.SoKhoang=1 AND k.NoiCongTac=e.NoiCongTac THEN 1 ELSE 0 END)
FROM @Expected e
LEFT JOIN dbo.LICHHEN l ON l.MaLichHen=e.MaLichHen
OUTER APPLY (
    SELECT COUNT(*) AS SoKhoang, MIN(ls.MaCN) AS NoiCongTac
    FROM dbo.LICHSU_CONGTAC ls
    WHERE ls.MaNhanVien=l.MaPT AND ls.ThoiDiemBatDau<=l.ThoiGianBatDau
      AND (ls.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau<ls.ThoiDiemKetThuc)
) k;
SELECT MaLichHen,MaPT,T,TrangThai,NoiDay,NoiCongTac,SoKhoangKhop,
       NoiDayKyVong,NoiCongTacKyVong,CASE WHEN Dat=1 THEN 'PASS' ELSE 'FAIL' END AS KetQua
FROM @R7 ORDER BY MaLichHen;
-- Chỉ tổng hợp ba lịch, không phải báo cáo hoa hồng cả tháng.
SELECT cn.MaCN,COUNT(r.MaLichHen) AS SoBuoiPhanBo,cn.SoBuoiKyVong
FROM (VALUES ('CN01',1),('CN02',2),('CN03',0)) cn(MaCN,SoBuoiKyVong)
LEFT JOIN @R7 r ON r.NoiCongTac=cn.MaCN AND r.SoKhoangKhop=1 AND r.TrangThai=N'Đã hoàn thành'
GROUP BY cn.MaCN,cn.SoBuoiKyVong ORDER BY cn.MaCN;
SELECT 'KB01' AS KichBan,COUNT(*) AS TongCa,SUM(CONVERT(int,Dat)) AS Dat FROM @R1
UNION ALL SELECT 'KB07',COUNT(*),SUM(CONVERT(int,Dat)) FROM @R7;
IF (SELECT COUNT(*) FROM @R1 WHERE Dat=1)<>40 OR (SELECT COUNT(*) FROM @R7 WHERE Dat=1)<>3
    THROW 51071,N'Fixture không khớp kỳ vọng; kiểm tra ảnh dữ liệu, không tự sửa CSV.',1;
PRINT N'PASS: 40 ca điều kiện KB01 và 3 lịch KB07. Chưa kiểm thử procedure hoặc đo thời gian.';
