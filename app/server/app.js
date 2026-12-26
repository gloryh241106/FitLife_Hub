import express from 'express';
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { performance } from 'node:perf_hooks';
import { randomUUID } from 'node:crypto';
import { findScenario, publicScenarios } from './scenarios.js';
import { editableCatalogs } from './catalog.js';
import { AppError, validateRun, validateCatalogRow, catalogQuery } from './validation.js';

export function createApp({ config, adapter }) {
  const app = express();
  app.disable('x-powered-by');
  app.set('json replacer', (_key, value) => typeof value === 'bigint' ? value.toString() : value);
  app.use((req, res, next) => {
    res.set({ 'X-Content-Type-Options': 'nosniff', 'Cache-Control': 'no-store' });
    // Local demo API: browser writes are same-origin; no permissive CORS.
    if (!['GET', 'HEAD', 'OPTIONS'].includes(req.method) && req.get('origin')) {
      let origin;
      try { origin = new URL(req.get('origin')); } catch { return next(new AppError(403, 'ORIGIN', 'Nguồn yêu cầu không hợp lệ.')); }
      const trusted = [req.get('host'), '127.0.0.1:5173', 'localhost:5173'];
      if (!trusted.includes(origin.host) || !['http:', 'https:'].includes(origin.protocol)) return next(new AppError(403, 'ORIGIN', 'Chỉ nhận yêu cầu từ ứng dụng cục bộ.'));
    }
    next();
  });
  app.use(express.json({ limit: '32kb' }));
  const meta = () => ({ dataMode: config.mode, writesEnabled: config.mode === 'mock' || config.allowWrites });
  app.get('/api/health', async (_req, res) => res.json({ data: { ...meta(), ...await adapter.health() } }));
  app.get('/api/scenarios', (_req, res) => res.json({ data: publicScenarios(), invoice: findScenario('HD'), meta: meta() }));
  app.get('/api/catalog', async (req, res) => {
    const query = catalogQuery(req.query);
    res.json({ data: { ...await adapter.catalog(query), edit: editableCatalogs[query.kind] || null }, meta: meta() });
  });
  const writeCatalog = action => async (req, res) => {
    const { kind, id } = req.params;
    const catalog = Object.hasOwn(editableCatalogs, kind) && editableCatalogs[kind];
    if (!catalog) throw new AppError(404, 'NOT_FOUND', 'Danh mục này chỉ đọc hoặc không tồn tại.');
    if (config.mode === 'sql' && !config.allowWrites) throw new AppError(403, 'WRITE_DISABLED', 'Ghi dữ liệu đang khóa. Đặt ALLOW_DB_WRITES=true trong .env rồi khởi động lại API.');
    const { key, fields } = catalog;
    const values = action === 'delete' ? {} : validateCatalogRow(catalog, req.body, action === 'insert');
    if (action !== 'insert') Object.assign(values, validateCatalogRow({ fields: fields.filter(f => f.name === key) }, { [key]: id }, true));
    await adapter.writeCatalog({ kind, action, key, fields, values });
    res.status(action === 'insert' ? 201 : 200).json({ data: { [key]: values[key] }, meta: meta() });
  };
  app.post('/api/catalog/:kind', writeCatalog('insert'));
  app.put('/api/catalog/:kind/:id', writeCatalog('update'));
  app.delete('/api/catalog/:kind/:id', writeCatalog('delete'));
  const inFlight = new Set();
  app.post('/api/scenarios/:id/run', async (req, res) => {
    const scenario = findScenario(req.params.id);
    if (!scenario) throw new AppError(404, 'NOT_FOUND', 'Kịch bản không tồn tại.');
    if (scenario.status !== 'ready') throw new AppError(409, 'PENDING', 'Thành viên phụ trách chưa đăng ký thủ tục cho kịch bản này.');
    const { mode, params, confirmWrite } = validateRun(scenario, req.body);
    if (config.mode === 'sql' && scenario.writes && (!config.allowWrites || !confirmWrite)) throw new AppError(403, 'WRITE_DISABLED', 'Ghi dữ liệu thật cần ALLOW_DB_WRITES=true và xác nhận của người chạy.');
    // Trường đầu tiên của kịch bản ghi là mã yêu cầu (hóa đơn, check-in, lịch hẹn).
    const key = scenario.writes && config.mode === 'sql' ? `${scenario.id}:${params[scenario.fields[0].name]}` : null;
    if (key && inFlight.has(key)) throw new AppError(409, 'IN_PROGRESS', 'Yêu cầu có mã này đang được xử lý trong ứng dụng.');
    if (key) inFlight.add(key);
    const started = performance.now();
    try {
      const tables = await adapter.execute(scenario, mode, params);
      res.json({ data: { tables }, meta: { ...meta(), requestId: randomUUID(), scenario: scenario.id, mode, procedure: scenario.procedures[mode], params, elapsedMs: Math.round((performance.now() - started) * 1000) / 1000, measuredAt: new Date().toISOString(), timingScope: 'Server adapter execution (connection + procedure + result mapping); không phải STATISTICS IO/TIME hoặc HTTP round trip' } });
    } finally { if (key) inFlight.delete(key); }
  });
  app.use('/api', (_req, _res, next) => next(new AppError(404, 'NOT_FOUND', 'API không tồn tại.')));
  const dist = fileURLToPath(new URL('../dist/', import.meta.url));
  if (existsSync(dist)) {
    app.use(express.static(dist));
    app.get('/{*path}', (_req, res) => res.sendFile('index.html', { root: dist }));
  }
  app.use((error, _req, res, _next) => {
    if (error instanceof AppError) return res.status(error.status).json({ error: { code: error.code, message: error.message, details: error.details } });
    if (error.type === 'entity.parse.failed') return res.status(400).json({ error: { code: 'INVALID_JSON', message: 'Nội dung JSON không hợp lệ.' } });
    if (error.type === 'entity.too.large') return res.status(413).json({ error: { code: 'BODY_TOO_LARGE', message: 'Nội dung yêu cầu quá lớn.' } });
    const sqlNumber = error.number || error.originalError?.info?.number;
    if (sqlNumber === 2627 || sqlNumber === 2601) return res.status(409).json({ error: { code: 'DUPLICATE', message: 'Mã đã tồn tại.', sqlNumber } });
    if (sqlNumber === 1222) return res.status(409).json({ error: { code: 'LOCK_TIMEOUT', message: 'Yêu cầu khác đang giữ dữ liệu này quá 5 giây. Thử lại sau.', sqlNumber } });
    if (sqlNumber === 547) {
      const constraint = error.message.match(/\b(?:CK|FK)_\w+/)?.[0];
      const message = error.message.includes('REFERENCE') ? 'Không xóa được vì dữ liệu khác đang tham chiếu' : constraint?.startsWith('FK_') ? 'Mã tham chiếu không tồn tại' : 'Dữ liệu vi phạm ràng buộc';
      return res.status(409).json({ error: { code: 'CONSTRAINT', message: `${message}${constraint ? ` (${constraint})` : ''}.`, sqlNumber } });
    }
    const business = sqlNumber >= 50000;
    const missing = sqlNumber === 2812 || sqlNumber === 208;
    return res.status(business ? 422 : 503).json({ error: { code: missing ? 'DB_NOT_READY' : business ? 'BUSINESS_RULE' : 'DB_UNAVAILABLE', message: business ? error.message : missing ? 'Thiếu bảng hoặc thủ tục. Cài SQL của kịch bản đang chọn trước khi chạy.' : 'Chưa kết nối được SQL Server. Kiểm tra cấu hình .env, driver và quyền Windows của tiến trình Node.', ...(sqlNumber ? { sqlNumber } : {}) } });
  });
  return app;
}
