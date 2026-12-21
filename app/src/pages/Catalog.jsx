import { useEffect, useState } from 'react';
import { api } from '../api.js';
import DataTable from '../components/DataTable.jsx';
import CatalogForm from '../components/CatalogForm.jsx';

const TABS = { hr: [['branches', 'Chi nhánh'], ['employees', 'Nhân viên']], goods: [['products', 'Sản phẩm'], ['stock', 'Tồn kho']], members: [['members', 'Hội viên']] };
const TITLES = { hr: 'Chi nhánh & nhân sự', goods: 'Sản phẩm & tồn kho', members: 'Hội viên & Loyalty' };

export default function Catalog({ group = 'goods', writesEnabled }) {
  const tabs = TABS[group];
  const [kind, setKind] = useState(tabs[0][0]);
  const [search, setSearch] = useState('');
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(1);
  const [result, setResult] = useState(null);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  const [editing, setEditing] = useState(null); // null: đóng form, {}: thêm mới, {...}: dòng đang sửa
  const [notice, setNotice] = useState('');
  const [version, setVersion] = useState(0);
  useEffect(() => {
    const controller = new AbortController();
    setLoading(true); setError(''); setResult(null);
    api(`/catalog?kind=${kind}&page=${page}&search=${encodeURIComponent(query)}`, { signal: controller.signal })
      .then(payload => setResult(payload.data)).catch(e => { if (e.name !== 'AbortError') setError(e.message); })
      .finally(() => { if (!controller.signal.aborted) setLoading(false); });
    return () => controller.abort();
  }, [kind, page, query, version]);
  const edit = result?.edit;
  function saved(message) { setEditing(null); setNotice(message); setVersion(v => v + 1); }
  async function remove(row) {
    const id = row[edit.key];
    if (!window.confirm(`Xóa ${edit.title} ${id}? Không hoàn tác được.`)) return;
    setError(''); setNotice('');
    try { await api(`/catalog/${kind}/${encodeURIComponent(id)}`, { method: 'DELETE' }); saved(`Đã xóa ${edit.title} ${id}.`); }
    catch (e) { setError(e.message); }
  }
  return <section className="panel catalog-panel">
    <div className="section-heading"><div><span className="eyebrow">DANH MỤC DÙNG CHUNG</span><h2>{TITLES[group]}</h2></div><span className="pill">{group !== 'goods' && writesEnabled ? 'Đọc và ghi' : 'Chỉ đọc'}</span></div>
    <div className="catalog-toolbar"><div className="tab-list" aria-label="Loại danh mục">{tabs.map(([key, name]) => <button key={key} type="button" className={kind === key ? 'selected' : ''} aria-pressed={kind === key} onClick={() => { setKind(key); setPage(1); setEditing(null); setNotice(''); }}>{name}</button>)}</div>
      <form className="search-form" onSubmit={e => { e.preventDefault(); setPage(1); setQuery(search); }}><label htmlFor="catalog-search" className="sr-only">Tìm mã hoặc tên</label><input id="catalog-search" placeholder="Tìm mã hoặc tên…" value={search} maxLength={100} onChange={e => setSearch(e.target.value)} /><button className="secondary">Tìm</button></form>
      {edit && writesEnabled && <button type="button" className="secondary" onClick={() => { setNotice(''); setEditing({}); }}>Thêm {edit.title}</button>}</div>
    {edit && editing && <CatalogForm key={editing[edit.key] || 'new'} kind={kind} edit={edit} row={editing} onSaved={saved} onCancel={() => setEditing(null)} />}
    {notice && <p role="status" className="table-note">{notice}</p>}
    {error && <div role="alert" className="error-message">{error}</div>}
    {loading && <p className="loading-note" role="status">Đang tải danh mục…</p>}
    {result && <><DataTable table={result} label="Danh mục" actions={edit && writesEnabled ? row => <span className="row-actions"><button type="button" className="secondary small" aria-label={`Sửa ${row[edit.key]}`} onClick={() => { setNotice(''); setEditing(row); }}>Sửa</button><button type="button" className="secondary small" aria-label={`Xóa ${row[edit.key]}`} onClick={() => remove(row)}>Xóa</button></span> : undefined} /><div className="pagination"><span>{result.totalRows.toLocaleString('vi-VN')} dòng · trang {page}</span><div><button className="secondary small" disabled={page === 1} onClick={() => setPage(p => p - 1)}>← Trước</button><button className="secondary small" disabled={page * result.pageSize >= result.totalRows} onClick={() => setPage(p => p + 1)}>Sau →</button></div></div></>}
  </section>;
}
