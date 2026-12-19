import { useState } from 'react';
import { api } from '../api.js';
import { ParameterField } from './ScenarioRunner.jsx';

export default function CatalogForm({ kind, edit, row, onSaved, onCancel }) {
  const id = row[edit.key];
  const fields = edit.fields.filter(f => !id || !f.createOnly);
  const [values, setValues] = useState(() => Object.fromEntries(fields.map(f => [f.name, String(row[f.name] ?? f.default ?? '')])));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function save(event) {
    event.preventDefault(); setBusy(true); setError('');
    try {
      const { data } = await api(`/catalog/${kind}${id ? `/${encodeURIComponent(id)}` : ''}`, { method: id ? 'PUT' : 'POST', body: JSON.stringify(values) });
      onSaved(`Đã ${id ? 'sửa' : 'thêm'} ${edit.title} ${data[edit.key]}.`);
    } catch (e) { setError(e.message); setBusy(false); }
  }
  return <form className="catalog-form" onSubmit={save} aria-label={id ? `Sửa ${id}` : `Thêm ${edit.title}`}>
    <h3>{id ? `Sửa ${edit.title} ${id}` : `Thêm ${edit.title}`}</h3>
    <div className="fields-grid">{fields.map(field => <ParameterField key={field.name} field={field} value={values[field.name]} disabled={busy} onChange={value => setValues(previous => ({ ...previous, [field.name]: value }))} />)}</div>
    {error && <div className="error-message" role="alert">{error}</div>}
    <div className="form-actions"><button className="primary" disabled={busy}>{busy ? 'Đang lưu…' : 'Lưu'}</button><button type="button" className="text-button" disabled={busy} onClick={onCancel}>Hủy</button></div>
  </form>;
}
