/* =====================================================================
   KB1_04_test.sql - KB01 Check-in giờ cao điểm: dữ liệu mẫu + công cụ đo
   Chạy SAU schema_phase1.sql và procedures_checkin_datlich.sql, TRƯỚC KB1_04_partition.sql (đo BASELINE trước khi tối ưu).
   Chạy bằng SSMS, hoặc sqlcmd với cờ -I (bắt buộc QUOTED_IDENTIFIER ON vì có filtered index ở KB1_04_index.sql).
   Tạo: 20.000 hội viên (mỗi người 1 quyền Gym còn hạn), 300.000 lượt check-in 30 ngày gần nhất,
        bảng LOG_KB01 (log đo gọn), KB01_Worker, KB01_Cleanup, KB01_BaoCao.
   ===================================================================== */
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
GO

USE CSDLNC_FITLIFE_HUB
GO


-- ---------------------------------------------------------------------
-- D. Log đo gọn: một dòng hẹp cho mỗi lần gọi, ghi theo lô cuối phiên (heap, không index)
-- ---------------------------------------------------------------------
IF OBJECT_ID('dbo.LOG_KB01') IS NULL
    CREATE TABLE dbo.LOG_KB01 (
        RunTag    VARCHAR(20) NOT NULL,
        Phase     TINYINT     NOT NULL,   -- 1: 17h-18h, 2: 18h-19h, 3: 19h-20h
        MicroSec  INT         NOT NULL,
        Ok        BIT         NOT NULL,
        ErrNo     INT         NOT NULL
    );
GO

-- ---------------------------------------------------------------------
-- E. Worker: một phiên chạy liên tục @Giay giây, mỗi vòng gọi Check_In rồi đóng lượt (không tính giờ)
--    Mỗi worker dùng một dải hội viên riêng nên không tranh chấp lẫn nhau.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.KB01_Worker
    @RunTag     VARCHAR(20),
    @Phase      TINYINT,
    @Giay       INT,
    @MemberLo   BIGINT,
    @MemberCnt  INT,
    @IdBase     BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Log TABLE (Phase TINYINT, MicroSec INT, Ok BIT, ErrNo INT);
    DECLARE @Fin DATETIME2(7) = DATEADD(SECOND, @Giay, SYSDATETIME());
    DECLARE @i BIGINT = 0, @t0 DATETIME2(7), @mv BIGINT, @cn VARCHAR(20), @id BIGINT, @err INT, @us INT;

    WHILE SYSDATETIME() < @Fin
    BEGIN
        SET @i += 1;
        SET @mv  = @MemberLo + ABS(CHECKSUM(NEWID())) % @MemberCnt;
        SET @cn  = 'CN0' + CAST(1 + ABS(CHECKSUM(NEWID())) % 5 AS VARCHAR(1));
        SET @id  = @IdBase + @i;
        SET @err = 0;

        SET @t0 = SYSDATETIME();
        BEGIN TRY
            EXEC dbo.Check_In @MaCheckIn = @id, @MaHoiVien = @mv, @MaCN = @cn,
                              @MaDV = 'DV01', @MaThietBi = 'CUA-01';
        END TRY
        BEGIN CATCH
            SET @err = ERROR_NUMBER();
        END CATCH;
        SET @us = CAST(DATEDIFF_BIG(MICROSECOND, @t0, SYSDATETIME()) AS INT);

        INSERT INTO @Log (Phase, MicroSec, Ok, ErrNo)
        VALUES (@Phase, @us, CASE WHEN @err = 0 THEN 1 ELSE 0 END, @err);

        IF @err = 0   -- đóng lượt để hội viên dùng lại được; không nằm trong thời gian đo
            UPDATE dbo.CHECKIN
            SET TrangThaiLuot = N'Đã đóng', ThoiGianRa = CAST(SYSDATETIME() AS DATETIME2(0))
            WHERE MaCheckIn = @id AND MaCN = @cn;
    END;

    INSERT INTO dbo.LOG_KB01 (RunTag, Phase, MicroSec, Ok, ErrNo)
    SELECT @RunTag, Phase, MicroSec, Ok, ErrNo FROM @Log;
END;
GO

-- ---------------------------------------------------------------------
-- F. Dọn dòng thử (MaCheckIn > 750.000), xóa theo lô để log giao dịch gọn
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.KB01_Cleanup
AS
BEGIN
    SET NOCOUNT ON;
    WHILE 1 = 1
    BEGIN
        DELETE TOP (50000) FROM dbo.CHECKIN WHERE MaCheckIn > 750000;
        IF @@ROWCOUNT = 0 BREAK;
    END;
END;
GO

-- ---------------------------------------------------------------------
-- G. Báo cáo: so sánh các RunTag theo từng pha. Mốc đạt: P95 < 50 ms.
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.KB01_BaoCao
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DISTINCT
        RunTag, Phase,
        COUNT(*) OVER (PARTITION BY RunTag, Phase)                                              AS SoLanThanhCong,
        CAST(AVG(MicroSec / 1000.0) OVER (PARTITION BY RunTag, Phase) AS DECIMAL(9,2))           AS TB_ms,
        CAST(PERCENTILE_CONT(0.50) WITHIN GROUP (ORDER BY MicroSec / 1000.0)
             OVER (PARTITION BY RunTag, Phase) AS DECIMAL(9,2))                                 AS P50_ms,
        CAST(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY MicroSec / 1000.0)
             OVER (PARTITION BY RunTag, Phase) AS DECIMAL(9,2))                                 AS P95_ms,
        CAST(PERCENTILE_CONT(0.99) WITHIN GROUP (ORDER BY MicroSec / 1000.0)
             OVER (PARTITION BY RunTag, Phase) AS DECIMAL(9,2))                                 AS P99_ms,
        CAST(MAX(MicroSec / 1000.0) OVER (PARTITION BY RunTag, Phase) AS DECIMAL(9,2))           AS Max_ms,
        CAST(100.0 * SUM(CASE WHEN MicroSec < 50000 THEN 1 ELSE 0 END) OVER (PARTITION BY RunTag, Phase)
             / COUNT(*) OVER (PARTITION BY RunTag, Phase) AS DECIMAL(5,2))                      AS PhanTram_Duoi50ms
    FROM dbo.LOG_KB01
    WHERE Ok = 1
    ORDER BY RunTag, Phase;

    -- Các lần gọi bị lỗi (nếu có)
    SELECT RunTag, Phase, ErrNo, COUNT(*) AS SoLan
    FROM dbo.LOG_KB01
    WHERE Ok = 0
    GROUP BY RunTag, Phase, ErrNo
    ORDER BY RunTag, Phase, ErrNo;
END;
GO
