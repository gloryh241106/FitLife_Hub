// Server-owned allowlist. Adding one entry creates a form and an API integration point.
// Never accept procedure names or SQL text from the browser.
const field = (name, label, type, value, extra = {}) => ({ name, label, type, default: value, ...extra });
const branch = () => field('MaCN', 'Mã chi nhánh', 'varchar', 'CN01', { length: 20, nullable: true });
const dates = () => [field('TuNgay', 'Từ ngày (bao gồm)', 'date', '2026-11-01'), field('DenNgay', 'Đến ngày (không gồm)', 'date', '2026-12-01')];
const payment = (id) => [
  field('MaHoaDon', 'Mã hóa đơn đã lập', 'bigint', id === 'KB03' ? '930030001' : '930040001'),
  field('PhuongThuc', 'Phương thức thanh toán', 'nvarchar', 'VNPay', { length: 20, options: ['VNPay', 'Tiền mặt', 'Thẻ', 'Nội bộ'] }),
  field('ThamChieuNguon', 'Tham chiếu nguồn', 'varchar', `DEMO-${id}-1`, { length: 128 }),
  field('SoTienThanhToan', 'Số tiền thanh toán (đồng)', 'money', id === 'KB03' ? 160000 : 200000),
  field('ThoiDiem', 'Thời điểm mô phỏng', 'datetime', '2026-12-01T10:00:00'),
  field('DoTreMs', 'Độ trễ mô phỏng (ms)', 'int', 0, { min: 0, max: 10000 }),
];
const delay = () => field('DoTreMs', 'Độ trễ mô phỏng (ms)', 'int', 0, { min: 0, max: 10000 });
const checkIn = (maCheckIn) => [
  field('MaCheckIn', 'Mã check-in (mới)', 'bigint', maCheckIn),
  field('MaHoiVien', 'Mã hội viên', 'bigint', '1'),
  field('MaCN', 'Mã chi nhánh', 'varchar', 'CN12', { length: 20 }),
  field('MaDV', 'Mã dịch vụ', 'varchar', 'DV01', { length: 20 }),
  field('MaThietBi', 'Mã thiết bị', 'varchar', 'GATE01', { length: 50 }),
  field('MaSoHuuGoi', 'Mã quyền (bắt buộc với Spa)', 'bigint', '', { nullable: true }),
  field('ThoiGianVao', 'Giờ vào (trống = giờ máy chủ)', 'datetime', '2026-12-01T07:00:00', { nullable: true }),
];

export const scenarios = [
  { id: 'KB01', title: 'Check-in hội viên', owner: 'Trung', status: 'ready', writes: true,
    description: 'Kiểm tra quyền sử dụng dịch vụ và ghi một lượt check-in.',
    note: 'Mỗi lượt cần một mã check-in mới. Khác biệt tốc độ của KB01 đến từ chỉ mục, nên Base cũng nhanh khi CSDL đã có chỉ mục.',
    procedures: { Base: 'dbo.usp_KB01_Base', Opt: 'dbo.usp_KB01_Opt' }, fields: checkIn('750001') },
  { id: 'KB02', title: 'Đặt lịch PT', owner: 'Trung', status: 'ready', writes: true,
    description: 'Đặt một buổi tập với PT, kiểm tra quyền và lịch trùng.',
    note: 'Để thấy lỗi của Base: mở hai cửa sổ, nhập độ trễ 3000 ms, cùng PT, hai khung giờ lệch nhau 30 phút, khác mã lịch hẹn và hội viên (42004 với quyền 63, 42005 với quyền 74), rồi chạy cùng lúc.',
    procedures: { Base: 'dbo.usp_KB02_Base', Opt: 'dbo.usp_KB02_Opt' },
    fields: [field('MaLichHen', 'Mã lịch hẹn (mới)', 'bigint', '72001'), field('MaHoiVien', 'Mã hội viên', 'bigint', '42004'), field('MaSoHuuGoi', 'Mã quyền', 'bigint', '63'), field('MaPT', 'Mã PT', 'varchar', 'NV007', { length: 20 }), field('MaCN', 'Mã chi nhánh', 'varchar', 'CN02', { length: 20 }), field('ThoiGianBatDau', 'Giờ bắt đầu', 'datetime', '2026-12-02T10:00:00'), field('ThoiGianKetThuc', 'Giờ kết thúc', 'datetime', '2026-12-02T11:00:00'), delay()] },
  ...['KB03', 'KB04'].map(id => ({
    id, title: id === 'KB03' ? 'Flash sale' : 'Mua sản phẩm còn 1', owner: 'Thùy', status: 'ready', writes: true,
    description: id === 'KB03' ? 'Chạy một yêu cầu thanh toán của đợt flash sale.' : 'Chạy một yêu cầu thanh toán khi tồn kho có giới hạn.',
    note: 'Hóa đơn phải được lập trước. Màn hình chạy một yêu cầu; kiểm thử nhiều phiên dùng script PowerShell. Chuyển Base/Opt không khôi phục dữ liệu.',
    procedures: { Base: `dbo.usp_${id}_Base`, Opt: `dbo.usp_${id}_Opt` }, fields: payment(id),
  })),
  { id: 'KB05', title: 'Lấp đầy phòng tập', owner: 'Hoàng', status: 'ready', writes: false,
    description: 'Báo cáo mức sử dụng theo chi nhánh, ngày và khung giờ.',
    procedures: { Base: 'dbo.usp_KB05_Base', Opt: 'dbo.usp_KB05_Opt' }, fields: [...dates(), branch()] },
  { id: 'KB06', title: 'Doanh thu', owner: 'Hoàng', status: 'ready', writes: false,
    description: 'Tổng hợp doanh thu theo tháng hoặc ngày.',
    procedures: { Base: 'dbo.usp_KB06_Base', Opt: 'dbo.usp_KB06_Opt' }, fields: [...dates(), branch(), field('MucGom', 'Mức tổng hợp', 'varchar', 'M', { length: 1, options: ['M', 'D'] })] },
  { id: 'KB07', title: 'Hoa hồng PT', owner: 'Hoàng', status: 'ready', writes: false,
    description: 'Phân bổ buổi dạy theo nơi công tác tại thời điểm dạy.',
    note: 'Đơn giá 100.000 đồng/buổi là tham số mô phỏng theo tài liệu nhóm. Hiển thị riêng từng tập kết quả, gồm buổi thiếu căn cứ nếu có.',
    procedures: { Base: 'dbo.usp_KB07_Base', Opt: 'dbo.usp_KB07_Opt' },
    fields: [field('TuThoiDiem', 'Từ thời điểm', 'datetime', '2026-11-01T00:00:00'), field('DenThoiDiem', 'Đến thời điểm', 'datetime', '2026-12-01T00:00:00'), field('MaPT', 'Mã PT (trống = tất cả)', 'varchar', '', { length: 20, nullable: true }), field('DonGiaBuoi', 'Đơn giá mô phỏng (đồng/buổi)', 'money', 100000), field('KetQua', 'Tập kết quả (0 = tất cả)', 'int', 0, { min: 0, max: 2 })] },
  { id: 'KB08', title: 'Doanh thu khi có thanh toán', owner: 'Sơn', status: 'ready', writes: false,
    description: 'Báo cáo doanh thu và phân bố theo phương thức thanh toán.',
    procedures: { Base: 'dbo.usp_KB08_Base', Opt: 'dbo.usp_KB08_Opt' },
    fields: [field('MaCN', 'Mã chi nhánh', 'varchar', 'CN01', { length: 20 }), field('TuNgay', 'Từ thời điểm', 'datetime', '2026-11-01T00:00:00'), field('DenNgay', 'Đến thời điểm', 'datetime', '2026-12-01T00:00:00'), field('ChoGiay', 'Chờ giữa hai lần đọc (giây)', 'int', 0, { min: 0, max: 15 })] },
  { id: 'KB09', title: 'Check-in đồng thời', owner: 'Trung', status: 'ready', writes: true,
    description: 'Hai thiết bị gửi check-in của cùng một hội viên.',
    note: 'Để thấy lỗi của Base: mở hai cửa sổ, nhập độ trễ 3000 ms, cùng hội viên, khác mã check-in, rồi chạy cùng lúc. Chỉ mục UX_CHECKIN_DangMo cũng chặn lỗi này, nên muốn thấy hai lượt mở thì CSDL phải chưa có chỉ mục đó.',
    procedures: { Base: 'dbo.usp_KB09_Base', Opt: 'dbo.usp_KB09_Opt' }, fields: [...checkIn('750002'), delay()] },
  { id: 'KB10', title: 'Loyalty hội viên', owner: 'Sơn', status: 'ready', writes: true,
    description: 'Chạy luồng thanh toán của KB10 và cập nhật Loyalty.',
    note: 'Đây là luồng thanh toán riêng của KB10. Không chạy nối tiếp trên hóa đơn đã được thanh toán bằng KB03/KB04. Xem điểm, chi tiêu 12 tháng và hạng của hội viên trước/sau ở màn hình Hội viên & Loyalty.',
    procedures: { Base: 'dbo.usp_KB10_Base', Opt: 'dbo.usp_KB10_Opt' }, fields: payment('KB04').filter(f => !['SoTienThanhToan', 'DoTreMs'].includes(f.name)) },
];

// CN06 is shared by KB03 and KB04 and has a single implementation.
const invoice = {
  id: 'HD', title: 'Lập hóa đơn', owner: 'Thùy', status: 'ready', writes: true,
  description: 'Lập hóa đơn cho một sản phẩm. Tồn kho chỉ thay đổi khi thanh toán.',
  note: 'Dùng mã hóa đơn và mã chi tiết mới. Kiểm tra giá bán và tỷ lệ giảm trước khi lập.',
  procedures: { Base: 'dbo.usp_KB0304_LapHoaDonSanPham', Opt: 'dbo.usp_KB0304_LapHoaDonSanPham' },
  fields: [
    field('MaHoaDon', 'Mã hóa đơn mới', 'bigint', ''),
    field('MaChiTiet', 'Mã chi tiết mới', 'bigint', ''),
    field('MaHoiVien', 'Mã hội viên', 'bigint', '60101'),
    field('MaNhanVienLap', 'Nhân viên lập', 'varchar', 'NV004', { length: 20 }),
    field('MaCN', 'Mã chi nhánh', 'varchar', 'CN01', { length: 20 }),
    field('MaSP', 'Mã sản phẩm', 'varchar', 'SP01', { length: 20 }),
    field('SoLuong', 'Số lượng', 'int', 1, { min: 1 }),
    field('DonGia', 'Đơn giá (đồng)', 'money', 200000),
    field('TyLeGiamGia', 'Giảm giá (%)', 'percent', 20, { min: 0, max: 100 }),
    field('NgayLap', 'Ngày lập', 'datetime', '2026-12-01T09:00:00'),
  ],
};
export function findScenario(id) { return id === invoice.id ? invoice : scenarios.find(item => item.id === id); }
export function publicScenarios() { return scenarios.map(({ procedures, ...item }) => ({ ...item, procedures: procedures || null })); }
