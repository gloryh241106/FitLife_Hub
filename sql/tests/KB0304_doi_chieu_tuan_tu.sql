USE CSDLNC_FITLIFE_HUB;
GO
-- P3.19. Reset only KBTEST_CN fixtures. Run outside load tests.
SET NOCOUNT ON;
DECLARE @lock int;
EXEC @lock=sys.sp_getapplock @Resource='KB0304_Benchmark',@LockMode='Exclusive',@LockOwner='Session',@LockTimeout=0;
IF @lock<0 THROW 51100,'Benchmark active',1;
BEGIN TRY
    DECLARE @kb varchar(4)='KB03', @mode varchar(4), @id bigint, @amount int, @sql nvarchar(max);
    DECLARE @results TABLE (KB varchar(4),Version varchar(4),Stock int,Status nvarchar(30),SourceId varchar(128),
        PaidAt datetime2(0),Method nvarchar(20),Revenue decimal(19,0),Points bigint,Spend decimal(19,0));
    WHILE @kb IS NOT NULL
    BEGIN
        SET @id=CASE WHEN @kb='KB03' THEN 930030001 ELSE 930040001 END;
        SET @amount=CASE WHEN @kb='KB03' THEN 160000 ELSE 200000 END;
        SET @mode='Base';
        WHILE @mode IS NOT NULL
        BEGIN
            EXEC dbo.usp_KB0304_ChuanBi @kb,2,1;
            SET @sql=N'EXEC dbo.usp_'+@kb+'_'+@mode+N' @id,N''VNPay'',''SEQ-'+@kb+N''',@amount,''2026-12-01T10:00:00'',0;';
            EXEC sys.sp_executesql @sql,N'@id bigint,@amount int',@id,@amount;
            EXEC dbo.usp_KB0304_DoiChieu @kb,1;
            INSERT @results
            SELECT @kb,@mode,t.SoLuongHienCo,h.KetQuaThanhToan,h.ThamChieuNguon,h.ThoiDiemThanhToan,
                   h.PhuongThucThanhToan,dbo.fn_ThanhTienHoaDon(@id),v.DiemLoyalty,v.TongChiTieu12Thang
            FROM dbo.HOADON h JOIN dbo.HOIVIEN v ON v.MaHoiVien=h.MaHoiVien
            JOIN dbo.TONKHO t ON t.MaCN=h.MaCN AND t.MaSP=CONCAT(@kb,'_TEST_SP')
            WHERE h.MaHoaDon=@id;
            IF NOT EXISTS(SELECT 1 FROM @results WHERE KB=@kb AND Version=@mode AND Stock=0
                AND Status=N'Thành công' AND SourceId=CONCAT('SEQ-',@kb) AND Method=N'VNPay'
                AND PaidAt='2026-12-01T10:00:00' AND Revenue=@amount AND Spend=@amount AND Points=@amount/100000)
                THROW 51104,'Unexpected payment state',1;
            SET @mode=CASE WHEN @mode='Base' THEN 'Opt' END;
        END;
        EXEC dbo.usp_KB0304_ChuanBi @kb;
        SET @kb=CASE WHEN @kb='KB03' THEN 'KB04' END;
    END;
    SELECT * FROM @results;
    PRINT 'PASS KB03/KB04 Base = Opt, valid sequential payment';
END TRY
BEGIN CATCH
    EXEC sys.sp_releaseapplock @Resource='KB0304_Benchmark',@LockOwner='Session';
    THROW;
END CATCH;
EXEC sys.sp_releaseapplock @Resource='KB0304_Benchmark',@LockOwner='Session';
GO
