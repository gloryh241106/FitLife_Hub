USE CSDLNC_FITLIFE_HUB;
GO
/* P2.09 - Đo baseline KB05, KB06, KB07 theo "Quy định đo chung". Người làm: Hoang.
   Chạy SAU P2.08 (dữ liệu đạt) và TRƯỚC khi tạo index/partition tối ưu. Mỗi khối là một lần đo cold
   (DROPCLEANBUFFERS + FREEPROCCACHE; bỏ hai lệnh DBCC để đo warm). Bật Actual Execution Plan (Ctrl+M) rồi lưu:
     <KB>_<Lần>.sqlplan, <KB>_<Lần>_<STT>.rpt, <KB>_<Lần>.png (vd KB05_01.sqlplan, KB05_01_02.rpt). Đo 2 lần.
   KB06 phải đo SAU khi KB08 bật ALLOW_SNAPSHOT_ISOLATION.
   Mã 'CN01' và 'NV007' có thật trong dữ liệu mô phỏng (NV007 là PT của ca cố ý KB07).
   Tên tệp kết quả theo mẫu của KB08/KB10: <KB>_<lần>_<STT>.rpt / .sqlplan (vd KB05_02_01 = lần 2, STT 01), lưu trong docs/ket_qua_do/<KB>/Base/. */

-- KB05-01 (STT 01): toàn hệ thống, 1 tháng (ca nặng nhất)
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB05_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- KB05 (STT 02): một chi nhánh, 1 tháng.  Lưu: KB05_01_02.rpt (lần 2: KB05_02_02.rpt)
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB05_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = 'CN01';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- KB06 (STT 01): doanh thu theo tháng, toàn công ty, tháng 11/2026.  Lưu: KB06_01.sqlplan, KB06_01_01.rpt
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB06_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- KB06 (STT 02): bản 4 tháng (08-11/2026).  Lưu: KB06_01_02.rpt
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB06_Base @TuNgay = '2026-08-01', @DenNgay = '2026-12-01', @MaCN = NULL, @MucGom = 'M';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- KB06 (STT 03): bán chạy tháng 11/2026 (Q05).  Lưu: KB06_01_03.rpt
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB06_BanChay_Base @TuNgay = '2026-11-01', @DenNgay = '2026-12-01', @MaCN = NULL, @Top = 10;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- KB07 (STT 01): hoa hồng PT tháng 11/2026, tất cả PT (cả 2 result set).  Lưu: KB07_01.sqlplan, KB07_01_01.rpt
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB07_Base @TuThoiDiem = '2026-11-01', @DenThoiDiem = '2026-12-01';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- KB07 (STT 02): đối chứng cách tính SAI (chi nhánh hiện tại).  Lưu: KB07_01_02.rpt
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
EXEC dbo.usp_KB07_SaiChiNhanhHienTai @TuThoiDiem = '2026-11-01', @DenThoiDiem = '2026-12-01';
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

------------------------------------------------------------------------------
-- KB07 (STT 03): tra nơi công tác tại thời điểm t (CN22, Q08).  Lưu: KB07_01_03.rpt
------------------------------------------------------------------------------
CHECKPOINT;
DBCC DROPCLEANBUFFERS;
DBCC FREEPROCCACHE;
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT * FROM dbo.fn_NoiCongTacTaiThoiDiem('NV007', '2026-11-15 10:00:00');
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO
