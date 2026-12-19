import { useEffect, useState } from 'react';
import { api } from '../api.js';
import DataTable from '../components/DataTable.jsx';

export default function Catalog() {
  const [kind, setKind] = useState('products');
  const [search, setSearch] = useState('');
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(1);
  const [result, setResult] = useState(null);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(false);
  useEffect(() => {
    const controller = new AbortController();
    setLoading(true); setError(''); setResult(null);
    api(`/catalog?kind=${kind}&page=${page}&search=${encodeURIComponent(query)}`, { signal: controller.signal })
      .then(payload => setResult(payload.data)).catch(e => { if (e.name !== 'AbortError') setError(e.message); })
      .finally(() => { if (!controller.signal.aborted) setLoading(false); });
    return () => controller.abort();
  }, [kind, page, query]);
  return <section className="panel catalog-panel">
    <div className="section-heading"><div><span className="eyebrow">DANH MỤC DÙNG CHUNG</span><h2>Sản phẩm & tồn kho</h2></div><span className="pill">Chỉ đọc</span></div>
    <div className="catalog-toolbar"><div className="tab-list" aria-label="Loại danh mục">{[['products', 'Sản phẩm'], ['stock', 'Tồn kho'], ['branches', 'Chi nhánh']].map(([key, name]) => <button key={key} type="button" className={kind === key ? 'selected' : ''} aria-pressed={kind === key} onClick={() => { setKind(key); setPage(1); }}>{name}</button>)}</div>
      <form className="search-form" onSubmit={e => { e.preventDefault(); setPage(1); setQuery(search); }}><label htmlFor="catalog-search" className="sr-only">Tìm mã hoặc tên</label><input id="catalog-search" placeholder="Tìm mã hoặc tên…" value={search} maxLength={100} onChange={e => setSearch(e.target.value)} /><button className="secondary">Tìm</button></form></div>
    {error && <div role="alert" className="error-message">{error}</div>}
    {loading && <p className="loading-note" role="status">Đang tải danh mục…</p>}
    {result && <><DataTable table={result} label="Danh mục" /><div className="pagination"><span>{result.totalRows.toLocaleString('vi-VN')} dòng · trang {page}</span><div><button className="secondary small" disabled={page === 1} onClick={() => setPage(p => p - 1)}>← Trước</button><button className="secondary small" disabled={page * result.pageSize >= result.totalRows} onClick={() => setPage(p => p + 1)}>Sau →</button></div></div></>}
  </section>;
}
