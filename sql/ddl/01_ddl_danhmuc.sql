IF DB_ID(N'CSDLNC_FITLIFE_HUB') IS NULL CREATE DATABASE CSDLNC_FITLIFE_HUB;
GO
USE CSDLNC_FITLIFE_HUB;
GO
/* Danh mục dùng chung: CHINHANH, DICHVU, CUNGCAP_DICHVU, GOIDICHVU, GOI_DICHVU, SANPHAM, TONKHO
   Chạy đầu tiên, không phụ thuộc file nào.
   Chỉ có khóa, CHECK, UNIQUE nghiệp vụ; chưa có chỉ mục tối ưu (để đo mốc ban đầu).
   Chạy lại được nhiều lần: bảng/chỉ mục đã có thì bỏ qua. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.CHINHANH', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHINHANH (
        MaCN          VARCHAR(20)   NOT NULL,
        TenCN         NVARCHAR(150) NOT NULL,
        DiaChi        NVARCHAR(300) NOT NULL,
        SDT           VARCHAR(20)   NOT NULL,
        GioMoCua      TIME(0)       NOT NULL,
        GioDongCua    TIME(0)       NOT NULL,
        SucChuaToiDa  INT           NOT NULL,
        CONSTRAINT PK_CHINHANH PRIMARY KEY (MaCN),
        CONSTRAINT CK_CHINHANH_SucChua CHECK (SucChuaToiDa > 0)
    );
END;
GO

-- P2.01 (Hoàng): CK_CHINHANH_GioMoDong - giờ mở cửa trước giờ đóng cửa (giả định: không có chi nhánh mở qua nửa đêm; GĐ1 không nêu).
-- CHINHANH.csv thỏa (12/12 dòng). Bảng đã có từ lần chạy trước thì thêm CHECK ở đây.
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_CHINHANH_GioMoDong' AND parent_object_id = OBJECT_ID(N'dbo.CHINHANH'))
    ALTER TABLE dbo.CHINHANH ADD CONSTRAINT CK_CHINHANH_GioMoDong CHECK (GioMoCua < GioDongCua);
GO

IF OBJECT_ID(N'dbo.DICHVU', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DICHVU (
        MaDV    VARCHAR(20)   NOT NULL,
        TenDV   NVARCHAR(150) NOT NULL,
        LoaiDV  NVARCHAR(50)  NOT NULL,
        CONSTRAINT PK_DICHVU PRIMARY KEY (MaDV)
    );
END;
GO

IF OBJECT_ID(N'dbo.CUNGCAP_DICHVU', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CUNGCAP_DICHVU (
        MaCN  VARCHAR(20) NOT NULL,
        MaDV  VARCHAR(20) NOT NULL,
        CONSTRAINT PK_CUNGCAP_DICHVU PRIMARY KEY (MaCN, MaDV),
        CONSTRAINT FK_CUNGCAP_DICHVU_CHINHANH FOREIGN KEY (MaCN) REFERENCES CHINHANH (MaCN),
        CONSTRAINT FK_CUNGCAP_DICHVU_DICHVU   FOREIGN KEY (MaDV) REFERENCES DICHVU (MaDV)
    );
END;
GO

IF OBJECT_ID(N'dbo.GOIDICHVU', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.GOIDICHVU (
        MaGoi          VARCHAR(20)    NOT NULL,
        TenGoi         NVARCHAR(150)  NOT NULL,
        Loai           NVARCHAR(50)   NOT NULL,
        GiaTriThoiHan  INT            NOT NULL,
        DonViThoiHan   VARCHAR(10)    NOT NULL,
        SoBuoi         INT            NULL,
        GiaTien        DECIMAL(19,0)  NOT NULL,
        CONSTRAINT PK_GOIDICHVU PRIMARY KEY (MaGoi),
        CONSTRAINT CK_GOIDICHVU_Loai         CHECK (Loai IN (N'Gym', N'Yoga', N'PT', N'Spa')),
        CONSTRAINT CK_GOIDICHVU_GiaTriThoiHan CHECK (GiaTriThoiHan > 0),
        CONSTRAINT CK_GOIDICHVU_DonViThoiHan CHECK (DonViThoiHan IN ('NGAY', 'THANG', 'NAM')),
        CONSTRAINT CK_GOIDICHVU_SoBuoi       CHECK (SoBuoi IS NULL OR SoBuoi > 0),
        CONSTRAINT CK_GOIDICHVU_GiaTien      CHECK (GiaTien >= 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.GOI_DICHVU', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.GOI_DICHVU (
        MaGoi  VARCHAR(20) NOT NULL,
        MaDV   VARCHAR(20) NOT NULL,
        CONSTRAINT PK_GOI_DICHVU PRIMARY KEY (MaGoi, MaDV),
        CONSTRAINT FK_GOI_DICHVU_GOIDICHVU FOREIGN KEY (MaGoi) REFERENCES GOIDICHVU (MaGoi),
        CONSTRAINT FK_GOI_DICHVU_DICHVU    FOREIGN KEY (MaDV)  REFERENCES DICHVU (MaDV)
    );
END;
GO

IF OBJECT_ID(N'dbo.SANPHAM', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.SANPHAM (
        MaSP     VARCHAR(20)    NOT NULL,
        TenSP    NVARCHAR(150)  NOT NULL,
        Loai     NVARCHAR(50)   NOT NULL,
        GiaTien  DECIMAL(19,0)  NOT NULL,
        CONSTRAINT PK_SANPHAM PRIMARY KEY (MaSP),
        CONSTRAINT CK_SANPHAM_GiaTien CHECK (GiaTien >= 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.TONKHO', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.TONKHO (
        MaCN           VARCHAR(20) NOT NULL,
        MaSP           VARCHAR(20) NOT NULL,
        SoLuongHienCo  INT         NOT NULL,
        CONSTRAINT PK_TONKHO PRIMARY KEY (MaCN, MaSP),
        CONSTRAINT FK_TONKHO_CHINHANH FOREIGN KEY (MaCN) REFERENCES CHINHANH (MaCN),
        CONSTRAINT FK_TONKHO_SANPHAM  FOREIGN KEY (MaSP) REFERENCES SANPHAM (MaSP),
        CONSTRAINT CK_TONKHO_SoLuong CHECK (SoLuongHienCo >= 0)
    );
END;
GO

