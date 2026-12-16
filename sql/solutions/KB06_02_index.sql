USE CSDLNC_FITLIFE_HUB;
GO
/* P3.07 - Index cho KB06: hai index DÙNG CHUNG với KB08/KB10 (quyết định nhóm "Bảng 2.3 báo cáo tổng hợp"). Người làm: Hoang. Review: Son.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Thứ tự: sau KB06_01 (nên, không bắt buộc), trước KB06_03.
   Hai index này KHÔNG thuộc riêng KB06: định nghĩa trùng từng chữ với sql/solutions/KB08_02_index.sql và KB10_02_index.sql, nên chỉ
   tạo NẾU CHƯA CÓ (không DROP_EXISTING, không đổi định nghĩa) và script gỡ KB05_07_go_giai_phap.sql không bao giờ xóa chúng.
   1) IX_HOADON_ThoiDiemThanhToan ON HOADON (ThoiDiemThanhToan) INCLUDE (MaCN, MaHoaDon, PhuongThucThanhToan)
      WHERE KetQuaThanhToan = N'Thành công'.
      Predicate phải là hằng N'Thành công' (Base/Opt viết đúng như vậy). Không ghi ON: nếu HOADON đã partition (KB06_01) index tự
      aligned trên ps_HOADON_Thang (Chap07 T45-46); NgayLapHoaDon là khóa clustered nên có sẵn trong index để loại partition.
      Nếu Sơn tạo index trước khi partition thì nó nằm trên [PRIMARY] (không aligned) và vẫn đúng, chỉ không loại partition qua index.
      Chi phí: mỗi lần xác nhận thanh toán (Q08) thêm một thao tác chèn. Phiên ghi HOADON cần QUOTED_IDENTIFIER ON (sqlcmd -I).
   2) IX_CHITIET_HOADON_MaHoaDon ON CHITIET_HOADON (MaHoaDon) INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia): index chung
      KB03/04/06/08/10 (covering cho Q03/Q05: join theo MaHoaDon và đọc đủ cột tính tiền, không key lookup).
   Chạy lại được: index đã có thì bỏ qua. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.HOADON', N'U') IS NULL OR OBJECT_ID(N'dbo.CHITIET_HOADON', N'U') IS NULL
    THROW 50085, N'KB06_02: chưa có HOADON/CHITIET_HOADON (chạy DDL trước).', 1;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.HOADON') AND name = N'IX_HOADON_ThoiDiemThanhToan')
BEGIN
    CREATE NONCLUSTERED INDEX IX_HOADON_ThoiDiemThanhToan
        ON dbo.HOADON (ThoiDiemThanhToan)
        INCLUDE (MaCN, MaHoaDon, PhuongThucThanhToan)
        WHERE KetQuaThanhToan = N'Thành công';
    PRINT N'KB06_02: đã tạo IX_HOADON_ThoiDiemThanhToan (index chung KB06/KB08/KB10).';
END
ELSE
    PRINT N'KB06_02: IX_HOADON_ThoiDiemThanhToan đã có (index chung), giữ nguyên.';

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CHITIET_HOADON') AND name = N'IX_CHITIET_HOADON_MaHoaDon')
BEGIN
    CREATE NONCLUSTERED INDEX IX_CHITIET_HOADON_MaHoaDon
        ON dbo.CHITIET_HOADON (MaHoaDon)
        INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia);
    PRINT N'KB06_02: đã tạo IX_CHITIET_HOADON_MaHoaDon (index chung).';
END
ELSE
    PRINT N'KB06_02: IX_CHITIET_HOADON_MaHoaDon đã có (index chung), giữ nguyên.';
GO
