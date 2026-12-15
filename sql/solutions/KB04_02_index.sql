USE CSDLNC_FITLIFE_HUB;
GO
/* KB04 sửa tính đúng đắn bằng atomic UPDATE, không phụ thuộc index tối ưu.
   PK_TONKHO(MaCN, MaSP), PK_HOADON, UNIQUE nguồn và CHECK tồn >= 0 đã ở DDL.
   Không tắt CHECK để tạo bằng chứng tồn âm, không thêm trigger tự trừ tồn.
   Index phủ dùng chung nếu cần tải KB03: chạy KB03_02_index.sql sau khi đo Base. */
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints
               WHERE parent_object_id = OBJECT_ID(N'dbo.TONKHO')
                 AND name = N'CK_TONKHO_SoLuong' AND is_disabled = 0 AND is_not_trusted = 0)
    THROW 51000, N'Cần CHECK CK_TONKHO_SoLuong đang bật và trusted.', 1;
SELECT name, is_disabled, is_not_trusted FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID(N'dbo.TONKHO');
GO
