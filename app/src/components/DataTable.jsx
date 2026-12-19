const labels = { MaSP: 'Mã sản phẩm', TenSP: 'Tên sản phẩm', Loai: 'Loại', GiaTien: 'Giá (đồng)', MaCN: 'Chi nhánh', TenCN: 'Tên chi nhánh', SoLuongHienCo: 'Tồn hiện có', DaApDung: 'Đã áp dụng', TrangThai: 'Trạng thái', SoLanThuLai: 'Số lần thử lại', DiaChi: 'Địa chỉ', SDT: 'Số điện thoại', GioMoCua: 'Giờ mở cửa', GioDongCua: 'Giờ đóng cửa', SucChuaToiDa: 'Sức chứa', MaNhanVien: 'Mã nhân viên', HoTen: 'Họ tên', ChucVu: 'Chức vụ', LuongCoBan: 'Lương cơ bản (đồng)' };
function valueCell(value, column) {
  if (value === null || value === undefined) return <span className="null-value">NULL</span>;
  if (typeof value === 'boolean') return value ? 'Có' : 'Không';
  if (typeof value === 'number') return value.toLocaleString('vi-VN', { maximumFractionDigits: 4 });
  if (column === 'TrangThai') return <span className={`status-chip ${value === 'HET_HANG' ? 'warn' : ''}`}>{value}</span>;
  if (/^\d{4}-\d\d-\d\dT[\d:.]+Z$/.test(value)) return value.slice(0, 19).replace('T00:00:00', '').replace('T', ' ');
  return typeof value === 'object' ? JSON.stringify(value) : String(value);
}

export default function DataTable({ table, label = 'Kết quả', actions }) {
  if (!table) return null;
  return <div className="table-wrap" tabIndex={0} role="region" aria-label={label}>
    {table.columns.length > 0 && <table><caption className="sr-only">{label}</caption><thead><tr>{table.columns.map(c => <th key={c} scope="col">{labels[c] || c}</th>)}{actions && <th scope="col">Thao tác</th>}</tr></thead>
      <tbody>{table.rows.map((row, i) => <tr key={i}>{table.columns.map(c => <td key={c}>{valueCell(row[c], c)}</td>)}{actions && <td>{actions(row)}</td>}</tr>)}</tbody></table>}
    {table.rows.length === 0 && <p className="empty-table">Không có dòng dữ liệu trong tập kết quả này.</p>}
    {table.truncated && <p className="table-note">Hiển thị 200 / {table.totalRows.toLocaleString('vi-VN')} dòng. Dùng bộ lọc hẹp hơn để xem chi tiết.</p>}
  </div>;
}
