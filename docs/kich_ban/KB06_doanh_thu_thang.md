# KB06: Doanh thu theo tháng – Phần I. Mô tả kịch bản (P1.03)

Bảng 1 tóm tắt kịch bản. Các chỗ báo cáo GĐ1 không nêu đủ được đánh dấu **(GIẢ ĐỊNH)** để đối chiếu với báo cáo GĐ1 trước khi đóng băng Phase 1.

**Bảng 1. Mô tả kịch bản**

| Mục | Nội dung |
|---|---|
| Tác nhân | Quản lý chi nhánh; ban giám đốc (xem toàn công ty); hệ thống làm mới bảng dẫn xuất (Phase 3). |
| Mục tiêu | Tổng hợp doanh thu theo tháng (và theo ngày) của từng chi nhánh hoặc toàn công ty, kèm danh sách gói/sản phẩm bán chạy trong kỳ. Đánh giá chi phí quét và ghép HOADON, CHITIET_HOADON khi lịch sử tăng lớn, so với mốc báo cáo "mất hơn một phút" của đề. |
| Điều kiện đầu (pre-condition) | CHINHANH, HOADON, CHITIET_HOADON, GOIDICHVU, SANPHAM tồn tại. Hóa đơn thành công đã có PhuongThucThanhToan, ThoiDiemThanhToan, ThamChieuNguon theo GĐ1. Mỗi dòng chi tiết có đúng một trong MaGoi hoặc MaSP (LG07). KB08 đã bật ALLOW_SNAPSHOT_ISOLATION cho CSDL trước khi đo KB06. Ở cấu hình Opt, bảng dẫn xuất TH_DOANHTHU_NGAY đã được làm mới đến ngày đã đóng gần nhất. |
| Sự kiện kích hoạt | Quản lý chi nhánh hoặc ban giám đốc mở báo cáo doanh thu và bán chạy (CN25). Cuối ngày, hệ thống làm mới bảng dẫn xuất cho ngày đã đóng (Phase 3). |
| Dữ liệu đầu vào | Kỳ báo cáo `[@Tu, @Den)` (nửa mở; một tháng hoặc một ngày); `@MaCN` (NULL = toàn công ty, đáp ứng mục kiểm #26 của audit checklist). Ở Opt thêm tham số kỹ thuật `@CuaSoNgay` (số ngày tối đa từ lúc lập đến lúc thanh toán). Ghi nền (không thuộc báo cáo): các tham số của CN06 và CN07 như KB03. |
| Các bước thực hiện của kịch bản (technical) | 1. Nhận kỳ và phạm vi; kiểm `@Tu < @Den`; đọc danh mục chi nhánh (Q01). 2. Cấu hình Base: lọc hóa đơn Thành công theo ThoiDiemThanhToan trong kỳ (Q02); ghép chi tiết theo MaHoaDon và tính ThanhTienDong (Q03); gom theo chi nhánh, ngày hoặc tháng, kèm tổng công ty bằng `GROUP BY ROLLUP` (Q04); tính gói/sản phẩm bán chạy theo doanh thu và số lượng (Q05). 3. Cấu hình Opt: đọc TH_DOANHTHU_NGAY cho các ngày đã đóng và tính trực tiếp phần ngày hiện tại từ HOADON, CHITIET_HOADON (Q10); thủ tục làm mới ghi lại TH_DOANHTHU_NGAY theo khoảng ngày (Q09). 4. Ghi nền chạy song song trong ngày: lập hóa đơn (Q06), thêm dòng chi tiết (Q07), xác nhận thanh toán thành công (Q08). 5. Đo theo Quy định đo chung; đối chiếu kết quả Opt với Base. |
| Luồng ngoại lệ | Kỳ không hợp lệ (`@Tu >= @Den`) hoặc `@MaCN` không tồn tại: báo lỗi, không trả số liệu. Kỳ không có hóa đơn Thành công: trả doanh thu 0 cho chi nhánh trong kỳ. Hóa đơn Thất bại, Chưa xác định, Chưa thanh toán: không tính. Hóa đơn lập cuối tháng nhưng trả tháng sau: tính vào tháng trả. `CK_HOADON_KetQua` chỉ có bốn giá trị KetQuaThanhToan (Chưa thanh toán, Chưa xác định, Thất bại, Thành công), không có trạng thái hoàn tiền hay Hủy; mọi giá trị khác Thành công đều không tính. Nếu một hóa đơn rời trạng thái Thành công thì phải làm mới lại bảng dẫn xuất cho ngày thanh toán cũ (Q09 với khoảng ngày cũ). |
| Điều kiện cuối (post-condition) | Báo cáo chỉ đọc, không đổi dữ liệu nguồn. Mỗi hóa đơn và mỗi dòng chi tiết đóng góp tiền đúng một lần trong một phép tổng hợp. Tổng các chi nhánh bằng tổng công ty. Sau Q09, TH_DOANHTHU_NGAY khớp kết quả tính trực tiếp từ nguồn; kết quả Opt bằng Base. |
| Quy trình liên quan | QT09; QT03 – Bán gói hoặc sản phẩm và thanh toán (ghi nền). |
| Chức năng liên quan | CN25 – Doanh thu và bán chạy; CN06 – Lập hóa đơn và CN07 – Xác nhận thanh toán (ghi nền, thuộc KB03; không cộng thêm vào tần suất của KB06). |
| Truy vấn đọc/ghi | Đọc: CHINHANH, HOADON, CHITIET_HOADON, GOIDICHVU, SANPHAM, TH_DOANHTHU_NGAY (Opt). Ghi: TH_DOANHTHU_NGAY (Q09, đề xuất Phase 3, bảng mới ngoài 18 quan hệ); ghi nền HOADON, CHITIET_HOADON (Q06–Q08). |
| Tần suất | 66 lượt báo cáo/ngày (36 doanh thu chi nhánh + 6 doanh thu toàn công ty + 24 bán chạy); 1.980 lượt/tháng. Giờ cao điểm 12 lượt/giờ **(GIẢ ĐỊNH)**. Ghi nền: 600 hóa đơn/ngày, 1.080 dòng chi tiết/ngày. |
| Căn cứ | GĐ1 mục 3.3.3.e (CN25), 4.3.7 (quy tắc doanh thu), RB25; công thức ThanhTienDong mục 5.6.1. Quy tắc doanh thu: "Chỉ giao dịch thanh toán thành công tham gia doanh thu, theo thời điểm thanh toán thành công và chi nhánh bán"; "Mỗi hóa đơn hoặc chi tiết chỉ đóng góp tiền một lần". Tham số tải là đề xuất. |

[Chèn hình ERD trích — Hoàng cắt từ ERD GĐ1]

**Hình 1. ERD trích của KB06**

KB06 dùng chung HOADON và CHITIET_HOADON với KB03 (Flash sale), KB04, KB08 và KB10; KB03 và KB04 là phía ghi nền (lập hóa đơn, thêm dòng chi tiết, xác nhận thanh toán). Cách tính doanh thu phải khớp thủ tục báo cáo của KB08 (chỉ hóa đơn Thành công); KB08 bật ALLOW_SNAPSHOT_ISOLATION cho cả CSDL. KB10 cộng chi tiêu hội viên từ hóa đơn thanh toán. Chỉ mục `IX_CHITIET_HOADON_MaHoaDon` do KB03 đề xuất được dùng chung, KB06 không tạo chỉ mục khác trên CHITIET_HOADON. KB06 không đọc LICHHEN, CHECKIN hay LICHSU_CONGTAC nên không tranh chấp với KB01, KB02, KB05, KB07, KB09.

Quy tắc tính tiền một dòng chi tiết (GĐ1 mục 5.6.1): `ThanhTienDong = SoLuong × DonGia − ROUND(SoLuong × DonGia × TyLeGiamGia / 100, 0)`, 0,5 làm tròn lên (ROUND của SQL Server làm tròn nửa lên với số dương). Doanh thu hóa đơn là tổng ThanhTienDong các dòng, tính theo chi nhánh bán (HOADON.MaCN), không theo nơi dùng gói hay nơi công tác của nhân viên.

## 1. Phân tích tần suất

Giờ cao điểm. Theo GĐ1 (CN25), báo cáo doanh thu và bán chạy có 66 lượt/ngày: 36 doanh thu chi nhánh, 6 toàn công ty, 24 bán chạy. Mỗi lượt doanh thu (42 lượt/ngày) chạy chuỗi Q02–Q04, mỗi lượt bán chạy (24 lượt/ngày) chạy Q05, mọi lượt đọc Q01 (66 lượt/ngày). Giờ cao điểm đề xuất 12 lượt/giờ, mỗi chi nhánh một lượt **(GIẢ ĐỊNH)**; chia theo 42:24 còn 12 × 42/66 ≈ 8 lượt doanh thu và 12 × 24/66 ≈ 4 lượt bán chạy mỗi giờ.

Ngày và tháng. 66 lượt/ngày tương ứng 66 × 30 = 1.980 lượt/tháng; Q02–Q04 có 42 × 30 = 1.260 lượt/tháng, Q05 có 24 × 30 = 720 lượt/tháng.

Ghi nền. Hóa đơn lập từ 03/08 đến 30/11/2026: 71.976 hóa đơn (17.395, 17.994, 18.593, 17.994 theo tháng lập 08 đến 11/2026, bình quân ≈ 600/ngày) cộng 24 hóa đơn lịch sử 29/11–01/12/2025, tổng HOADON 72.000 dòng; tham số tải là 600 hóa đơn/ngày (CN06) và 600 thanh toán thành công/ngày (CN07), tức 18.000/tháng. CHITIET_HOADON 129.600 dòng = 1.080 dòng/ngày, 32.400/tháng, đúng 1,8 dòng/hóa đơn. Q06–Q08 thuộc KB03, không cộng vào tần suất toàn hệ thống, chỉ liệt kê vì tranh chấp với báo cáo. Vì GĐ1 không nêu giờ cao điểm ghi nền, dùng bình quân theo 17 giờ hoạt động (06:00–23:00 theo `CHINHANH.csv`, như KB05): 600/17 ≈ 36 hóa đơn/giờ; 1.080/17 ≈ 64 dòng/giờ.

Làm mới bảng dẫn xuất (Q09). Chạy 1 lần/ngày sau giờ đóng cửa, cho ngày đã đóng **(GIẢ ĐỊNH)**, nên không rơi vào giờ cao điểm; 30 lần/tháng. Lần chạy hồi tố (hóa đơn rời trạng thái Thành công) không có tần suất xác định và không được ước lượng.

Khối lượng dữ liệu tham chiếu. HOADON N = 72.000, CHITIET_HOADON N = 129.600; hóa đơn Thành công đúng 71.988 (12 hóa đơn còn lại cùng lập ngày 30/11/2026: 6 Chưa thanh toán và 6 Thất bại; chưa có Chưa xác định), trong đó có 24 hóa đơn sản phẩm lịch sử quanh 29/11–01/12/2025 để thử ranh giới tháng. Với quy mô này Base khó vượt 1 phút, nên KB06 so sánh bằng logical reads và thời gian, và có thể nhân dữ liệu lên ở P3.18 nếu nhóm đồng ý.

## 2. Danh sách truy vấn đọc/ghi

Quy ước: Đ = đọc, G = ghi, Đ-G = đọc rồi ghi. Tần suất theo thứ tự giờ cao điểm / ngày / tháng. Q02–Q04 thuộc cấu hình Base; Q09–Q10 thuộc cấu hình Opt, trong đó Q10 thay thế Q02–Q04 chứ không cộng thêm. Bảng 2 liệt kê mười truy vấn.

**Bảng 2. Danh sách truy vấn đọc/ghi**

| Mã truy vấn | Nội dung | Bảng | Loại | Tần suất (cao điểm/giờ / ngày / tháng) |
|---|---|---|---|---|
| KB06-Q01 | Đọc danh mục chi nhánh (tên) | CHINHANH | Đ | 12 / 66 / 1.980 |
| KB06-Q02 | Lọc hóa đơn `KetQuaThanhToan = N'Thành công' AND ThoiDiemThanhToan >= @Tu AND ThoiDiemThanhToan < @Den [AND MaCN = @MaCN]` | HOADON | Đ | 8 / 42 / 1.260 |
| KB06-Q03 | Ghép chi tiết theo MaHoaDon, tính ThanhTienDong | CHITIET_HOADON | Đ | 8 / 42 / 1.260 |
| KB06-Q04 | Gom theo MaCN và ngày hoặc tháng; tổng công ty bằng `GROUP BY ROLLUP` | (kết quả Q02–Q03) | Đ | 8 / 42 / 1.260 |
| KB06-Q05 | Bán chạy: top gói/sản phẩm theo doanh thu và số lượng trong kỳ | HOADON, CHITIET_HOADON, GOIDICHVU, SANPHAM | Đ | 4 / 24 / 720 |
| KB06-Q06 | Ghi nền: lập hóa đơn (CN06) | HOADON | G | 36 / 600 / 18.000 (không cộng thêm) |
| KB06-Q07 | Ghi nền: thêm dòng chi tiết hóa đơn | CHITIET_HOADON | G | 64 / 1.080 / 32.400 (không cộng thêm) |
| KB06-Q08 | Ghi nền: xác nhận thanh toán thành công (CN07): cập nhật KetQuaThanhToan, ThoiDiemThanhToan, PhuongThucThanhToan, ThamChieuNguon | HOADON | Đ-G | 36 / 600 / 18.000 (không cộng thêm) |
| KB06-Q09 | Làm mới bảng dẫn xuất doanh thu ngày cho một khoảng ngày (xóa rồi chèn lại); đề xuất Phase 3, bảng mới TH_DOANHTHU_NGAY ngoài 18 quan hệ | TH_DOANHTHU_NGAY, HOADON, CHITIET_HOADON | Đ-G | 0 (chạy sau giờ đóng cửa) / 1 / 30 |
| KB06-Q10 | Đọc báo cáo từ bảng dẫn xuất (ngày đã đóng) và tính trực tiếp phần ngày hiện tại | TH_DOANHTHU_NGAY, HOADON, CHITIET_HOADON | Đ | 8 / 42 / 1.260 |

Bảng 2 dùng 36 lượt/giờ cho Q06 và Q08 và 64 dòng/giờ cho Q07 theo bình quân giờ nêu ở mục 1, không phải giờ cao điểm đo được. Ở Q10, phần ngày hiện tại cần đọc cả HOADON và CHITIET_HOADON; bản kế hoạch ban đầu chỉ ghi HOADON, nên CHITIET_HOADON được bổ sung **(GIẢ ĐỊNH)**.

Bảng 3 là ma trận tham chiếu truy vấn/quan hệ (transaction/table cross-reference matrix): cho biết mỗi truy vấn tham chiếu quan hệ nào. Ký hiệu: I thêm, R đọc, U sửa, D xóa; ô ghép như R,U. Cột 01 đến 10 tương ứng Q01 đến Q10.

**Bảng 3. Ma trận tham chiếu truy vấn/quan hệ của KB06**

| Quan hệ | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| CHINHANH | R | | | | | | | | | |
| HOADON | | R | | | R | I | | R,U | R | R |
| CHITIET_HOADON | | | R | | R | | I | | R | R |
| GOIDICHVU | | | | | R | | | | | |
| SANPHAM | | | | | R | | | | | |
| TH_DOANHTHU_NGAY | | | | | | | | | D,I | R |

Nhận xét Bảng 3. HOADON và CHITIET_HOADON là hai quan hệ trung tâm (sáu và năm truy vấn), gồm cả đường ghi nền Q06–Q08 tranh chấp với báo cáo. Q04 chỉ xử lý kết quả trung gian của Q02–Q03 nên không tham chiếu quan hệ nào. Q09 là truy vấn duy nhất xóa và chèn TH_DOANHTHU_NGAY. Các lần đọc khóa ngoại ngầm của Q06 thuộc KB03 nên không đưa vào ma trận. GOIDICHVU và SANPHAM chỉ được Q05 đọc và đều là bảng nhỏ.

## 3. Tổng hợp truy cập theo bảng

Bảng 4 cộng số lượt truy vấn mỗi ngày theo từng bảng, cấu hình Base (Q01–Q08); đây là phần mở rộng ngoài mẫu của slide 27 (đơn vị ngày, không phải giờ) để so tải đọc với tải ghi, còn bảng truy xuất theo giờ nằm ở Bảng 16. Quy ước: số lượt là số lần thực thi truy vấn mỗi ngày, xếp theo loại Đ, G, Đ-G của Bảng 2.

**Bảng 4. Số lượt truy cập theo bảng mỗi ngày (cấu hình Base)**

| Bảng | Số lượt đọc/ngày | Số lượt ghi/ngày | Số lượt Đ/G/ngày |
|---|---|---|---|
| CHINHANH | 66 | 0 | 0 |
| HOADON | 66 (Q02: 42; Q05: 24) | 600 (Q06) | 600 (Q08) |
| CHITIET_HOADON | 66 (Q03: 42; Q05: 24) | 1.080 (Q07) | 0 |
| GOIDICHVU | 24 | 0 | 0 |
| SANPHAM | 24 | 0 | 0 |

Nhận xét Bảng 4. HOADON nhận 66 + 600 + 600 = 1.266 lượt/ngày và CHITIET_HOADON nhận 66 + 1.080 = 1.146 lượt/ngày, gần như toàn bộ tải. Mỗi ngày có 66 lượt báo cáo nhưng tối đa 600 + 1.080 + 600 = 2.280 lượt ghi liên quan (≈ 34,5 lần), nên chỉ mục thêm trên hai bảng này phải cân nhắc theo chi phí ghi và dùng chung `IX_CHITIET_HOADON_MaHoaDon` là hợp lý. Ở Opt, Q10 (42 lượt/ngày) thay Q02–Q04 và Q09 thêm 1 lượt/ngày: TH_DOANHTHU_NGAY nhận 42 lượt đọc và 1 lượt Đ/G; HOADON và CHITIET_HOADON mỗi bảng nhận 42 lượt đọc từ Q10 (ngày hiện tại), 1 từ Q09 và 24 từ Q05; lượt ghi không đổi.

## 4. Kết quả mong đợi

Bảng 5 đề xuất dữ liệu kiểm thử trên bộ dữ liệu của kế hoạch sinh dữ liệu (hóa đơn trải tháng 8–11, có hóa đơn lập cuối tháng nhưng trả tháng sau) và chỉ tiêu kiểm chứng.

**Bảng 5. Dữ liệu kiểm thử và kết quả mong đợi**

| Dữ liệu kiểm thử đề xuất | Kết quả mong đợi | Chỉ tiêu kiểm chứng |
|---|---|---|
| Hóa đơn lập 31/10, thanh toán thành công 01/11 | Doanh thu thuộc tháng 11, không thuộc tháng 10 | Tổng tháng 11 và tháng 10 khớp tính tay trên tập nhỏ |
| Hóa đơn có KetQuaThanhToan Thất bại, Chưa xác định hoặc Chưa thanh toán (dữ liệu nạp: 6 Thất bại, 6 Chưa thanh toán, chưa có Chưa xác định) | Không tham gia doanh thu | Số hóa đơn trong kết quả bằng số hóa đơn Thành công trong kỳ |
| Hóa đơn hỗn hợp gói và sản phẩm (2–3 dòng) | Mỗi dòng đóng góp một lần; không gán cả hóa đơn cho từng gói rồi cộng trùng | Tổng doanh thu bằng tổng ThanhTienDong của các dòng |
| Dòng chi tiết với SoLuong = 1, DonGia = 5, TyLeGiamGia = 10 (GIẢ ĐỊNH dữ liệu thử nhỏ) | 5 × 10/100 = 0,5 làm tròn lên thành 1; ThanhTienDong = 5 − 1 = 4 | ThanhTienDong khớp công thức GĐ1 |
| Thanh toán lúc 30/11/2026 23:59:59 và 01/12/2026 00:00:00 | Hai hóa đơn thuộc hai tháng khác nhau (khoảng nửa mở) | Kỳ `[01/11, 01/12)` chỉ chứa hóa đơn đầu |
| 24 hóa đơn sản phẩm lịch sử quanh 29/11–01/12/2025 | Tách đúng giữa tháng 11/2025 và tháng 12/2025 theo ThoiDiemThanhToan | Tổng hai tháng bằng tổng 24 hóa đơn Thành công (16 hóa đơn tháng 11/2025, 8 hóa đơn tháng 12/2025) |
| Chạy báo cáo toàn công ty (`@MaCN` NULL) và từng chi nhánh | Tổng 12 chi nhánh bằng tổng công ty | Hàng tổng của ROLLUP bằng tổng các chi nhánh |
| Doanh thu của hóa đơn gắn với MaCN bán, không phải nơi dùng gói | Doanh thu thuộc chi nhánh bán | So khớp với HOADON.MaCN |
| So sánh Opt với Base trên mọi cặp (tháng, chi nhánh) | Hai tập kết quả bằng nhau | `EXCEPT` hai chiều trả 0 dòng |
| Đổi một hóa đơn đã Thành công sang trạng thái không còn Thành công, rồi chạy lại Q09 cho ngày thanh toán cũ (GIẢ ĐỊNH, xem mục Luồng ngoại lệ) | TH_DOANHTHU_NGAY của ngày đó giảm đúng bằng doanh thu hóa đơn | Kết quả Opt vẫn bằng Base |

---

# Phần II. Phân tích truy vấn mức vật lý (P1.08)

Phân tích dùng khối lượng dữ liệu (KL, data volume) mục tiêu P0.06; truy vấn và tần suất ở Phần I. Độ chọn lọc s (selectivity) = số dòng thỏa điều kiện / N × 100%; đây là ước lượng trước thực nghiệm, không đồng nhất với số dòng đọc vật lý.

Khối lượng dữ liệu dùng trong phân tích: HOADON N = 72.000; CHITIET_HOADON N = 129.600; CHINHANH N = 12; GOIDICHVU N = 24; SANPHAM N = 40; TH_DOANHTHU_NGAY N = 120 ngày × 12 chi nhánh = 1.440 dòng (thêm tối đa 36 dòng nếu làm mới cả 3 ngày lịch sử 2025). Lược đồ bám DDL thực (`04_ddl_hoadon.sql`): `HOADON.MaHoaDon` BIGINT; `NgayLapHoaDon` DATETIME2(0) NOT NULL; `ThoiDiemThanhToan` DATETIME2(0) NULL; `KetQuaThanhToan` NVARCHAR(30); `PhuongThucThanhToan` NVARCHAR(20) NULL (dữ liệu nạp: Tiền mặt, VNPay, Thẻ). Các kịch bản phạm vi thường dùng: một chi nhánh trong một tháng (1.500 hóa đơn; 2.700 dòng chi tiết), toàn công ty trong một tháng (18.000 hóa đơn; 32.400 dòng chi tiết) và một chi nhánh trong một ngày (50 hóa đơn; 90 dòng chi tiết). Cách tính ở Phụ lục A.

Bảng 5.1 nêu khối lượng dữ liệu (KL) của từng bảng và Bảng 5.2 nêu (min, trung bình, max) trên từng cạnh PK–FK mà KB06 đi qua, làm dữ liệu cho Hình 2. Số trung bình lấy từ khối lượng của nhóm; min và max là số đo trên dữ liệu đã nạp (`HOADON.csv`, `CHITIET_HOADON.csv`), riêng TH_DOANHTHU_NGAY cố định theo cấu trúc bảng.

**Bảng 5.1. Khối lượng dữ liệu (KL) của KB06**

| Bảng | KL (N) | Ghi chú |
|---|---|---|
| CHINHANH | 12 | 12 chi nhánh |
| HOADON | 72.000 | 71.976 hóa đơn lập 03/08 đến 30/11/2026 (≈ 600/ngày × 120 ngày) cộng 24 hóa đơn lịch sử 2025 |
| CHITIET_HOADON | 129.600 | 1.080 dòng/ngày × 120 ngày; bình quân 1,8 dòng/hóa đơn |
| GOIDICHVU | 24 | Bảng danh mục |
| SANPHAM | 40 | Bảng danh mục |
| TH_DOANHTHU_NGAY | 1.440 | 120 ngày × 12 chi nhánh; bảng dẫn xuất, chỉ có ở Opt |
| HOIVIEN | 70.000 | Không nằm trên đường truy xuất của KB06; nêu để thống nhất khối lượng toàn hệ thống |

**Bảng 5.2. (min, trung bình, max) trên cạnh PK–FK của KB06**

| Cạnh (PK → FK) | Đại lượng | (min; tb; max) | Căn cứ |
|---|---|---|---|
| CHINHANH.MaCN → HOADON.MaCN | Hóa đơn của một chi nhánh trong 30 ngày | (1.398; 1.500; 1.545) | tb = 18.000 / 12; min, max đo trên hóa đơn Thành công có ThoiDiemThanhToan trong tháng 11/2026. Một ngày: (33; 50; 74) |
| HOADON.MaHoaDon → CHITIET_HOADON.MaHoaDon | Dòng chi tiết của một hóa đơn | (1; 1,8; 3) | Đo: 28.800 hóa đơn 1 dòng, 28.800 hóa đơn 2 dòng, 14.400 hóa đơn 3 dòng; tb = 129.600 / 72.000 |
| GOIDICHVU.MaGoi → CHITIET_HOADON.MaGoi | Dòng chi tiết của một gói | (0; 2.500; 10.565) | tb = 60.000 / 24: dữ liệu nạp có 60.000 dòng gói và 69.600 dòng sản phẩm (mỗi dòng đúng một trong MaGoi hoặc MaSP, LG07). Phân bố lệch: 22 gói có bán (ít nhất 4, nhiều nhất 10.565 dòng), 2 gói chưa bán |
| SANPHAM.MaSP → CHITIET_HOADON.MaSP | Dòng chi tiết của một sản phẩm | (1.664; 1.740; 1.847) | tb = 69.600 / 40; min, max đo trên `CHITIET_HOADON.csv` |
| CHINHANH.MaCN → TH_DOANHTHU_NGAY.MaCN | Dòng của một chi nhánh | (120; 120; 120) | Cố định theo cấu trúc: một dòng mỗi ngày trong 120 ngày |

## 1. Mẫu phân tích truy vấn

Bảng 6 đến Bảng 15 là mẫu phân tích truy vấn (transaction analysis form, Chap07 slide 27) của KB06-Q01 đến KB06-Q10. Mỗi bảng ghi tần suất (cao điểm/giờ, ngày, tháng), SQL tóm tắt, điều kiện, thuộc tính kết, sắp xếp, gom nhóm, hàm xây dựng, cập nhật ("–" nếu không có), số dòng ước tính, độ chọn lọc và đề xuất; đồ thị đường truy xuất của cả kịch bản là Hình 2.

**KB06-Q01 – Đọc danh mục chi nhánh**

**Bảng 6. Mẫu phân tích KB06-Q01**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHINHANH / Đ / 12 / 66 / 1.980 (giờ/ngày/tháng) |
| SQL tóm tắt | `SELECT MaCN, TenCN FROM CHINHANH [WHERE MaCN = @MaCN]` |
| Điều kiện lọc | MaCN = @MaCN; không lọc khi @MaCN là NULL |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | MaCN, TenCN |
| Số dòng ước tính | 1 / 12 (một chi nhánh); 12 / 12 (toàn công ty) |
| Độ chọn lọc | 8,33% (một chi nhánh); 100% (toàn công ty) |
| Đề xuất index/partition | PK (MaCN). Bảng 12 dòng, không tạo chỉ mục thêm. |

**KB06-Q02 – Lọc hóa đơn Thành công theo kỳ thanh toán**

**Bảng 7. Mẫu phân tích KB06-Q02**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | HOADON / Đ / 8 / 42 / 1.260 |
| SQL tóm tắt | `SELECT MaHoaDon, MaCN, ThoiDiemThanhToan FROM HOADON WHERE KetQuaThanhToan = N'Thành công' AND ThoiDiemThanhToan >= @Tu AND ThoiDiemThanhToan < @Den [AND MaCN = @MaCN]` |
| Điều kiện lọc | KetQuaThanhToan = N'Thành công' AND ThoiDiemThanhToan >= @Tu AND ThoiDiemThanhToan < @Den [AND MaCN = @MaCN]. Ở Opt thêm NgayLapHoaDon >= DATEADD(DAY, -@CuaSoNgay, @Tu) AND NgayLapHoaDon < @Den để loại partition. |
| Thuộc tính kết | – (MaHoaDon dùng nối ở Q03) |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | KetQuaThanhToan, ThoiDiemThanhToan, MaCN, MaHoaDon (kết quả); NgayLapHoaDon (Opt) |
| Số dòng ước tính | 1.500 / 72.000 (một chi nhánh, một tháng); 18.000 / 72.000 (toàn công ty, một tháng); 50 / 72.000 (một chi nhánh, một ngày) |
| Độ chọn lọc | 2,08%; 25%; 0,07% |
| Đề xuất index/partition | Base: chỉ PK (MaHoaDon) nên quét toàn bảng 72.000 dòng. Opt: `IX_HOADON_ThoiDiemThanhToan` có lọc `WHERE KetQuaThanhToan = N'Thành công'`, INCLUDE (MaCN, MaHoaDon); partition HOADON theo tháng trên NgayLapHoaDon. |

Ở Opt, chỉ mục khóa theo ThoiDiemThanhToan đọc cả 18.000 mục của tháng rồi lọc MaCN, nên số dòng đọc vật lý của một chi nhánh lớn hơn 1.500. Khóa (MaCN, ThoiDiemThanhToan) là phương án so sánh ở P3.18.

**KB06-Q03 – Ghép chi tiết và tính ThanhTienDong**

**Bảng 8. Mẫu phân tích KB06-Q03**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHITIET_HOADON / Đ / 8 / 42 / 1.260 |
| SQL tóm tắt | `SELECT MaHoaDon, SoLuong * DonGia - ROUND(SoLuong * DonGia * TyLeGiamGia / 100, 0) AS ThanhTienDong FROM CHITIET_HOADON WHERE MaHoaDon IN (kết quả Q02)` |
| Điều kiện lọc | MaHoaDon thuộc tập hóa đơn của Q02 (nối theo MaHoaDon) |
| Thuộc tính kết | HOADON.MaHoaDon = CHITIET_HOADON.MaHoaDon (nối PK–FK, 1–N) |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | `ROUND` trên từng dòng; không có hàm gom nhóm |
| Cập nhật | – |
| Cột truy cập | MaHoaDon, MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia |
| Số dòng ước tính | 2.700 / 129.600 (một chi nhánh, một tháng); 32.400 / 129.600 (toàn công ty, một tháng); 90 / 129.600 (một chi nhánh, một ngày). Mỗi hóa đơn khớp bình quân 1,8 dòng. |
| Độ chọn lọc | 2,08%; 25%; 0,07%. Một hóa đơn: 1,8 / 129.600 = 0,0014% |
| Đề xuất index/partition | Dùng chung `IX_CHITIET_HOADON_MaHoaDon` INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia) của KB03 (index phủ, không cần tra ngược). Không tạo chỉ mục khác. |

**KB06-Q04 – Gom theo chi nhánh và thời gian, tổng công ty**

**Bảng 9. Mẫu phân tích KB06-Q04**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | Kết quả trung gian của Q02–Q03 / Đ / 8 / 42 / 1.260 |
| SQL tóm tắt | `SELECT MaCN, ngày, SUM(ThanhTienDong) ... GROUP BY ROLLUP (MaCN, ngày)` trên kết quả Q02 và Q03 |
| Điều kiện lọc | Không áp dụng điều kiện lọc bổ sung; GROUP BY MaCN và ngày (hoặc tháng) của ThoiDiemThanhToan, ROLLUP lên tổng công ty |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | MaCN, ngày (hoặc tháng) của ThoiDiemThanhToan; `ROLLUP` lên tổng công ty |
| Hàm xây dựng | `SUM(ThanhTienDong)` |
| Cập nhật | – |
| Cột truy cập | MaCN, ThoiDiemThanhToan, ThanhTienDong (đã tính ở Q03) |
| Số dòng ước tính | Vào: 2.700 dòng (một chi nhánh, một tháng) đến 32.400 dòng (toàn công ty, một tháng) / 129.600. Ra: 30 dòng (một chi nhánh, theo ngày) đến 12 × 30 = 360 dòng và một hàng tổng (toàn công ty, theo ngày). |
| Độ chọn lọc | 2,08% đến 25% so với N = 129.600 của CHITIET_HOADON |
| Đề xuất index/partition | Không áp dụng. Phép gom chạy trên tập đã lọc, tối đa 32.400 dòng, bằng gom băm trong bộ nhớ; chỉ mục không giúp thêm. |

**KB06-Q05 – Bán chạy theo gói và sản phẩm**

**Bảng 10. Mẫu phân tích KB06-Q05**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | HOADON, CHITIET_HOADON, GOIDICHVU, SANPHAM / Đ / 4 / 24 / 720 |
| SQL tóm tắt | `SELECT TOP (@n) MaGoi, MaSP, tên, SUM(ThanhTienDong), SUM(SoLuong) FROM HOADON JOIN CHITIET_HOADON LEFT JOIN GOIDICHVU LEFT JOIN SANPHAM WHERE (như Q02) GROUP BY MaGoi, MaSP ORDER BY doanh thu DESC` |
| Điều kiện lọc | Như Q02 trên HOADON (kỳ, chi nhánh, Thành công); nối CHITIET_HOADON theo MaHoaDon; nối ngoài GOIDICHVU theo MaGoi và SANPHAM theo MaSP; GROUP BY MaGoi, MaSP; ORDER BY doanh thu giảm dần, TOP n (n là tham số) |
| Thuộc tính kết | HOADON.MaHoaDon = CHITIET_HOADON.MaHoaDon; CHITIET_HOADON.MaGoi = GOIDICHVU.MaGoi (nối ngoài); CHITIET_HOADON.MaSP = SANPHAM.MaSP (nối ngoài) |
| Sắp xếp | Doanh thu giảm dần, lấy `TOP n` |
| Gom nhóm | MaGoi, MaSP |
| Hàm xây dựng | `SUM(ThanhTienDong)`, `SUM(SoLuong)`, `TOP n` |
| Cập nhật | – |
| Cột truy cập | HOADON: KetQuaThanhToan, ThoiDiemThanhToan, MaCN. CHITIET_HOADON: MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia. GOIDICHVU: MaGoi, TenGoi. SANPHAM: MaSP, TenSP. |
| Số dòng ước tính | Lấy phạm vi một chi nhánh, một tháng (24 lượt bán chạy/ngày = 2 lượt/chi nhánh/ngày, GIẢ ĐỊNH chia đều): HOADON 1.500 / 72.000; CHITIET_HOADON 2.700 / 129.600; GOIDICHVU tối đa 24 / 24; SANPHAM tối đa 40 / 40 |
| Độ chọn lọc | 2,08%; 2,08%; 100%; 100% |
| Đề xuất index/partition | Dùng lại chỉ mục của Q02 và Q03. GOIDICHVU, SANPHAM chỉ có 24 và 40 dòng nên chỉ giữ PK. Phép sắp xếp tối đa 24 + 40 = 64 nhóm, chi phí không đáng kể. |

**KB06-Q06 – Ghi nền: lập hóa đơn**

**Bảng 11. Mẫu phân tích KB06-Q06**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | HOADON / G / 36 / 600 / 18.000 |
| SQL tóm tắt | `INSERT INTO HOADON (...) VALUES (...)` |
| Điều kiện lọc | INSERT; không áp dụng điều kiện lọc |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | INSERT một dòng (toàn bộ cột) |
| Cột truy cập | Toàn bộ cột của HOADON (MaHoaDon, NgayLapHoaDon, MaNhanVienLap, MaHoiVien, MaCN, KetQuaThanhToan, ...) |
| Số dòng ước tính | 1 dòng ghi; N = 72.000 |
| Độ chọn lọc | Không áp dụng cho INSERT |
| Đề xuất index/partition | Mỗi chỉ mục thêm trên HOADON làm tăng chi phí INSERT. Opt chỉ thêm một chỉ mục có lọc: hóa đơn mới ở trạng thái Chưa thanh toán không vào chỉ mục này, nên chi phí ghi thêm bằng 0 khi lập. Khi partition theo NgayLapHoaDon, hóa đơn mới luôn vào partition của tháng hiện tại. |

**KB06-Q07 – Ghi nền: thêm dòng chi tiết**

**Bảng 12. Mẫu phân tích KB06-Q07**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHITIET_HOADON / G / 64 / 1.080 / 32.400 |
| SQL tóm tắt | `INSERT INTO CHITIET_HOADON (...) VALUES (...)` |
| Điều kiện lọc | INSERT; không áp dụng điều kiện lọc |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | INSERT một dòng (toàn bộ cột) |
| Cột truy cập | MaChiTiet, MaHoaDon, MaGoi, MaSP, SoLuong, DonGia, TyLeGiamGia |
| Số dòng ước tính | 1 dòng ghi; N = 129.600 |
| Độ chọn lọc | Không áp dụng cho INSERT |
| Đề xuất index/partition | Chi phí duy trì `IX_CHITIET_HOADON_MaHoaDon` đã được tính chung cho KB03, KB04, KB08, KB10; KB06 không thêm chỉ mục. |

**KB06-Q08 – Ghi nền: xác nhận thanh toán thành công**

**Bảng 13. Mẫu phân tích KB06-Q08**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | HOADON / Đ-G / 36 / 600 / 18.000 |
| SQL tóm tắt | `UPDATE HOADON SET KetQuaThanhToan = ..., ThoiDiemThanhToan = ..., PhuongThucThanhToan = ..., ThamChieuNguon = ... WHERE MaHoaDon = @MaHoaDon` |
| Điều kiện lọc | MaHoaDon = @MaHoaDon (UPDATE KetQuaThanhToan, ThoiDiemThanhToan, PhuongThucThanhToan, ThamChieuNguon) |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | KetQuaThanhToan, ThoiDiemThanhToan, PhuongThucThanhToan, ThamChieuNguon |
| Cột truy cập | MaHoaDon; KetQuaThanhToan, ThoiDiemThanhToan, PhuongThucThanhToan, ThamChieuNguon |
| Số dòng ước tính | 1 / 72.000 |
| Độ chọn lọc | 0,0014% |
| Đề xuất index/partition | Tìm theo PK (MaHoaDon). Ở Opt, PK thành nonclustered nên cần thêm một bước tra dòng trong chỉ mục clustered. Việc cập nhật làm dòng đủ điều kiện vào `IX_HOADON_ThoiDiemThanhToan` có lọc, thêm một thao tác chèn vào chỉ mục, tối đa 600 lần/ngày. |

**KB06-Q09 – Làm mới bảng dẫn xuất theo khoảng ngày**

**Bảng 14. Mẫu phân tích KB06-Q09**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | TH_DOANHTHU_NGAY, HOADON, CHITIET_HOADON / Đ-G / 0 / 1 / 30 |
| SQL tóm tắt | `DELETE FROM TH_DOANHTHU_NGAY WHERE Ngay >= @TuNgay AND Ngay < @DenNgay`, rồi `INSERT ... SELECT MaCN, ngày, SUM(ThanhTienDong)` từ HOADON và CHITIET_HOADON (như Q02 đến Q04, theo từng ngày) |
| Điều kiện lọc | Đọc: KetQuaThanhToan = N'Thành công' AND ThoiDiemThanhToan >= @TuNgay AND ThoiDiemThanhToan < @DenNgay (mặc định một ngày đã đóng). Ghi: DELETE TH_DOANHTHU_NGAY WHERE Ngay >= @TuNgay AND Ngay < @DenNgay, rồi INSERT lại. |
| Thuộc tính kết | HOADON.MaHoaDon = CHITIET_HOADON.MaHoaDon |
| Sắp xếp | – |
| Gom nhóm | MaCN, ngày của ThoiDiemThanhToan |
| Hàm xây dựng | `SUM(ThanhTienDong)` |
| Cập nhật | DELETE rồi INSERT toàn bộ cột của TH_DOANHTHU_NGAY (không UPDATE) |
| Cột truy cập | HOADON: KetQuaThanhToan, ThoiDiemThanhToan, MaCN, MaHoaDon. CHITIET_HOADON: MaHoaDon, SoLuong, DonGia, TyLeGiamGia. TH_DOANHTHU_NGAY: Ngay, MaCN. |
| Số dòng ước tính | Đọc HOADON 600 / 72.000; đọc CHITIET_HOADON 1.080 / 129.600; ghi TH_DOANHTHU_NGAY 12 dòng xóa và 12 dòng chèn / 1.440 |
| Độ chọn lọc | 0,83%; 0,83%; 0,83% |
| Đề xuất index/partition | Đọc nguồn dùng `IX_HOADON_ThoiDiemThanhToan` và `IX_CHITIET_HOADON_MaHoaDon`. TH_DOANHTHU_NGAY có PK clustered (Ngay, MaCN), không cần chỉ mục thêm. |

**KB06-Q10 – Đọc báo cáo từ bảng dẫn xuất**

**Bảng 15. Mẫu phân tích KB06-Q10**

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | TH_DOANHTHU_NGAY, HOADON, CHITIET_HOADON / Đ / 8 / 42 / 1.260 |
| SQL tóm tắt | `SELECT Ngay, MaCN, doanh thu FROM TH_DOANHTHU_NGAY WHERE Ngay >= @Tu AND Ngay < @Den [AND MaCN = @MaCN]` `UNION ALL` phần ngày hiện tại tính trực tiếp như Q02 đến Q04 |
| Điều kiện lọc | TH_DOANHTHU_NGAY: Ngay >= @Tu AND Ngay < @Den [AND MaCN = @MaCN] cho ngày đã đóng; HOADON và CHITIET_HOADON: chỉ ngày hiện tại, thanh toán thành công trong ngày |
| Thuộc tính kết | Phần ngày hiện tại: HOADON.MaHoaDon = CHITIET_HOADON.MaHoaDon |
| Sắp xếp | – |
| Gom nhóm | MaCN, ngày hoặc tháng (như Q04) trên hợp của hai phần |
| Hàm xây dựng | `SUM` |
| Cập nhật | – |
| Cột truy cập | TH_DOANHTHU_NGAY: Ngay, MaCN, doanh thu; HOADON: KetQuaThanhToan, ThoiDiemThanhToan, MaCN; CHITIET_HOADON: các cột như Q03 |
| Số dòng ước tính | TH_DOANHTHU_NGAY 30 / 1.440 (một chi nhánh, một tháng) hoặc 360 / 1.440 (toàn công ty, một tháng); HOADON 50 / 72.000 (một chi nhánh, ngày hiện tại); CHITIET_HOADON 90 / 129.600 |
| Độ chọn lọc | 2,08% hoặc 25%; 0,07%; 0,07% |
| Đề xuất index/partition | PK clustered (Ngay, MaCN) của TH_DOANHTHU_NGAY; phần ngày hiện tại dùng lại `IX_HOADON_ThoiDiemThanhToan` và `IX_CHITIET_HOADON_MaHoaDon`. |

Hình 2 là đồ thị đường truy xuất dữ liệu (transaction usage map, Chap07 slide 25–26) của KB06. Bảng 16 là bảng truy xuất của KB06: cột "Trên truy vấn" là số dòng của một truy vấn (một chi nhánh, một tháng; Q01 và Q09 theo ghi chú); cột "Trung bình/giờ" = số dòng × số lượt/ngày ÷ 17 giờ hoạt động (06:00–23:00 theo `CHINHANH.csv`, như mục 1), làm tròn lên; cột "Cao điểm/giờ" = số dòng × số lượt giờ cao điểm. Dòng Tổng cộng cộng các dòng đã làm tròn; dòng Đ-G chỉ nêu một số nên tính vào ghi.

[Chèn hình đồ thị đường truy xuất dữ liệu KB06 — phải ghi KL từng bảng (Bảng 5.1) và (min, tb, max) từng cạnh PK–FK (Bảng 5.2); Hoàng vẽ]

**Hình 2. Đồ thị đường truy xuất dữ liệu của KB06**

**Bảng 16. Bảng truy xuất (số dòng truy xuất)**

| STT | Quan hệ | Truy vấn | Loại | Trên truy vấn | Trung bình/giờ | Cao điểm/giờ |
|---|---|---|---|---|---|---|
| 1 | CHINHANH | Q01 | Đ | 1 | 4 | 12 |
| 2 | HOADON | Q02 | Đ | 1.500 | 3.706 | 12.000 |
| 3 | CHITIET_HOADON | Q03 | Đ | 2.700 | 6.671 | 21.600 |
| 4 | HOADON | Q05 | Đ | 1.500 | 2.118 | 6.000 |
| 5 | CHITIET_HOADON | Q05 | Đ | 2.700 | 3.812 | 10.800 |
| 6 | GOIDICHVU | Q05 | Đ | 24 | 34 | 96 |
| 7 | SANPHAM | Q05 | Đ | 40 | 57 | 160 |
| 8 | HOADON | Q06 | G | 1 | 36 | 36 |
| 9 | CHITIET_HOADON | Q07 | G | 1 | 64 | 64 |
| 10 | HOADON | Q08 | Đ-G | 1 | 36 | 36 |
| 11 | HOADON | Q09 | Đ | 600 | 36 | 0 |
| 12 | CHITIET_HOADON | Q09 | Đ | 1.080 | 64 | 0 |
| 13 | TH_DOANHTHU_NGAY | Q09 | G | 24 (12 xóa, 12 chèn) | 2 | 0 |
| 14 | TH_DOANHTHU_NGAY | Q10 | Đ | 30 | 75 | 240 |
| 15 | HOADON | Q10 | Đ | 50 | 124 | 400 |
| 16 | CHITIET_HOADON | Q10 | Đ | 90 | 223 | 720 |
| **Tổng cộng truy xuất** | Base, đọc (dòng 1 đến 7) | – | Đ | – | 16.402 | 50.668 |
| **Tổng cộng truy xuất** | Base, ghi (dòng 8 đến 10) | – | G | – | 136 | 136 |
| **Tổng cộng truy xuất** | Opt, đọc (dòng 1, 4 đến 7, 11, 12, 14 đến 16) | – | Đ | – | 6.547 | 18.428 |
| **Tổng cộng truy xuất** | Opt, ghi (dòng 8 đến 10, 13) | – | G | – | 138 | 136 |

Nhận xét Bảng 16. Ở giờ cao điểm, đường Base (Q02, Q03, Q05) đọc tối đa 12.000 + 21.600 + 6.000 + 10.800 = 50.400 dòng mỗi giờ (chưa kể quét toàn bảng khi chưa có chỉ mục); đường Opt (Q10) chỉ đọc 240 + 400 + 720 = 1.360 dòng. Q04 không có dòng riêng vì chạy trên kết quả trung gian; Q09 chạy ngoài giờ cao điểm nên bằng 0. Q05 chạy ở cả hai cấu hình (17.056 dòng mỗi giờ cao điểm), nên tổng đọc giờ cao điểm là 50.668 dòng ở Base và 18.428 dòng ở Opt; hai số 50.400 và 1.360 ở trên chỉ so đường Q02, Q03, Q05 (HOADON, CHITIET_HOADON) với đường Q10.

## 2. Thiết kế chỉ mục và phân hoạch ngang theo khoảng khóa

Bảng 17 tổng hợp đề xuất chỉ mục và phân hoạch cho KB06, áp dụng các nguyên tắc: chỉ lập chỉ mục trên bảng lớn; ưu tiên cột có hơn 100 giá trị phân biệt; ưu tiên khóa ngắn và đơn giản; cân nhắc chi phí INSERT/UPDATE; xử lý NULL trước; phân biệt clustered và nonclustered.

**Bảng 17. Đề xuất chỉ mục và phân hoạch**

| Đối tượng / truy vấn | Đề xuất | Lý do và chi phí |
|---|---|---|
| Bảng dẫn xuất lưu trữ TH_DOANHTHU_NGAY (Q09, Q10) | Tạo bảng dẫn xuất doanh thu theo (Ngay, MaCN), PK clustered (Ngay, MaCN), làm mới bằng thủ tục theo khoảng ngày. Không dùng indexed view. | 120 ngày × 12 chi nhánh = 1.440 dòng, bằng 2% số dòng HOADON. Ngày đã đóng gần như không đổi nên làm mới một lần mỗi ngày; chi phí ghi chỉ nằm ở thủ tục làm mới, không nằm trên đường ghi giờ cao điểm. Indexed view phải cập nhật đồng bộ cùng mỗi lần ghi (tối đa 2.280 lượt ghi/ngày) để phục vụ 66 lượt đọc/ngày, nên chỉ dùng làm phương án so sánh ở P3.18. |
| Phân hoạch HOADON | Partition theo tháng trên NgayLapHoaDon (`pf_HOADON_Thang` / `ps_HOADON_Thang`, RANGE RIGHT, mốc đầu tháng). Chỉ mục clustered chuyển sang NgayLapHoaDon; PK (MaHoaDon) thành nonclustered không aligned. Truy vấn thêm NgayLapHoaDon >= DATEADD(DAY, -@CuaSoNgay, @Tu) AND NgayLapHoaDon < @Den. | Phân hoạch theo NgayLapHoaDon (không phải ThoiDiemThanhToan, vì cột này NULL với hóa đơn chưa trả) và bắt buộc theo P3.07 và audit #8, #14. Cửa sổ `@CuaSoNgay` = 31 là biên an toàn: trong dữ liệu nạp độ trễ từ lúc lập đến lúc thanh toán lớn nhất là 1 ngày (`SELECT MAX(DATEDIFF(DAY, NgayLapHoaDon, ThoiDiemThanhToan))`). Các tháng lập 08/2026 đến 11/2026 có 17.395, 17.994, 18.593, 17.994 dòng (đo trên `HOADON.csv`; hai partition 11 và 12/2025 có 16 và 8 dòng); truy vấn tháng 11 chạm hai partition (tháng 10 và 11): 36.587 / 72.000 = 50,82%. Cửa sổ 31 ngày làm loại partition khá thô ở quy mô này, nên lợi ích chính nằm ở chỉ mục có lọc; phân hoạch có ý nghĩa nhiều hơn khi lịch sử tăng lớn. Chi phí: PK nonclustered không aligned làm việc chuyển partition (switch) phải bỏ PK trước. |
| `IX_HOADON_ThoiDiemThanhToan` (Q02, Q05, Q09, Q10) | Nonclustered có lọc `WHERE KetQuaThanhToan = N'Thành công'`, khóa ThoiDiemThanhToan, INCLUDE (MaCN, MaHoaDon). | ThoiDiemThanhToan có xấp xỉ 72.000 giá trị phân biệt (hơn 100). Bộ lọc loại hóa đơn chưa thanh toán và các dòng ThoiDiemThanhToan NULL (GĐ1: bắt buộc khi Thành công). MaCN chỉ có 12 giá trị (ít hơn 30) nên chỉ để INCLUDE, không làm khóa. MaHoaDon được thêm vào INCLUDE vì sau khi clustered chuyển sang NgayLapHoaDon, con trỏ dòng không còn mang MaHoaDon **(GIẢ ĐỊNH, bổ sung so với kế hoạch ban đầu chỉ ghi INCLUDE (MaCN))**. Chi phí: một thao tác chèn vào chỉ mục mỗi lần xác nhận thanh toán (Q08, tối đa 600 lần/ngày); lập hóa đơn (Q06) không tốn thêm. Phương án so sánh P3.18: khóa (MaCN, ThoiDiemThanhToan). |
| `IX_CHITIET_HOADON_MaHoaDon` (Q03, Q05, Q09, Q10) | Dùng chung chỉ mục của KB03: khóa MaHoaDon, INCLUDE (MaSP, MaGoi, SoLuong, DonGia, TyLeGiamGia). Không tạo chỉ mục khác. | MaHoaDon có 72.000 giá trị phân biệt; chỉ mục phủ nên không cần tra ngược. Chi phí ghi (Q07, 1.080 lượt/ngày) đã được tính chung cho KB03, KB04, KB08, KB10. |
| CHINHANH, GOIDICHVU, SANPHAM | Không tạo chỉ mục thêm. | Chỉ 12, 24 và 40 dòng; đủ PK. |
| Phân hoạch TH_DOANHTHU_NGAY, CHITIET_HOADON | Không đề xuất. | TH_DOANHTHU_NGAY chỉ 1.440 dòng. CHITIET_HOADON được truy cập theo MaHoaDon, không lọc theo kỳ. |

SQL Server chỉ dùng chỉ mục B-tree cho bảng trên đĩa; KB06 không dùng hash index. Bảng dẫn xuất TH_DOANHTHU_NGAY dùng clustered index trên PK (Chap07 slide 28–30). Phân hoạch trong tài liệu này là phân hoạch ngang theo khoảng khóa (horizontal / key range partitioning, slide 45): chia dòng HOADON theo tháng của `NgayLapHoaDon`; không dùng phân hoạch dọc. Chỉ mục có lọc, INCLUDE và aligned là mở rộng của SQL Server, ngoài slide.

Bảng 17.1 đối chiếu từng chỉ mục đề xuất với tám hướng dẫn chọn chỉ mục (Chap07 slide 32): G1 bảng lớn; G2 chỉ mục PK; G3 cột tìm kiếm, sắp xếp, gom nhóm; G4 trên 100 giá trị phân biệt (không với dưới 30); G5 giới hạn số chỉ mục; G6 nén khi giá trị dài; G7 NULL không được tham chiếu từ chỉ mục; G8 nhiều chỉ mục cho CSDL ít đổi, hạn chế cho CSDL nhiều biến động.

**Bảng 17.1. Đối chiếu tám hướng dẫn chọn chỉ mục (KB06)**

| Chỉ mục | G1 | G2 | G3 | G4 | G5 | G6 | G7 | G8 | Ghi chú |
|---|---|---|---|---|---|---|---|---|---|
| `IX_HOADON_ThoiDiemThanhToan` | Đạt (72.000) | n/a | Đạt | Đạt | Chờ xác nhận | n/a | Đạt | Đạt | G3: `WHERE` khoảng ThoiDiemThanhToan. G4: khoảng 72.000 giá trị; MaCN (12 giá trị) chỉ ở INCLUDE. G5: HOADON sẽ có clustered mới, PK nonclustered, `UX_HOADON_NguonThanhToan` (đã có ở baseline) và chỉ mục này (4 chỉ mục), chờ Thùy xác nhận chỉ mục của KB03 và KB04. G7: bộ lọc `KetQuaThanhToan = N'Thành công'` loại hóa đơn có ThoiDiemThanhToan NULL. G8: chỉ thêm khi xác nhận thanh toán (Q08, tối đa 600 lần/ngày); lập hóa đơn (Q06) không tốn thêm. |
| `IX_CHITIET_HOADON_MaHoaDon` (dùng chung KB03) | Đạt (129.600) | n/a | Đạt | Đạt | Đạt | n/a | Đạt | Đạt | G2: là khóa ngoại, không phải PK. G3: cột nối JOIN (slide nêu WHERE, ORDER BY, GROUP BY). G4: 72.000 giá trị. G5: dùng chung, không thêm chỉ mục; hai UNIQUE có lọc của baseline `UX_CHITIET_HOADON_MaHoaDon_MaGoi` và `_MaSP` có khóa dẫn đầu MaHoaDon nhưng mỗi chỉ mục chỉ chứa một loại dòng (60.000 hoặc 69.600) và không INCLUDE cột tính tiền nên không thay được. G7: MaHoaDon NOT NULL. G8: 1.080 INSERT/ngày, chi phí đã tính chung cho KB03, KB04, KB08, KB10. |
| Clustered `NgayLapHoaDon`; `PK_HOADON` chuyển nonclustered | Đạt (72.000) | Lệch có chủ ý | Đạt | Đạt | Chờ xác nhận | n/a | Đạt | Đạt | G2: PK thành nonclustered để clustered nằm trên cột phân hoạch; clustered quyết định thứ tự vật lý của dòng (slide 30). G3: cột phân hoạch và khoảng thời gian lập. G4: 123 ngày lập khác nhau (120 ngày 2026 và 3 ngày 2025). G7: NgayLapHoaDon NOT NULL theo `04_ddl_hoadon.sql`. G8: 600 hóa đơn/ngày vào phân hoạch của tháng hiện tại. |
| `PK_TH_DOANHTHU_NGAY` (Ngay, MaCN), clustered | n/a (1.440 dòng, PK bắt buộc) | Đạt | Đạt | Đạt | Đạt | n/a | Đạt | Đạt | G4: Ngay có 120 giá trị, MaCN 12 giá trị đứng sau. Ghi một lần mỗi ngày (Q09). |

PK/UNIQUE được giữ ở cả Base và Opt; không tạo chỉ mục trùng với kịch bản khác; chỉ triển khai chỉ mục và phân hoạch tùy chọn sau khi đo Base.

## 3. Cơ chế khóa và giao dịch

Bảng 18 mô tả cơ chế khóa của ba nhóm thao tác: báo cáo, làm mới bảng dẫn xuất và ghi nền.

**Bảng 18. Cơ chế khóa và giao dịch**

| Mức cô lập | Ghi đồng thời | Tính nguyên tử | Chống xử lý lặp và lỗi | Thứ tự truy cập | Ảnh hưởng từ KB08 |
|---|---|---|---|---|---|
| Báo cáo (Q01–Q05, Q10): SNAPSHOT, một giao dịch đọc cho cả chuỗi truy vấn | Q06–Q08 vẫn ghi; báo cáo không giữ khóa S nên không chặn thanh toán và không đọc dữ liệu dở dang | Mọi truy vấn của một báo cáo thấy cùng một ảnh nhất quán, nên Q02 và Q03 không lệch nhau khi có thanh toán xen vào | Báo cáo chỉ đọc nên chạy lại cho cùng kết quả | CHINHANH, HOADON, CHITIET_HOADON, rồi GOIDICHVU và SANPHAM | Dùng ALLOW_SNAPSHOT_ISOLATION do KB08 bật cho cả CSDL. Bật tùy chọn này làm mọi lệnh sửa phải lưu phiên bản dòng (tempdb), nên đo KB06 sau khi KB08 bật. |
| Làm mới (Q09): xóa và chèn theo khoảng ngày trong một giao dịch, đọc nguồn theo SNAPSHOT **(GIẢ ĐỊNH)** | Q06–Q08 vẫn ghi trong lúc làm mới vì làm mới chỉ đọc nguồn; TH_DOANHTHU_NGAY chỉ do Q09 ghi | DELETE và INSERT cùng một giao dịch, nên không có lúc nào bảng thiếu ngày | `sp_getapplock` loại trừ hai lần làm mới chạy trùng; chạy lại cùng khoảng ngày cho cùng kết quả vì xóa rồi chèn lại | HOADON, CHITIET_HOADON (đọc), rồi TH_DOANHTHU_NGAY (ghi) | Như trên; việc đọc nguồn theo phiên bản dòng tránh chặn Q06–Q08. |
| Ghi nền (Q06–Q08, thuộc KB03): giữ nguyên mức cô lập mặc định | Tranh chấp với KB03, KB04, KB08, KB10 trên HOADON và CHITIET_HOADON | Mỗi giao dịch của KB03 là một đơn vị nguyên tử, không bị KB06 chặn | Thuộc KB03 | HOADON trước CHITIET_HOADON (theo khóa ngoại), cùng thứ tự với KB03 để tránh khóa chết | Như trên |

Ghi chú: chỉ mục có lọc của Opt chỉ nhận dòng khi chuyển sang Thành công và Q08 chạy theo khóa chính từng hóa đơn, nên nguy cơ khóa chết giữa các giao dịch Q08 là thấp.

## 4. Dữ liệu dẫn xuất (thuộc tính dẫn xuất, derived attribute)

Bảng 19 trả lời bốn câu hỏi của Chap07 slide 18 cho từng thuộc tính dẫn xuất: thuộc tính nào, công thức, phương án tiếp cận (lưu hay không) và lý do; cột cuối nêu cơ chế giữ giá trị còn mới. Theo slide 17, lưu thuộc tính dẫn xuất tiết kiệm CPU và thời gian truy cập nhưng phải bảo đảm giá trị còn mới. TH_DOANHTHU_NGAY là dữ liệu dẫn xuất được lưu (không phải phi chuẩn hóa). Ba tiêu chí gộp quan hệ của slide 41 (quan hệ 1–1; quan hệ N–N có thuộc tính không khóa; dữ liệu tham chiếu phía "một" không tham gia quan hệ khác) đã được xét: HOADON–CHITIET_HOADON là 1–N, còn GOIDICHVU và SANPHAM ở phía "một" của CHITIET_HOADON nhưng còn tham gia các quan hệ khác của GĐ1, nên không gộp quan hệ nào.

**Bảng 19. Dữ liệu dẫn xuất**

| Thuộc tính | Công thức / nguồn | Lưu? | Lý do | Cơ chế giữ giá trị còn mới |
|---|---|---|---|---|
| ThanhTienDong (một dòng chi tiết) | `SoLuong × DonGia − ROUND(SoLuong × DonGia × TyLeGiamGia / 100, 0)` | Không | GĐ1 quy định "Không lưu thêm"; tính từ ba cột gốc của dòng chi tiết nên không có nguy cơ lệch. | Không lưu; tính khi đọc nên luôn mới |
| ThanhTien của hóa đơn | Tổng ThanhTienDong các dòng của hóa đơn | Không | GĐ1 quy định "Không lưu thêm"; mọi hóa đơn có 1–3 dòng (bình quân 1,8), chi phí cộng nhỏ. | Không lưu; tính khi đọc nên luôn mới |
| Doanh thu theo ngày và chi nhánh | Tổng ThanhTien các hóa đơn Thành công có ThoiDiemThanhToan trong ngày và MaCN bán | Có, ở TH_DOANHTHU_NGAY | Đọc 66 lượt/ngày, trong khi dữ liệu chỉ đổi ở ngày hiện tại; ngày đã đóng gần như không đổi. Đề yêu cầu báo cáo dưới 1 phút. Làm mới một lần mỗi ngày bằng thủ tục theo khoảng ngày, và tính trực tiếp phần ngày hiện tại. | Làm mới (Q09) mỗi ngày một lần sau giờ đóng cửa cho ngày đã đóng; gọi lại Q09 cho ngày thanh toán cũ khi hóa đơn rời Thành công; không dùng trigger (Bảng 20); phần ngày hiện tại tính trực tiếp ở Q10 |
| Doanh thu theo tháng và tổng công ty | Tổng các dòng ngày tương ứng của TH_DOANHTHU_NGAY | Không | Một tháng chỉ cần đọc 30 dòng (một chi nhánh) đến 360 dòng (toàn công ty); không cần bảng riêng. | Không lưu; cộng từ TH_DOANHTHU_NGAY khi đọc nên mới theo bảng ngày |
| Xếp hạng bán chạy | Tổng doanh thu và số lượng theo MaGoi, MaSP trong kỳ | Không | 24 lượt/ngày; đọc từ tập đã lọc tối đa 2.700 dòng chi tiết cho một chi nhánh một tháng, chi phí chấp nhận được; mỗi kỳ và phạm vi cho kết quả khác nhau nên không có một giá trị chung để lưu. | Không lưu; tính khi đọc |

## 5. Ràng buộc nghiệp vụ còn lại (remaining business rules)

Bảng 20 liệt kê các ràng buộc chưa thể hiện được ở mức khóa và CHECK, và phương thức đề xuất.

**Bảng 20. Ràng buộc nghiệp vụ còn lại**

| Ràng buộc | Phương thức đề xuất | Lý do |
|---|---|---|
| Chỉ hóa đơn Thành công tham gia doanh thu, theo ThoiDiemThanhToan và chi nhánh bán (GĐ1 mục 4.3.7) | Điều kiện trong `usp_KB06_Base` và `usp_KB06_Opt` | Đây là quy tắc báo cáo, không phải ràng buộc dữ liệu; mọi báo cáo dùng cùng một điều kiện, khớp thủ tục báo cáo của KB08. |
| Mỗi hóa đơn và mỗi dòng chi tiết đóng góp tiền một lần | Nối CHITIET_HOADON theo MaHoaDon một lần; Q05 gom theo MaGoi và MaSP trên chính dòng chi tiết, không nối ngược gói lên hóa đơn | Tránh nhân đôi số liệu với hóa đơn hỗn hợp gói và sản phẩm. |
| Hóa đơn Thành công phải có PhuongThucThanhToan, ThoiDiemThanhToan và ThamChieuNguon | Do `CK_HOADON_ThanhCong` (LG11) trong `04_ddl_hoadon.sql`, kèm `CK_HOADON_ThoiDiem` (thanh toán không trước ngày lập) | KB06 phụ thuộc điều này để điều kiện lọc theo ThoiDiemThanhToan không bỏ sót hóa đơn. |
| Bảng dẫn xuất khớp nguồn | Thủ tục làm mới theo khoảng ngày, gọi hằng ngày; gọi lại cho ngày cũ khi hóa đơn rời trạng thái Thành công **(GIẢ ĐỊNH)** | Không dùng trigger trên HOADON vì sẽ cộng chi phí vào đường ghi nền (600 lần Q08 mỗi ngày) và ràng buộc KB06 vào luồng thanh toán của KB03. Việc làm mới theo khoảng ngày giữ chi phí ngoài giờ cao điểm. |
| Cửa sổ thanh toán không quá 31 ngày kể từ lúc lập (điều kiện để loại partition đúng) | Kiểm bằng truy vấn trước khi bật điều kiện NgayLapHoaDon; không cài CHECK | Quy tắc này không có trong GĐ1 và DDL (chỉ có `CK_HOADON_ThoiDiem`: thanh toán không trước lúc lập) nên không đưa vào ràng buộc dữ liệu; dữ liệu nạp có độ trễ tối đa 1 ngày. |

## 6. Phương án kiểm chứng

Bảng 21 liệt kê các trường hợp kiểm chứng cho KB06.

**Bảng 21. Phương án kiểm chứng**

| Trường hợp kiểm chứng | Thiết lập, cách đo | Kết quả mong đợi |
|---|---|---|
| Base, một chi nhánh một tháng | `usp_KB06_Base` với @MaCN và kỳ một tháng; cache lạnh và ấm; thu Actual Execution Plan, STATISTICS IO/TIME | Quét toàn bảng HOADON (72.000 dòng) và đọc CHITIET_HOADON; số dòng trả về 1.500 hóa đơn và 2.700 dòng chi tiết |
| Base, toàn công ty một tháng | `@MaCN` NULL, kỳ một tháng | 18.000 hóa đơn, 32.400 dòng chi tiết; hàng tổng khớp tổng các chi nhánh |
| Opt, hai phạm vi trên | `usp_KB06_Opt`, cùng tham số và cùng điều kiện cache | Số logical reads giảm so với Base; kết quả bằng Base (`EXCEPT` hai chiều 0 dòng) |
| Kiểm cửa sổ thanh toán | `SELECT MAX(DATEDIFF(DAY, NgayLapHoaDon, ThoiDiemThanhToan))` trên dữ liệu thật | Không vượt 31 ngày (dữ liệu nạp: tối đa 1 ngày); nếu vượt thì tăng @CuaSoNgay |
| Làm mới bảng dẫn xuất | Chạy Q09 cho một ngày, rồi cho cả 120 ngày; đo thời gian | Một ngày: 12 dòng xóa và 12 dòng chèn; 120 ngày: tạo đủ 1.440 dòng |
| Đồng thời với ghi nền | Chạy báo cáo song song với Q06–Q08 ở nhiều tab SSMS, SNAPSHOT bật | Báo cáo không chặn xác nhận thanh toán và không đọc dữ liệu dở dang |
| Ranh giới tháng và hồi tố | Các ca trong Bảng 5 (hóa đơn lập 31/10 trả 01/11; mốc 30/11 và 01/12; đổi trạng thái rồi làm mới lại) | Doanh thu đúng tháng trả; Opt vẫn bằng Base |
| Quy mô lớn hơn (P3.18) | Nhân dữ liệu HOADON lên nếu nhóm đồng ý; so với mốc 1 phút | Ghi nhận mức quy mô mà Base vượt 1 phút; so Opt trên cùng bộ dữ liệu |

Mỗi cấu hình đo theo Quy định đo chung (2 lần; chờ nhóm chốt 2 hay ≥ 3 lần), cache lạnh và ấm, SQL Server 2025 + SSMS 22; thu Actual Execution Plan, STATISTICS IO/TIME, lưu `.sqlplan`, `.rpt`, `.png` theo quy ước nhóm.

---

## Phụ lục A. Cách tính

**Bảng 22. Cách tính các số liệu trong KB06**

| Đại lượng | Cách tính | Kết quả |
|---|---|---|
| Hóa đơn mỗi ngày | 72.000 / 120 ngày | 600 |
| Hóa đơn mỗi tháng (30 ngày) | 600 × 30 | 18.000 |
| Dòng chi tiết mỗi ngày | 129.600 / 120 | 1.080 |
| Dòng chi tiết mỗi tháng | 1.080 × 30 | 32.400 |
| Dòng chi tiết bình quân mỗi hóa đơn | 129.600 / 72.000 | 1,8 |
| Hóa đơn của một chi nhánh một ngày | 600 / 12 | 50 |
| Hóa đơn của một chi nhánh một tháng | 50 × 30 | 1.500 |
| s (1 chi nhánh, 1 tháng, HOADON) | 1.500 / 72.000 × 100% | 2,08% |
| s (toàn công ty, 1 tháng, HOADON) | 18.000 / 72.000 × 100% | 25% |
| s (1 chi nhánh, 1 ngày, HOADON) | 50 / 72.000 × 100% | 0,07% |
| s (1 ngày, toàn công ty, HOADON) | 600 / 72.000 × 100% | 0,83% |
| Dòng chi tiết 1 chi nhánh 1 tháng | 90 × 30 = 2.700; 2.700 / 129.600 × 100% | 2,08% |
| s (toàn công ty, 1 tháng, CHITIET_HOADON) | 32.400 / 129.600 × 100% | 25% |
| s (1 chi nhánh, 1 ngày, CHITIET_HOADON) | 90 / 129.600 × 100% | 0,07% |
| s (1 ngày, toàn công ty, CHITIET_HOADON) | 1.080 / 129.600 × 100% | 0,83% |
| s (một hóa đơn, HOADON, Q08) | 1 / 72.000 × 100% | 0,0014% |
| s (một hóa đơn, CHITIET_HOADON, Q03) | 1,8 / 129.600 × 100% | 0,0014% |
| s (1 chi nhánh, CHINHANH, Q01) | 1 / 12 × 100% | 8,33% |
| Số dòng TH_DOANHTHU_NGAY | 120 ngày × 12 chi nhánh | 1.440 |
| s (Q09, 1 ngày) | 12 / 1.440 × 100% | 0,83% |
| s (Q10, 1 chi nhánh 1 tháng) | 30 / 1.440 × 100% | 2,08% |
| s (Q10, toàn công ty 1 tháng) | 360 / 1.440 × 100% | 25% |
| Lượt doanh thu mỗi ngày | 36 + 6 | 42 |
| Lượt báo cáo mỗi ngày | 36 + 6 + 24 | 66 |
| Lượt báo cáo mỗi tháng | 66 × 30 | 1.980 |
| Giờ cao điểm lượt doanh thu | 12 × 42 / 66 = 7,64, làm tròn | 8 |
| Giờ cao điểm lượt bán chạy | 12 × 24 / 66 = 4,36, làm tròn | 4 |
| Ghi nền bình quân giờ, hóa đơn | 600 / 17 = 35,3, làm tròn | 36 |
| Ghi nền bình quân giờ, dòng chi tiết | 1.080 / 17 = 63,5, làm tròn | 64 |
| Tỉ lệ ghi trên đọc mỗi ngày | (600 + 1.080 + 600) / 66 = 2.280 / 66 | 34,5 lần |
| Hóa đơn lập theo tháng 08 đến 11/2026 (đo trên `HOADON.csv`) | Đếm theo NgayLapHoaDon | 17.395; 17.994; 18.593; 17.994 |
| Partition chạm khi truy vấn tháng 11 | (18.593 + 17.994) / 72.000 × 100% | 50,82% |
| Giờ cao điểm đường Base | 8 × 1.500 + 8 × 2.700 + 4 × 1.500 + 4 × 2.700 | 50.400 |
| Giờ cao điểm đường Opt | 8 × (30 + 50 + 90) | 1.360 |
| Bảng 16: trung bình/giờ | Số dòng mỗi truy vấn × lượt/ngày / 17 giờ, làm tròn lên; Q02: 1.500 × 42 / 17 = 3.705,9 | 3.706 |
| Bảng 16: tổng cộng Base đọc, trung bình/giờ | 4 + 3.706 + 6.671 + 2.118 + 3.812 + 34 + 57 | 16.402 |
| Bảng 16: tổng cộng Base đọc, cao điểm | 12 + 12.000 + 21.600 + 6.000 + 10.800 + 96 + 160 | 50.668 |
| Bảng 16: tổng cộng Opt đọc, trung bình/giờ | 4 + 2.118 + 3.812 + 34 + 57 + 36 + 64 + 75 + 124 + 223 | 6.547 |
| Bảng 16: tổng cộng Opt đọc, cao điểm | 12 + 6.000 + 10.800 + 96 + 160 + 240 + 400 + 720 | 18.428 |

## Phụ lục B. Danh sách giả định cần đối chiếu với báo cáo GĐ1

1. Giờ cao điểm 12 lượt báo cáo/giờ, chia 8 lượt doanh thu và 4 lượt bán chạy theo tỉ lệ 42:24. Q01 dùng giờ cao điểm 12 thay cho số 66 ghi trong kế hoạch ban đầu (số 66 là số lượt cả ngày).
2. Ghi nền (Q06–Q08) dùng bình quân theo 17 giờ hoạt động; giờ mở 06:00–23:00 đã xác nhận từ `CHINHANH.csv`, còn việc dùng bình quân là giả định vì GĐ1 không nêu giờ cao điểm hóa đơn.
3. 36 lượt doanh thu chi nhánh và 24 lượt bán chạy chia đều cho 12 chi nhánh; Q05 phân tích cho một chi nhánh trong một tháng; n của TOP n là tham số.
4. Q09 chạy một lần mỗi ngày sau giờ đóng cửa cho ngày đã đóng; lần chạy hồi tố không có tần suất xác định.
5. DDL không có trạng thái "hoàn tiền" hay "Hủy" (đã xác nhận ở `CK_HOADON_KetQua`); nếu hóa đơn rời Thành công thì làm mới lại ngày thanh toán cũ (cách xử lý này vẫn là giả định).
6. Q10 đọc thêm CHITIET_HOADON cho phần ngày hiện tại (kế hoạch ban đầu chỉ ghi HOADON).
7. `IX_HOADON_ThoiDiemThanhToan` INCLUDE thêm MaHoaDon (kế hoạch ban đầu chỉ ghi MaCN), vì clustered chuyển sang NgayLapHoaDon.
8. Cửa sổ `@CuaSoNgay` = 31 ngày là biên an toàn (dữ liệu nạp: độ trễ tối đa 1 ngày); số hóa đơn theo tháng lập là số đo (17.395; 17.994; 18.593; 17.994), không còn giả định phân bố đều.
9. Hóa đơn Thành công đúng 71.988 (6 Chưa thanh toán và 6 Thất bại, đo trên `HOADON.csv`); 24 hóa đơn lịch sử 2025 nằm trong 72.000 dòng.
10. Quy tắc bắt buộc PhuongThucThanhToan, ThoiDiemThanhToan, ThamChieuNguon cho hóa đơn Thành công đã được `CK_HOADON_ThanhCong` trong `04_ddl_hoadon.sql` thực thi (đã xác nhận).
11. Làm mới Q09 đọc nguồn theo SNAPSHOT.
12. Dữ liệu thử làm tròn (SoLuong 1, DonGia 5, TyLeGiamGia 10) là dữ liệu thử nhỏ do tác giả chọn.
13. Số lần đo theo Quy định đo chung (2 lần), chờ nhóm chốt 2 hay ≥ 3 lần.
14. Mốc partition HOADON: đầu tháng từ 01/11/2025 đến 01/01/2027 (khớp `KB06_01_partition_hoadon.sql`); dữ liệu ngoài khoảng rơi vào partition đầu/cuối.
