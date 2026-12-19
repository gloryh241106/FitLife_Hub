import dotenv from 'dotenv';
import { fileURLToPath } from 'node:url';

dotenv.config({ path: fileURLToPath(new URL('../.env', import.meta.url)), quiet: true });

export function readConfig(env = process.env) {
  const mode = env.DATA_MODE || 'mock';
  if (!['mock', 'sql'].includes(mode)) throw new Error('DATA_MODE phải là mock hoặc sql.');
  const port = Number(env.PORT || 3001);
  if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('PORT không hợp lệ.');
  const timeout = Number(env.SQL_REQUEST_TIMEOUT_MS || 30000);
  if (!Number.isInteger(timeout) || timeout < 1000 || timeout > 120000) throw new Error('SQL_REQUEST_TIMEOUT_MS phải trong 1000..120000.');
  return {
    mode, port, host: env.HOST || '127.0.0.1',
    allowWrites: env.ALLOW_DB_WRITES === 'true',
    sql: {
      driver: env.SQL_DRIVER || 'windows', server: env.SQL_SERVER || 'localhost',
      database: env.SQL_DATABASE || 'CSDLNC_FITLIFE_HUB',
      odbcDriver: env.SQL_ODBC_DRIVER || 'ODBC Driver 18 for SQL Server',
      encrypt: env.SQL_ENCRYPT !== 'false', trustServerCertificate: env.SQL_TRUST_SERVER_CERTIFICATE === 'true',
      user: env.SQL_USER, password: env.SQL_PASSWORD, requestTimeout: timeout,
    },
  };
}
