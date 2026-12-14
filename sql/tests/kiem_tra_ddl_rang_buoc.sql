/* P2.03 - Kiểm thử DDL theo schema tổng và KB03/KB04.
 */
IF @@TRANCOUNT <> 0 THROW 51000, N'Chạy ngoài transaction khác.', 1;
SET IMPLICIT_TRANSACTIONS OFF;
SET NOCOUNT ON;
SET XACT_ABORT OFF;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;

-- Mã riêng dành cho test; kiểm tra xung đột trước khi ghi.
DECLARE @cn VARCHAR(20)='P203_TEST_CN', @dv VARCHAR(20)='P203_TEST_DV',
        @nv VARCHAR(20)='P203_TEST_NV', @g VARCHAR(20)='P203_TEST_G',
        @s VARCHAR(20)='P203_TEST_S', @s2 VARCHAR(20)='P203_TEST_S2',
        @missing VARCHAR(20)='P203_TEST_ABSENT',
        @hv BIGINT=920300001, @h BIGINT=920300001, @h2 BIGINT=920300002,
        @h3 BIGINT=920300003, @ct BIGINT=920300001, @missingId BIGINT=920399999,
        @ref VARCHAR(128)='P203_TEST_REF_NEW', @refUsed VARCHAR(128)='P203_TEST_REF_USED';
DECLARE @cases TABLE (id INT IDENTITY(1,1) PRIMARY KEY, Ten NVARCHAR(150), Lenh NVARCHAR(MAX), ExpectedError INT NULL, ExpectedObject SYSNAME NULL);
DECLARE @results TABLE (id INT PRIMARY KEY, Ten NVARCHAR(150), KetQua VARCHAR(4), ChiTiet NVARCHAR(4000));

BEGIN TRY
    BEGIN TRANSACTION;
    IF EXISTS (SELECT 1 FROM dbo.CHINHANH WHERE MaCN IN (@cn,@missing))
       OR EXISTS (SELECT 1 FROM dbo.DICHVU WHERE MaDV IN (@dv,@missing))
       OR EXISTS (SELECT 1 FROM dbo.NHANVIEN WHERE MaNhanVien IN (@nv,@missing))
       OR EXISTS (SELECT 1 FROM dbo.HOIVIEN WHERE MaHoiVien IN (@hv,@missingId))
       OR EXISTS (SELECT 1 FROM dbo.GOIDICHVU WHERE MaGoi IN (@g,@missing))
       OR EXISTS (SELECT 1 FROM dbo.SANPHAM WHERE MaSP IN (@s,@s2,@missing))
       OR EXISTS (SELECT 1 FROM dbo.HOADON WHERE MaHoaDon IN (@h,@h2,@h3,@missingId) OR ThamChieuNguon IN (@ref,@refUsed))
       OR EXISTS (SELECT 1 FROM dbo.CHITIET_HOADON WHERE MaChiTiet IN (@ct,@ct+1,@ct+2,@ct+3,@ct+9))
        THROW 51001,N'Mã test bị trùng; hãy dùng bản CSDL test sạch.',1;

    -- Dữ liệu nền đúng cấu trúc schema/P2.02; không cần QUYTAC_HANG vì không có FK từ HOIVIEN.
    INSERT dbo.CHINHANH (MaCN,TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChuaToiDa)
    VALUES (@cn,N'Chi nhánh test',N'Địa chỉ test','0900000203','06:00','22:00',100);
    INSERT dbo.DICHVU (MaDV,TenDV,LoaiDV) VALUES (@dv,N'Gym test',N'Gym');
    INSERT dbo.NHANVIEN (MaNhanVien,HoTen,SDT,ChucVu,LuongCoBan)
    VALUES (@nv,N'Nhân viên test','0900000204',N'Bán hàng',0);
    INSERT dbo.HOIVIEN (MaHoiVien,HoTen,NgayDangKy,SDT,DiemLoyalty,TongChiTieu12Thang,MocCapNhatLoyalty)
    VALUES (@hv,N'Hội viên test','20261101','0900000205',0,0,'20261201');
    INSERT dbo.GOIDICHVU (MaGoi,TenGoi,Loai,GiaTriThoiHan,DonViThoiHan,SoBuoi,GiaTien)
    VALUES (@g,N'Gói test',N'Gym',1,'THANG',NULL,100000);
    INSERT dbo.GOI_DICHVU (MaGoi,MaDV) VALUES (@g,@dv);
    INSERT dbo.SANPHAM (MaSP,TenSP,Loai,GiaTien)
    VALUES (@s,N'SP test',N'Phụ kiện',1000),(@s2,N'SP test 2',N'Phụ kiện',1000);
    INSERT dbo.TONKHO (MaCN,MaSP,SoLuongHienCo) VALUES (@cn,@s,10),(@cn,@s2,10);
    INSERT dbo.HOADON (MaHoaDon,NgayLapHoaDon,MaNhanVienLap,MaHoiVien,MaCN,KetQuaThanhToan)
    VALUES (@h,'20261201',@nv,@hv,@cn,N'Chưa thanh toán'),
           (@h2,'20261201',@nv,@hv,@cn,N'Chưa thanh toán'),
           (@h3,'20261201',@nv,@hv,@cn,N'Chưa thanh toán');
    INSERT dbo.CHITIET_HOADON (MaChiTiet,MaHoaDon,MaGoi,MaSP,SoLuong,DonGia)
    VALUES (@ct,@h,@g,NULL,1,100000),(@ct+1,@h,NULL,@s,1,1000),(@ct+3,@h3,NULL,@s,1,1000);
    INSERT dbo.CHITIET_HOADON (MaChiTiet,MaHoaDon,MaSP,SoLuong,DonGia,TyLeGiamGia)
    VALUES (@ct+2,@h2,@s2,1,1000,100);
    UPDATE dbo.HOADON SET KetQuaThanhToan=N'Thành công',PhuongThucThanhToan=N'VNPay',
        ThoiDiemThanhToan='20261201',ThamChieuNguon=@refUsed WHERE MaHoaDon=@h3;
    -- Dữ liệu giả lập trạng thái DDL, không gọi thanh toán thực tế.
    IF (SELECT COUNT(*) FROM dbo.CHITIET_HOADON WHERE MaChiTiet IN (@ct,@ct+1,@ct+3) AND TyLeGiamGia=0)<>3
        THROW 51002,N'DEFAULT tỷ lệ giảm giá không đúng.',1;
    INSERT @results VALUES (0,N'Dữ liệu hợp lệ, nhiều dòng bán, nguồn NULL và DEFAULT giảm giá 0','PASS',N'Tạo dữ liệu nền thành công');

    INSERT @cases (Ten,Lenh,ExpectedError,ExpectedObject) VALUES
    (N'PK: GOIDICHVU',N'INSERT dbo.GOIDICHVU VALUES (@g,N''Test'',N''Gym'',1,''THANG'',NULL,0)',2627,N'PK_GOIDICHVU'),
    (N'PK: GOI_DICHVU',N'INSERT dbo.GOI_DICHVU VALUES (@g,@dv)',2627,N'PK_GOI_DICHVU'),
    (N'PK: SANPHAM',N'INSERT dbo.SANPHAM VALUES (@s,N''Test'',N''Phụ kiện'',0)',2627,N'PK_SANPHAM'),
    (N'PK: TONKHO',N'INSERT dbo.TONKHO VALUES (@cn,@s,0)',2627,N'PK_TONKHO'),
    (N'PK: HOADON',N'INSERT dbo.HOADON (MaHoaDon,NgayLapHoaDon,MaNhanVienLap,MaHoiVien,MaCN,KetQuaThanhToan) VALUES (@h,''20261201'',@nv,@hv,@cn,N''Chưa thanh toán'')',2627,N'PK_HOADON'),
    (N'PK: CHITIET_HOADON',N'INSERT dbo.CHITIET_HOADON (MaChiTiet,MaHoaDon,MaSP,SoLuong,DonGia) VALUES (@ct,@h2,@s,1,0)',2627,N'PK_CHITIET_HOADON'),
    (N'FK: GOI_DICHVU: mã gói không tồn tại',N'INSERT dbo.GOI_DICHVU VALUES (@missing,@dv)',547,N'FK_GOI_DICHVU_GOIDICHVU'),
    (N'FK: GOI_DICHVU: mã DV không tồn tại',N'INSERT dbo.GOI_DICHVU VALUES (@g,@missing)',547,N'FK_GOI_DICHVU_DICHVU'),
    (N'FK: TONKHO: mã CN không tồn tại',N'INSERT dbo.TONKHO VALUES (@missing,@s,1)',547,N'FK_TONKHO_CHINHANH'),
    (N'FK: TONKHO: mã SP không tồn tại',N'INSERT dbo.TONKHO VALUES (@cn,@missing,1)',547,N'FK_TONKHO_SANPHAM'),
    (N'FK: HOADON: mã NV không tồn tại',N'UPDATE dbo.HOADON SET MaNhanVienLap=@missing WHERE MaHoaDon=@h',547,N'FK_HOADON_NHANVIEN'),
    (N'FK: HOADON: mã HV không tồn tại',N'UPDATE dbo.HOADON SET MaHoiVien=@missingId WHERE MaHoaDon=@h',547,N'FK_HOADON_HOIVIEN'),
    (N'FK: HOADON: mã CN không tồn tại',N'UPDATE dbo.HOADON SET MaCN=@missing WHERE MaHoaDon=@h',547,N'FK_HOADON_CHINHANH'),
    (N'FK: CHITIET: mã HD không tồn tại',N'UPDATE dbo.CHITIET_HOADON SET MaHoaDon=@missingId WHERE MaChiTiet=@ct',547,N'FK_CHITIET_HOADON_HOADON'),
    (N'FK: CHITIET: mã gói không tồn tại',N'UPDATE dbo.CHITIET_HOADON SET MaGoi=@missing WHERE MaChiTiet=@ct',547,N'FK_CHITIET_HOADON_GOIDICHVU'),
    (N'FK: CHITIET: mã SP không tồn tại',N'UPDATE dbo.CHITIET_HOADON SET MaSP=@missing WHERE MaChiTiet=@ct+1',547,N'FK_CHITIET_HOADON_SANPHAM'),
    (N'Loại gói sai',N'UPDATE dbo.GOIDICHVU SET Loai=N''Khác'' WHERE MaGoi=@g',547,N'CK_GOIDICHVU_Loai'),
    (N'Thời hạn 0',N'UPDATE dbo.GOIDICHVU SET GiaTriThoiHan=0 WHERE MaGoi=@g',547,N'CK_GOIDICHVU_GiaTriThoiHan'),
    (N'Đơn vị thời hạn sai',N'UPDATE dbo.GOIDICHVU SET DonViThoiHan=''TUAN'' WHERE MaGoi=@g',547,N'CK_GOIDICHVU_DonViThoiHan'),
    (N'Số buổi 0',N'UPDATE dbo.GOIDICHVU SET SoBuoi=0 WHERE MaGoi=@g',547,N'CK_GOIDICHVU_SoBuoi'),
    (N'Số buổi âm',N'UPDATE dbo.GOIDICHVU SET SoBuoi=-1 WHERE MaGoi=@g',547,N'CK_GOIDICHVU_SoBuoi'),
    (N'Giá gói âm',N'UPDATE dbo.GOIDICHVU SET GiaTien=-1 WHERE MaGoi=@g',547,N'CK_GOIDICHVU_GiaTien'),
    (N'Giá SP âm',N'UPDATE dbo.SANPHAM SET GiaTien=-1 WHERE MaSP=@s',547,N'CK_SANPHAM_GiaTien'),
    (N'LG35: tồn âm',N'UPDATE dbo.TONKHO SET SoLuongHienCo=-1 WHERE MaCN=@cn AND MaSP=@s',547,N'CK_TONKHO_SoLuong'),
    (N'Phương thức sai',N'UPDATE dbo.HOADON SET PhuongThucThanhToan=N''Khác'' WHERE MaHoaDon=@h',547,N'CK_HOADON_PhuongThuc'),
    (N'Kết quả sai',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Khác'' WHERE MaHoaDon=@h',547,N'CK_HOADON_KetQua'),
    (N'LG11: thiếu phương thức',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=NULL,ThoiDiemThanhToan=''20261201'',ThamChieuNguon=@ref WHERE MaHoaDon=@h',547,N'CK_HOADON_ThanhCong'),
    (N'LG11: thiếu thời điểm',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=N''VNPay'',ThoiDiemThanhToan=NULL,ThamChieuNguon=@ref WHERE MaHoaDon=@h',547,N'CK_HOADON_ThanhCong'),
    (N'LG11: thiếu nguồn',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=N''VNPay'',ThoiDiemThanhToan=''20261201'',ThamChieuNguon=NULL WHERE MaHoaDon=@h',547,N'CK_HOADON_ThanhCong'),
    (N'LG11: thời điểm trước lập',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=N''VNPay'',ThoiDiemThanhToan=''20261130'',ThamChieuNguon=@ref WHERE MaHoaDon=@h',547,N'CK_HOADON_ThoiDiem'),
    (N'Số lượng 0',N'UPDATE dbo.CHITIET_HOADON SET SoLuong=0 WHERE MaChiTiet=@ct',547,N'CK_CHITIET_HOADON_SoLuong'),
    (N'Đơn giá âm',N'UPDATE dbo.CHITIET_HOADON SET DonGia=-1 WHERE MaChiTiet=@ct',547,N'CK_CHITIET_HOADON_DonGia'),
    (N'Giảm giá âm',N'UPDATE dbo.CHITIET_HOADON SET TyLeGiamGia=-0.01 WHERE MaChiTiet=@ct',547,N'CK_CHITIET_HOADON_TyLe'),
    (N'Giảm giá >100',N'UPDATE dbo.CHITIET_HOADON SET TyLeGiamGia=100.01 WHERE MaChiTiet=@ct',547,N'CK_CHITIET_HOADON_TyLe'),
    (N'LG07: cả hai mã',N'UPDATE dbo.CHITIET_HOADON SET MaSP=@s2 WHERE MaChiTiet=@ct',547,N'CK_CHITIET_HOADON_GoiHoacSP'),
    (N'LG07: thiếu cả hai mã',N'UPDATE dbo.CHITIET_HOADON SET MaGoi=NULL WHERE MaChiTiet=@ct',547,N'CK_CHITIET_HOADON_GoiHoacSP'),
    (N'LG08: trùng gói',N'INSERT dbo.CHITIET_HOADON (MaChiTiet,MaHoaDon,MaGoi,SoLuong,DonGia) VALUES (@ct+9,@h,@g,1,0)',2601,N'UX_CHITIET_HOADON_MaHoaDon_MaGoi'),
    (N'LG08: trùng SP',N'INSERT dbo.CHITIET_HOADON (MaChiTiet,MaHoaDon,MaSP,SoLuong,DonGia) VALUES (@ct+9,@h,@s,1,0)',2601,N'UX_CHITIET_HOADON_MaHoaDon_MaSP'),
    (N'LG12: trùng cặp phương thức/nguồn',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=N''VNPay'',ThoiDiemThanhToan=''20261201'',ThamChieuNguon=@refUsed WHERE MaHoaDon=@h',2601,N'UX_HOADON_NguonThanhToan'),
    (N'Biên: giá gói 0',N'UPDATE dbo.GOIDICHVU SET GiaTien=0 WHERE MaGoi=@g',NULL,NULL),
    (N'Biên: giá SP 0',N'UPDATE dbo.SANPHAM SET GiaTien=0 WHERE MaSP=@s',NULL,NULL),
    (N'Biên: tồn 0',N'UPDATE dbo.TONKHO SET SoLuongHienCo=0 WHERE MaCN=@cn AND MaSP=@s',NULL,NULL),
    (N'Biên: giảm giá 100%',N'UPDATE dbo.CHITIET_HOADON SET TyLeGiamGia=100 WHERE MaChiTiet=@ct',NULL,NULL),
    (N'Biên: đơn giá 0',N'UPDATE dbo.CHITIET_HOADON SET DonGia=0 WHERE MaChiTiet=@ct',NULL,NULL),
    (N'Gói PT có số buổi dương',N'UPDATE dbo.GOIDICHVU SET Loai=N''PT'',SoBuoi=1 WHERE MaGoi=@g',NULL,NULL),
    (N'LG08: cùng gói ở hóa đơn khác',N'INSERT dbo.CHITIET_HOADON (MaChiTiet,MaHoaDon,MaGoi,SoLuong,DonGia) VALUES (@ct+9,@h2,@g,1,0)',NULL,NULL),
    (N'LG08: cùng SP ở hóa đơn khác',N'INSERT dbo.CHITIET_HOADON (MaChiTiet,MaHoaDon,MaSP,SoLuong,DonGia) VALUES (@ct+9,@h2,@s,1,0)',NULL,NULL),
    (N'LG11: thanh toán thường hợp lệ',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=N''VNPay'',ThoiDiemThanhToan=''20261201'',ThamChieuNguon=@ref WHERE MaHoaDon=@h',NULL,NULL),
    (N'LG12: cùng tham chiếu, khác phương thức',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=N''Thẻ'',ThoiDiemThanhToan=''20261201'',ThamChieuNguon=@refUsed WHERE MaHoaDon=@h',NULL,NULL),
    (N'LG37: miền dữ liệu thanh toán nội bộ 0 đồng',N'UPDATE dbo.HOADON SET KetQuaThanhToan=N''Thành công'',PhuongThucThanhToan=N''Nội bộ'',ThoiDiemThanhToan=''20261201'',ThamChieuNguon=@ref WHERE MaHoaDon=@h2',NULL,NULL);

    DECLARE @i INT=1, @n INT=(SELECT COUNT(*) FROM @cases),
            @name NVARCHAR(150), @sql NVARCHAR(MAX), @expected INT, @obj SYSNAME,
            @err INT, @msg NVARCHAR(4000), @pass BIT;
    WHILE @i<=@n
    BEGIN
        SELECT @name=Ten,@sql=Lenh,@expected=ExpectedError,@obj=ExpectedObject FROM @cases WHERE id=@i;
        SET @err=NULL; SET @msg=NULL; SET @pass=0;
        SAVE TRANSACTION TestCase;
        BEGIN TRY
            -- Nếu UPDATE không chạm dòng nào, không được báo PASS.
            SET @sql += N'; IF @@ROWCOUNT <> 1 THROW 51005, N''Ca test phải tác động đúng 1 dòng.'',1;';
            EXEC sys.sp_executesql @sql,
                N'@cn VARCHAR(20),@dv VARCHAR(20),@nv VARCHAR(20),@g VARCHAR(20),@s VARCHAR(20),@s2 VARCHAR(20),@missing VARCHAR(20),@hv BIGINT,@h BIGINT,@h2 BIGINT,@ct BIGINT,@missingId BIGINT,@ref VARCHAR(128),@refUsed VARCHAR(128)',
                @cn=@cn,@dv=@dv,@nv=@nv,@g=@g,@s=@s,@s2=@s2,@missing=@missing,@hv=@hv,@h=@h,@h2=@h2,@ct=@ct,@missingId=@missingId,@ref=@ref,@refUsed=@refUsed;
            IF @expected IS NULL SET @pass=1;
            SET @msg=CASE WHEN @pass=1 THEN N'Chấp nhận đúng 1 dòng' ELSE N'Lệnh không hợp lệ được chấp nhận' END;
        END TRY
        BEGIN CATCH
            SET @err=ERROR_NUMBER(); SET @msg=ERROR_MESSAGE();
            -- Không thể tiếp tục savepoint nếu giao dịch đã bị hủy/không thể commit.
            IF XACT_STATE()<>1 THROW;
            IF @err=@expected AND
               (CHARINDEX(NCHAR(39)+@obj+NCHAR(39),@msg)>0 OR CHARINDEX(NCHAR(34)+@obj+NCHAR(34),@msg)>0)
                SET @pass=1;
        END CATCH;
        ROLLBACK TRANSACTION TestCase;
        INSERT @results VALUES (@i,@name,CASE WHEN @pass=1 THEN 'PASS' ELSE 'FAIL' END,
            CONCAT(N'Mong đợi: ',COALESCE(CONVERT(NVARCHAR(12),@expected),N'chấp nhận'),N' ',COALESCE(@obj,N''),N'; thực tế: ',COALESCE(CONVERT(NVARCHAR(12),@err),N'không lỗi'),N' - ',@msg));
        SET @i+=1;
    END;
    ROLLBACK TRANSACTION;
    SELECT id,Ten,KetQua,ChiTiet FROM @results ORDER BY id;
    SELECT COUNT(*) AS TongSo, SUM(CASE WHEN KetQua='PASS' THEN 1 ELSE 0 END) AS SoPass,
           SUM(CASE WHEN KetQua='FAIL' THEN 1 ELSE 0 END) AS SoFail FROM @results;
    IF EXISTS (SELECT 1 FROM @results WHERE KetQua='FAIL') THROW 51003,N'Có ca kiểm thử thất bại.',1;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT>0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
