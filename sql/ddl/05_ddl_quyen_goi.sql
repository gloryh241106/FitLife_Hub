USE CSDLNC_FITLIFE_HUB
/* Quyền sử dụng gói: DIEUKIEN_CAPGOI, SOHUU_GOI, QUYEN_DICHVU
   Chạy sau 04 (tham chiếu CHITIET_HOADON) và 01 (tham chiếu DICHVU).
   Chỉ có khóa, CHECK, UNIQUE nghiệp vụ; chưa có chỉ mục tối ưu (để đo mốc ban đầu).
   Chạy lại được nhiều lần: bảng/chỉ mục đã có thì bỏ qua. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.DIEUKIEN_CAPGOI', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DIEUKIEN_CAPGOI
    (
        MaChiTiet      BIGINT       NOT NULL,
        ThoiDiemBatDau DATETIME2(0) NOT NULL,
        ThoiDiemHetHan DATETIME2(0) NOT NULL,
        SoBuoiDuocCap  INT          NULL,
        CONSTRAINT PK_DIEUKIEN_CAPGOI PRIMARY KEY (MaChiTiet),
        CONSTRAINT FK_DIEUKIEN_CAPGOI_CHITIET FOREIGN KEY (MaChiTiet)
            REFERENCES dbo.CHITIET_HOADON (MaChiTiet),
        CONSTRAINT CK_DIEUKIEN_CAPGOI_ThoiHan CHECK (ThoiDiemHetHan > ThoiDiemBatDau),
        CONSTRAINT CK_DIEUKIEN_CAPGOI_SoBuoi CHECK (SoBuoiDuocCap IS NULL OR SoBuoiDuocCap > 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.SOHUU_GOI', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SOHUU_GOI
    (
        MaSoHuuGoi BIGINT NOT NULL,
        MaChiTiet  BIGINT NOT NULL,
        CONSTRAINT PK_SOHUU_GOI PRIMARY KEY (MaSoHuuGoi),
        CONSTRAINT FK_SOHUU_GOI_DIEUKIEN FOREIGN KEY (MaChiTiet)
            REFERENCES dbo.DIEUKIEN_CAPGOI (MaChiTiet)
    );
END;
GO

IF OBJECT_ID(N'dbo.QUYEN_DICHVU', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.QUYEN_DICHVU
    (
        MaSoHuuGoi BIGINT      NOT NULL,
        MaDV       VARCHAR(20) NOT NULL,
        CONSTRAINT PK_QUYEN_DICHVU PRIMARY KEY (MaSoHuuGoi, MaDV),
        CONSTRAINT FK_QUYEN_DICHVU_SOHUU FOREIGN KEY (MaSoHuuGoi)
            REFERENCES dbo.SOHUU_GOI (MaSoHuuGoi),
        CONSTRAINT FK_QUYEN_DICHVU_DICHVU FOREIGN KEY (MaDV)
            REFERENCES dbo.DICHVU (MaDV)
    );
END;
GO

