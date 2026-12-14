/* Nhân viên và lịch sử công tác: NHANVIEN, LICHSU_CONGTAC
   Chạy sau 01 (tham chiếu CHINHANH).
   Chỉ có khóa, CHECK, UNIQUE nghiệp vụ; chưa có chỉ mục tối ưu (để đo mốc ban đầu).
   Chạy lại được nhiều lần: bảng/chỉ mục đã có thì bỏ qua. */
USE CSDLNC_FITLIFE_HUB

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.NHANVIEN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.NHANVIEN (
        MaNhanVien  VARCHAR(20)    NOT NULL,
        HoTen       NVARCHAR(100)  NOT NULL,
        SDT         VARCHAR(20)    NOT NULL,
        ChucVu      NVARCHAR(30)   NOT NULL,
        LuongCoBan  DECIMAL(19,0)  NOT NULL,
        CONSTRAINT PK_NHANVIEN PRIMARY KEY (MaNhanVien),
        CONSTRAINT CK_NHANVIEN_ChucVu    CHECK (ChucVu IN (N'PT', N'Lễ tân', N'Quản lý', N'Bán hàng')),
        CONSTRAINT CK_NHANVIEN_LuongCoBan CHECK (LuongCoBan >= 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.LICHSU_CONGTAC', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LICHSU_CONGTAC (
        MaNhanVien       VARCHAR(20)  NOT NULL,
        ThoiDiemBatDau   DATETIME2(0) NOT NULL,
        ThoiDiemKetThuc  DATETIME2(0) NULL,
        MaCN             VARCHAR(20)  NOT NULL,
        CONSTRAINT PK_LICHSU_CONGTAC PRIMARY KEY (MaNhanVien, ThoiDiemBatDau),
        CONSTRAINT FK_LICHSU_CONGTAC_NHANVIEN FOREIGN KEY (MaNhanVien) REFERENCES NHANVIEN (MaNhanVien),
        CONSTRAINT FK_LICHSU_CONGTAC_CHINHANH FOREIGN KEY (MaCN)       REFERENCES CHINHANH (MaCN),
        CONSTRAINT CK_LICHSU_CONGTAC_Khoang CHECK (ThoiDiemKetThuc IS NULL OR ThoiDiemKetThuc > ThoiDiemBatDau)
    );
END;
GO

