/* =====================================================================
   KB09_0_proc_base_opt.sql - KB09: check-in HAI LẦN LIÊN TIẾP cùng một hội viên: bản TỐI ƯU
   usp_KB09_Opt chỉ gọi lại usp_KB01_Opt (KB01_0_proc_base_opt.sql): thủ tục đó khóa dòng hội viên nên lần
   gọi thứ hai chờ lần thứ nhất commit rồi mới kiểm tra, và chỉ mục UX_CHECKIN_DangMo là lớp chặn thứ hai.
   Kết quả đúng: lần thứ hai bị từ chối với lỗi 50107 (hoặc 50120 nếu va chạm ở chỉ mục); chỉ một lượt đang mở.
   Không có tham số độ trễ: độ trễ chỉ thuộc bản baseline.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

CREATE OR ALTER PROCEDURE dbo.usp_KB09_Opt
    @MaCheckIn    BIGINT,
    @MaHoiVien    BIGINT,
    @MaCN         VARCHAR(20),
    @MaDV         VARCHAR(20),
    @MaThietBi    VARCHAR(50),
    @MaSoHuuGoi   BIGINT       = NULL,
    @ThoiGianVao  DATETIME2(0) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    EXEC dbo.usp_KB01_Opt
        @MaCheckIn   = @MaCheckIn,
        @MaHoiVien   = @MaHoiVien,
        @MaCN        = @MaCN,
        @MaDV        = @MaDV,
        @MaThietBi   = @MaThietBi,
        @MaSoHuuGoi  = @MaSoHuuGoi,
        @ThoiGianVao = @ThoiGianVao;
END;
GO
