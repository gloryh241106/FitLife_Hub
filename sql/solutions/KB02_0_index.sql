/* =====================================================================
   KB2_04_index.sql - KB02 Hai hội viên đặt cùng PT cùng khung giờ: INDEX
   - UX_LICHHEN_PT_KhungGio: filtered unique index (MaPT, ThoiGianBatDau) cho lịch còn hiệu lực
   - IX_LICHHEN_MaSoHuuGoi : đếm hạn mức buổi PT (LG22)
   KB02 không dùng partition. Thứ tự chạy KB2: KB2_04_index.sql -> KB2_04_proc.sql
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO
-- USE <TenDatabase>;
-- GO

-- ---------------------------------------------------------------------
-- B. Ràng buộc/chỉ mục tầng CSDL
--    UX_LICHHEN_PT_KhungGio: cùng một PT không có hai lịch còn hiệu lực bắt đầu cùng một thời điểm.
--    Index này chặn đúng ca "hai hội viên cùng PT, cùng khung giờ" kể cả khi mã nguồn ứng dụng bỏ sót.
--    Nó KHÔNG chặn hai khoảng giao nhau lệch giờ bắt đầu (vd 08:00-09:00 và 08:30-09:30);
--    ca đó do Dat_Lich_Core chặn bằng khóa PT (LG21).
--    INCLUDE (ThoiGianKetThuc) cho phép truy vấn kiểm tra trùng giờ chỉ đọc trên index này.
-- ---------------------------------------------------------------------
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.LICHHEN') AND name = N'UX_LICHHEN_PT_KhungGio')
    CREATE UNIQUE NONCLUSTERED INDEX UX_LICHHEN_PT_KhungGio
        ON dbo.LICHHEN (MaPT, ThoiGianBatDau) INCLUDE (ThoiGianKetThuc)
        WHERE TrangThai IN (N'Đã đặt', N'Đã hoàn thành');

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID('dbo.LICHHEN') AND name = N'IX_LICHHEN_MaSoHuuGoi')
    CREATE NONCLUSTERED INDEX IX_LICHHEN_MaSoHuuGoi
        ON dbo.LICHHEN (MaSoHuuGoi) INCLUDE (TrangThai);   -- đếm hạn mức buổi (LG22)
GO

