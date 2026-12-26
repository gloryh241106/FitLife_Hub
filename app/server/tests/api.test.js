import test from 'node:test';
import assert from 'node:assert/strict';
import { createApp } from '../app.js';
import { readConfig } from '../config.js';
import { createMockAdapter } from '../adapters/mock.js';
import { findScenario } from '../scenarios.js';
import { validateRun } from '../validation.js';

const runBody = (id = 'KB03', mode = 'Base') => ({ mode, params: Object.fromEntries(findScenario(id).fields.map(f => [f.name, f.default])) });

async function withApi(config, adapter, action) {
  const server = createApp({ config, adapter }).listen(0, '127.0.0.1');
  await new Promise(resolve => server.once('listening', resolve));
  const address = `http://127.0.0.1:${server.address().port}`;
  const request = async (path, body, extra = {}) => {
    const response = await fetch(`${address}/api${path}`, body === undefined ? extra : { method: 'POST', headers: { 'Content-Type': 'application/json', ...extra.headers }, body: JSON.stringify(body) });
    return { status: response.status, body: await response.json() };
  };
  try { await action(request); }
  finally { await new Promise(resolve => server.close(resolve)); }
}

test('P4.05: invoice requires new ids, validates discounts, respects write lock and rounds per line', async () => {
  const body = runBody('HD');
  Object.assign(body.params, { MaHoaDon: '930050123', MaChiTiet: '930050124', DonGia: 101, TyLeGiamGia: '12.50' });
  const route = '/scenarios/HD/run';
  await withApi(readConfig({}), createMockAdapter(), async request => {
    const result = await request(route, body);
    assert.equal(result.body.data.tables[0].rows[0].ThanhTien, 88);
    assert.equal(result.body.meta.procedure, 'dbo.usp_KB0304_LapHoaDonSanPham');
    for (const bad of [{ MaHoaDon: '' }, { MaChiTiet: '930040001' }, { SoLuong: 0 },
      { TyLeGiamGia: '100.01' }, { TyLeGiamGia: '1.001' }, { DonGia: -1 }, { SoLuong: 1e9, DonGia: 1e9 }]) {
      assert.equal((await request(route, { ...body, params: { ...body.params, ...bad } })).status, 400);
    }
  });
  await withApi(readConfig({ DATA_MODE: 'sql' }), createMockAdapter(), async request => {
    assert.equal((await request(route, { ...body, confirmWrite: true })).status, 403);
  });
});

test('default config uses mock and disables real database writes', () => {
  const config = readConfig({});
  assert.equal(config.mode, 'mock'); assert.equal(config.allowWrites, false);
  assert.equal(config.host, '127.0.0.1');
  assert.throws(() => readConfig({ DATA_MODE: 'production' }));
});

test('mock API lists all ten integration points and runs Base/Opt with identical columns', async () => {
  await withApi(readConfig({}), createMockAdapter(), async request => {
    const health = await request('/health');
    assert.equal(health.body.data.connected, false);
    const list = await request('/scenarios');
    assert.equal(list.body.data.length, 10);
    for (const mode of ['Base', 'Opt']) {
      const result = await request('/scenarios/KB03/run', runBody('KB03', mode));
      assert.equal(result.status, 200);
      assert.equal(result.body.meta.dataMode, 'mock');
      assert.equal(result.body.meta.procedure, `dbo.usp_KB03_${mode}`);
      assert.deepEqual(result.body.data.tables[0].columns, ['DaApDung', 'TrangThai', 'SoLanThuLai']);
    }
    for (const [id, columns] of [['KB01', ['MaCheckIn', 'MaCN', 'KetQua']], ['KB02', ['MaLichHen', 'KetQua']], ['KB09', ['MaCheckIn', 'MaCN', 'KetQua']]]) {
      const result = await request(`/scenarios/${id}/run`, runBody(id));
      assert.equal(result.status, 200);
      assert.deepEqual(result.body.data.tables[0].columns, columns);
    }
    const absent = await request('/scenarios/ARBITRARY_PROC/run', runBody());
    assert.equal(absent.status, 404);
  });
});

test('API rejects unknown parameters, invalid money, bigint rounding and invalid dates', async () => {
  await withApi(readConfig({}), createMockAdapter(), async request => {
    const variants = [
      { ...runBody(), mode: 'Opt;DROP TABLE' },
      { ...runBody(), procedure: 'dbo.HOADON' },
      { ...runBody(), params: { ...runBody().params, Query: 'DROP TABLE dbo.HOADON' } },
      { ...runBody(), params: { ...runBody().params, SoTienThanhToan: -1 } },
      { ...runBody(), params: { ...runBody().params, SoTienThanhToan: true } },
      { ...runBody(), params: { ...runBody().params, MaHoaDon: 930030001 } },
      { ...runBody(), params: { ...runBody().params, MaHoaDon: '9223372036854775808' } },
      { ...runBody(), params: { ...runBody().params, ThoiDiem: '2026-02-30T10:00:00' } },
    ];
    for (const body of variants) assert.equal((await request('/scenarios/KB03/run', body)).status, 400);
    const period = runBody('KB05'); period.params.DenNgay = period.params.TuNgay;
    assert.equal((await request('/scenarios/KB05/run', period)).status, 400);
    assert.equal((await request('/catalog?kind=HOADON')).status, 400);
  });
});

test('BIGINT string is preserved and optional parameters become null', () => {
  const body = runBody(); body.params.MaHoaDon = '9223372036854775807';
  assert.equal(validateRun(findScenario('KB03'), body).params.MaHoaDon, body.params.MaHoaDon);
  const report = runBody('KB05'); report.params.MaCN = '';
  assert.equal(validateRun(findScenario('KB05'), report).params.MaCN, null);
});

test('real write requires both server opt-in and request confirmation', async () => {
  let calls = 0;
  const adapter = { ...createMockAdapter(), async execute() { calls++; return []; } };
  const config = readConfig({ DATA_MODE: 'sql' });
  await withApi(config, adapter, async request => {
    assert.equal((await request('/scenarios/KB03/run', { ...runBody(), confirmWrite: true })).status, 403);
    assert.equal(calls, 0);
  });
  await withApi({ ...config, allowWrites: true }, adapter, async request => {
    assert.equal((await request('/scenarios/KB03/run', runBody())).status, 403);
    assert.equal((await request('/scenarios/KB03/run', { ...runBody(), confirmWrite: true })).status, 200);
    assert.equal(calls, 1);
    assert.equal((await request('/scenarios/KB05/run', runBody('KB05'))).status, 200);
    assert.equal(calls, 2);
  });
});

test('same in-flight invoice is not executed twice and cross-origin browser request is rejected', async () => {
  let started;
  const startedPromise = new Promise(resolve => { started = resolve; });
  let release;
  const adapter = { ...createMockAdapter(), async execute() { started(); await new Promise(resolve => { release = resolve; }); return []; } };
  await withApi({ ...readConfig({ DATA_MODE: 'sql' }), allowWrites: true }, adapter, async request => {
    const body = { ...runBody(), confirmWrite: true };
    assert.equal((await request('/scenarios/KB03/run', body, { headers: { Origin: 'https://example.com' } })).status, 403);
    const first = request('/scenarios/KB03/run', body);
    await startedPromise;
    const second = await request('/scenarios/KB03/run', body);
    assert.equal(second.status, 409);
    release(); assert.equal((await first).status, 200);
  });
});

test('check-ins with different ids run at the same time (KB09 needs two sessions)', async () => {
  let running = 0, open;
  const both = new Promise(resolve => { open = resolve; });
  const adapter = { ...createMockAdapter(), async execute() { if (++running === 2) open(); await both; return []; } };
  await withApi({ ...readConfig({ DATA_MODE: 'sql' }), allowWrites: true }, adapter, async request => {
    const send = MaCheckIn => request('/scenarios/KB09/run', { ...runBody('KB09'), params: { ...runBody('KB09').params, MaCheckIn }, confirmWrite: true });
    assert.deepEqual((await Promise.all([send('750001'), send('750002')])).map(r => r.status), [200, 200]);
  });
});

test('multiple recordsets, empty table columns, and business errors survive API boundary', async () => {
  await withApi(readConfig({}), createMockAdapter(), async request => {
    const result = await request('/scenarios/KB07/run', runBody('KB07'));
    assert.equal(result.body.data.tables.length, 2);
    assert.equal(result.body.data.tables[1].rows.length, 0);
    assert.ok(result.body.data.tables[1].columns.includes('SoKhoangKhop'));
  });
  await withApi(readConfig({}), { async execute() { throw Object.assign(new Error('Số tiền không khớp hóa đơn.'), { number: 51007 }); } }, async request => {
    const result = await request('/scenarios/KB03/run', runBody());
    assert.equal(result.status, 422); assert.equal(result.body.error.sqlNumber, 51007);
  });
  await withApi(readConfig({}), { async execute() { throw Object.assign(new Error('Lock request time out period exceeded.'), { number: 1222 }); } }, async request => {
    const result = await request('/scenarios/KB03/run', runBody());
    assert.equal(result.status, 409); assert.equal(result.body.error.code, 'LOCK_TIMEOUT');
  });
});

test('catalog paging and search are read-only, errors never return a connection string', async () => {
  await withApi(readConfig({}), createMockAdapter(), async request => {
    const result = await request('/catalog?kind=stock&search=SP03&page=1');
    assert.equal(result.body.data.totalRows, 1);
    assert.equal(result.body.data.rows[0].SoLuongHienCo, 1);
    assert.equal((await request('/catalog?page=0')).status, 400);
  });
  await withApi(readConfig({}), { async health() { throw new Error('Password=DO_NOT_EXPOSE'); } }, async request => {
    const result = await request('/health');
    assert.equal(result.status, 503); assert.ok(!JSON.stringify(result).includes('DO_NOT_EXPOSE'));
  });
});

test('branch and employee catalogs support insert, update, delete with validation', async () => {
  await withApi(readConfig({}), createMockAdapter(), async request => {
    const send = (method, path, body) => request(path, undefined, { method, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
    const branch = { MaCN: 'CN99', TenCN: 'Chi nhánh thử', DiaChi: 'Địa chỉ', SDT: '0200000099', GioMoCua: '06:00', GioDongCua: '22:00', SucChuaToiDa: 50 };
    const { MaCN, ...changes } = branch;
    assert.equal((await send('POST', '/catalog/branches', branch)).status, 201);
    assert.equal((await send('POST', '/catalog/branches', branch)).status, 409);
    assert.equal((await send('PUT', `/catalog/branches/${MaCN}`, { ...changes, SucChuaToiDa: 60 })).status, 200);
    assert.equal((await request(`/catalog?kind=branches&search=${MaCN}`)).body.data.rows[0].SucChuaToiDa, 60);
    assert.equal((await send('PUT', `/catalog/branches/${MaCN}`, branch)).status, 400); // không đổi khóa chính
    assert.equal((await send('DELETE', `/catalog/branches/${MaCN}`)).status, 200);
    assert.equal((await send('DELETE', `/catalog/branches/${MaCN}`)).status, 422);
    for (const bad of [{ MaCN: "A';--" }, { SDT: 'abc' }, { GioMoCua: '25:00' }, { SucChuaToiDa: 0 }, { Khac: 1 }]) assert.equal((await send('POST', '/catalog/branches', { ...branch, ...bad })).status, 400);
    for (const kind of ['products', 'stock', 'constructor']) assert.equal((await send('POST', `/catalog/${kind}`, {})).status, 404);
  });
});

test('catalog writes are locked in SQL mode by default', async () => {
  const adapter = { ...createMockAdapter(), async writeCatalog() { assert.fail('must not write'); } };
  await withApi(readConfig({ DATA_MODE: 'sql' }), adapter, async request => {
    assert.equal((await request('/catalog/branches/CN01', undefined, { method: 'DELETE' })).status, 403);
  });
});

test('P4.04: hồ sơ hội viên thêm, sửa, xóa; điểm, chi tiêu và hạng không nhận từ client', async () => {
  await withApi(readConfig({}), createMockAdapter(), async request => {
    const send = (method, path, body) => request(path, undefined, { method, headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
    const member = { MaHoiVien: '990001', HoTen: 'Hội viên thử', CCCD: '', GioiTinh: '', NgaySinh: '1990-01-01', NgayDangKy: '2026-01-01', SDT: '0900000001', Email: '' };
    const { MaHoiVien, ...changes } = member;
    assert.equal((await send('POST', '/catalog/members', member)).status, 201);
    assert.equal((await send('POST', '/catalog/members', member)).status, 409);
    const listed = await request('/catalog?kind=members&search=990001');
    assert.equal(listed.body.data.totalRows, 1);
    assert.equal(listed.body.data.rows[0].DiemLoyalty, 0); assert.equal(listed.body.data.rows[0].Hang, 'Silver');
    assert.equal((await send('PUT', '/catalog/members/990001', { ...changes, HoTen: 'Hội viên đã sửa' })).status, 200);
    // không cho client ghi trực tiếp các cột do KB10 duy trì
    assert.equal((await send('PUT', '/catalog/members/990001', { ...changes, DiemLoyalty: 999 })).status, 400);
    assert.equal((await send('PUT', '/catalog/members/990001', { ...changes, TongChiTieu12Thang: 99999999 })).status, 400);
    assert.equal((await send('POST', '/catalog/members', { ...member, MaHoiVien: '990002', GioiTinh: 'Khác' })).status, 400);
    assert.equal((await send('POST', '/catalog/members', { ...member, MaHoiVien: '99-0003' })).status, 400);
    assert.equal((await send('POST', '/catalog/members', { ...member, MaHoiVien: '990004', NgaySinh: '2026-02-30' })).status, 400);
    assert.equal((await send('DELETE', '/catalog/members/990001')).status, 200);
    assert.equal((await send('DELETE', '/catalog/members/990001')).status, 422);
  });
});

test('P4.04: KB08 và KB10 đăng ký đúng thủ tục Base/Opt và tham số theo chữ ký SQL', () => {
  const kb08 = findScenario('KB08'), kb10 = findScenario('KB10');
  assert.deepEqual(kb08.procedures, { Base: 'dbo.usp_KB08_Base', Opt: 'dbo.usp_KB08_Opt' });
  assert.deepEqual(kb08.fields.map(f => f.name), ['MaCN', 'TuNgay', 'DenNgay', 'ChoGiay']);
  assert.deepEqual(kb10.procedures, { Base: 'dbo.usp_KB10_Base', Opt: 'dbo.usp_KB10_Opt' });
  assert.deepEqual(kb10.fields.map(f => f.name), ['MaHoaDon', 'PhuongThuc', 'ThamChieuNguon', 'ThoiDiem']);
  assert.equal(kb10.writes, true); assert.equal(kb08.writes, false);
});
