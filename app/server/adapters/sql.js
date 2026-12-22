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
        if (config.driver === 'windows') {
          // Tự ghép chuỗi kết nối: mssql luôn thêm ",1433" (lỗi khi SQL Server tắt TCP) và bỏ qua trustServerCertificate.
          const yes = value => value ? 'yes' : 'no';
          dbConfig.connectionString = `Driver={${config.odbcDriver}};Server=${config.server};Database=${config.database};Trusted_Connection=yes;Encrypt=${yes(config.encrypt)};TrustServerCertificate=${yes(config.trustServerCertificate)};`;
        }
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
    const types = { bigint: () => sql.BigInt, int: () => sql.Int, money: () => sql.Decimal(19, 0), percent: () => sql.Decimal(5, 2), date: () => sql.Date, datetime: () => sql.DateTime2(0), varchar: () => sql.VarChar(field.length), nvarchar: () => sql.NVarChar(field.length) };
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
      if (scenario.id === 'HD') {
        const result = await request.query(`EXEC dbo.usp_KB0304_LapHoaDonSanPham
          @MaHoaDon,@MaChiTiet,@MaHoiVien,@MaNhanVienLap,@MaCN,@MaSP,@SoLuong,@DonGia,@TyLeGiamGia,@NgayLap;
          SELECT CONVERT(varchar(20),MaHoaDon) AS MaHoaDon, KetQuaThanhToan,
            dbo.fn_ThanhTienHoaDon(MaHoaDon) AS ThanhTien FROM dbo.HOADON WHERE MaHoaDon=@MaHoaDon;`);
        return result.recordsets.map(toTable);
      }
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
        branches: { from: 'dbo.CHINHANH', columns: 'MaCN,TenCN,DiaChi,SDT,CONVERT(char(5),GioMoCua,108) AS GioMoCua,CONVERT(char(5),GioDongCua,108) AS GioDongCua,SucChuaToiDa', filter: 'MaCN LIKE @search OR TenCN LIKE @search', order: 'MaCN' },
        employees: { from: 'dbo.NHANVIEN n LEFT JOIN dbo.LICHSU_CONGTAC l ON l.MaNhanVien=n.MaNhanVien AND l.ThoiDiemKetThuc IS NULL', columns: 'n.MaNhanVien,n.HoTen,n.SDT,n.ChucVu,n.LuongCoBan,l.MaCN', filter: 'n.MaNhanVien LIKE @search OR n.HoTen LIKE @search OR n.ChucVu LIKE @search OR l.MaCN LIKE @search', order: 'n.MaNhanVien' },
        // Hạng không lưu: tính bằng fn_XepHang (KB10_01_proc.sql). Ngày đổi sang chuỗi để không lệch múi giờ.
        members: { from: 'dbo.HOIVIEN', columns: 'MaHoiVien,HoTen,CCCD,GioiTinh,CONVERT(char(10),NgaySinh,23) AS NgaySinh,CONVERT(char(10),NgayDangKy,23) AS NgayDangKy,SDT,Email,DiemLoyalty,TongChiTieu12Thang,dbo.fn_XepHang(TongChiTieu12Thang) AS Hang', filter: 'CAST(MaHoiVien AS varchar(20)) LIKE @search OR HoTen LIKE @search OR SDT LIKE @search OR CCCD LIKE @search', order: 'MaHoiVien' },
      };
      const source = sources[kind];
      const literal = search.replace(/[\[\]%_]/g, c => `[${c}]`);
      request.input('search', sql.NVarChar(500), `%${literal}%`).input('offset', sql.Int, (page - 1) * pageSize).input('limit', sql.Int, pageSize);
      const result = await request.query(`SELECT ${source.columns} FROM ${source.from} WHERE (${source.filter}) ORDER BY ${source.order} OFFSET @offset ROWS FETCH NEXT @limit ROWS ONLY; SELECT COUNT_BIG(*) AS Total FROM ${source.from} WHERE (${source.filter});`);
      return { ...toTable(result.recordsets[0]), totalRows: Number(result.recordsets[1][0].Total), page, pageSize };
    },
    // action: insert | update | delete. values đã qua validateCatalogRow; tên bảng/cột nằm cố định ở đây.
    async writeCatalog({ kind, action, fields, values }) {
      const statement = {
        branches: {
          insert: 'INSERT dbo.CHINHANH (MaCN,TenCN,DiaChi,SDT,GioMoCua,GioDongCua,SucChuaToiDa) VALUES (@MaCN,@TenCN,@DiaChi,@SDT,@GioMoCua,@GioDongCua,@SucChuaToiDa);',
          update: 'UPDATE dbo.CHINHANH SET TenCN=@TenCN,DiaChi=@DiaChi,SDT=@SDT,GioMoCua=@GioMoCua,GioDongCua=@GioDongCua,SucChuaToiDa=@SucChuaToiDa WHERE MaCN=@MaCN;',
          delete: 'DELETE dbo.CHINHANH WHERE MaCN=@MaCN;',
        },
        members: {
          insert: 'INSERT dbo.HOIVIEN (MaHoiVien,CCCD,HoTen,GioiTinh,NgaySinh,NgayDangKy,SDT,Email) VALUES (@MaHoiVien,@CCCD,@HoTen,@GioiTinh,@NgaySinh,@NgayDangKy,@SDT,@Email);',
          update: 'UPDATE dbo.HOIVIEN SET CCCD=@CCCD,HoTen=@HoTen,GioiTinh=@GioiTinh,NgaySinh=@NgaySinh,NgayDangKy=@NgayDangKy,SDT=@SDT,Email=@Email WHERE MaHoiVien=@MaHoiVien;',
          // Hội viên đã có hóa đơn, check-in, quyền... bị khóa ngoại chặn (lỗi 547), không xóa lan.
          delete: 'DELETE dbo.HOIVIEN WHERE MaHoiVien=@MaHoiVien;',
        },
        employees: {
          insert: `INSERT dbo.NHANVIEN (MaNhanVien,HoTen,SDT,ChucVu,LuongCoBan) VALUES (@MaNhanVien,@HoTen,@SDT,@ChucVu,@LuongCoBan);
            INSERT dbo.LICHSU_CONGTAC (MaNhanVien,ThoiDiemBatDau,MaCN) VALUES (@MaNhanVien,SYSDATETIME(),@MaCN);`,
          update: 'UPDATE dbo.NHANVIEN SET HoTen=@HoTen,SDT=@SDT,ChucVu=@ChucVu,LuongCoBan=@LuongCoBan WHERE MaNhanVien=@MaNhanVien;',
          // Chỉ xóa được người nhập nhầm: đã điều chuyển thì giữ lịch sử, đã có giao dịch thì khóa ngoại chặn.
          delete: `IF (SELECT COUNT(*) FROM dbo.LICHSU_CONGTAC WITH (UPDLOCK,HOLDLOCK) WHERE MaNhanVien=@MaNhanVien) > 1
              THROW 50091, N'Nhân viên đã từng điều chuyển, không xóa để giữ lịch sử công tác.', 1;
            DELETE dbo.LICHSU_CONGTAC WHERE MaNhanVien=@MaNhanVien;
            DELETE dbo.NHANVIEN WHERE MaNhanVien=@MaNhanVien;`,
        },
      }[kind][action];
      const connection = await pool();
      const request = connection.request();
      for (const field of fields) if (field.name in values) input(request, field, values[field.name]);
      await request.query(`SET NOCOUNT ON; SET XACT_ABORT ON; BEGIN TRANSACTION;
        ${statement}
        IF @@ROWCOUNT = 0 THROW 50090, N'Không tìm thấy mã cần sửa hoặc xóa.', 1;
        COMMIT TRANSACTION;`);
    },
    async close() { if (poolPromise) { const connection = await poolPromise; await connection.close(); } },
  };
}
