USE CSDLNC_FITLIFE_HUB
/* Lịch hẹn PT và check-in: LICHHEN, CHECKIN
   Chạy cuối cùng, sau 05 (tham chiếu SOHUU_GOI). CHECKIN có khóa chính phức hợp (MaCheckIn, MaCN).
   Chỉ có khóa, CHECK, UNIQUE nghiệp vụ; chưa có chỉ mục tối ưu (để đo mốc ban đầu).
   Chạy lại được nhiều lần: bảng/chỉ mục đã có thì bỏ qua. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.LICHHEN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LICHHEN (
        MaLichHen        BIGINT        NOT NULL,
        MaPT             VARCHAR(20)   NOT NULL,
        MaCN             VARCHAR(20)   NOT NULL,
        MaSoHuuGoi       BIGINT        NOT NULL,
        ThoiGianBatDau   DATETIME2(0)  NOT NULL,
        ThoiGianKetThuc  DATETIME2(0)  NOT NULL,
        TrangThai        NVARCHAR(30)  NOT NULL,
        MocXacNhanKQ     DATETIME2(0)  NULL,
        DiemDanhGia      SMALLINT      NULL,
        ThoiDiemDanhGia  DATETIME2(0)  NULL,
        CONSTRAINT PK_LICHHEN PRIMARY KEY (MaLichHen),
        CONSTRAINT FK_LICHHEN_NHANVIEN FOREIGN KEY (MaPT)       REFERENCES NHANVIEN (MaNhanVien),
        CONSTRAINT FK_LICHHEN_CHINHANH FOREIGN KEY (MaCN)       REFERENCES CHINHANH (MaCN),
        CONSTRAINT FK_LICHHEN_SOHUU_GOI FOREIGN KEY (MaSoHuuGoi) REFERENCES SOHUU_GOI (MaSoHuuGoi),
        -- LG20: khoảng giờ hợp lệ
        CONSTRAINT CK_LICHHEN_KhoangGio CHECK (ThoiGianBatDau < ThoiGianKetThuc),
        CONSTRAINT CK_LICHHEN_TrangThai CHECK (TrangThai IN (N'Đã đặt', N'Đã hoàn thành', N'Hủy')),
        -- LG23: Đã đặt thì chưa có mốc xác nhận; Đã hoàn thành phải có mốc và không trước giờ kết thúc
        CONSTRAINT CK_LICHHEN_MocXacNhan CHECK (
            (TrangThai = N'Đã đặt' AND MocXacNhanKQ IS NULL)
            OR (TrangThai = N'Đã hoàn thành' AND MocXacNhanKQ IS NOT NULL AND MocXacNhanKQ >= ThoiGianKetThuc)
            OR (TrangThai = N'Hủy')
        ),
        -- LG24: điểm và thời điểm đánh giá cùng NULL hoặc cùng có; điểm 1-5; chỉ cho buổi đã hoàn thành
        CONSTRAINT CK_LICHHEN_DanhGia_Cap CHECK (
            (DiemDanhGia IS NULL AND ThoiDiemDanhGia IS NULL)
            OR (DiemDanhGia IS NOT NULL AND ThoiDiemDanhGia IS NOT NULL)
        ),
        CONSTRAINT CK_LICHHEN_DiemDanhGia CHECK (DiemDanhGia IS NULL OR DiemDanhGia BETWEEN 1 AND 5),
        CONSTRAINT CK_LICHHEN_DanhGia_HoanThanh CHECK (
            DiemDanhGia IS NULL
            OR (TrangThai = N'Đã hoàn thành' AND ThoiDiemDanhGia >= MocXacNhanKQ)
        )
    );
END;
GO

IF OBJECT_ID(N'dbo.CHECKIN', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.CHECKIN (
        MaCheckIn            BIGINT        NOT NULL,
        MaHoiVien            BIGINT        NOT NULL,
        MaCN                 VARCHAR(20)   NOT NULL,
        ThoiGianVao          DATETIME2(0)  NOT NULL,
        ThoiGianRa           DATETIME2(0)  NULL,
        MaThietBi            VARCHAR(50)   NOT NULL,
        TrangThaiLuot        NVARCHAR(20)  NOT NULL,
        MaNhanVienXuLy       VARCHAR(20)   NULL,
        ThoiDiemXuLyThuCong  DATETIME2(0)  NULL,
        MaSoHuuSpa           BIGINT        NULL,
        CONSTRAINT PK_CHECKIN PRIMARY KEY (MaCheckIn, MaCN),
        CONSTRAINT FK_CHECKIN_HOIVIEN   FOREIGN KEY (MaHoiVien)      REFERENCES HOIVIEN (MaHoiVien),
        CONSTRAINT FK_CHECKIN_CHINHANH  FOREIGN KEY (MaCN)           REFERENCES CHINHANH (MaCN),
        CONSTRAINT FK_CHECKIN_NHANVIEN  FOREIGN KEY (MaNhanVienXuLy) REFERENCES NHANVIEN (MaNhanVien),
        CONSTRAINT FK_CHECKIN_SOHUU_GOI FOREIGN KEY (MaSoHuuSpa)     REFERENCES SOHUU_GOI (MaSoHuuGoi),
        CONSTRAINT CK_CHECKIN_TrangThai CHECK (TrangThaiLuot IN (N'Đang mở', N'Đã đóng')),
        -- LG25: giờ ra không trước giờ vào
        CONSTRAINT CK_CHECKIN_GioRa CHECK (ThoiGianRa IS NULL OR ThoiGianRa >= ThoiGianVao),
        -- LG25: Đang mở thì chưa có giờ ra; có giờ ra thì phải Đã đóng
        CONSTRAINT CK_CHECKIN_VongDoi CHECK (
            (TrangThaiLuot = N'Đang mở' AND ThoiGianRa IS NULL)
            OR (TrangThaiLuot = N'Đã đóng')
        ),
        -- LG27: người xử lý và thời điểm xử lý cùng NULL hoặc cùng có
        CONSTRAINT CK_CHECKIN_XuLy_Cap CHECK (
            (MaNhanVienXuLy IS NULL AND ThoiDiemXuLyThuCong IS NULL)
            OR (MaNhanVienXuLy IS NOT NULL AND ThoiDiemXuLyThuCong IS NOT NULL)
        ),
        -- LG27: thời điểm xử lý không trước giờ vào
        CONSTRAINT CK_CHECKIN_XuLy_ThoiDiem CHECK (ThoiDiemXuLyThuCong IS NULL OR ThoiDiemXuLyThuCong >= ThoiGianVao),
        -- LG25/LG27: Đã đóng mà thiếu giờ ra thì bắt buộc có xử lý thủ công
        CONSTRAINT CK_CHECKIN_ThieuGioRa CHECK (
            NOT (TrangThaiLuot = N'Đã đóng' AND ThoiGianRa IS NULL)
            OR (MaNhanVienXuLy IS NOT NULL AND ThoiDiemXuLyThuCong IS NOT NULL)
        )
    );
END;
GO

