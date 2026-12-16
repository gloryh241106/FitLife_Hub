USE CSDLNC_FITLIFE_HUB;
GO
/* P3.06 - KB07: chỉ mục cho LICHHEN phục vụ đợt hoa hồng PT theo tháng (Q01). Người làm: Hoang. Review: Trung.
   -- CHỈ CHẠY SAU P2.09 (baseline) VÀ SAU HỌP H2 10/12
   Thứ tự: KB07_01 -> 02. Gỡ về Base: KB05_07_go_giai_phap.sql. Chạy lại được (DROP rồi CREATE).
   Không tạo index cho LICHSU_CONGTAC: PK (MaNhanVien, ThoiDiemBatDau) đã là index cần có, bảng chỉ 240 dòng, và UX (LG30) đã có.
   Index có lọc chỉ được chọn khi truy vấn dùng đúng hằng N'Đã hoàn thành' (không phải tham số). */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/* IX_LICHHEN_ThoiGianBatDau: range seek theo ThoiGianBatDau cho buổi đã hoàn thành, phủ (MaPT, MaCN) (MaLichHen clustered có sẵn).
   TrangThai chỉ có 3 giá trị nên làm điều kiện lọc, nhờ vậy 600 lịch mới/ngày của KB02 không phải bảo trì index này.
   Chi phí: mỗi lần xác nhận hoàn thành buổi (Q12, ~480/ngày) thêm một dòng.
   GIẢ ĐỊNH: tên theo kế hoạch WP7, chưa hỏi Trung về index KB02 trên LICHHEN. Nếu KB02 đã có (MaPT, ThoiGianBatDau) thì dùng chung
   (phương án P3.18 ở cuối file; hậu tố _P318 cố ý khác tên index KB02 để script gỡ không xóa nhầm). */
IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'IX_LICHHEN_ThoiGianBatDau')
    DROP INDEX IX_LICHHEN_ThoiGianBatDau ON dbo.LICHHEN;
GO

CREATE NONCLUSTERED INDEX IX_LICHHEN_ThoiGianBatDau
    ON dbo.LICHHEN (ThoiGianBatDau)
    INCLUDE (MaPT, MaCN)
    WHERE TrangThai = N'Đã hoàn thành';
GO

/* PHƯƠNG ÁN SO SÁNH P3.18 (mặc định KHÔNG tạo; bỏ comment để đo): thay index có lọc bằng index (MaPT, ThoiGianBatDau) dùng chung KB02.
   Cách đo: DROP IX_LICHHEN_ThoiGianBatDau, tạo index dưới đây, chạy usp_KB07_Opt @DungBangTongHop = 0, so Logical Reads,
   kích thước index và chi phí ghi Q12. GIẢ ĐỊNH: thêm TrangThai vào INCLUDE (index KB02 thật có thể không có). */
/*
IF EXISTS (SELECT 1 FROM sys.indexes
           WHERE object_id = OBJECT_ID(N'dbo.LICHHEN') AND name = N'IX_LICHHEN_MaPT_ThoiGianBatDau_P318')
    DROP INDEX IX_LICHHEN_MaPT_ThoiGianBatDau_P318 ON dbo.LICHHEN;
GO
CREATE NONCLUSTERED INDEX IX_LICHHEN_MaPT_ThoiGianBatDau_P318
    ON dbo.LICHHEN (MaPT, ThoiGianBatDau)
    INCLUDE (MaCN, TrangThai);
GO
*/
