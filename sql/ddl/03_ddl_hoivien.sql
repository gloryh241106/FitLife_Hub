USE CSDLNC_FITLIFE_HUB

/* Hội viên và quy tắc xếp hạng: QUYTAC_HANG, HOIVIEN
   Chạy sau 02. Phải chạy trước 04 vì HOADON tham chiếu HOIVIEN.
   Chỉ có khóa, CHECK, UNIQUE nghiệp vụ; chưa có chỉ mục tối ưu (để đo mốc ban đầu).
   Chạy lại được nhiều lần: bảng/chỉ mục đã có thì bỏ qua. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.QUYTAC_HANG', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.QUYTAC_HANG
    (
        TenHang       NVARCHAR(20)  NOT NULL,
        NguongChiTieu DECIMAL(19,0) NOT NULL,
        CONSTRAINT PK_QUYTAC_HANG PRIMARY KEY (TenHang),
        CONSTRAINT UQ_QUYTAC_HANG_Nguong UNIQUE (NguongChiTieu),
        CONSTRAINT CK_QUYTAC_HANG_Ten CHECK (TenHang IN (N'Silver', N'Gold', N'Platinum')),
        CONSTRAINT CK_QUYTAC_HANG_Nguong CHECK (NguongChiTieu >= 0)
    );
END;
GO

IF OBJECT_ID(N'dbo.HOIVIEN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HOIVIEN
    (
        MaHoiVien          BIGINT        NOT NULL,
        CCCD               VARCHAR(20)   NULL,
        HoTen              NVARCHAR(100) NOT NULL,
        GioiTinh           NVARCHAR(20)  NULL,
        NgaySinh           DATE          NULL,
        NgayDangKy         DATE          NOT NULL,
        SDT                VARCHAR(20)   NOT NULL,
        Email              NVARCHAR(254) NULL,
        DiemLoyalty        BIGINT        NOT NULL CONSTRAINT DF_HOIVIEN_Diem DEFAULT 0,
        TongChiTieu12Thang DECIMAL(19,0) NOT NULL CONSTRAINT DF_HOIVIEN_ChiTieu DEFAULT 0,
        MocCapNhatLoyalty  DATETIME2(0)  NOT NULL CONSTRAINT DF_HOIVIEN_Moc DEFAULT SYSDATETIME(),
        CONSTRAINT PK_HOIVIEN PRIMARY KEY (MaHoiVien),
        CONSTRAINT CK_HOIVIEN_NgaySinh CHECK (NgaySinh IS NULL OR NgaySinh <= NgayDangKy),
        CONSTRAINT CK_HOIVIEN_Diem CHECK (DiemLoyalty >= 0),
        CONSTRAINT CK_HOIVIEN_ChiTieu CHECK (TongChiTieu12Thang >= 0)
    );
END;
GO

/* CCCD được để trống, chỉ phải duy nhất khi có giá trị (GT13) */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UQ_HOIVIEN_CCCD' AND object_id = OBJECT_ID(N'dbo.HOIVIEN'))
    CREATE UNIQUE INDEX UQ_HOIVIEN_CCCD ON dbo.HOIVIEN (CCCD) WHERE CCCD IS NOT NULL;
GO

/* Dữ liệu cố định của quy tắc xếp hạng (3 hạng) */
IF NOT EXISTS (SELECT 1 FROM dbo.QUYTAC_HANG)
    INSERT INTO dbo.QUYTAC_HANG (TenHang, NguongChiTieu)
    VALUES (N'Silver', 0), (N'Gold', 10000000), (N'Platinum', 20000000);
GO
