# KB05: Tỷ lệ lấp đầy phòng tập theo khung giờ và chi nhánh – Phần I. Mô tả kịch bản (P1.03)

Bảng 1 tóm tắt kịch bản. Các điểm chưa được báo cáo GĐ1 nêu đủ được đánh dấu **GIẢ ĐỊNH** để đối chiếu lại với báo cáo GĐ1.

Bảng 1. Mô tả kịch bản

| Mục | Nội dung |
|---|---|
| Tác nhân | Quản lý chi nhánh, ban giám đốc; hệ thống tổng hợp báo cáo lấp đầy. |
| Mục tiêu | Tính tỷ lệ lấp đầy bình quân của phòng tập theo từng khung giờ, từng chi nhánh trong một kỳ, từ dữ liệu vào – ra của CHECKIN và sức chứa của CHINHANH. Đánh giá chi phí đọc trên bảng CHECKIN lớn nhất hệ thống (750.000 dòng) và hiệu quả của phân hoạch, chỉ mục, bảng dẫn xuất so với mốc "hơn một phút" của đề. |
| Điều kiện đầu (pre-condition) | Chi nhánh tồn tại, `SucChuaToiDa` là số nguyên dương, `GioMoCua` < `GioDongCua`. Dữ liệu check-in đã được ghi cho kỳ báo cáo. Mọi lượt có `ThoiGianRa`, nếu có, không trước `ThoiGianVao`. |
| Sự kiện kích hoạt | Quản lý chọn kỳ và phạm vi rồi gọi báo cáo lấp đầy (CN24). Ở cấu hình Opt còn có đợt làm mới bảng dẫn xuất cho ngày đã đóng, chạy mỗi ngày một lần sau giờ đóng cửa (**GIẢ ĐỊNH**). |
| Dữ liệu đầu vào | `@TuNgay`, `@DenNgay` (khoảng nửa mở `[@TuNgay, @DenNgay)`), `@MaCN` (NULL là toàn hệ thống). Khung báo cáo là **1 giờ**, nằm trong `[GioMoCua, GioDongCua)` của chi nhánh. |
| Các bước thực hiện của kịch bản (technical) | 1. Kiểm tra `@TuNgay` < `@DenNgay`; đọc sức chứa, giờ mở và đóng cửa của chi nhánh (Q01). 2. Lấy các lượt có mặt giao với kỳ, chỉ lượt có giờ ra (Q02). 3. Tách mỗi lượt theo từng khung giờ mà lượt đó đi qua, tính thời gian giao theo giây (Q03). 4. Gom theo (chi nhánh, ngày, giờ) và tính tỷ lệ = Σ giây / (SucChuaToiDa × 3.600) × 100 (Q04). 5. Đếm riêng các lượt thiếu giờ ra theo khung của giờ vào (Q05). 6. Nếu `@MaCN` là NULL thì tổng hợp thêm cấp công ty (Q06). 7. Cấu hình Opt: làm mới bảng dẫn xuất cho ngày đã đóng (Q09), đọc báo cáo từ bảng dẫn xuất cộng phần ngày hiện tại tính trực tiếp (Q10). 8. Đo theo quy định đo chung; kiểm tra kết quả Opt bằng kết quả Base. Q07 và Q08 là ghi nền của KB01, chạy đồng thời với báo cáo. |
| Luồng ngoại lệ | `@TuNgay` ≥ `@DenNgay` hoặc `@MaCN` không tồn tại thì báo lỗi, không trả kết quả. Khung không có lượt nào trong giờ mở cửa vẫn hiện với tỷ lệ 0%. Lượt Đang mở, hoặc Đã đóng mà `ThoiGianRa` NULL (chỉ hợp lệ khi đã xác minh thủ công theo LG25, LG26; DDL ép bằng `CK_CHECKIN_ThieuGioRa`: phải có `MaNhanVienXuLy` và `ThoiDiemXuLyThuCong`), không đưa vào tử số; được báo riêng thành số lượt theo khung (GT01, GT04). Không tự đặt giờ ra bằng giờ đóng cửa hoặc mốc xử lý: về dữ liệu thiếu, KB05 chọn phương án theo dõi dữ liệu thiếu (track missing data, Chap07 slide 14), tức đếm riêng thành `SoLuotThieuGioRa`, và loại phương án thay bằng giá trị ước lượng (substitute an estimate). Phần lượt nằm ngoài giờ mở cửa của chi nhánh không được báo (**GIẢ ĐỊNH**). |
| Điều kiện cuối (post-condition) | Báo cáo chỉ đọc, không đổi dữ liệu nguồn. Mỗi lượt đóng góp thời gian có mặt cho đúng các khung mà nó giao, phần giao của từng khung được tính một lần. Với Opt, bảng dẫn xuất của ngày đã đóng khớp kết quả tính trực tiếp; chạy lại đợt làm mới thì thay thế kết quả cũ, không cộng dồn. |
| Quy trình liên quan | QT09. |
| Chức năng liên quan | CN24 – Báo cáo lấp đầy; ghi nền của CN12 (check-in) và CN13 (ghi giờ ra). |
| Truy vấn đọc/ghi | Đọc: CHINHANH, CHECKIN, (Opt) TH_LAPDAY_GIO. Ghi: (Opt) TH_LAPDAY_GIO; ghi nền: CHECKIN. |
| Tần suất | CN24: 96 lượt/ngày (8 lượt/chi nhánh/ngày × 12 chi nhánh); 2.880 lượt/tháng; giờ cao điểm 12 lượt/giờ (1 lượt/chi nhánh, **GIẢ ĐỊNH**). Ghi nền: 25.000 check-in/ngày, 750.000/tháng. |
| Căn cứ | QT09; CN24; GT01, GT04; RB24; LG25, LG26; GĐ1 mục 3.3.3.e và công thức 5.6.1: "Tỷ lệ lấp đầy bình quân = Tổng thời gian có mặt hợp lệ giao khung báo cáo / (SucChuaToiDa × độ dài khung báo cáo) × 100%". Tham số tải là đề xuất. |

[Chèn hình ERD trích — Hoàng cắt từ ERD GĐ1]

Hình 1. ERD trích của KB05 (CHINHANH, CHECKIN; bảng dẫn xuất TH_LAPDAY_GIO của Phase 3).

KB05 dùng chung bảng CHECKIN với KB01 (ghi 25.000 lượt/ngày, cao điểm 17–20h: 11.250 lượt/3 giờ = 3.750 lượt/giờ) và KB09, nên chỉ mục và phân hoạch bổ sung phải đo lại ảnh hưởng đến hai kịch bản này. KB05 cùng QT09 với KB06: cùng kiểu giải pháp (bảng dẫn xuất làm mới bằng thủ tục) và cùng điều kiện đo sau khi KB08 bật ALLOW_SNAPSHOT_ISOLATION. Giải pháp dùng lại phân hoạch theo tuần của CHECKIN do Trung xây dựng (P3.01), không tạo phân hoạch riêng.

## 1. Phân tích tần suất

Mốc hệ thống theo GĐ1 là CN24 gọi 96 lượt/ngày, tức 8 lượt/chi nhánh/ngày × 12 chi nhánh, nên 2.880 lượt/tháng (96 × 30). Giờ cao điểm của báo cáo: 12 lượt/giờ, mỗi chi nhánh một lượt (**GIẢ ĐỊNH**).

Các truy vấn Q02 đến Q05 thuộc cùng một lần gọi báo cáo nên có cùng tần suất 12 / 96 / 2.880. Q06 là trường hợp báo cáo toàn hệ thống nằm trong 96 lượt/ngày, giả định 2 lượt/ngày (1 lượt ở giờ cao điểm), và không cộng thêm vào tần suất toàn hệ thống. Q09 chạy một lần mỗi ngày sau giờ đóng cửa (**GIẢ ĐỊNH**), nên không trùng khung cao điểm 17–20h. Q10 thay thế Q02 đến Q05 ở cấu hình Opt nên giữ nguyên tần suất 12 / 96 / 2.880 và không cộng dồn với Base.

Q07 (check-in) và Q08 (ghi giờ ra) là ghi nền của KB01, mỗi truy vấn 25.000 lượt/ngày (3.750 lượt/giờ cao điểm, 750.000 lượt/tháng); không cộng vào tần suất toàn hệ thống, chỉ nêu để thể hiện tải ghi mà báo cáo phải cùng chịu.

## 2. Danh sách truy vấn đọc/ghi

Quy ước: Đ = đọc, G = ghi, Đ-G = đọc và ghi; tần suất theo thứ tự giờ cao điểm / ngày / tháng. Bảng 2 liệt kê 10 truy vấn của KB05.

Bảng 2. Danh sách truy vấn đọc/ghi

| Mã truy vấn | Nội dung | Bảng | Loại | Tần suất (cao điểm/giờ / ngày / tháng) |
|---|---|---|---|---|
| KB05-Q01 | Đọc sức chứa, giờ mở, giờ đóng cửa của chi nhánh | CHINHANH | Đ | 12 / 96 / 2.880 |
| KB05-Q02 | Lấy lượt có mặt giao kỳ: `MaCN = @MaCN AND ThoiGianVao < @Den AND ThoiGianRa > @Tu` (chỉ lượt có giờ ra) | CHECKIN | Đ | 12 / 96 / 2.880 |
| KB05-Q03 | Tách mỗi lượt theo khung giờ: thời gian giao = `DATEDIFF(SECOND, MAX(vào, đầu khung), MIN(ra, cuối khung))`, giữ giá trị > 0 | (kết quả Q02) | Đ | 12 / 96 / 2.880 |
| KB05-Q04 | Gom theo (MaCN, ngày, giờ): tỷ lệ = Σ giây / (SucChuaToiDa × 3.600) × 100 | (kết quả Q03) | Đ | 12 / 96 / 2.880 |
| KB05-Q05 | Đếm lượt thiếu giờ ra theo khung của giờ vào (`ThoiGianRa IS NULL`) | CHECKIN | Đ | 12 / 96 / 2.880 |
| KB05-Q06 | Báo cáo toàn hệ thống (`@MaCN IS NULL`), cấp công ty | CHECKIN, CHINHANH | Đ | 1 / 2 / 60 (**GIẢ ĐỊNH**, nằm trong 96) |
| KB05-Q07 | Ghi nền: check-in (CN12), INSERT | CHECKIN | G | 3.750 / 25.000 / 750.000 |
| KB05-Q08 | Ghi nền: ghi giờ ra (CN13), UPDATE `ThoiGianRa`, `TrangThaiLuot` | CHECKIN | Đ-G | 3.750 / 25.000 / 750.000 |
| KB05-Q09 | Làm mới bảng dẫn xuất TH_LAPDAY_GIO cho ngày đã đóng (Phase 3; DELETE rồi INSERT theo ngày) | TH_LAPDAY_GIO, CHECKIN, CHINHANH | Đ-G | 1 / 1 / 30 (**GIẢ ĐỊNH**, sau giờ đóng cửa) |
| KB05-Q10 | Đọc báo cáo từ bảng dẫn xuất (Opt) cộng phần ngày hiện tại tính trực tiếp | TH_LAPDAY_GIO, CHECKIN, CHINHANH | Đ | 12 / 96 / 2.880 |

TH_LAPDAY_GIO là bảng dẫn xuất mới của Phase 3, nằm ngoài 18 quan hệ của GĐ1 và chỉ xuất hiện ở cấu hình Opt (Q09, Q10). Q07 và Q08 là ghi nền của KB01 (không cộng thêm vào tần suất hệ thống). Q03 và Q04 không truy cập bảng gốc mà xử lý trên kết quả trung gian của Q01 và Q02.

Bảng 3 là ma trận tham chiếu truy vấn/quan hệ (transaction/table cross-reference matrix): hàng là quan hệ, cột 01 đến 10 là Q01 đến Q10; I là thêm, R là đọc, U là sửa, D là xóa (ký hiệu D được thêm vì Q09 làm mới bằng cách xóa dòng của ngày cần tính lại rồi chèn); ô ghép như R,U.

Bảng 3. Ma trận tham chiếu truy vấn/quan hệ của KB05

| Quan hệ | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| CHINHANH | R | | | | | R | | | R | R |
| CHECKIN | | R | | | R | R | I | R,U | R | R |
| TH_LAPDAY_GIO | | | | | | | | | D,I | R |

Nhận xét: CHECKIN được chạm trong 7 trên 10 truy vấn và là bảng duy nhất vừa chịu đọc nặng của báo cáo vừa chịu ghi 25.000 lượt/ngày của KB01, nên chi phí của mọi chỉ mục thêm vào CHECKIN phải tính cho cả Q07 và Q08. CHINHANH chỉ 12 dòng nên không đáng kể. TH_LAPDAY_GIO chỉ bị ghi bởi Q09 (mỗi ngày một lần) và đọc bởi Q10, không tăng tranh chấp khóa với KB01. Cột Q03 và Q04 trống vì hai truy vấn làm việc trên kết quả trung gian.

## 3. Tổng hợp truy cập theo bảng

Bảng 4 cộng số lượt truy cập mỗi ngày theo hai cấu hình; đây là phần mở rộng ngoài mẫu của slide 27 (đơn vị ngày, không phải giờ) để so tải đọc với tải ghi, còn bảng truy xuất theo giờ nằm ở Bảng 16. Ở cấu hình Base, mỗi lần gọi báo cáo thực hiện Q01 một lần, Q02 một lần và Q05 một lần; Q06 là trường hợp con của 96 lượt nên không cộng thêm. Ở cấu hình Opt, mỗi lần gọi thực hiện Q10 (đọc TH_LAPDAY_GIO, CHECKIN phần ngày hiện tại và CHINHANH để lấy sức chứa); mỗi ngày thêm một lần Q09. Giả định Q10 luôn chạm phần ngày hiện tại của CHECKIN, tức kỳ báo cáo luôn có ngày hôm nay (**GIẢ ĐỊNH**, trường hợp xấu nhất).

Bảng 4. Số lượt truy cập theo bảng mỗi ngày

| Bảng | Số lượt đọc/ngày | Số lượt ghi/ngày | Số lượt Đ/G/ngày |
|---|---|---|---|
| CHINHANH (Base: Q01) | 96 | 0 | 0 |
| CHECKIN (Base: Q02, Q05; nền: Q07, Q08) | 192 | 25.000 (Q07, nền) | 25.000 (Q08, nền) |
| CHINHANH (Opt: Q09, Q10) | 97 | 0 | 0 |
| CHECKIN (Opt: Q09, Q10 phần ngày hiện tại) | 97 | 0 | 0 |
| TH_LAPDAY_GIO (Opt: Q09 ghi, Q10 đọc) | 96 | 1 | 0 |

Nhận xét: ở Base, báo cáo đọc CHECKIN 192 lượt/ngày, mỗi lượt có thể quét tới 62.500 dòng (một chi nhánh một tháng) hoặc 750.000 dòng (toàn hệ thống một tháng) nếu không có chỉ mục và phân hoạch; đây là nguồn của độ trễ hơn một phút. Ở Opt, CHECKIN được đọc 97 lượt/ngày nhưng chỉ chạm một ngày dữ liệu (khoảng 2.083 dòng một chi nhánh, 25.000 dòng toàn hệ thống), phần kỳ cũ đọc 96 lần từ bảng 8.640 dòng/tháng. Tải ghi nền (25.000 INSERT + 25.000 UPDATE mỗi ngày) vượt xa tải báo cáo, nên mọi chỉ mục thêm vào CHECKIN phải cân nhắc theo chi phí ghi.

## 4. Kết quả mong đợi

Bảng 5 nêu bộ dữ liệu kiểm thử tay, cùng bộ với `sql/tests/KB05_07_kiem_tay.sql`. Chi nhánh thử (không thuộc dữ liệu nạp) có `SucChuaToiDa` = 10 và giờ mở 05:00–22:00 theo script kiểm tay; 12 chi nhánh thật đều mở 06:00–23:00 (`CHINHANH.csv`). Ngày thử 05/11/2030 để không đụng dữ liệu nạp. Ba lượt có giờ ra: A vào 16:30, ra 17:30; B vào 17:15, ra 17:45; C vào 17:50, ra 19:10. Lượt D vào 17:20, trạng thái Đang mở.

Bảng 5. Dữ liệu kiểm thử và kết quả mong đợi

| Dữ liệu kiểm thử đề xuất | Kết quả mong đợi | Chỉ tiêu kiểm chứng |
|---|---|---|
| Lượt A, B, C ở chi nhánh thử (sức chứa 10), khung 17:00–18:00 | A giao 30 phút (17:00–17:30), B giao 30 phút (17:15–17:45), C giao 10 phút (17:50–18:00). Σ = 70 phút = 4.200 giây; tỷ lệ = 4.200 / (10 × 3.600) × 100 = 11,67% | Proc Base trả đúng 11,67% cho khung 17–18h; Opt cho cùng giá trị |
| Lượt A vắt qua hai khung 16–17h và 17–18h | Khung 16–17h: A giao 30 phút, tỷ lệ 30/(10 × 60) × 100 = 5,00%. Phần A không bị đếm hai lần trong một khung | Tỷ lệ 16–17h là 5,00%; tổng giây của A qua các khung bằng 3.600 giây |
| Lượt C vắt qua hai khung 18–19h và 19–20h | Khung 18–19h: C giao 60 phút = 3.600 giây, tỷ lệ 10,00%. Khung 19–20h: C giao 10 phút = 600 giây, tỷ lệ 1,67% | Tỷ lệ 18–19h là 10,00%, 19–20h là 1,67%; tổng giây của C qua các khung bằng 4.200 giây |
| Lượt D Đang mở (ThoiGianRa NULL, vào 17:20) | Khung 17–18h báo `SoLuotThieuGioRa` = 1 (D); D không đóng góp giây vào tử số. Lượt Đã đóng thiếu giờ ra do xác minh thủ công xử lý như D (kiểm ở `KB05_doi_chieu.sql`) | Tỷ lệ 17–18h vẫn là 11,67%; số lượt thiếu giờ ra báo riêng đúng 1 |
| Ngày có chi nhánh không có lượt nào trong giờ mở cửa | Mọi khung trong giờ mở cửa hiện với tỷ lệ 0,00%, không biến mất khỏi kết quả | Số dòng trả về bằng số khung của giờ mở cửa (17 khung với giờ 05:00–22:00) |
| `@MaCN` NULL, kỳ có nhiều chi nhánh | Dòng cấp công ty có Σ giây bằng tổng Σ giây của các chi nhánh; tỷ lệ cấp công ty = Σ giây / (Σ sức chứa × 3.600) × 100 (**GIẢ ĐỊNH**: bình quân có trọng số theo sức chứa) | Tổng giây công ty = tổng giây các chi nhánh |
| Dữ liệu nạp tháng 11/2026 (750.000 lượt, có lượt vắt qua khung và 762 lượt thiếu giờ ra) | Kết quả Opt bằng kết quả Base cho toàn hệ thống và cho một chi nhánh | Phép `EXCEPT` hai chiều giữa Opt và Base trả 0 dòng |
| Sửa thủ công giờ ra của một lượt ngày cũ (LG26), sau đó gọi lại đợt làm mới ngày đó | Bảng dẫn xuất của ngày đó cập nhật; Opt lại bằng Base | `EXCEPT` hai chiều trả 0 dòng sau khi gọi `usp_KB05_CapNhatTongHop` cho ngày đó |
| Chạy báo cáo kỳ một tháng đồng thời với 3.750 lượt check-in/giờ giả lập | Báo cáo không chặn check-in; KB01 vẫn dưới 50 ms | Thời gian KB01 sau khi thêm chỉ mục không vượt 50 ms |

---

# KB05: Tỷ lệ lấp đầy phòng tập theo khung giờ và chi nhánh – Phần II. Phân tích truy vấn mức vật lý (P1.08)

Phân tích dùng khối lượng dữ liệu (KL, data volume) mục tiêu P0.06; truy vấn và tần suất ở Phần I. Độ chọn lọc s (selectivity) = số dòng thỏa điều kiện / N × 100%; đây là ước lượng trước thực nghiệm, không đồng nhất với số dòng đọc vật lý.

Khối lượng dữ liệu dùng trong phần này: CHECKIN N = 750.000 (25.000 lượt/ngày × 30 ngày, từ 01/11 đến 30/11/2026); CHINHANH N = 12; TH_LAPDAY_GIO N = 8.640 dòng/tháng (đủ 24 giờ × 12 chi nhánh × 30 ngày; lưới giờ mở cửa, 17 khung với giờ mở 06:00–23:00 của cả 12 chi nhánh trong `CHINHANH.csv`, được áp khi đọc nên bảng không phụ thuộc `GioMoCua`, `GioDongCua`). Lược đồ bám DDL thực (`01_ddl_danhmuc.sql`, `06_ddl_lichhen_checkin.sql`): CHINHANH có `SucChuaToiDa` INT, `GioMoCua`, `GioDongCua` TIME(0); CHECKIN có khóa chính `PK_CHECKIN (MaCheckIn, MaCN)` (BIGINT, VARCHAR(20)), `ThoiGianVao`, `ThoiGianRa` DATETIME2(0) và `TrangThaiLuot` NVARCHAR(20) chỉ nhận N'Đang mở' hoặc N'Đã đóng'. Các phạm vi tính khi báo cáo: một chi nhánh một ngày, một chi nhánh một tháng, toàn hệ thống một ngày, toàn hệ thống một tháng.

Bảng 5.1 nêu khối lượng dữ liệu (KL) của từng bảng và Bảng 5.2 nêu (min, trung bình, max) trên từng cạnh PK–FK mà KB05 đi qua, làm dữ liệu cho Hình 2. Số trung bình lấy từ khối lượng của nhóm; min và max là số đo trên dữ liệu đã nạp (`CHECKIN.csv`, 12 chi nhánh × 30 ngày), riêng TH_LAPDAY_GIO cố định theo cấu trúc bảng.

Bảng 5.1. Khối lượng dữ liệu (KL) của KB05

| Bảng | KL (N) | Ghi chú |
|---|---|---|
| CHINHANH | 12 | 12 chi nhánh |
| CHECKIN | 750.000 | 25.000 lượt/ngày × 30 ngày (01/11 đến 30/11/2026) |
| TH_LAPDAY_GIO | 8.640 | 24 giờ × 12 chi nhánh × 30 ngày; bảng dẫn xuất, chỉ có ở Opt |
| HOIVIEN | 70.000 | Không nằm trên đường truy xuất của KB05; nêu để thống nhất khối lượng toàn hệ thống |

Bảng 5.2. (min, trung bình, max) trên cạnh PK–FK của KB05

| Cạnh (PK → FK) | Đại lượng | (min; tb; max) | Căn cứ |
|---|---|---|---|
| CHINHANH.MaCN → CHECKIN.MaCN | Lượt check-in của một chi nhánh trong 30 ngày | (62.224; 62.500; 62.828) | tb = 750.000 / 12; min, max đo trên `CHECKIN.csv`. Một ngày: (1.948; 2.083; 2.204) |
| CHINHANH.MaCN → TH_LAPDAY_GIO.MaCN | Dòng của một chi nhánh trong 30 ngày | (720; 720; 720) | Cố định theo cấu trúc: 24 giờ × 30 ngày, bảng lưu đủ 24 giờ mỗi ngày |

## 1. Mẫu phân tích truy vấn

Bảng 6 đến Bảng 15 là mẫu phân tích truy vấn (transaction analysis form, Chap07 slide 27) của KB05-Q01 đến KB05-Q10. Mỗi bảng ghi tần suất (cao điểm/giờ, ngày, tháng), SQL tóm tắt, điều kiện, thuộc tính kết, sắp xếp, gom nhóm, hàm xây dựng, cập nhật ("–" nếu không có), số dòng ước tính, độ chọn lọc và đề xuất; đồ thị đường truy xuất của cả kịch bản là Hình 2.

KB05-Q01 – Đọc sức chứa, giờ mở/đóng cửa

Bảng 6. Mẫu phân tích KB05-Q01

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHINHANH / Đ / 12 / 96 / 2.880 (giờ/ngày/tháng) |
| SQL tóm tắt | `SELECT MaCN, TenCN, SucChuaToiDa, GioMoCua, GioDongCua FROM CHINHANH [WHERE MaCN = @MaCN]` |
| Điều kiện lọc | `MaCN = @MaCN`, hoặc không lọc khi `@MaCN` NULL |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | MaCN, TenCN, SucChuaToiDa, GioMoCua, GioDongCua |
| Số dòng ước tính | 1 / 12 (một chi nhánh); 12 / 12 (toàn hệ thống) |
| Độ chọn lọc | 8,33% (một chi nhánh); 100% (toàn hệ thống) |
| Đề xuất index/partition | PK `MaCN` đã đủ; bảng chỉ có 12 dòng nên không thêm chỉ mục, không phân hoạch. |

KB05-Q02 – Lấy lượt có mặt giao kỳ

Bảng 7. Mẫu phân tích KB05-Q02

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHECKIN / Đ / 12 / 96 / 2.880 |
| SQL tóm tắt | `SELECT MaCN, ThoiGianVao, ThoiGianRa FROM CHECKIN WHERE MaCN = @MaCN AND ThoiGianVao >= DATEADD(HOUR, -24, @Tu) AND ThoiGianVao < @Den AND ThoiGianRa > @Tu` |
| Điều kiện lọc | `MaCN = @MaCN AND ThoiGianVao < @Den AND ThoiGianRa > @Tu` (ThoiGianRa có giá trị); để loại bỏ phân hoạch thêm `ThoiGianVao >= DATEADD(HOUR, -24, @Tu)` (cận 24 giờ là biên an toàn: trong dữ liệu nạp lượt dài nhất 100 phút và không lượt nào qua nửa đêm) |
| Thuộc tính kết | – (MaCN nối với CHINHANH ở Q04 để lấy SucChuaToiDa) |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | MaCN, ThoiGianVao, ThoiGianRa (đọc thêm TrangThaiLuot ở Q05) |
| Số dòng ước tính | Một chi nhánh một ngày ≈ 2.083 / 750.000; một chi nhánh một tháng 62.500 / 750.000; toàn hệ thống một ngày 25.000 / 750.000; toàn hệ thống một tháng 750.000 / 750.000. Chưa kể một số ít lượt vắt qua biên kỳ. |
| Độ chọn lọc | 0,28% (một chi nhánh một ngày); 8,33% (một chi nhánh một tháng); 3,33% (toàn hệ thống một ngày); 100% (toàn hệ thống một tháng) |
| Đề xuất index/partition | Phân hoạch theo tuần của CHECKIN (`ps_CHECKIN_Tuan`, khóa `ThoiGianVao`) giúp một ngày chỉ chạm 1 đến 2 phân hoạch, một tháng chạm khoảng 5 đến 6 phân hoạch (**GIẢ ĐỊNH**, tùy mốc biên tuần của Trung). Chỉ mục `IX_CHECKIN_MaCN_ThoiGianVao` INCLUDE (ThoiGianRa, TrangThaiLuot), aligned. Với toàn hệ thống một tháng s = 100% nên chỉ mục không giảm số dòng; lợi ích còn lại là quét chỉ mục hẹp hơn quét bảng. |

KB05-Q03 – Tách mỗi lượt theo khung giờ

Bảng 8. Mẫu phân tích KB05-Q03

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | (kết quả Q02) / Đ / 12 / 96 / 2.880 |
| SQL tóm tắt | Trên kết quả Q02, nhân mỗi lượt với các khung giờ (`CROSS APPLY` bảng số 0 đến 23), giữ khung có `DATEDIFF(SECOND, MAX(vào, đầu khung), MIN(ra, cuối khung)) > 0` |
| Điều kiện lọc | Giao khung dương: `MIN(ra, cuối khung) > MAX(vào, đầu khung)`; khung nằm trong `[@TuNgay, @DenNgay)` và trong giờ mở cửa của chi nhánh |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | Hàm trên từng dòng: `DATEDIFF`, `MIN` và `MAX` của hai giá trị; không có hàm gom nhóm |
| Cập nhật | – |
| Cột truy cập | ThoiGianVao, ThoiGianRa (từ kết quả Q02); bảng số 0 đến 23 sinh trong bộ nhớ |
| Số dòng ước tính | N = số dòng kết quả Q02 (≈ 62.500 cho một chi nhánh một tháng); mỗi lượt sinh từ 1 khung trở lên. Khung giờ cao điểm 17–18h: khoảng 312,5 lượt vào/chi nhánh/giờ (11.250 / 3 / 12). |
| Độ chọn lọc | Không áp dụng cho bảng gốc; thao tác trên kết quả trung gian. Với khung cao điểm: 312,5 / 750.000 ≈ 0,04%. |
| Đề xuất index/partition | Không đề xuất (không truy cập bảng gốc). Chi phí chính là CPU để nhân số dòng theo số khung; Opt tránh chi phí này cho ngày đã đóng bằng bảng dẫn xuất. |

KB05-Q04 – Gom theo chi nhánh, ngày, giờ

Bảng 9. Mẫu phân tích KB05-Q04

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | (kết quả Q03) / Đ / 12 / 96 / 2.880 |
| SQL tóm tắt | `SELECT MaCN, ngày, giờ, SUM(giây) FROM (kết quả Q03) GROUP BY MaCN, ngày, giờ`, rồi chia cho `SucChuaToiDa * 3600` (từ Q01) |
| Điều kiện lọc | Không có điều kiện lọc mới; `GROUP BY MaCN, ngày, giờ` |
| Thuộc tính kết | MaCN của kết quả Q03 với CHINHANH.MaCN (lấy SucChuaToiDa) |
| Sắp xếp | `ORDER BY MaCN, ngày, giờ` (**GIẢ ĐỊNH**, để báo cáo đọc theo thứ tự) |
| Gom nhóm | MaCN, ngày, giờ |
| Hàm xây dựng | `SUM(giây)`; tỷ lệ = Σ giây / (SucChuaToiDa × 3.600) × 100 |
| Cập nhật | – |
| Cột truy cập | MaCN, ngày (từ ThoiGianVao/khung), giờ, SucChuaToiDa (từ Q01) |
| Số dòng ước tính | Kết quả Base: 17 dòng (một chi nhánh một ngày); 510 dòng (một chi nhánh một tháng); 6.120 dòng (toàn hệ thống một tháng) với 17 khung/ngày (giờ mở 06:00–23:00 của `CHINHANH.csv`). Bảng dẫn xuất lưu đủ 24 giờ: 24 / 720 / 8.640 dòng |
| Độ chọn lọc | Không áp dụng cho phép gom. So với TH_LAPDAY_GIO (N = 8.640): 720 / 8.640 = 8,33%; 8.640 / 8.640 = 100% |
| Đề xuất index/partition | Không đề xuất trên kết quả trung gian. Số dòng đầu ra nhỏ (tối đa 8.640 dòng/tháng khi lưu đủ 24 giờ) đủ làm kích thước bảng dẫn xuất ở Phase 3. |

KB05-Q05 – Đếm lượt thiếu giờ ra

Bảng 10. Mẫu phân tích KB05-Q05

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHECKIN / Đ / 12 / 96 / 2.880 |
| SQL tóm tắt | `SELECT MaCN, ngày, giờ của ThoiGianVao, COUNT(*) FROM CHECKIN WHERE ThoiGianRa IS NULL AND ThoiGianVao >= @Tu AND ThoiGianVao < @Den [AND MaCN = @MaCN] GROUP BY MaCN, ngày, giờ` |
| Điều kiện lọc | `ThoiGianRa IS NULL AND ThoiGianVao >= @Tu AND ThoiGianVao < @Den` (cận dưới do báo cáo theo khung của giờ vào, **GIẢ ĐỊNH**); theo `MaCN` khi có |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | MaCN, ngày và giờ của ThoiGianVao |
| Hàm xây dựng | `COUNT(*)` |
| Cập nhật | – |
| Cột truy cập | MaCN, ThoiGianVao, ThoiGianRa, TrangThaiLuot |
| Số dòng ước tính | Dữ liệu nạp có 762 lượt thiếu giờ ra trên 750.000 (0,10%): 10 lượt Đang mở và 752 lượt Đã đóng có xử lý thủ công (`CK_CHECKIN_ThieuGioRa`). Một chi nhánh một tháng ≈ 64 (53 đến 77); toàn hệ thống một tháng 762; một chi nhánh một ngày ≈ 2 |
| Độ chọn lọc | ≈ 0,0085% (một chi nhánh một tháng); 0,10% (toàn hệ thống một tháng) |
| Đề xuất index/partition | Dùng chung `IX_CHECKIN_MaCN_ThoiGianVao` có INCLUDE ThoiGianRa, nên Q05 không cần quay lại bảng. Chỉ mục có lọc `WHERE ThoiGianRa IS NULL` là phương án so sánh ở P3.18 vì tập thiếu giờ ra rất nhỏ (≈ 0,1%); chưa đề xuất làm giải pháp chính để không thêm chi phí ghi cho Q07 và Q08. |

KB05-Q06 – Báo cáo toàn hệ thống

Bảng 11. Mẫu phân tích KB05-Q06

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHECKIN, CHINHANH / Đ / 1 / 2 / 60 (**GIẢ ĐỊNH**, nằm trong 96 lượt/ngày) |
| SQL tóm tắt | Như Q02 đến Q04 nhưng không lọc `MaCN`, thêm một dòng cấp công ty: Σ giây / (Σ SucChuaToiDa × 3.600) × 100 |
| Điều kiện lọc | `@MaCN IS NULL`; chỉ giới hạn theo kỳ `ThoiGianVao < @Den AND ThoiGianRa > @Tu` |
| Thuộc tính kết | MaCN của CHECKIN với CHINHANH.MaCN (sức chứa 12 chi nhánh) |
| Sắp xếp | – |
| Gom nhóm | ngày, giờ (bỏ MaCN) cho dòng cấp công ty |
| Hàm xây dựng | `SUM(giây)`, `SUM(SucChuaToiDa)` |
| Cập nhật | – |
| Cột truy cập | ThoiGianVao, ThoiGianRa, MaCN; SucChuaToiDa của 12 chi nhánh |
| Số dòng ước tính | CHECKIN: 25.000 / 750.000 (một ngày); 750.000 / 750.000 (một tháng). CHINHANH: 12 / 12. |
| Độ chọn lọc | 3,33% (một ngày); 100% (một tháng); CHINHANH 100% |
| Đề xuất index/partition | Không có điều kiện `MaCN` nên khóa dẫn đầu `MaCN` của `IX_CHECKIN_MaCN_ThoiGianVao` không hỗ trợ tìm kiếm theo khoảng. Phân hoạch theo tuần vẫn có tác dụng khi kỳ ngắn. Phương án so sánh ở P3.18: đảo thứ tự cột thành (ThoiGianVao, MaCN). |

KB05-Q07 – Ghi nền: check-in

Bảng 12. Mẫu phân tích KB05-Q07

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHECKIN / G / 3.750 / 25.000 / 750.000 (không cộng thêm; thuộc KB01) |
| SQL tóm tắt | `INSERT INTO CHECKIN (...) VALUES (...)` |
| Điều kiện lọc | INSERT; không áp dụng điều kiện lọc |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | INSERT một dòng (toàn bộ cột) |
| Cột truy cập | Toàn bộ cột của CHECKIN |
| Số dòng ước tính | 1 dòng ghi; N = 750.000 |
| Độ chọn lọc | Không áp dụng cho INSERT |
| Đề xuất index/partition | Mỗi chỉ mục thêm vào CHECKIN làm tăng chi phí của đúng truy vấn này, 25.000 lượt/ngày. Phân hoạch theo tuần đưa dòng mới vào phân hoạch của tuần hiện tại. Chỉ giữ một chỉ mục bổ sung cho KB05 và đo lại KB01 dưới 50 ms. |

KB05-Q08 – Ghi nền: ghi giờ ra

Bảng 13. Mẫu phân tích KB05-Q08

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | CHECKIN / Đ-G / 3.750 / 25.000 / 750.000 (không cộng thêm; thuộc KB01) |
| SQL tóm tắt | `UPDATE CHECKIN SET ThoiGianRa = @ra, TrangThaiLuot = @tt WHERE MaCheckIn = @id AND MaCN = @MaCN` |
| Điều kiện lọc | `MaCheckIn = @id AND MaCN = @MaCN` (khóa chính ghép; UPDATE ThoiGianRa, TrangThaiLuot) |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | ThoiGianRa, TrangThaiLuot |
| Cột truy cập | MaCheckIn, MaCN, ThoiGianRa, TrangThaiLuot |
| Số dòng ước tính | 1 / 750.000 |
| Độ chọn lọc | ≈ 0,0001% |
| Đề xuất index/partition | PK `PK_CHECKIN (MaCheckIn, MaCN)` tìm đúng một dòng khi có cả hai cột. `IX_CHECKIN_MaCN_ThoiGianVao` chứa ThoiGianRa và TrangThaiLuot trong INCLUDE nên mỗi UPDATE phải sửa thêm một dòng chỉ mục (25.000 lần/ngày): đây là chi phí chính của giải pháp. Cần phối hợp với Trung: PK (MaCheckIn, MaCN) không chứa ThoiGianVao nên nếu CHECKIN phân hoạch theo ThoiGianVao thì PK là không aligned. |

KB05-Q09 – Làm mới bảng dẫn xuất ngày đã đóng

Bảng 14. Mẫu phân tích KB05-Q09

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | TH_LAPDAY_GIO, CHECKIN, CHINHANH / Đ-G / 1 / 1 / 30 (**GIẢ ĐỊNH**) |
| SQL tóm tắt | `DELETE FROM TH_LAPDAY_GIO WHERE Ngay >= @TuNgay AND Ngay < @DenNgay`, rồi `INSERT INTO TH_LAPDAY_GIO SELECT ...` từ kết quả Q02 đến Q04 (đủ 24 giờ) |
| Điều kiện lọc | Đọc: lượt có mặt giao ngày cần tính, như Q02. Ghi: `DELETE ... WHERE Ngay >= @TuNgay AND Ngay < @DenNgay` rồi INSERT kết quả Q04 |
| Thuộc tính kết | MaCN của CHECKIN với CHINHANH.MaCN |
| Sắp xếp | – |
| Gom nhóm | MaCN, Ngay, Gio |
| Hàm xây dựng | `SUM(giây)`, `COUNT(*)` (lượt thiếu giờ ra) |
| Cập nhật | DELETE rồi INSERT toàn bộ cột của TH_LAPDAY_GIO (không UPDATE) |
| Cột truy cập | CHECKIN: MaCN, ThoiGianVao, ThoiGianRa, TrangThaiLuot. TH_LAPDAY_GIO: MaCN, Ngay, Gio, TongGiayCoMat, SoLuotThieuGioRa, MocCapNhat |
| Số dòng ước tính | Đọc CHECKIN 25.000 / 750.000 (toàn hệ thống một ngày). Ghi TH_LAPDAY_GIO: xóa 288 dòng và chèn 288 dòng (12 chi nhánh × 24 giờ), 288 / 8.640 |
| Độ chọn lọc | 3,33% (CHECKIN); 3,33% (TH_LAPDAY_GIO) |
| Đề xuất index/partition | Dùng chỉ mục và phân hoạch của Q02. PK ghép `(MaCN, Ngay, Gio)` của bảng dẫn xuất giúp xóa theo khoảng ngày; thứ tự khóa dẫn đầu `MaCN` nên cần xét khóa `(Ngay, MaCN, Gio)` nếu xóa theo ngày là chính (so sánh ở P3.18). |

KB05-Q10 – Đọc báo cáo từ bảng dẫn xuất

Bảng 15. Mẫu phân tích KB05-Q10

| Mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | TH_LAPDAY_GIO, CHECKIN, CHINHANH / Đ / 12 / 96 / 2.880 |
| SQL tóm tắt | `SELECT ... FROM TH_LAPDAY_GIO WHERE Ngay >= @TuNgay AND Ngay < @DenNgay [AND MaCN = @MaCN]` `UNION ALL` phần ngày hiện tại tính như Q02 đến Q05 |
| Điều kiện lọc | TH_LAPDAY_GIO: `Ngay >= @TuNgay AND Ngay < @DenNgay [AND MaCN = @MaCN]`, chỉ các ngày đã đóng. CHECKIN: phần ngày hiện tại, tính trực tiếp như Q02 đến Q05 |
| Thuộc tính kết | TH_LAPDAY_GIO.MaCN với CHINHANH.MaCN (lấy sức chứa) |
| Sắp xếp | `ORDER BY MaCN, Ngay, Gio` (**GIẢ ĐỊNH**) |
| Gom nhóm | MaCN, Ngay, Gio (ở phần ngày hiện tại) |
| Hàm xây dựng | `SUM(TongGiayCoMat)`, `SUM(SoLuotThieuGioRa)` |
| Cập nhật | – |
| Cột truy cập | MaCN, Ngay, Gio, TongGiayCoMat, SoLuotThieuGioRa; SucChuaToiDa từ CHINHANH |
| Số dòng ước tính | TH_LAPDAY_GIO: 24 (một chi nhánh một ngày); 720 (một chi nhánh một tháng); 8.640 (toàn hệ thống một tháng), N = 8.640. CHECKIN phần ngày hiện tại: ≈ 2.083 (một chi nhánh) hoặc 25.000 (toàn hệ thống), N = 750.000 |
| Độ chọn lọc | TH_LAPDAY_GIO: 0,28% (24/8.640); 8,33% (720/8.640); 100% (8.640/8.640). CHECKIN phần ngày hiện tại: 0,28% hoặc 3,33% |
| Đề xuất index/partition | Số dòng đọc từ bảng dẫn xuất tối đa 8.640 thay cho tối đa 750.000 dòng CHECKIN; lưới giờ mở cửa lọc 24 giờ xuống 17 khung khi đọc. PK ghép đã đủ; không thêm chỉ mục, không phân hoạch bảng 8.640 dòng. |

Hình 2 là đồ thị đường truy xuất dữ liệu (transaction usage map, Chap07 slide 25–26) của KB05 ở cả hai cấu hình.

[Chèn Hình 2 — Đồ thị đường truy xuất dữ liệu của KB05: Base (CHINHANH, CHECKIN) và Opt (TH_LAPDAY_GIO, CHECKIN ngày hiện tại, CHINHANH); phải ghi KL từng bảng (Bảng 5.1) và (min, tb, max) từng cạnh PK–FK (Bảng 5.2) — Hoàng vẽ]

Bảng 16 là bảng truy xuất (Chap07 slide 27) của KB05. Ca đại diện cho mỗi truy vấn là một chi nhánh, kỳ một ngày (**GIẢ ĐỊNH**, vì báo cáo gọi 8 lượt/chi nhánh/ngày); ca nặng nhất (toàn hệ thống một tháng) được ghi ở Bảng 7 và Bảng 11. Cột trung bình/giờ = số dòng mỗi truy vấn × số lượt/ngày ÷ 17 giờ hoạt động (06:00–23:00 theo `CHINHANH.csv`, như KB06), làm tròn lên. Cột cao điểm/giờ nhân với 12 lượt/giờ (một lượt mỗi chi nhánh) cho Q01, Q02, Q05, Q10; Q07 và Q08 lấy 3.750 lượt/giờ; Q09 một lần ngoài giờ cao điểm. Dòng Tổng cộng cộng các dòng đã làm tròn; dòng Đ-G tách phần đọc và phần ghi.

Bảng 16. Bảng truy xuất (số dòng truy xuất)

| STT | Quan hệ | Truy vấn | Loại | Trên truy vấn | Trung bình/giờ | Cao điểm/giờ |
|---|---|---|---|---|---|---|
| 1 | CHINHANH | Q01 | Đ | 1 dòng | 6 dòng | 12 dòng |
| 2 | CHECKIN | Q02 | Đ | ≈ 2.083 dòng | 11.765 dòng | 25.000 dòng |
| 3 | CHECKIN | Q05 | Đ | ≈ 2 dòng (762 / 750.000 lượt thiếu giờ ra) | 12 dòng | 24 dòng |
| 4 | TH_LAPDAY_GIO | Q10 | Đ | 24 dòng | 136 dòng | 288 dòng |
| 5 | CHECKIN (ngày hiện tại) | Q10 | Đ | ≈ 2.083 dòng | 11.765 dòng | 25.000 dòng |
| 6 | CHECKIN | Q07 | G | 1 dòng | 1.471 dòng | 3.750 dòng |
| 7 | CHECKIN | Q08 | Đ-G | 1 dòng đọc, 1 dòng ghi | 1.471 đọc, 1.471 ghi | 3.750 đọc, 3.750 ghi |
| 8 | CHECKIN, TH_LAPDAY_GIO | Q09 | Đ-G | đọc 25.000 dòng; xóa 288 và chèn 288 dòng | đọc 1.471; ghi 34 | 1 lần (ngoài giờ cao điểm) |
| **Tổng cộng truy xuất** | Base, đọc (dòng 1, 2, 3, 7) | – | Đ | – | 13.254 dòng | 28.786 dòng |
| **Tổng cộng truy xuất** | Base, ghi (dòng 6, 7) | – | G | – | 2.942 dòng | 7.500 dòng |
| **Tổng cộng truy xuất** | Opt, đọc (dòng 1, 4, 5, 7, 8) | – | Đ | – | 14.849 dòng | 29.050 dòng |
| **Tổng cộng truy xuất** | Opt, ghi (dòng 6, 7, 8) | – | G | – | 2.976 dòng | 7.500 dòng |

Nhận xét Bảng 16. Ca đại diện là kỳ một ngày nên Opt không giảm số dòng đọc (cùng ≈ 2.083 dòng CHECKIN mỗi lượt); lợi ích của Opt nằm ở kỳ một tháng, nơi Base đọc 62.500 dòng CHECKIN của một chi nhánh còn Opt đọc 720 dòng TH_LAPDAY_GIO cộng ≈ 2.083 dòng của ngày hiện tại (xem Bảng 4). Tải ghi nền (Q07, Q08) là 7.500 dòng ghi mỗi giờ cao điểm, thuộc KB01.

## 2. Thiết kế chỉ mục và phân hoạch ngang theo khoảng khóa

Bảng 17 áp dụng các quy tắc chọn chỉ mục: chỉ lập chỉ mục cho bảng lớn; cột có trên 100 giá trị phân biệt thì nên lập, dưới 30 giá trị thì thường không đáng; ưu tiên khóa ngắn và đơn giản; xử lý NULL trước khi lập chỉ mục; thận trọng với bảng ghi thường xuyên vì INSERT, UPDATE, DELETE làm phức tạp B-tree; phân biệt clustered và nonclustered.

Bảng 17. Đề xuất chỉ mục và phân hoạch

| Đối tượng / truy vấn | Đề xuất | Lý do và chi phí |
|---|---|---|
| CHECKIN, Q02, Q05, Q09, Q10 | Phân hoạch theo tuần theo `ThoiGianVao` bằng `pf_CHECKIN_Tuan` / `ps_CHECKIN_Tuan` do Trung tạo ở P3.01; KB05 dùng lại, không tạo phân hoạch riêng. Truy vấn thêm cận dưới `ThoiGianVao >= DATEADD(HOUR, -24, @Tu)` để loại bỏ phân hoạch. | CHECKIN là bảng lớn nhất (750.000 dòng) và đã được Trung chọn phân hoạch theo tuần cho KB01. Cận dưới 24 giờ là biên an toàn: trên dữ liệu nạp, `MAX(DATEDIFF(MINUTE, ThoiGianVao, ThoiGianRa))` là 100 phút nên không lượt nào bị bỏ sót; nếu sau này có lượt dài hơn 24 giờ thì phải nới cận. |
| CHECKIN, Q02, Q05, Q06 | Nonclustered `IX_CHECKIN_MaCN_ThoiGianVao` trên (MaCN, ThoiGianVao) INCLUDE (ThoiGianRa, TrangThaiLuot), aligned trên `ps_CHECKIN_Tuan`. Phải hỏi Trung xem KB01 đã có chỉ mục nào trên CHECKIN để tránh trùng. | Phủ cả Q02 lẫn Q05 nên không quay lại bảng. MaCN chỉ có 12 giá trị phân biệt (dưới 30) nên đứng riêng thì không đáng lập; ở đây MaCN đứng cùng ThoiGianVao có hàng nghìn giá trị, và dùng để lọc đẳng thức trước rồi lọc khoảng. Khóa gồm VARCHAR(20) và DATETIME2(0) tương đối ngắn; INCLUDE có TrangThaiLuot NVARCHAR(20) khá dài. Chi phí: mỗi INSERT (Q07) và mỗi UPDATE ThoiGianRa, TrangThaiLuot (Q08) phải cập nhật thêm chỉ mục này, 25.000 + 25.000 lượt/ngày. Q06 (toàn hệ thống) không tận dụng được khóa dẫn đầu MaCN. |
| CHECKIN, phương án thay thế (P3.18) | So sánh thứ tự cột (ThoiGianVao, MaCN) và việc bỏ TrangThaiLuot khỏi INCLUDE (dùng `ThoiGianRa IS NULL`) | Thứ tự (ThoiGianVao, MaCN) phù hợp hơn cho Q06 và vẫn dùng được cho một chi nhánh nhờ loại bỏ phân hoạch. Bỏ cột nvarchar giảm kích thước chỉ mục và chi phí Q08. Chọn phương án cuối sau khi đo. |
| TH_LAPDAY_GIO (bảng dẫn xuất lưu trữ), Q09, Q10 | Tạo bảng `TH_LAPDAY_GIO (MaCN, Ngay, Gio, TongGiayCoMat, SoLuotThieuGioRa, MocCapNhat)` với `PK_TH_LAPDAY_GIO (MaCN, Ngay, Gio)` và khóa ngoại tới CHINHANH; làm mới bằng `usp_KB05_CapNhatTongHop`; không thêm chỉ mục, không phân hoạch. | Bảng mới của Phase 3 (ngoài 18 quan hệ GĐ1), là dữ liệu dẫn xuất được lưu (Chap07 slide 17). 8.640 dòng/tháng (đủ 24 giờ mỗi chi nhánh mỗi ngày), nhỏ nên PK clustered là đủ. Chi phí: lưu thêm 8.640 dòng/tháng và đợt làm mới hằng ngày; đổi lại báo cáo đọc tối đa 8.640 dòng thay cho tối đa 750.000. |
| Indexed view | Không dùng làm giải pháp chính. Chỉ dựng `vw_KB05_LuotVaoTheoGio` (đếm lượt vào theo MaCN, ngày, giờ) làm phương án so sánh chi phí ở P3.18. | Tỷ lệ lấp đầy cần tách mỗi lượt theo khung bằng CTE/APPLY và hàm MIN/MAX trên hai cột, với khoảng không cố định, nên không thỏa các điều kiện của indexed view (SCHEMABINDING, COUNT_BIG, không dùng outer join, không dùng tập con truy vấn). View đếm lượt vào là một chỉ tiêu khác, không thay được tỷ lệ theo GT01. |
| CHINHANH | Không thêm chỉ mục | 12 dòng; PK là đủ. |
| Phân hoạch riêng cho KB05 | Không đề xuất | Dùng lại phân hoạch theo tuần của KB01; thêm phân hoạch thứ hai trên cùng bảng không khả thi và không cần. |

SQL Server chỉ dùng chỉ mục B-tree cho bảng trên đĩa; KB05 không dùng hash index. Bảng dẫn xuất TH_LAPDAY_GIO dùng clustered index trên PK (Chap07 slide 28–30). Phân hoạch trong tài liệu này là phân hoạch ngang theo khoảng khóa (horizontal / key range partitioning, slide 45): chia dòng của CHECKIN theo tuần của `ThoiGianVao`; không dùng phân hoạch dọc. Chỉ mục có lọc, INCLUDE và aligned là mở rộng của SQL Server, ngoài slide.

Bảng 17.1 đối chiếu từng chỉ mục đề xuất với tám hướng dẫn chọn chỉ mục (Chap07 slide 32): G1 bảng lớn; G2 chỉ mục PK; G3 cột tìm kiếm, sắp xếp, gom nhóm; G4 trên 100 giá trị phân biệt (không với dưới 30); G5 giới hạn số chỉ mục; G6 nén khi giá trị dài; G7 NULL không được tham chiếu từ chỉ mục; G8 nhiều chỉ mục cho CSDL ít đổi, hạn chế cho CSDL nhiều biến động.

Bảng 17.1. Đối chiếu tám hướng dẫn chọn chỉ mục (KB05)

| Chỉ mục | G1 | G2 | G3 | G4 | G5 | G6 | G7 | G8 | Ghi chú |
|---|---|---|---|---|---|---|---|---|---|
| `IX_CHECKIN_MaCN_ThoiGianVao` | Đạt (750.000) | n/a | Đạt | Ngoại lệ | Chờ xác nhận | Lưu ý | Khác slide | Hạn chế | G3: `WHERE MaCN` và khoảng `ThoiGianVao`. G4: MaCN chỉ 12 giá trị (dưới 30) nhưng đứng cùng ThoiGianVao nên khóa ghép có hàng nghìn giá trị. G5: chưa đếm số chỉ mục CHECKIN của KB01 và KB09, hỏi Trung. G6: INCLUDE `TrangThaiLuot` NVARCHAR(20) khá dài; xét bỏ khỏi INCLUDE (dùng `ThoiGianRa IS NULL`, phương án ở P3.18) hoặc nén PAGE. G7: slide nói NULL không được tham chiếu, nhưng chỉ mục B-tree của SQL Server vẫn lưu NULL nên Q05 (`ThoiGianRa IS NULL`) dùng được. G8: CHECKIN rất biến động (25.000 INSERT + 25.000 UPDATE/ngày) nên chỉ giữ một chỉ mục bổ sung; tiêu chí giữ hoặc bỏ: KB01 phải dưới 50 ms sau khi thêm. |
| `PK_TH_LAPDAY_GIO` (MaCN, Ngay, Gio), clustered | n/a (8.640 dòng, PK bắt buộc) | Đạt | Đạt | Đạt | Đạt | n/a | Đạt | Đạt | Khóa không NULL; ghi một lần mỗi ngày (Q09). Thứ tự khóa (Ngay, MaCN, Gio) là phương án so sánh ở P3.18. |

PK và UNIQUE được giữ ở cả Base và Opt. Không tạo chỉ mục trùng với KB01 và KB09; `ThoiGianRa` NULL không bị loại khỏi chỉ mục và được Q05 dùng; chỉ triển khai chỉ mục tùy chọn sau khi đo baseline.

## 3. Cơ chế khóa và giao dịch

Bảng 18 nêu cơ chế khóa cho báo cáo (đọc), đợt làm mới (ghi bảng dẫn xuất) và tải ghi nền của KB01.

Bảng 18. Cơ chế khóa và giao dịch

| Mức cô lập | Ghi đồng thời | Tính nguyên tử | Chống xử lý lặp và lỗi | Thứ tự truy cập | Ảnh hưởng từ KB08 |
|---|---|---|---|---|---|
| Báo cáo (Base và Opt): SNAPSHOT để có ảnh nhất quán và không chặn check-in; nếu không đặt SNAPSHOT thì READ COMMITTED mặc định (khóa S ngắn trên dòng). | Báo cáo kéo dài không chặn Q07 và Q08 giờ cao điểm nhờ đọc phiên bản dòng; KB01 phải dưới 50 ms. | Báo cáo chỉ đọc nên không cần giao dịch ghi. Đợt làm mới (Q09): một giao dịch DELETE rồi INSERT theo khoảng ngày. | `sp_getapplock` với tài nguyên riêng của KB05 ở chế độ Exclusive, phạm vi giao dịch, để hai đợt làm mới không chồng nhau; làm mới được tính lại theo ngày nên chạy lại cho cùng kết quả (không cộng dồn). | CHINHANH, rồi CHECKIN (đọc), rồi TH_LAPDAY_GIO (ghi). KB01 chỉ ghi CHECKIN nên không có vòng chờ. | KB08 bật `ALLOW_SNAPSHOT_ISOLATION` cho cả cơ sở dữ liệu: các lệnh sửa CHECKIN phải lưu thêm phiên bản dòng vào kho phiên bản. Nên đo KB05 sau khi tùy chọn này bật, cùng điều kiện với KB03, KB04 và KB06. |

## 4. Dữ liệu dẫn xuất (thuộc tính dẫn xuất, derived attribute)

Bảng 19 trả lời bốn câu hỏi của Chap07 slide 18 cho mỗi thuộc tính dẫn xuất: là thuộc tính nào, công thức, lưu hay không, và vì sao; cột cuối nêu cơ chế giữ giá trị còn mới. Theo slide 17, lưu thuộc tính dẫn xuất tiết kiệm CPU và thời gian truy cập nhưng phải bảo đảm giá trị còn mới. TH_LAPDAY_GIO là dữ liệu dẫn xuất được lưu (không phải phi chuẩn hóa) và là ngoại lệ có chủ ý so với quyết định "không lưu" của GĐ1. Ba tiêu chí gộp quan hệ của slide 41 (quan hệ 1–1; quan hệ N–N có thuộc tính không khóa; dữ liệu tham chiếu phía "một" không tham gia quan hệ khác) đã được xét: CHINHANH–CHECKIN là 1–N và CHINHANH còn tham gia nhiều quan hệ khác, nên không gộp quan hệ nào.

Bảng 19. Dữ liệu dẫn xuất

| Thuộc tính | Công thức / nguồn | Lưu? | Lý do | Cơ chế giữ giá trị còn mới |
|---|---|---|---|---|
| Tỷ lệ lấp đầy bình quân theo (chi nhánh, ngày, giờ) | Tổng thời gian có mặt hợp lệ giao khung / (SucChuaToiDa × 3.600) × 100; tính từ CHINHANH và CHECKIN (công thức 5.6.1 GĐ1) | Không lưu tỷ lệ; **lưu** tổng giây ở TH_LAPDAY_GIO | GĐ1 xác định tỷ lệ là dữ liệu dẫn xuất "không lưu". Báo cáo được gọi 96 lần/ngày trên bảng 750.000 dòng, trong khi ngày đã đóng gần như không đổi (chỉ đổi khi sửa giờ ra thủ công theo LG26), và đề bài yêu cầu báo cáo dưới một phút. Lưu tổng giây (đại lượng cộng được) thay cho tỷ lệ để cộng lên ngày, tháng, toàn hệ thống, và để tỷ lệ luôn được tính lại từ sức chứa hiện hành. | Không lưu tỷ lệ nên luôn mới; tính khi đọc từ `TongGiayCoMat` và `SucChuaToiDa` hiện hành |
| Tổng giây có mặt hợp lệ giao một khung (`TongGiayCoMat`) | Σ `DATEDIFF(SECOND, MAX(vào, đầu khung), MIN(ra, cuối khung))` các lượt có giờ ra | Có, trong TH_LAPDAY_GIO (chỉ Opt) | Là thành phần cộng được, đọc nhiều và ít đổi. Dòng của ngày đã đóng được làm mới khi dữ liệu nguồn đổi. | Làm mới (Q09) mỗi ngày một lần sau giờ đóng cửa; gọi lại `usp_KB05_CapNhatTongHop` cho ngày bị sửa giờ ra (LG26); không dùng trigger (Bảng 20); phần ngày hiện tại tính trực tiếp ở Q10 |
| Số lượt thiếu giờ ra theo khung (`SoLuotThieuGioRa`) | Đếm lượt có `ThoiGianRa IS NULL` theo khung của giờ vào | Có, trong TH_LAPDAY_GIO (chỉ Opt) | GT01, GT04 yêu cầu báo riêng phần thiếu dữ liệu; lưu cùng dòng tổng hợp để báo cáo trả được cả hai đại lượng. | Như `TongGiayCoMat` (cùng dòng, cùng đợt làm mới) |
| Thời gian giao của một lượt với một khung | `DATEDIFF(SECOND, MAX(vào, đầu khung), MIN(ra, cuối khung))` | Không | Nhân số dòng theo số khung mà lượt đi qua; chỉ là phép tính trung gian. | Không lưu nên không cần giữ mới |
| Tỷ lệ cấp công ty | Σ TongGiayCoMat các chi nhánh / (Σ SucChuaToiDa × 3.600) × 100 (**GIẢ ĐỊNH**, bình quân có trọng số sức chứa, GĐ1 không nêu riêng) | Không | Tính từ tổng giây đã lưu và sức chứa khi đọc. | Không lưu; tính khi đọc |

## 5. Ràng buộc nghiệp vụ còn lại (remaining business rules)

Bảng 20 liệt kê các ràng buộc chưa được biểu diễn bằng khóa, CHECK hay UNIQUE ở bước thiết kế bảng.

Bảng 20. Ràng buộc nghiệp vụ còn lại

| Ràng buộc | Phương thức đề xuất | Lý do |
|---|---|---|
| Lượt thiếu giờ ra không được tự đặt giờ ra bằng giờ đóng cửa hay mốc xử lý; báo riêng (LG25, LG26, GT04) | Xử lý trong thủ tục báo cáo (Q05), không dùng trigger | Đây là quy tắc trình bày kết quả, không phải ràng buộc toàn vẹn trên dữ liệu ghi. |
| Bảng dẫn xuất của ngày đã đóng phải khớp dữ liệu CHECKIN sau khi sửa giờ ra thủ công (LG26) | Thủ tục `usp_KB05_CapNhatTongHop` gọi lại cho ngày bị sửa; không dùng trigger trên CHECKIN | Sửa thủ công hiếm, còn trigger trên CHECKIN sẽ cộng chi phí vào 25.000 lượt ghi/ngày của KB01 và đặt KB01 dưới nguy cơ vượt 50 ms. |
| Chỉ làm mới ngày đã đóng | Thủ tục kiểm `@DenNgay` không vượt ngày hiện tại; ngày hiện tại do Q10 tính trực tiếp | Ngày đang chạy còn nhận check-in nên bảng dẫn xuất sẽ sai nếu lưu sớm. |
| Sức chứa dương, giờ mở trước giờ đóng cửa, giờ ra không trước giờ vào | Đã có CHECK trong DDL (`CK_CHINHANH_SucChua`, `CK_CHINHANH_GioMoDong` trong `01_ddl_danhmuc.sql`; `CK_CHECKIN_GioRa`, `CK_CHECKIN_VongDoi` trong `06_ddl_lichhen_checkin.sql`) | Cần để phép chia và phép giao khung luôn hợp lệ. |
| Mỗi hội viên tối đa một lượt Đang mở (GT04) | Chưa có trong DDL hiện tại (`06_ddl_lichhen_checkin.sql` chỉ có `CK_CHECKIN_VongDoi`: Đang mở thì chưa có giờ ra); KB01 và KB09 (Trung) xử lý | KB05 không phụ thuộc: lượt Đang mở chỉ được đếm riêng ở Q05 (dữ liệu nạp có 10 lượt Đang mở). |
| Hai đợt làm mới không chạy chồng nhau | `sp_getapplock` trong thủ tục | Tránh hai giao dịch DELETE rồi INSERT trùng khoảng ngày. |

## 6. Phương án kiểm chứng

Bảng 21 nêu các trường hợp kiểm chứng và cách đo.

Bảng 21. Phương án kiểm chứng

| Trường hợp kiểm chứng | Thiết lập – cách đo | Kết quả mong đợi |
|---|---|---|
| Baseline một chi nhánh một tháng | `usp_KB05_Base` với `@TuNgay = '2026-11-01'`, `@DenNgay = '2026-12-01'`, `@MaCN = 'CN01'` (mã chi nhánh trong `CHINHANH.csv`); bộ nhớ đệm lạnh và ấm | Ghi lại thời gian, logical reads CHECKIN; quét toàn bảng hoặc theo chỉ mục khóa chính |
| Baseline toàn hệ thống một tháng (ca nặng nhất) | Cùng tham số, `@MaCN` NULL | Thời gian dài nhất; dùng làm mốc so với "hơn một phút" |
| Opt một chi nhánh một tháng và toàn hệ thống một tháng | `usp_KB05_Opt` sau khi có phân hoạch, chỉ mục và bảng dẫn xuất; cùng điều kiện cache | Logical reads CHECKIN giảm mạnh; plan chỉ chạm phân hoạch cần thiết và đọc TH_LAPDAY_GIO |
| Tính đúng ví dụ tính tay | Dữ liệu ở Bảng 5 (sức chứa 10); gọi Base và Opt | Khung 17–18h là 11,67% (`SoLuotThieuGioRa` = 1), 16–17h là 5,00%, 18–19h là 10,00%, 19–20h là 1,67% |
| Opt bằng Base | `EXCEPT` hai chiều giữa kết quả Opt và Base cho tháng 11 toàn hệ thống và một chi nhánh | 0 dòng khác biệt |
| Loại bỏ phân hoạch | Xem plan, số phân hoạch thực sự đọc (Actual Partition Count) khi kỳ một ngày | Chỉ 1 đến 2 phân hoạch |
| KB01 không chậm đi sau khi thêm chỉ mục (P3.19) | Chạy lại KB01 (10 lần trong 10 giây) và KB09 trước/sau; nhờ Trung chạy | KB01 vẫn dưới 50 ms; KB09 không đổi hành vi |
| Báo cáo song song với check-in | Một phiên báo cáo kỳ một tháng cùng 10 phiên ghi check-in | Không có chờ khóa kéo dài trên CHECKIN; báo cáo không đọc dòng dở dang |
| Đợt làm mới chạy lại | Gọi `usp_KB05_CapNhatTongHop` hai lần cho cùng một ngày | Số dòng của ngày đó không đổi (288 dòng với 12 chi nhánh × 24 giờ) |

Mỗi cấu hình đo theo Quy định đo chung (2 lần; chờ nhóm chốt 2 hay ≥ 3 lần), cache lạnh và ấm, SQL Server 2025 + SSMS 22; thu Actual Execution Plan, STATISTICS IO/TIME, lưu `.sqlplan`, `.rpt`, `.png` theo quy ước nhóm.

## Phụ lục. Cách tính

Phụ lục này giúp Sơn và Trung kiểm lại số liệu; Bảng 22 liệt kê từng số và cách tính.

Bảng 22. Cách tính các số liệu của KB05

| Số liệu | Cách tính |
|---|---|
| CHECKIN N = 750.000 | 25.000 lượt/ngày × 30 ngày (GĐ1, quy mô P0.06; khớp `CHECKIN.csv`: mỗi ngày đúng 25.000 lượt) |
| Một chi nhánh một ngày ≈ 2.083 | 25.000 / 12 = 2.083,3; s = 2.083,3 / 750.000 = 0,28% |
| Một chi nhánh một tháng 62.500 | 750.000 / 12 = 62.500; s = 62.500 / 750.000 = 8,33% |
| Toàn hệ thống một ngày 25.000 | s = 25.000 / 750.000 = 3,33% |
| Toàn hệ thống một tháng 750.000 | s = 100% |
| Giờ cao điểm: 3.750 lượt/giờ | 11.250 lượt trong 17–20h / 3 giờ |
| Khung cao điểm một chi nhánh ≈ 312,5 | 11.250 / 3 / 12; s = 312,5 / 750.000 = 0,04% |
| 96 lượt báo cáo/ngày; 2.880/tháng | 8 lượt/chi nhánh/ngày × 12; 96 × 30 |
| Giờ cao điểm báo cáo 12 | 1 lượt/chi nhánh/giờ × 12 chi nhánh (**GIẢ ĐỊNH**) |
| Số khung mở cửa 17; bảng dẫn xuất 288 dòng/ngày; 8.640 dòng/tháng | Giờ mở 06:00–23:00 (`CHINHANH.csv`) là 17 khung và là kết quả Base (17 × 30 = 510 dòng một chi nhánh một tháng); bảng lưu đủ 24 giờ: 24 × 12 = 288; 288 × 30 = 8.640 |
| Một chi nhánh một tháng ở bảng dẫn xuất 720 | 24 × 30; s = 720 / 8.640 = 8,33% |
| Một chi nhánh một ngày ở bảng dẫn xuất 24 | s = 24 / 8.640 = 0,28% |
| Lượt thiếu giờ ra (đo trên `CHECKIN.csv`) | 762 / 750.000 = 0,10%; một chi nhánh một tháng 762 / 12 = 63,5 ≈ 64 (s = 0,0085%); một chi nhánh một ngày 762 / 360 = 2,1 ≈ 2 |
| Q08: một dòng | s = 1 / 750.000 ≈ 0,0001% |
| Ví dụ tính tay khung 17–18h | A: 17:00–17:30 = 30 phút; B: 17:15–17:45 = 30 phút; C: 17:50–18:00 = 10 phút; Σ = 70 phút = 4.200 giây; 4.200 / (10 × 3.600) × 100 = 11,67% |
| Ví dụ khung 16–17h | A: 16:30–17:00 = 30 phút = 1.800 giây; 1.800 / (10 × 3.600) × 100 = 5,00% |
| Ví dụ khung 18–19h và 19–20h | C: 18:00–19:00 = 60 phút = 3.600 giây, 3.600 / 36.000 × 100 = 10,00%; C: 19:00–19:10 = 10 phút = 600 giây, 600 / 36.000 × 100 = 1,67% |
| Bảng 4: đọc CHECKIN ở Base 192 | Q02 96 lượt/ngày + Q05 96 lượt/ngày; Q06 nằm trong 96 nên không cộng |
| Bảng 4: đọc ở Opt 97 | Q10 96 lượt/ngày + Q09 1 lượt/ngày |
| Bảng 16: trung bình/giờ | Số dòng mỗi truy vấn × lượt/ngày / 17 giờ, làm tròn lên; Q02: 2.083,3 × 96 / 17 = 11.764,7, ghi 11.765; Q07: 25.000 / 17 = 1.470,6, ghi 1.471 |
| Bảng 16: tổng cộng Base đọc | Trung bình/giờ: 6 + 11.765 + 12 + 1.471 = 13.254; cao điểm: 12 + 25.000 + 24 + 3.750 = 28.786 |
| Bảng 16: tổng cộng Opt đọc | Trung bình/giờ: 6 + 136 + 11.765 + 1.471 + 1.471 = 14.849; cao điểm: 12 + 288 + 25.000 + 3.750 = 29.050 |
