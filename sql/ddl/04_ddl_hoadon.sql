USE CSDLNC_FITLIFE_HUB

/* Hóa đơn và chi tiết hóa đơn: HOADON, CHITIET_HOADON
   Chạy sau 03. Có 3 chỉ mục UNIQUE nghiệp vụ (KB03, KB04); các chỉ mục tối ưu nằm ở sql/solutions, không tạo ở đây.
   Chỉ có khóa, CHECK, UNIQUE nghiệp vụ; chưa có chỉ mục tối ưu (để đo mốc ban đầu).
   Chạy lại được nhiều lần: bảng/chỉ mục đã có thì bỏ qua. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.HOADON', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HOADON (
        MaHoaDon             BIGINT        NOT NULL,
        NgayLapHoaDon        DATETIME2(0)  NOT NULL,
        MaNhanVienLap        VARCHAR(20)   NOT NULL,
        MaHoiVien            BIGINT        NOT NULL,
        MaCN                 VARCHAR(20)   NOT NULL,
        PhuongThucThanhToan  NVARCHAR(20)  NULL,
        ThoiDiemThanhToan    DATETIME2(0)  NULL,
        KetQuaThanhToan      NVARCHAR(30)  NOT NULL,
        ThamChieuNguon       VARCHAR(128)  NULL,
        CONSTRAINT PK_HOADON PRIMARY KEY (MaHoaDon),
        CONSTRAINT FK_HOADON_NHANVIEN FOREIGN KEY (MaNhanVienLap) REFERENCES dbo.NHANVIEN (MaNhanVien),
        CONSTRAINT FK_HOADON_HOIVIEN  FOREIGN KEY (MaHoiVien)     REFERENCES dbo.HOIVIEN (MaHoiVien),
        CONSTRAINT FK_HOADON_CHINHANH FOREIGN KEY (MaCN)          REFERENCES dbo.CHINHANH (MaCN),
        CONSTRAINT CK_HOADON_PhuongThuc CHECK (PhuongThucThanhToan IS NULL
                                               OR PhuongThucThanhToan IN (N'Tiền mặt', N'VNPay', N'Thẻ', N'Nội bộ')),
        CONSTRAINT CK_HOADON_KetQua CHECK (KetQuaThanhToan IN (N'Chưa thanh toán', N'Chưa xác định', N'Thất bại', N'Thành công')),
        -- LG11: khi thành công phải có phương thức, thời điểm và tham chiếu nguồn
        CONSTRAINT CK_HOADON_ThanhCong CHECK (KetQuaThanhToan <> N'Thành công'
                                              OR (PhuongThucThanhToan IS NOT NULL
                                                  AND ThoiDiemThanhToan IS NOT NULL
                                                  AND ThamChieuNguon IS NOT NULL)),
        -- LG11: thời điểm thanh toán không trước ngày lập
        CONSTRAINT CK_HOADON_ThoiDiem CHECK (ThoiDiemThanhToan IS NULL OR ThoiDiemThanhToan >= NgayLapHoaDon)
    );
END;
GO

IF OBJECT_ID(N'dbo.CHITIET_HOADON', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHITIET_HOADON (
        MaChiTiet    BIGINT         NOT NULL,
        MaHoaDon     BIGINT         NOT NULL,
        MaGoi        VARCHAR(20)    NULL,
        MaSP         VARCHAR(20)    NULL,
        SoLuong      INT            NOT NULL,
        DonGia       DECIMAL(19,0)  NOT NULL,
        TyLeGiamGia  DECIMAL(5,2)   NOT NULL CONSTRAINT DF_CHITIET_HOADON_TyLeGiamGia DEFAULT 0,
        CONSTRAINT PK_CHITIET_HOADON PRIMARY KEY (MaChiTiet),
        CONSTRAINT FK_CHITIET_HOADON_HOADON    FOREIGN KEY (MaHoaDon) REFERENCES dbo.HOADON (MaHoaDon),
        CONSTRAINT FK_CHITIET_HOADON_GOIDICHVU FOREIGN KEY (MaGoi)    REFERENCES dbo.GOIDICHVU (MaGoi),
        CONSTRAINT FK_CHITIET_HOADON_SANPHAM   FOREIGN KEY (MaSP)     REFERENCES dbo.SANPHAM (MaSP),
        CONSTRAINT CK_CHITIET_HOADON_SoLuong CHECK (SoLuong > 0),
        CONSTRAINT CK_CHITIET_HOADON_DonGia  CHECK (DonGia >= 0),
        CONSTRAINT CK_CHITIET_HOADON_TyLe    CHECK (TyLeGiamGia BETWEEN 0 AND 100),
        -- LG07: đúng một trong MaGoi / MaSP có giá trị
        CONSTRAINT CK_CHITIET_HOADON_GoiHoacSP CHECK ((MaGoi IS NOT NULL AND MaSP IS NULL)
                                                      OR (MaGoi IS NULL AND MaSP IS NOT NULL))
    );
END;
GO

/* LG08: một mã gói hoặc sản phẩm chỉ xuất hiện một lần trong mỗi hóa đơn */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_CHITIET_HOADON_MaHoaDon_MaGoi' AND object_id = OBJECT_ID(N'dbo.CHITIET_HOADON'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_CHITIET_HOADON_MaHoaDon_MaGoi
        ON dbo.CHITIET_HOADON (MaHoaDon, MaGoi) WHERE MaGoi IS NOT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_CHITIET_HOADON_MaHoaDon_MaSP' AND object_id = OBJECT_ID(N'dbo.CHITIET_HOADON'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_CHITIET_HOADON_MaHoaDon_MaSP
        ON dbo.CHITIET_HOADON (MaHoaDon, MaSP) WHERE MaSP IS NOT NULL;
GO

/* LG12: duy nhất nguồn thanh toán đã cung cấp */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_HOADON_NguonThanhToan' AND object_id = OBJECT_ID(N'dbo.HOADON'))
    CREATE UNIQUE NONCLUSTERED INDEX UX_HOADON_NguonThanhToan
        ON dbo.HOADON (PhuongThucThanhToan, ThamChieuNguon) WHERE ThamChieuNguon IS NOT NULL;
GO

/* Các quy tắc LG09, LG10, LG12 (chống áp dụng lặp), LG13, LG35, LG36, LG37 kiểm tra tại thủ tục thanh toán.
   Không dùng trigger tự trừ tồn. N'Nội bộ' được phép cho hóa đơn 0 đồng (LG37).
   Không lưu cột tổng tiền hay giảm giá dẫn xuất. */
