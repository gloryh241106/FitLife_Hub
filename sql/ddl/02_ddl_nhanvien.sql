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

-- P2.01 (Hoàng): LG30 (phần 2) - mỗi nhân viên tối đa một khoảng công tác đang mở. UNIQUE có lọc: là ràng buộc nghiệp vụ, không phải chỉ mục tối ưu.
-- (Cần QUOTED_IDENTIFIER ON: đã SET ở đầu file; chạy bằng sqlcmd thì thêm -I.)
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'UX_LICHSU_CONGTAC_MaNhanVien_DangMo' AND object_id = OBJECT_ID(N'dbo.LICHSU_CONGTAC'))
    CREATE UNIQUE INDEX UX_LICHSU_CONGTAC_MaNhanVien_DangMo
        ON dbo.LICHSU_CONGTAC (MaNhanVien)
        WHERE ThoiDiemKetThuc IS NULL;
GO

/* P2.01 (Hoàng): LG30 (phần 3) - các khoảng công tác của cùng nhân viên không giao nhau (khoảng nửa mở [bắt đầu, kết thúc), NULL = đang mở).
   Dùng trigger AFTER INSERT, UPDATE (CHECK + hàm chậm và không thấy dòng khác). Chỉ xét nhân viên trong inserted.
   Vi phạm: ROLLBACK rồi THROW 50030.
   LƯU Ý: BULK INSERT/bcp mặc định không chạy trigger (không dùng FIRE_TRIGGERS); khi đó chỉ còn index UNIQUE có lọc ở trên chặn "quá 1 khoảng mở",
   còn chồng lấn phải kiểm bằng truy vấn sau khi nạp (LICHSU_CONGTAC.csv đã kiểm sạch). */
CREATE OR ALTER TRIGGER dbo.trg_LICHSU_CONGTAC_KhongChongLan
ON dbo.LICHSU_CONGTAC
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM dbo.LICHSU_CONGTAC AS a
        JOIN dbo.LICHSU_CONGTAC AS b
          ON  b.MaNhanVien = a.MaNhanVien
          AND b.ThoiDiemBatDau <> a.ThoiDiemBatDau
        WHERE a.MaNhanVien IN (SELECT MaNhanVien FROM inserted)
          AND a.ThoiDiemBatDau < ISNULL(b.ThoiDiemKetThuc, '9999-12-31')
          AND b.ThoiDiemBatDau < ISNULL(a.ThoiDiemKetThuc, '9999-12-31')
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50030, N'LG30: khoảng công tác của nhân viên bị chồng lấn.', 1;
    END
END;
GO
