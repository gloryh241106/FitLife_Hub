# FitLife Hub – khung Express + React (P4.01)

Khung chạy chung cho nhóm: thanh điều hướng 10 kịch bản, Base/Opt, form tham số theo cấu hình, nhiều tập kết quả, lỗi nghiệp vụ và xuất JSON. Có trang sản phẩm/tồn kho chỉ đọc và trang chi nhánh/nhân sự thêm, sửa, xóa được. Không cần database để tích hợp giao diện.

## Lập hóa đơn và chạy SQL thật

Xem [cách cài, mở demo và chọn mã thử](../docs/bao_cao/P5.12_cai_dat_va_ban_giao.md) và [ảnh SQL thật](../docs/evidence/P4.07/README.md). Mục **Lập hóa đơn** dùng POST /api/scenarios/HD/run. Nhập hai mã mới và giá bán, xác nhận để lập đơn nháp rồi chọn KB03 hoặc KB04. Hệ thống chuyển mã, tiền, nguồn và ngày sang mẫu thanh toán. Người dùng kiểm tra và xác nhận lần nữa để ghi nhận giao dịch. Thuế và cổng thanh toán thực nằm ngoài phạm vi mô phỏng. Bộ kiểm thử nhiều phiên dùng script riêng.

## Chạy nhanh

Node trên máy cần phù hợp `engines` trong package.json (đã thử bằng Node 26.13.1, npm 11.20.0). Từ thư mục dự án mở CMD:

```bat
cd app
npm ci
npm run dev
```

Mở **http://127.0.0.1:5173**. Một lệnh mở Express ở cổng 3001 và Vite/React ở cổng 5173. Ctrl+C để dừng. Khi chạy trong PowerShell bị chặn `npm.ps1`, dùng `npm.cmd` thay `npm`.

Mặc định DATA_MODE=mock, giao diện ghi rõ **Minh họa**; chạy form không kết nối hoặc thay đổi SQL Server. Mock minh họa cấu trúc dữ liệu, không giả lập đầy đủ thanh toán/tồn hay tạo bằng chứng database. Không cần copy .env nếu chỉ thử khung.

Chạy bản build:

```bat
npm run build
npm start
```

Mở **http://127.0.0.1:3001**. Express phục vụ cả bản React build và API. Không commit `node_modules`, `dist` hoặc `.env`; đã có `.gitignore`. `package-lock.json` được giữ để các máy cài cùng phiên bản.

## Chọn màu giao diện

Ở góc trên bên phải, chọn **Hồng**, **Vàng nâu**, **Xanh lam** hoặc **Xanh lục**. Bốn theme dùng chung bố cục: nền galaxy gradient nhiều lớp, khung trắng trong suốt, nút bóng, sao lấp lánh và viền giấy lượn. Lựa chọn được lưu trên trình duyệt; đổi màu giữ nguyên tham số, Base/Opt và kết quả đang xem. Khi trình duyệt chặn lưu trữ, vẫn đổi được màu trong phiên hiện tại. Trên điện thoại, bốn nút màu hiện dạng ngọc tròn, nút đang chọn kèm tên màu.

Giao diện tự thu gọn trên điện thoại. Hiệu ứng sao/hành tinh dừng khi hệ điều hành bật giảm chuyển động. Hình trang trí là SVG/CSS nội bộ, không cần tải ảnh hoặc font từ bên ngoài. Bảng màu nằm trong `src/styles.css`, công tắc trong `src/components/ThemePicker.jsx`.

Trên desktop, thanh menu nằm liền trong khung; vùng nội dung cuộn riêng và thanh công cụ phía trên luôn sẵn để chọn màu. Khi màn hình thấp, chỉ danh sách menu cuộn trong thanh bên. Nền có 16 cánh hoa/sao rơi chậm trong 26–44 giây mỗi vòng, không chặn thao tác chuột và được ẩn khi bật giảm chuyển động. Khung tiêu đề có ba đám mây SVG trôi nhẹ, sao, trăng và nét chòm sao/quỹ đạo; tất cả hiệu ứng dừng khi bật giảm chuyển động. Viền ren tim, nơ và đường chỉ dùng chung cho bốn theme; đã bỏ các câu tiếng Anh trang trí.

[Ảnh và kiểm thử bốn theme](../docs/evidence/P4.01/Themes/README.md).

Nền chọn của bảng màu và Base/Opt trượt trong 420ms, tự đo lại vị trí khi đổi cỡ màn hình. Khi bật giảm chuyển động, lựa chọn cập nhật ngay. Menu bên trái chỉ cuộn dọc; hover đổi nền/viền, không dịch ngang để tránh thanh cuộn ngang bật/tắt liên tục.

## Cấu trúc để cả nhóm làm song song

```text
server/
  scenarios.js          Danh sách kịch bản, proc Base/Opt, trường nhập, kiểu SQL
  catalog.js            Trường nhập của danh mục sửa được (chi nhánh, nhân viên)
  validation.js         Kiểm kiểu/giới hạn/ngày; từ chối tham số lạ
  app.js                API Express và định dạng lỗi/kết quả dùng chung
  config.js             Đọc cấu hình môi trường
  adapters/mock.js      Dữ liệu minh họa có nhãn rõ
  adapters/sql.js       Pool và gọi proc/tham số bằng mssql
src/
  App.jsx               Bố cục, menu và công tắc Base/Opt
  api.js                Fetch và tải file dùng chung
  components/           ScenarioRunner, DataTable
  pages/Catalog.jsx     Danh mục; chi nhánh/nhân sự thêm, sửa, xóa qua CatalogForm
tests/                  Kiểm thử browser
server/tests/           Kiểm thử API/validation không cần SQL
```

**Chỗ các bạn bắt đầu:** đăng ký procedure/trường của kịch bản mình trong `server/scenarios.js`; form chung sẽ xuất hiện. Nếu cần màn hình chuyên biệt, tạo `src/pages/<TenManHinh>.jsx`, dùng `api()` và `DataTable`, sau đó thêm route vào `src/App.jsx`. Không thêm một Express server, pool SQL hoặc công tắc Base/Opt riêng cho từng thành viên.

Cả mười kịch bản đã có ánh xạ theo chữ ký trong repository; `ready` ở đây nghĩa là đã đăng ký API, chưa đảm bảo thủ tục đã được cài trên database máy chạy. Với kịch bản ghi, trường đầu tiên là mã yêu cầu, dùng để chống gửi trùng. Các job làm mới/chốt kỳ của Hoàng chưa được đưa thành nút chạy. Chốt kỳ hoặc điều chuyển là thao tác ghi và cần endpoint/validation riêng khi thống nhất với người phụ trách.

## Hợp đồng API đã chốt trong khung

| Endpoint | Mục đích |
|---|---|
| GET /api/health | Nguồn mock/SQL và trạng thái kết nối; chưa chạy scenario |
| GET /api/scenarios | Danh sách màn hình, trạng thái, field/default và ánh xạ Base/Opt |
| POST /api/scenarios/:id/run | Gọi đúng procedure whitelist của kịch bản |
| GET /api/catalog?kind=products\|stock\|branches\|employees&page=1&search= | Đọc danh mục, 20 dòng/trang |
| POST /api/catalog/:kind; PUT, DELETE /api/catalog/:kind/:id | Thêm, sửa, xóa `branches` và `employees`; SQL thật cần ALLOW_DB_WRITES=true |

Ví dụ một yêu cầu KB03:

```json
{
  "mode": "Base",
  "params": {
    "MaHoaDon": "930030001",
    "PhuongThuc": "VNPay",
    "ThamChieuNguon": "DEMO-KB03-1",
    "SoTienThanhToan": 160000,
    "ThoiDiem": "2026-12-01T10:00:00",
    "DoTreMs": 0
  },
  "confirmWrite": false
}
```

BIGINT truyền bằng chuỗi để không mất chính xác trong JavaScript. Ngày DATE là `YYYY-MM-DD`; DATETIME2 là `YYYY-MM-DDTHH:mm:ss` không kèm timezone, giữ đúng mốc mô phỏng; không tự đổi giờ từ múi giờ trình duyệt. Field tùy chọn để trống được chuyển NULL. Tiền của form demo giới hạn số nguyên không âm đến 10^12 đồng để tránh làm tròn ngoài miền số nguyên an toàn của JavaScript.

Response thành công:

```json
{
  "data": { "tables": [{ "columns": ["DaApDung", "TrangThai", "SoLanThuLai"], "rows": [{ "DaApDung": 1, "TrangThai": "THANH_CONG", "SoLanThuLai": 0 }], "totalRows": 1, "truncated": false }] },
  "meta": { "dataMode": "mock", "scenario": "KB03", "mode": "Base", "procedure": "dbo.usp_KB03_Base", "elapsedMs": 1.2, "requestId": "...", "measuredAt": "..." }
}
```

Ví dụ trên chỉ mô tả cấu trúc, không phải số đo. API giữ riêng các result set, kể cả bảng không có dòng. Tối đa 200 dòng mỗi result set trả về giao diện, có `truncated/totalRows`; đây là giới hạn phản hồi, không giảm số dòng SQL phải xử lý. Dùng bộ lọc phù hợp cho báo cáo.

Lỗi: `{ "error": { "code": "...", "message": "...", "sqlNumber": 51007 } }`. HTTP 400 cho tham số sai, 403 khi chưa cho ghi hoặc origin sai, 409 khi pending/đang xử lý, trùng mã hoặc vi phạm ràng buộc CHECK/FK, 422 cho lỗi nghiệp vụ SQL, 503 khi SQL/driver/chữ ký chưa sẵn sàng. Không trả stack trace, mật khẩu hay connection string.

`elapsedMs` đo đoạn xử lý adapter phía server (kết nối/pool, procedure và ánh xạ kết quả), không phải toàn HTTP round trip hoặc STATISTICS IO/TIME. Xuất JSON có nhãn `mock`/`sql` và tham số. Chỉ phép đo thực tế bằng SSMS/driver tải được dùng cho kết quả benchmark tương ứng.

## Kết nối SQL thật bằng Windows Authentication

Khung không tự import dữ liệu, cài DDL, tạo procedure/index, chạy fixture/reset hoặc thay cấu hình database. Chỉ chuyển SQL thật khi người chạy đã chuẩn bị SQL theo hướng dẫn kịch bản.

```bat
copy .env.example .env
npm install --no-save msnodesqlv8@6.3.1
```

Sửa `.env` (chỉ trên máy mình):

```dotenv
DATA_MODE=sql
SQL_DRIVER=windows
SQL_SERVER=localhost
SQL_DATABASE=CSDLNC_FITLIFE_HUB
SQL_ODBC_DRIVER=ODBC Driver 18 for SQL Server
SQL_ENCRYPT=true
SQL_TRUST_SERVER_CERTIFICATE=true
ALLOW_DB_WRITES=false
```

Khởi động lại `npm run dev`. Windows Authentication dùng tài khoản chạy tiến trình Node, không phải tự lấy session SSMS. Máy cần ODBC Driver tương ứng, driver native msnodesqlv8 và quyền truy cập CSDL. Driver Windows là phần cài thêm có chủ đích; nếu thiếu API báo hướng dẫn, không tự rơi về mock. Khung cũng có adapter `SQL_DRIVER=tedious` cho SQL Authentication (`SQL_USER`/`SQL_PASSWORD`), mật khẩu chỉ trong .env.

Kết nối Windows dùng chuỗi ODBC nên chạy được cả khi SQL Server tắt TCP. KB05 Base cho mọi chi nhánh có thể mất trên 30 giây, vì vậy `SQL_REQUEST_TIMEOUT_MS` mặc định 90000.

Mặc định SQL thật chỉ cho đọc báo cáo/danh mục. Để thanh toán thật, người chạy phải đặt `ALLOW_DB_WRITES=true`, khởi động lại API và tick xác nhận trên form. Thanh toán có thể sửa tồn, hóa đơn, Loyalty. Đổi Base/Opt không reset dữ liệu và không tạo hóa đơn mới. Hai phiên đồng thời/flash sale vẫn dùng các script riêng của P3.04/P3.05; nút trên khung chạy một lời gọi. Không chạy lại KB10 trên hóa đơn đã được xử lý bởi KB03/KB04 để tránh hiểu sai luồng thanh toán.

Đây là khung demo cục bộ, bind 127.0.0.1; chưa có đăng nhập/phân quyền người dùng. Muốn triển khai dùng chung qua mạng cần bổ sung xác thực/phân quyền và cấu hình kết nối phù hợp trước khi mở host.

## Kiểm thử

```bat
npm test
npm run build
npm run test:ui
```

13 ca API: thêm/sửa/xóa danh mục và khóa ghi, whitelist/validation, BIGINT, ngày/kỳ sai, chặn ghi thật, chống gửi trùng đang chạy, nhiều result set, lỗi nghiệp vụ và dữ liệu lỗi không lộ connection string. Các ca SQL dùng adapter giả trong test, không có kết nối database. Browser test dùng server mock cổng 3099 riêng, kiểm desktop/mobile, Base/Opt, tải JSON, nhiều result set, trang pending và tra danh mục. Trên Windows dùng Edge headless có sẵn; Linux cần `npx playwright install chromium`.

[Biên bản và ảnh giao diện minh họa](../docs/evidence/P4.01/README.md) · [Bảng tích hợp KB03/KB04](../docs/app/P4.02_KB03_KB04.md) · [Kế hoạch phần còn thiếu](../docs/app/THUY_TIEN_DO_VA_BUOC_TIEP.md).
