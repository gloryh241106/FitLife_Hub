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

export const scenarios = [
  ...['KB01', 'KB02'].map((id, i) => ({ id, title: ['Check-in hội viên', 'Đặt lịch PT'][i], owner: 'Trung', status: 'pending', description: 'Đang chờ thành viên đăng ký thủ tục và bộ tham số.', fields: [] })),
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
  { id: 'KB09', title: 'Check-in đồng thời', owner: 'Trung', status: 'pending', description: 'Đang chờ thành viên đăng ký thủ tục và bộ tham số.', fields: [] },
  { id: 'KB10', title: 'Loyalty hội viên', owner: 'Sơn', status: 'ready', writes: true,
    description: 'Chạy luồng thanh toán của KB10 và cập nhật Loyalty.',
    note: 'Đây là luồng thanh toán riêng của KB10. Không chạy nối tiếp trên hóa đơn đã được thanh toán bằng KB03/KB04. Xem điểm, chi tiêu 12 tháng và hạng của hội viên trước/sau ở màn hình Hội viên & Loyalty.',
    procedures: { Base: 'dbo.usp_KB10_Base', Opt: 'dbo.usp_KB10_Opt' }, fields: payment('KB04').filter(f => !['SoTienThanhToan', 'DoTreMs'].includes(f.name)) },
];

export function findScenario(id) { return scenarios.find(item => item.id === id); }
export function publicScenarios() { return scenarios.map(({ procedures, ...item }) => ({ ...item, procedures: procedures || null })); }
