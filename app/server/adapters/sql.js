import { createRequire } from 'node:module';
import { AppError } from '../validation.js';
const require = createRequire(import.meta.url);
const sqlDate = value => new Date(`${value.length === 10 ? `${value}T00:00:00` : value.length === 16 ? `${value}:00` : value}Z`);

export function createSqlAdapter(config) {
  let poolPromise;
  let sql;
  async function pool() {
    if (!poolPromise) {
      poolPromise = (async () => {
        if (!['windows', 'tedious'].includes(config.driver)) throw new AppError(503, 'DB_CONFIG', 'SQL_DRIVER phải là windows hoặc tedious.');
        try { sql = require(config.driver === 'windows' ? 'mssql/msnodesqlv8' : 'mssql'); }
        catch { throw new AppError(503, 'DB_DRIVER', 'Chưa cài driver SQL. Windows Authentication: chạy npm install msnodesqlv8 trong app rồi khởi động lại.'); }
        const options = { encrypt: config.encrypt, trustServerCertificate: config.trustServerCertificate, useUTC: true };
        const dbConfig = {
          server: config.server, database: config.database, requestTimeout: config.requestTimeout,
          connectionTimeout: 8000, pool: { max: 5, min: 0, idleTimeoutMillis: 30000 }, options,
        };
        if (config.driver === 'windows') { dbConfig.driver = config.odbcDriver; options.trustedConnection = true; }
        else {
          if (!config.user || !config.password) throw new AppError(503, 'DB_CONFIG', 'Cần SQL_USER và SQL_PASSWORD khi dùng SQL_DRIVER=tedious.');
          dbConfig.user = config.user; dbConfig.password = config.password;
        }
        const connection = new sql.ConnectionPool(dbConfig);
        connection.on('error', () => {}); // Request errors are handled by the API; avoid logging credentials.
        await connection.connect();
        return connection;
      })().catch(error => { poolPromise = undefined; throw error; });
    }
    return poolPromise;
  }
  function input(request, field, value) {
    const types = { bigint: () => sql.BigInt, int: () => sql.Int, money: () => sql.Decimal(19, 0), date: () => sql.Date, datetime: () => sql.DateTime2(0), varchar: () => sql.VarChar(field.length), nvarchar: () => sql.NVarChar(field.length) };
    return request.input(field.name, types[field.type](), value !== null && ['date', 'datetime'].includes(field.type) ? sqlDate(value) : value);
  }
  function toTable(recordset) {
    const columns = Object.keys(recordset.columns || recordset[0] || {});
    return { columns, rows: recordset.slice(0, 200), totalRows: recordset.length, truncated: recordset.length > 200 };
  }
  return {
    async health() {
      const connection = await pool();
      const result = await connection.request().query('SELECT DB_NAME() AS DatabaseName, CAST(SERVERPROPERTY(\'ProductVersion\') AS nvarchar(128)) AS SqlVersion;');
      return { connected: true, source: 'sql', ...result.recordset[0] };
    },
    async execute(scenario, mode, params) {
      const connection = await pool();
      const request = connection.request();
      for (const field of scenario.fields) input(request, field, params[field.name]);
      const result = await request.execute(scenario.procedures[mode]);
      return (result.recordsets || []).map(toTable);
    },
    async catalog({ kind, search, page, pageSize }) {
      const connection = await pool();
      const request = connection.request();
      // SQL structure comes only from this fixed mapping; search/paging are parameters.
      const sources = {
        products: { from: 'dbo.SANPHAM p', columns: 'p.MaSP,p.TenSP,p.Loai,p.GiaTien', filter: 'p.MaSP LIKE @search OR p.TenSP LIKE @search', order: 'p.MaSP' },
        stock: { from: 'dbo.TONKHO t JOIN dbo.SANPHAM p ON p.MaSP=t.MaSP', columns: 't.MaCN,t.MaSP,p.TenSP,t.SoLuongHienCo', filter: 't.MaCN LIKE @search OR p.MaSP LIKE @search OR p.TenSP LIKE @search', order: 't.MaCN,t.MaSP' },
        branches: { from: 'dbo.CHINHANH', columns: 'MaCN,TenCN,DiaChi', filter: 'MaCN LIKE @search OR TenCN LIKE @search', order: 'MaCN' },
      };
      const source = sources[kind];
      const literal = search.replace(/[\[\]%_]/g, c => `[${c}]`);
      request.input('search', sql.NVarChar(500), `%${literal}%`).input('offset', sql.Int, (page - 1) * pageSize).input('limit', sql.Int, pageSize);
      const result = await request.query(`SELECT ${source.columns} FROM ${source.from} WHERE (${source.filter}) ORDER BY ${source.order} OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY; SELECT COUNT_BIG(*) AS Total FROM ${source.from} WHERE (${source.filter});`);
      return { ...toTable(result.recordsets[0]), totalRows: Number(result.recordsets[1][0].Total), page, pageSize };
    },
    async close() { if (poolPromise) { const connection = await poolPromise; await connection.close(); } },
  };
}
