import { readConfig } from './config.js';
import { createApp } from './app.js';
import { createMockAdapter } from './adapters/mock.js';
import { createSqlAdapter } from './adapters/sql.js';

const config = readConfig();
const adapter = config.mode === 'mock' ? createMockAdapter() : createSqlAdapter(config.sql);
const app = createApp({ config, adapter });
const server = app.listen(config.port, config.host, () => {
  console.log(`FitLife Hub: http://${config.host}:${config.port} | DATA_MODE=${config.mode}`);
  console.log(config.mode === 'mock' ? 'Chế độ minh họa: không kết nối hoặc sửa database.' : `SQL mode: ghi dữ liệu ${config.allowWrites ? 'đã bật' : 'đang khóa'}.`);
});
server.on('error', error => { console.error(`Không khởi động được API: ${error.code}`); process.exitCode = 1; });
async function close() { server.close(); await adapter.close().catch(() => {}); }
process.once('SIGINT', close);
process.once('SIGTERM', close);
