// Trường nhập của danh mục cho phép thêm/sửa/xóa (P4.03). Tên trường trùng tên cột.
const code = (name, label) => ({ name, label, type: 'varchar', length: 20, pattern: '[A-Za-z0-9_\\-]+', hint: 'chỉ gồm chữ, số, dấu - hoặc _', createOnly: true });
const phone = { name: 'SDT', label: 'Số điện thoại', type: 'varchar', length: 20, pattern: '[0-9]{8,15}', hint: 'chỉ gồm 8–15 chữ số' };
const time = (name, label, value) => ({ name, label, type: 'varchar', length: 5, input: 'time', default: value, pattern: '([01][0-9]|2[0-3]):[0-5][0-9]', hint: 'có dạng giờ:phút' });

const optional = field => ({ ...field, nullable: true });

export const editableCatalogs = {
  // P4.04: hồ sơ hội viên. DiemLoyalty, TongChiTieu12Thang, MocCapNhatLoyalty do KB10 cập nhật, không nhập tay (DDL có DEFAULT 0 | 0 | SYSDATETIME()).
  members: {
    title: 'hội viên', key: 'MaHoiVien',
    fields: [
      { name: 'MaHoiVien', label: 'Mã hội viên', type: 'bigint', createOnly: true, pattern: '[0-9]{1,19}', hint: 'chỉ gồm chữ số' },
      { name: 'HoTen', label: 'Họ tên', type: 'nvarchar', length: 100 },
      optional({ name: 'CCCD', label: 'CCCD', type: 'varchar', length: 20 }),
      optional({ name: 'GioiTinh', label: 'Giới tính', type: 'nvarchar', length: 20, options: ['Nam', 'Nữ'] }),
      optional({ name: 'NgaySinh', label: 'Ngày sinh', type: 'date' }),
      { name: 'NgayDangKy', label: 'Ngày đăng ký', type: 'date' },
      phone,
      optional({ name: 'Email', label: 'Email', type: 'nvarchar', length: 254 }),
    ],
  },
  branches: {
    title: 'chi nhánh', key: 'MaCN',
    fields: [
      code('MaCN', 'Mã chi nhánh'),
      { name: 'TenCN', label: 'Tên chi nhánh', type: 'nvarchar', length: 150 },
      { name: 'DiaChi', label: 'Địa chỉ', type: 'nvarchar', length: 300 },
      phone, time('GioMoCua', 'Giờ mở cửa', '06:00'), time('GioDongCua', 'Giờ đóng cửa', '23:00'),
      { name: 'SucChuaToiDa', label: 'Sức chứa tối đa', type: 'int', min: 1 },
    ],
  },
  employees: {
    title: 'nhân viên', key: 'MaNhanVien',
    fields: [
      code('MaNhanVien', 'Mã nhân viên'),
      { name: 'HoTen', label: 'Họ tên', type: 'nvarchar', length: 100 },
      phone,
      { name: 'ChucVu', label: 'Chức vụ', type: 'nvarchar', length: 30, default: 'PT', options: ['PT', 'Lễ tân', 'Quản lý', 'Bán hàng'] },
      { name: 'LuongCoBan', label: 'Lương cơ bản (đồng)', type: 'money' },
      // LG31: tiếp nhận nhân viên phải có khoảng công tác ban đầu; đổi nơi công tác là điều chuyển (CN21), không sửa ở đây.
      { ...code('MaCN', 'Mã chi nhánh nhận việc'), default: 'CN01' },
    ],
  },
};
