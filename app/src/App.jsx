import { useEffect, useState } from 'react';
import { api } from './api.js';
import ScenarioRunner from './components/ScenarioRunner.jsx';
import Catalog from './pages/Catalog.jsx';
import ModePicker from './components/ModePicker.jsx';
import ThemePicker, { savedTheme, THEME_KEY, THEMES } from './components/ThemePicker.jsx';
import { Bow, CosmicBackdrop, HeroSky, LaceTrim, OrbitSticker, Sparkle } from './components/CelestialDecor.jsx';

function route() { return window.location.hash.slice(1) || 'KB03'; }
function Logo() { return <div className="brand-emblem" aria-hidden="true"><Sparkle /></div>; }

export default function App() {
  const [selected, setSelected] = useState(route);
  const [invoice, setInvoice] = useState(null);
  const [transfer, setTransfer] = useState(null);
  function pay(id, row, date) {
    setTransfer({ id, params: {
      MaHoaDon: row.MaHoaDon, SoTienThanhToan: row.ThanhTien,
      ThamChieuNguon: `HD-${row.MaHoaDon}`, PhuongThuc: Number(row.ThanhTien) ? 'VNPay' : 'Nội bộ',
      ThoiDiem: date,
    } });
    setMode('Opt');
    window.location.hash = id;
  }
  const [scenarios, setScenarios] = useState([]);
  const [meta, setMeta] = useState({ dataMode: 'loading', writesEnabled: false });
  const [mode, setMode] = useState('Base');
  const [health, setHealth] = useState(null);
  const [healthError, setHealthError] = useState('');
  const [error, setError] = useState('');
  const [menuOpen, setMenuOpen] = useState(false);
  const [theme, setTheme] = useState(savedTheme);
  useEffect(() => {
    document.documentElement.dataset.theme = theme;
    document.querySelector('meta[name="theme-color"]')?.setAttribute('content', THEMES.find(item => item.key === theme).color);
    try { localStorage.setItem(THEME_KEY, theme); } catch { /* Theme still works when storage is unavailable. */ }
  }, [theme]);
  async function refreshHealth() {
    setHealth(null); setHealthError('');
    try { const response = await api('/health'); setHealth(response.data); }
    catch (e) { setHealthError(e.message); }
  }
  useEffect(() => {
    api('/scenarios').then(response => { setScenarios(response.data); setInvoice(response.invoice); setMeta(response.meta); }).catch(e => setError(e.message));
    refreshHealth();
    const changed = () => { setSelected(route()); setTransfer(t => t?.id === route() ? t : null); setMenuOpen(false); };
    window.addEventListener('hashchange', changed);
    return () => window.removeEventListener('hashchange', changed);
  }, []);
  const scenario = selected === 'HD' ? invoice : scenarios.find(s => s.id === selected);
  const hr = selected === 'hr';
  const members = selected === 'members';
  const group = hr ? 'hr' : members ? 'members' : 'goods';
  const catalog = hr || members || selected === 'catalog';
  const mock = meta.dataMode === 'mock';
  return <><a href="#main" className="skip-link" onClick={e => { e.preventDefault(); document.getElementById('main').focus(); }}>Đến nội dung chính</a><CosmicBackdrop /><div className="app-shell">
    <aside className={`sidebar ${menuOpen ? 'open' : ''}`}>
      <a className="brand" href="#KB03"><Logo /><span>FitLife<span className="brand-hub"> Hub</span><small>KHÔNG GIAN VẬN HÀNH</small></span></a>
      <div className="sidebar-navigation">
      <div className="nav-section-label">KHÁM PHÁ KỊCH BẢN <span>{scenarios.length.toString().padStart(2, '0')}</span></div>
      <nav aria-label="Kịch bản">{scenarios.map(item => <a key={item.id} href={`#${item.id}`} className={`nav-item ${selected === item.id ? 'active' : ''}`} aria-current={selected === item.id ? 'page' : undefined}><span className="nav-code">{item.id.replace('KB', '')}</span><span>{item.title}</span>{item.status === 'pending' && <span className="pending-dot" title="Chờ tích hợp" />}</a>)}</nav>
      <div className="nav-divider" />
      <a href="#HD" className={`nav-item ${selected === 'HD' ? 'active' : ''}`}><span className="nav-code">+</span><span>Lập hóa đơn</span></a>
      <a href="#catalog" className={`nav-item ${selected === 'catalog' ? 'active' : ''}`}><span className="nav-code">▦</span><span>Sản phẩm & tồn kho</span></a>
      <a href="#hr" className={`nav-item ${selected === 'hr' ? 'active' : ''}`}><span className="nav-code">⌂</span><span>Chi nhánh & nhân sự</span></a>
      <a href="#members" className={`nav-item ${selected === 'members' ? 'active' : ''}`}><span className="nav-code">♡</span><span>Hội viên & Loyalty</span></a>
      </div>
      <div className="sidebar-keepsake" aria-hidden="true"><span className="pearl-thread" /><Bow /><span className="pearl-thread" /></div>
      <div className="sidebar-bottom"><span className="avatar">FL</span><div><strong>FitLife Hub</strong><small>Đồ án CSDL nâng cao · Nhóm 3</small></div></div>
    </aside>
    <div className="workspace">
      <header className="topbar"><div className="breadcrumb"><button className="mobile-menu" onClick={() => setMenuOpen(o => !o)} aria-label="Mở danh sách kịch bản" aria-expanded={menuOpen}>☰</button><span>Không gian làm việc</span><span className="slash">/</span><strong>{catalog ? 'Danh mục' : selected}</strong></div><div className="topbar-tools"><ThemePicker theme={theme} onChange={setTheme} /><span className={`environment ${mock ? 'demo' : ''}`}><i />{meta.dataMode === 'loading' ? 'Đang kết nối API' : mock ? 'Chế độ minh họa' : 'SQL Server'}</span></div></header>
      <main id="main" tabIndex={-1}>
        <div className="page-heading"><HeroSky /><div className="hero-copy"><span className="eyebrow"><Sparkle /> FITLIFE HUB / {catalog ? 'DANH MỤC' : 'KỊCH BẢN THỰC NGHIỆM'}</span><h1>{hr ? 'Chi nhánh & nhân sự' : members ? 'Hội viên & Loyalty' : catalog ? 'Mọi sản phẩm, một góc nhìn.' : scenario?.title || 'Đang tải kịch bản…'}</h1><p>{hr ? 'Tra cứu, thêm, sửa, xóa chi nhánh và nhân viên.' : members ? 'Tra cứu, thêm, sửa, xóa hồ sơ hội viên; xem điểm, chi tiêu 12 tháng và hạng do KB10 cập nhật.' : catalog ? 'Tra cứu sản phẩm và tồn kho theo chi nhánh.' : scenario?.description}</p><div className="hero-ornament" aria-hidden="true"><span /><Bow /><span /></div></div><OrbitSticker />{!catalog && selected !== 'HD' && <div className="version-control"><span>Phiên bản thực thi</span><ModePicker mode={mode} onChange={setMode} /></div>}<LaceTrim /></div>
        <div className={`source-banner ${mock ? 'mock' : ''}`}><span className="banner-icon" aria-hidden="true">{mock ? '◌' : '⌁'}</span><div><strong>{mock ? 'Khung đang dùng dữ liệu minh họa' : 'Nguồn dữ liệu SQL Server'}</strong><p>{mock ? 'Các bạn có thể tích hợp và thử giao diện ngay, chưa tác động database.' : healthError || (health ? `${health.DatabaseName || 'SQL Server'} · Ghi dữ liệu ${meta.writesEnabled ? 'đã bật' : 'đang khóa'}` : 'Đang kiểm tra kết nối…')}</p></div><button type="button" onClick={refreshHealth} className="banner-action" aria-label="Kiểm tra lại kết nối">↻</button></div>
        {error ? <div role="alert" className="error-message">{error}</div> : catalog ? <Catalog key={selected} group={group} writesEnabled={meta.writesEnabled} /> : scenario ? <ScenarioRunner key={`${scenario.id}-${mode}`} scenario={scenario} mode={selected === 'HD' ? 'Opt' : mode} onPay={pay} initial={transfer?.id === selected ? transfer.params : null} dataMode={meta.dataMode} writesEnabled={meta.writesEnabled} /> : scenarios.length > 0 ? <div className="panel"><p>Không tìm thấy kịch bản. Chọn một mục trong danh sách.</p></div> : <p role="status">Đang tải cấu hình…</p>}
        <footer className="page-footer"><span className="footer-brand"><Sparkle /> FitLife Hub · Giai đoạn 2</span><span>{hr ? 'Phụ trách: Hoàng' : members ? 'Phụ trách: Sơn' : catalog ? 'Danh mục chỉ đọc' : `Phụ trách: ${scenario?.owner || '—'}`}<span className="footer-dot">✧</span>Base / Opt dùng chung bộ tham số</span></footer>
      </main>
    </div>
  </div></>;
}
