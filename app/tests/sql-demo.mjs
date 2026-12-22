// Run once on a new database from sql/tests/P407_cai_demo.ps1, after npm run build.
import { once } from 'node:events';
import { strict as assert } from 'node:assert';
import { mkdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { chromium, expect } from '@playwright/test';
import { createApp } from '../server/app.js';
import { readConfig } from '../server/config.js';
import { createSqlAdapter } from '../server/adapters/sql.js';
import { findScenario } from '../server/scenarios.js';

const database = process.argv[2];
assert.match(database || '', /^FitLifeHub_Demo_[A-Za-z0-9_]+$/, 'Specify a fresh FitLifeHub_Demo_* database.');
const config = readConfig({ DATA_MODE: 'sql', SQL_DATABASE: database, ALLOW_DB_WRITES: 'true', SQL_TRUST_SERVER_CERTIFICATE: 'true' });
const adapter = createSqlAdapter(config.sql);
const server = createApp({ config, adapter }).listen(0, '127.0.0.1');
await once(server, 'listening');
const base = 'http://127.0.0.1:' + server.address().port;
const dir = fileURLToPath(new URL('../../docs/evidence/P4.07/', import.meta.url));
const defaults = id => Object.fromEntries(findScenario(id).fields.map(f => [f.name, f.default]));
async function api(path, body) {
  const response = await fetch(base + '/api/' + path, body && { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body) });
  const data = await response.json();
  if (!response.ok) throw new Error(path + ' ' + JSON.stringify(data.error));
  return data;
}
async function run(id, mode, extra = {}) {
  const result = await api('scenarios/' + id + '/run', { mode, params: { ...defaults(id), ...extra }, confirmWrite: true });
  assert.equal(result.meta.dataMode, 'sql');
  const tables = result.data.tables;
  const row = tables[0].rows[0];
  assert.ok(row);
  console.log(mode, id, result.meta.procedure, tables.map(t => t.totalRows), row.TrangThai ?? row.KetQua ?? row.DaApDung ?? row.ThanhTien ?? 'report');
  return row;
}
let browser;
try {
  const health = (await api('health')).data;
  assert.equal(health.DatabaseName, database);
  console.log(new Date().toISOString(), database, health.SqlVersion);
  for (const kind of ['products', 'stock', 'employees', 'branches', 'members']) {
    const data = (await api('catalog?kind=' + kind)).data;
    assert.ok(data.rows.length);
    console.log(kind, data.totalRows);
  }
  // For another screenshot on the same demo, pass a new invoice number.
  const uiInvoice = process.argv[3] || '930050021';
  assert.match(uiInvoice, /^93005[0-9]{4}$/);
  if (!process.argv[3]) {
    for (const id of ['KB05', 'KB06', 'KB07', 'KB08']) {
      for (const mode of ['Base', 'Opt']) await run(id, mode);
    }
    for (const mode of ['Base', 'Opt']) {
      const opt = mode === 'Opt';
      for (const [id, member, check] of [['KB01', opt ? '8' : '1', opt ? '750003' : '750001'], ['KB09', opt ? '32' : '9', opt ? '750004' : '750002']]) {
        assert.equal((await run(id, mode, { MaHoiVien: member, MaCheckIn: check })).KetQua, 'Đã ghi nhận');
      }
      const slot = opt ? { MaLichHen: '72002', MaHoiVien: '42005', MaSoHuuGoi: '74', ThoiGianBatDau: '2026-12-02T11:00:00', ThoiGianKetThuc: '2026-12-02T12:00:00' } : {};
      assert.equal((await run('KB02', mode, slot)).KetQua, 'Đã đặt lịch');
      const invoice = opt ? '930050012' : '930050011';
      const draft = await run('HD', mode, { MaHoaDon: invoice, MaChiTiet: invoice, TyLeGiamGia: '12.25' });
      assert.equal(Number(draft.ThanhTien), 175500);
      assert.equal(Number((await run('KB10', mode, { MaHoaDon: invoice, ThamChieuNguon: 'P407-' + invoice })).DaApDung), 1);
      const payment = opt ? { MaHoaDon: '930030002', ThamChieuNguon: 'DEMO-KB03-2' } : {};
      assert.equal((await run('KB03', mode, payment)).TrangThai, 'THANH_CONG');
      assert.equal((await run('KB03', mode, payment)).TrangThai, 'DA_THANH_TOAN');
      const last = opt ? { MaHoaDon: '930040002', ThamChieuNguon: 'DEMO-KB04-2' } : {};
      assert.equal((await run('KB04', mode, last)).TrangThai, opt ? 'HET_HANG' : 'THANH_CONG');
    }
    console.log('PASS API KB01..KB10 Base + Opt');
  }
  await mkdir(dir, { recursive: true });
  browser = await chromium.launch({ channel: 'msedge', headless: true });
  const page = await browser.newPage({ viewport: { width: 1536, height: 1440 }, reducedMotion: 'reduce' });
  const capture = name => page.screenshot({ path: dir + name + '.png', animations: 'disabled' });
  async function submit(label, text) {
    await page.getByRole('checkbox').check();
    await page.getByRole('button', { name: label, exact: true }).click();
    await expect(page.getByText(text, { exact: true })).toBeVisible();
  }
  await page.goto(base + '/#HD');
  await page.getByLabel('Mã hóa đơn mới').fill(uiInvoice);
  await page.getByLabel('Mã chi tiết mới').fill(uiInvoice);
  await submit('Lập hóa đơn', 'Chưa thanh toán');
  await capture('LapHoaDon');
  await page.getByRole('button', { name: /Thanh toán KB03/ }).click();
  await expect(page.getByLabel('Mã hóa đơn đã lập')).toHaveValue(uiInvoice);
  await expect(page.getByLabel('Số tiền thanh toán')).toHaveValue('160000');
  await submit('Chạy KB03 · Opt', 'THANH_CONG');
  await capture('KB03_Opt');
  await page.goto(base + '/#KB04');
  await page.getByLabel('Mã hóa đơn đã lập').fill('930040002');
  await page.getByLabel('Tham chiếu nguồn').fill('DEMO-KB04-2');
  await submit('Chạy KB04 · Opt', 'HET_HANG');
  await capture('KB04_Opt');
  console.log('PASS UI HD -> KB03 and KB04');
} finally {
  await browser?.close();
  server.close();
  await adapter.close();
}
