// These responses illustrate UI contracts only; never use them as SQL evidence.
const table = (rows, columns = Object.keys(rows[0] || {})) => ({ columns, rows, totalRows: rows.length, truncated: false });
const products = [
  { MaSP: 'SP01', TenSP: 'Sản phẩm minh họa 01', Loai: 'Dinh dưỡng', GiaTien: 200000 },
  { MaSP: 'SP03', TenSP: 'Sản phẩm minh họa 03', Loai: 'Phụ kiện', GiaTien: 200000 },
  { MaSP: 'SP12', TenSP: 'Sản phẩm minh họa 12', Loai: 'Đồ uống', GiaTien: 140000 },
];
const branches = [{ MaCN: 'CN01', TenCN: 'Chi nhánh minh họa 01' }, { MaCN: 'CN02', TenCN: 'Chi nhánh minh họa 02' }];

export function createMockAdapter() {
  return {
    async health() { return { connected: false, source: 'mock', message: 'Dữ liệu minh họa, chưa kết nối SQL Server.' }; },
    async execute(scenario, mode, params) {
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
      const source = kind === 'branches' ? branches : kind === 'stock' ? products.map((p, i) => ({ MaCN: 'CN01', MaSP: p.MaSP, TenSP: p.TenSP, SoLuongHienCo: [30, 1, 109][i] })) : products;
      const filtered = source.filter(row => Object.values(row).join(' ').toLocaleLowerCase('vi').includes(search.toLocaleLowerCase('vi')));
      return { ...table(filtered.slice((page - 1) * pageSize, page * pageSize)), totalRows: filtered.length, page, pageSize };
    },
    async close() {},
  };
}
