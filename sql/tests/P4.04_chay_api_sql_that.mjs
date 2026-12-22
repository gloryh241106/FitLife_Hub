// P4.04: kiểm tra màn hình hội viên, KB08, KB10 của ứng dụng với SQL Server THẬT qua API.
// Điều kiện: CSDL thử đã có DDL 01-06, KB08_01_proc.sql, KB10_01_proc.sql và P4.04_du_lieu_thu_ung_dung.sql;
// API chạy DATA_MODE=sql, ALLOW_DB_WRITES=true (xem app/README.md). Chạy MỘT LẦN sau khi dựng dữ liệu thử (KB10 đổi dữ liệu).
// Dùng:  node P4.04_chay_api_sql_that.mjs [http://127.0.0.1:3001]
// Không đo hiệu năng; chỉ kiểm đúng/sai chức năng và Opt = Base trên dữ liệu thử nhỏ.
const base = (process.argv[2] || 'http://127.0.0.1:3001') + '/api';
const results = [];
const check = (nhom, ca, kyVong, thucTe) => results.push({ nhom, ca, kyVong: String(kyVong), thucTe: String(thucTe), ketQua: String(kyVong) === String(thucTe) ? 'PASS' : 'FAIL' });
async function call(method, path, body) {
  const response = await fetch(base + path, { method, headers: { 'Content-Type': 'application/json' }, body: body === undefined ? undefined : JSON.stringify(body) });
  return { status: response.status, body: await response.json() };
}
const run = (id, mode, params) => call('POST', `/scenarios/${id}/run`, { mode, params, confirmWrite: true });
const member = async id => (await call('GET', `/catalog?kind=members&search=${id}`)).body.data.rows.find(r => r.MaHoiVien === String(id));
const text = row => row ? `${row.DiemLoyalty}|${row.TongChiTieu12Thang}|${row.Hang}` : 'không có';
const pay = (ma, source) => ({ MaHoaDon: String(ma), PhuongThuc: 'VNPay', ThamChieuNguon: source, ThoiDiem: '2026-12-01T10:00:00' });

const health = (await call('GET', '/health')).body.data;
check('Kết nối', 'API ở chế độ SQL và đã kết nối', 'sql|true', `${health.source}|${health.connected}`);
console.log(`CSDL: ${health.DatabaseName}; SQL Server ${health.SqlVersion}`);

// Hội viên: đọc, hạng tính bằng fn_XepHang
check('HOIVIEN', 'Hội viên 990001 ban đầu: 98 điểm, 9.800.000, Silver', '98|9800000|Silver', text(await member(990001)));
check('HOIVIEN', 'Hội viên 990002 ban đầu giống 990001', '98|9800000|Silver', text(await member(990002)));

// KB08: Base = Opt
const kb08 = { MaCN: 'CN01', TuNgay: '2026-11-01T00:00:00', DenNgay: '2026-12-01T00:00:00', ChoGiay: 0 };
const k8b = await run('KB08', 'Base', kb08), k8o = await run('KB08', 'Opt', kb08);
check('KB08', 'Base: tổng kỳ 3 hóa đơn, 600.000 đồng', '3|600000', `${k8b.body.data.tables[0].rows[0].SoHoaDon}|${k8b.body.data.tables[0].rows[0].DoanhThu}`);
check('KB08', 'Opt = Base (cả hai tập kết quả)', JSON.stringify(k8b.body.data.tables.map(t => t.rows)), JSON.stringify(k8o.body.data.tables.map(t => t.rows)));
check('KB08', 'Tập 2 cộng lại bằng tập 1 (VNPay 400.000 + Tiền mặt 200.000)', 600000, k8b.body.data.tables[1].rows.reduce((s, r) => s + Number(r.DoanhThu), 0));

// KB10: Base trên 990001, Opt trên 990002, kết quả phải giống nhau
const b = await run('KB10', 'Base', pay(930040001, 'APP-KB10-B1')), o = await run('KB10', 'Opt', pay(930040002, 'APP-KB10-O1'));
check('KB10', 'Base thanh toán hóa đơn 930040001: DaApDung = 1', 1, b.body.data.tables[0].rows[0].DaApDung);
check('KB10', 'Opt thanh toán hóa đơn 930040002: DaApDung = 1', 1, o.body.data.tables[0].rows[0].DaApDung);
check('KB10', 'Sau Base: 102 điểm, 10.250.000, Gold', '102|10250000|Gold', text(await member(990001)));
check('KB10', 'Sau Opt = Base', text(await member(990001)), text(await member(990002)));
for (const [mode, ma, source, hv] of [['Base', 930040001, 'APP-KB10-B1', 990001], ['Opt', 930040002, 'APP-KB10-O1', 990002]]) {
  const again = await run('KB10', mode, pay(ma, source));
  check('KB10', `${mode}: gửi lại cùng hóa đơn, DaApDung = 0`, 0, again.body.data.tables[0].rows[0].DaApDung);
  check('KB10', `${mode}: gửi lại không cộng thêm điểm`, '102|10250000|Gold', text(await member(hv)));
}
const missing = await run('KB10', 'Opt', pay(939999999, 'APP-KB10-X'));
check('KB10', 'Hóa đơn không tồn tại: DaApDung = 0', 0, missing.body.data?.tables[0].rows[0].DaApDung ?? `lỗi ${missing.status}`);

// Hồ sơ hội viên: thêm, sửa, ràng buộc, xóa
const hv = { MaHoiVien: '990101', HoTen: 'Hội viên thêm từ ứng dụng', CCCD: '990101000001', GioiTinh: 'Nữ', NgaySinh: '1995-05-05', NgayDangKy: '2026-01-01', SDT: '0900990101', Email: '' };
check('HOIVIEN', 'Thêm hội viên mới: HTTP 201', 201, (await call('POST', '/catalog/members', hv)).status);
check('HOIVIEN', 'Hội viên mới có điểm, chi tiêu mặc định 0, hạng Silver', '0|0|Silver', text(await member(990101)));
check('HOIVIEN', 'Thêm trùng mã: 409', 409, (await call('POST', '/catalog/members', hv)).status);
const dupCccd = await call('POST', '/catalog/members', { ...hv, MaHoiVien: '990102' });
check('HOIVIEN', 'CCCD trùng (UQ_HOIVIEN_CCCD): 409', 409, dupCccd.status);
const early = await call('POST', '/catalog/members', { ...hv, MaHoiVien: '990103', CCCD: '', NgaySinh: '2026-02-01' });
check('HOIVIEN', 'NgaySinh sau NgayDangKy: 409, nêu CK_HOIVIEN_NgaySinh', '409|true', `${early.status}|${/CK_HOIVIEN_NgaySinh/.test(early.body.error?.message || '')}`);
const { MaHoiVien, ...changes } = hv;
check('HOIVIEN', 'Sửa họ tên: HTTP 200', 200, (await call('PUT', '/catalog/members/990101', { ...changes, HoTen: 'Hội viên đã sửa' })).status);
check('HOIVIEN', 'Sửa hồ sơ không đổi điểm, chi tiêu', '0|0|Silver', text(await member(990101)));
check('HOIVIEN', 'Không cho ghi DiemLoyalty qua API: 400', 400, (await call('PUT', '/catalog/members/990101', { ...changes, DiemLoyalty: 999 })).status);
const used = await call('DELETE', '/catalog/members/990001');
check('HOIVIEN', 'Xóa hội viên đã có hóa đơn: 409, nêu khóa ngoại', '409|true', `${used.status}|${/Không xóa được/.test(used.body.error?.message || '')}`);
check('HOIVIEN', 'Hội viên có hóa đơn vẫn còn sau khi xóa bị chặn', 'có', (await member(990001)) ? 'có' : 'mất');
check('HOIVIEN', 'Xóa hội viên vừa thêm: HTTP 200', 200, (await call('DELETE', '/catalog/members/990101')).status);
check('HOIVIEN', 'Hội viên vừa thêm đã mất', 'không có', text(await member(990101)));

const width = Math.max(...results.map(r => r.ca.length));
for (const r of results) console.log(`${r.ketQua}  ${r.nhom.padEnd(8)} ${r.ca.padEnd(width)}  kỳ vọng=${r.kyVong}  thực tế=${r.thucTe}`);
const fail = results.filter(r => r.ketQua === 'FAIL').length;
console.log(`\nTổng: ${results.length - fail}/${results.length} PASS`);
process.exit(fail ? 1 : 0);
