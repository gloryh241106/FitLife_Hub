import { useState } from 'react';
import { api, downloadText } from '../api.js';
import DataTable from './DataTable.jsx';
import { Sparkle } from './CelestialDecor.jsx';

export function ParameterField({ field, value, onChange, disabled }) {
  const id = `parameter-${field.name}`;
  const props = { id, value, disabled, onChange: e => onChange(e.target.value), required: !field.nullable };
  return <div className="field"><label htmlFor={id}>{field.label}{field.nullable && <span> · tùy chọn</span>}</label>
    {field.options ? <select {...props}>{field.nullable && <option value="">(để trống)</option>}{field.options.map(v => <option value={v} key={v}>{v}</option>)}</select>
      : <input {...props} type={field.input || (field.type === 'date' ? 'date' : field.type === 'datetime' ? 'datetime-local' : ['int', 'money', 'percent'].includes(field.type) ? 'number' : 'text')} pattern={field.pattern} title={field.hint}
        step={field.type === 'percent' ? 0.01 : field.type === 'datetime' ? 1 : ['int', 'money', 'percent'].includes(field.type) ? 1 : undefined}
        min={['int', 'money', 'percent'].includes(field.type) ? field.min ?? 0 : undefined} max={field.max}
        maxLength={field.type === 'bigint' ? 19 : field.length} inputMode={field.type === 'bigint' ? 'numeric' : undefined}
        placeholder={field.nullable ? 'Để trống để xem tất cả' : ''} />}
  </div>;
}

export default function ScenarioRunner({ scenario, mode, dataMode, writesEnabled, onPay, initial }) {
  const invoice = scenario.id === 'HD';
  const defaults = () => Object.fromEntries(scenario.fields.map(f => [f.name, f.default ?? '']));
  const [params, setParams] = useState(() => ({ ...defaults(), ...initial }));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [result, setResult] = useState(null);
  const [confirmWrite, setConfirmWrite] = useState(false);
  const realWrite = dataMode === 'sql' && scenario.writes;
  async function run(event) {
    event.preventDefault(); setBusy(true); setError(''); setResult(null);
    try { setResult(await api(`/scenarios/${scenario.id}/run`, { method: 'POST', body: JSON.stringify({ mode, params, confirmWrite }) })); }
    catch (e) { setError(e.message); }
    finally { setBusy(false); setConfirmWrite(false); }
  }
  function exportResult() {
    const title = `${scenario.id}_${result.meta.mode}_${result.meta.dataMode}_${result.meta.requestId}`;
    downloadText(`${title}.json`, JSON.stringify(result, null, 2), 'application/json;charset=utf-8');
  }
  if (scenario.status === 'pending') return <section className="panel pending-panel"><span className="large-mark">↗</span><h2>Không gian tích hợp đã sẵn sàng</h2><p>{scenario.description}</p><p className="muted">Phụ trách: {scenario.owner}. Đăng ký thủ tục và trường nhập trong server/scenarios.js để dùng chung màn hình này.</p></section>;
  return <div className="runner-grid">
    <section className="panel parameter-panel">
      <div className="section-heading"><div><span className="eyebrow">01 / THIẾT LẬP</span><h2>Tham số kịch bản</h2></div><span className="pill">{invoice ? 'Hóa đơn' : ['KB03', 'KB04', 'KB10'].includes(scenario.id) ? 'Thanh toán' : scenario.writes ? 'Ghi dữ liệu' : 'Báo cáo'}</span></div>
      {scenario.note && <p className="context-note">{scenario.note}</p>}
      <form onSubmit={run} onChange={e => { if (e.target.type !== 'checkbox') setConfirmWrite(false); }}>
        <div className="fields-grid">{scenario.fields.map(field => <ParameterField key={field.name} field={field} value={params[field.name]} disabled={busy} onChange={value => setParams(previous => ({ ...previous, [field.name]: value }))} />)}</div>
        {realWrite && <div className="write-confirm">
          {!writesEnabled ? <p>Ghi dữ liệu thật đang khóa trong cấu hình máy chủ.</p> : <label><input type="checkbox" checked={confirmWrite} onChange={e => setConfirmWrite(e.target.checked)} />Tôi xác nhận {invoice ? 'lập hóa đơn' : 'ghi dữ liệu'} trong SQL Server.</label>}
        </div>}
        <div className="form-actions"><button className="primary" disabled={busy || (realWrite && (!writesEnabled || !confirmWrite))}>{busy ? 'Đang thực hiện…' : invoice ? 'Lập hóa đơn' : `Chạy ${scenario.id} · ${mode}`}<Sparkle className="button-sparkle" /></button>
          <button type="button" className="text-button" disabled={busy} onClick={() => { setParams(defaults()); setError(''); setResult(null); setConfirmWrite(false); }}>Mặc định</button></div>
      </form>
      {error && <div className="error-message" role="alert">{error}</div>}
    </section>
    <section className="panel result-panel" aria-busy={busy} aria-live="polite">
      <div className="section-heading"><div><span className="eyebrow">02 / QUAN SÁT</span><h2>Kết quả thực thi</h2></div>{result && <button type="button" className="secondary small" onClick={exportResult}>Tải JSON ↓</button>}</div>
      {!result ? <div className="empty-result"><div className="result-symbol" aria-hidden="true"><Sparkle /><span className="symbol-orbit" /></div><h3>{busy ? 'Đang chờ kết quả' : 'Sẵn sàng cho lượt chạy đầu tiên'}</h3><p>Chọn Base hoặc Opt, kiểm tra tham số và bấm chạy.<br />Các tập kết quả sẽ hiển thị tại đây.</p></div> : <>
        <div className="run-meta"><div><span>Nguồn kết quả</span><strong>{result.meta.dataMode === 'mock' ? 'Minh họa' : 'SQL Server'}</strong></div><div><span>Phiên bản đã chạy</span><strong>{invoice ? 'Dùng chung' : result.meta.mode}</strong></div><div><span>Thời gian API</span><strong>{result.meta.elapsedMs.toLocaleString('vi-VN')} <small>ms</small></strong></div></div>
        {result.meta.dataMode === 'mock' && <p className="demo-note">Kết quả minh họa cấu trúc giao diện, không phải bằng chứng SQL hoặc benchmark.</p>}
        {result.data.tables.length === 0 && <p className="empty-table">Thủ tục hoàn tất và không trả tập kết quả.</p>}
        {result.data.tables.map((table, index) => <div className="result-set" key={index}><div className="table-title">Tập kết quả {index + 1}<span>{table.totalRows} dòng</span></div><DataTable table={table} label={`Tập kết quả ${index + 1}`} /></div>)}
        {invoice && result.data.tables[0]?.rows[0] && <div className="form-actions">
          {['KB03', 'KB04'].map(id => <button type="button" key={id} className="secondary" onClick={() => onPay(id, result.data.tables[0].rows[0], result.meta.params.NgayLap)}>Thanh toán {id} →</button>)}
        </div>}
        <details className="request-details"><summary>Chi tiết lượt chạy</summary><p>Procedure: <code>{result.meta.procedure}</code></p><p>Thời điểm: {new Date(result.meta.measuredAt).toLocaleString('vi-VN')}</p><p>Thời gian gồm xử lý API, không thay thế IO/TIME hoặc phép đo nhiều phiên.</p><pre>{JSON.stringify(result.meta.params, null, 2)}</pre></details>
      </>}
    </section>
  </div>;
}
