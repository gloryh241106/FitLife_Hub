// These responses illustrate UI contracts only; never use them as SQL evidence.
const table = (rows, columns = Object.keys(rows[0] || {})) => ({ columns, rows, totalRows: rows.length, truncated: false });
const products = [
  { MaSP: 'SP01', TenSP: 'Sản phẩm minh họa 01', Loai: 'Dinh dưỡng', GiaTien: 200000 },
  { MaSP: 'SP03', TenSP: 'Sản phẩm minh họa 03', Loai: 'Phụ kiện', GiaTien: 200000 },
  { MaSP: 'SP12', TenSP: 'Sản phẩm minh họa 12', Loai: 'Đồ uống', GiaTien: 140000 },
];


// Ngưỡng hạng minh họa theo QUYTAC_HANG (0 / 10.000.000 / 20.000.000); SQL thật dùng dbo.fn_XepHang.
const rank = total => total >= 20000000 ? 'Platinum' : total >= 10000000 ? 'Gold' : 'Silver';
const member = (id, name, total, points) => ({ MaHoiVien: String(id), HoTen: name, CCCD: String(id).padStart(12, '0'), GioiTinh: 'Nữ', NgaySinh: '1995-05-05', NgayDangKy: '2026-01-10', SDT: String(id).padStart(10, '0'), Email: `hv${id}@example.invalid`, DiemLoyalty: points, TongChiTieu12Thang: total, Hang: rank(total) });

export function createMockAdapter() {
  const rowsOf = {
    members: [member(1, 'Hội viên minh họa 01', 0, 0), member(2, 'Hội viên minh họa 02', 9800000, 98), member(3, 'Hội viên minh họa 03', 20000000, 200)],
    branches: ['01', '02'].map(n => ({ MaCN: `CN${n}`, TenCN: `Chi nhánh minh họa ${n}`, DiaChi: 'Địa chỉ minh họa', SDT: `02000000${n}`, GioMoCua: '06:00', GioDongCua: '23:00', SucChuaToiDa: 100 })),
    employees: [{ MaNhanVien: 'NV007', HoTen: 'PT minh họa', SDT: '0201000007', ChucVu: 'PT', LuongCoBan: 9000000, MaCN: 'CN01' }],
  };
  return {
    async health() { return { connected: false, source: 'mock', message: 'Dữ liệu minh họa, chưa kết nối SQL Server.' }; },
    async execute(scenario, mode, params) {
      if (scenario.id === 'HD') {
        const amount = BigInt(params.SoLuong * params.DonGia);
        const discount = (amount * BigInt(Math.round(params.TyLeGiamGia * 100)) + 5000n) / 10000n;
        return [table([{ MaHoaDon: params.MaHoaDon, KetQuaThanhToan: 'Chưa thanh toán', ThanhTien: Number(amount - discount) }])];
      }
      if (['KB01', 'KB09'].includes(scenario.id)) return [table([{ MaCheckIn: params.MaCheckIn, MaCN: params.MaCN, KetQua: 'Đã ghi nhận' }])];
      if (scenario.id === 'KB02') return [table([{ MaLichHen: params.MaLichHen, KetQua: 'Đã đặt lịch' }])];
      if (['KB03', 'KB04'].includes(scenario.id)) return [table([{ DaApDung: 1, TrangThai: 'THANH_CONG', SoLanThuLai: 0 }])];
      if (scenario.id === 'KB05') return [table([
        { MaCN: params.MaCN || 'CN01', TenCN: 'Chi nhánh minh họa', Ngay: params.TuNgay, Gio: 17, TongGiayCoMat: 126000, SucChuaToiDa: 100, TyLeLapDay: 35, SoLuotThieuGioRa: 1 },
        { MaCN: params.MaCN || 'CN01', TenCN: 'Chi nhánh minh họa', Ngay: params.TuNgay, Gio: 18, TongGiayCoMat: 201600, SucChuaToiDa: 100, TyLeLapDay: 56, SoLuotThieuGioRa: 0 },
      ])];
      if (scenario.id === 'KB06') return [table([{ Ky: params.TuNgay, MaCN: params.MaCN, TenCN: params.MaCN ? 'Chi nhánh minh họa' : 'Toàn công ty (minh họa)', DoanhThu: 4800000, SoHoaDon: 30 }])];
      if (scenario.id === 'KB07') {
        const sets = [table([{ MaPT: params.MaPT || 'NV007', HoTen: 'PT minh họa', MaCNCongTac: 'CN01', TenCN: 'Chi nhánh minh họa', SoBuoi: 3, SoBuoiDayNoiKhac: 1, TienHoaHong: 3 * params.DonGiaBuoi }]), table([], ['MaLichHen', 'MaPT', 'MaCNDay', 'ThoiGianBatDau', 'SoKhoangKhop'])];
        return params.KetQua === 1 ? [sets[0]] : params.KetQua === 2 ? [sets[1]] : sets;
      }
      if (scenario.id === 'KB08') return [table([{ SoHoaDon: 30, DoanhThu: 4800000 }]), table([{ PhuongThucThanhToan: 'VNPay', SoHoaDon: 30, DoanhThu: 4800000 }])];
      return [table([{ DaApDung: 1 }])];
    },
    async catalog({ kind, page, pageSize, search }) {
      const source = rowsOf[kind] ? rowsOf[kind] : kind === 'stock' ? products.map((p, i) => ({ MaCN: 'CN01', MaSP: p.MaSP, TenSP: p.TenSP, SoLuongHienCo: [30, 1, 109][i] })) : products;
      const filtered = source.filter(row => Object.values(row).join(' ').toLocaleLowerCase('vi').includes(search.toLocaleLowerCase('vi')));
      return { ...table(filtered.slice((page - 1) * pageSize, page * pageSize)), totalRows: filtered.length, page, pageSize };
    },
    async writeCatalog({ kind, action, key, values }) {
      const rows = rowsOf[kind];
      const index = rows.findIndex(row => row[key] === values[key]);
      if (action === 'insert') {
        if (index >= 0) throw Object.assign(new Error('Trùng khóa chính.'), { number: 2627 });
        rows.push(kind === 'members' ? { ...values, DiemLoyalty: 0, TongChiTieu12Thang: 0, Hang: rank(0) } : values);
      } else {
        if (index < 0) throw Object.assign(new Error('Không tìm thấy mã cần sửa hoặc xóa.'), { number: 50090 });
        if (action === 'update') Object.assign(rows[index], values); else rows.splice(index, 1);
      }
    },
    async close() {},
  };
}
