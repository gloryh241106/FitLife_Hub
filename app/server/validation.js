export class AppError extends Error {
  constructor(status, code, message, details) { super(message); Object.assign(this, { status, code, details }); }
}
const invalid = (message) => { throw new AppError(400, 'INVALID_INPUT', message); };

function dateValue(value, datetime) {
  const pattern = datetime ? /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2})?$/ : /^\d{4}-\d{2}-\d{2}$/;
  if (!pattern.test(value)) return null;
  // SQL DATETIME2 has no timezone; UTC is used only for transport, no local conversion.
  const normalized = datetime ? (value.length === 16 ? `${value}:00` : value) : `${value}T00:00:00`;
  const parsed = new Date(`${normalized}Z`);
  return Number.isFinite(parsed.getTime()) && parsed.toISOString().slice(0, 19) === normalized ? value : null;
}

function validateFields(fields, input) {
  if (!input || typeof input !== 'object' || Array.isArray(input)) invalid('Thiếu bộ tham số.');
  const names = fields.map(f => f.name);
  if (Object.keys(input).some(k => !names.includes(k))) invalid('Có tham số ngoài danh sách cho phép.');
  const params = {};
  for (const field of fields) {
    let value = input[field.name] ?? field.default;
    if (value === '' || value === null || value === undefined) {
      if (field.nullable) { params[field.name] = null; continue; }
      invalid(`Cần nhập ${field.label}.`);
    }
    if (field.type === 'bigint') {
      if (typeof value !== 'string' || !/^\d{1,19}$/.test(value) || BigInt(value) < 1n || BigInt(value) > 9223372036854775807n) invalid(`${field.label} phải là chuỗi số nguyên BIGINT dương.`);
    } else if (field.type === 'percent') {
      if (!['string', 'number'].includes(typeof value) || !/^\d{1,3}(\.\d{1,2})?$/.test(String(value)) || Number(value) > 100)
        invalid('Giảm giá phải từ 0 đến 100 với tối đa hai chữ số thập phân.');
      value = Number(value);
    } else if (['int', 'money'].includes(field.type)) {
      if (!['number', 'string'].includes(typeof value) || (typeof value === 'string' && !/^\d+$/.test(value))) invalid(`${field.label} phải là số nguyên không âm.`);
      value = Number(value);
      if (!Number.isSafeInteger(value) || value < (field.min ?? 0) || value > (field.max ?? (field.type === 'money' ? 1e12 : 2147483647))) invalid(`${field.label} nằm ngoài phạm vi cho phép.`);
    } else {
      if (typeof value !== 'string') invalid(`${field.label} phải là văn bản.`);
      if (field.type === 'date' || field.type === 'datetime') {
        if (!dateValue(value, field.type === 'datetime')) invalid(`${field.label} không phải ngày/giờ hợp lệ.`);
      } else if (value !== value.trim() || value.length > field.length || /[\u0000-\u001f\u007f]/.test(value)) invalid(`${field.label} vượt độ dài hoặc chứa khoảng trắng/ký tự điều khiển không hợp lệ.`);
    }
    if (field.pattern && !new RegExp(`^(?:${field.pattern})$`).test(value)) invalid(`${field.label} ${field.hint}.`);
    if (field.options && !field.options.includes(value)) invalid(`${field.label} không thuộc danh sách cho phép.`);
    params[field.name] = value;
  }
  return params;
}

// Mã (khóa chính) lấy từ body khi thêm, từ URL khi sửa; sửa thì không nhận trường createOnly.
export function validateCatalogRow(catalog, body, creating) {
  return validateFields(catalog.fields.filter(f => creating || !f.createOnly), body);
}

export function validateRun(scenario, body) {
  if (!body || typeof body !== 'object' || Array.isArray(body)) invalid('Nội dung yêu cầu phải là một object.');
  if (Object.keys(body).some(k => !['mode', 'params', 'confirmWrite'].includes(k))) invalid('Có trường không được hỗ trợ.');
  if (!['Base', 'Opt'].includes(body.mode)) invalid('Chọn chế độ Base hoặc Opt.');
  const params = validateFields(scenario.fields, body.params);
  if (scenario.id === 'HD') {
    if (params.SoLuong * params.DonGia > 1e12) invalid('Tổng tiền vượt giới hạn thanh toán của ứng dụng.');
    for (const id of [params.MaHoaDon, params.MaChiTiet]) {
      if ([930030000n, 930040000n].some(start => BigInt(id) > start && BigInt(id) <= start + 1000n))
        invalid('Mã hóa đơn hoặc chi tiết thuộc vùng đặt lại của KB03/KB04.');
    }
  }
  const start = params.TuNgay || params.TuThoiDiem;
  const end = params.DenNgay || params.DenThoiDiem;
  if (start && end && start >= end) invalid('Mốc bắt đầu phải trước mốc kết thúc.');
  return { mode: body.mode, params, confirmWrite: body.confirmWrite === true };
}

export function catalogQuery(query) {
  const kind = query.kind || 'products';
  if (!['products', 'stock', 'branches', 'employees', 'members'].includes(kind)) invalid('Danh mục không được hỗ trợ.');
  const page = query.page === undefined ? 1 : Number(query.page);
  if (!Number.isInteger(page) || page < 1 || page > 10000) invalid('Số trang không hợp lệ.');
  const search = query.search || '';
  if (typeof search !== 'string' || search.length > 100) invalid('Từ khóa quá dài.');
  return { kind, page, search, pageSize: 20 };
}
