# Hướng dẫn sử dụng fixture P2.07

`fixture_index.csv` là chỉ mục gốc của ảnh V2, không nạp như bảng nghiệp vụ. Các ca cạnh tranh phải tạo yêu cầu trong phiên kiểm thử cô lập, không chèn dữ liệu lỗi vào ảnh nền. Khôi phục cùng ảnh dữ liệu trước mỗi lần chạy Base/Opt.

Trong repo hiện có CSV nghiệp vụ, tài liệu này và [script đối chiếu KB01/KB07](../../tests/03_P207_DoiChieu_KB01_KB07.sql). `fixture_index.csv`, `generate.py`, báo cáo Phase 1 và các file `KB01.docx`/`KB07.docx` được nhắc bên dưới là tài liệu nguồn chưa có trong repo. Các đề xuất sửa DOCX cần được cập nhật tại tài liệu nguồn; nội dung trong repo chưa đồng nghĩa với việc DOCX hay procedure đã được sửa. Hướng dẫn nạp dữ liệu nằm ở [README.md](README.md).

| KB | Dữ liệu / tham số sử dụng | Kỳ vọng khi kiểm thử sau này |
|---|---|---|
| KB01 | Mốc 01/12/2026 07:00; truyền MaHoiVien, MaCN, MaDV và thiết bị. Ca sai chi nhánh: 10 HV có quyền DV03 nhưng yêu cầu tại CN12. Xem mục 1 bên dưới. | Xác thực đúng dịch vụ được yêu cầu, không tự đổi sang dịch vụ khác; đo thời gian ở P2.09/P3 |
| KB02 | HV 42004/quyền 63 và HV 42005/quyền 74; NV007 tại CN02, 02/12/2026 10:00–11:00; còn 24 buổi mỗi quyền | Base tái hiện tranh chấp, Opt chỉ nhận một lịch |
| KB03 | CN01/SP01 tồn 30; nhân viên NV004; đề xuất 40 yêu cầu từ HV 60101–60140, mỗi yêu cầu 1 sản phẩm, đơn giá thực bán 200.000, giảm 20%; tham chiếu riêng khi chạy | Opt không bán quá 30; nguồn xử lý lặp không giảm tồn lần nữa |
| KB04 | CN01/SP03 tồn 1; NV004; đề xuất HV 60101 và 60102, hai hóa đơn mới khác nhau, mỗi hóa đơn một dòng, số lượng 1, hai nguồn thanh toán riêng | Opt chỉ một hóa đơn thành công, tồn cuối 0 |
| KB05 | CHECKIN tháng 11/2026; ca vắt khung và thiếu giờ ra trong fixture_index | Base/Opt cùng kết quả, báo phần thiếu dữ liệu |
| KB06 | HOADON lập cuối tháng thanh toán tháng sau theo fixture_index (63 ca toàn ảnh) | Tính doanh thu theo ngày thanh toán |
| KB07 | 8 PT điều chuyển 16/11/2026 10:00; các lịch 15–17/11 trong fixture_index. NV007 có ba lịch cố ý khác nơi công tác (61869, 62496, 63123). Xem mục 2. | Phân bổ theo nơi công tác tại lúc bắt đầu dạy; giữ riêng nơi dạy thực tế |
| KB08 | **HD 71995**, HV 68250, NV006, CN01, CT 129592, SP12, số lượng 1, đơn giá 140.000, giảm 5%, tồn 109; chưa thanh toán | Hai phiên đọc/ghi báo cáo; ca đủ điều kiện một dòng sản phẩm |
| KB09 | HV1 không mở lượt, HV11 có lượt mở; các vé Spa đã dùng trong fixture_index | Base tái hiện xung đột, Opt ngăn ghi lặp |
| KB10 | HV60001–60006 sát ngưỡng, HV60018 và 60024 hạ hạng ngày 01/12/2026; 24 hóa đơn lịch sử; có thể tạo hai hóa đơn mới của cùng một HV để test đồng thời | Đối chiếu Loyalty với nguồn; không cộng trùng hoặc mất cập nhật |

Các mã đề xuất cho giao dịch mới: MaHoaDon > 72000, MaChiTiet > 129600, MaLichHen > 72000, MaCheckIn > 750000; cấp mã riêng cho từng phiên (không tái sử dụng khi chạy đồng thời). Các tham số bổ sung KB03/KB04/KB10 là gợi ý chuẩn bị lúc chạy kịch bản, chưa phải kết quả đo. Trước khi thanh toán ở ngày test, cần làm mới Loyalty tới ngày đó theo nghiệp vụ KB10. Không thêm các hóa đơn/lịch mới vào CSV nền.


## 1. KB01 — Phân biệt sai dịch vụ và sai chi nhánh

**Căn cứ:** Báo cáo thiết kế quan niệm (chứa Chương 5 thiết kế logic), GT03, RB05 và LG18. LG18 quy định D là đầu vào xác thực; quyền phải thuộc hội viên, có D trong QUYEN_DICHVU, còn hiệu lực và còn quyền; cặp chi nhánh–D phải có trong CUNGCAP_DICHVU. Không có danh sách chi nhánh riêng của gói; không thêm MaDV vào CHECKIN. KB01.docx, Bảng 1 hiện chưa nêu rõ tham số D; đề xuất Trung bổ sung, không coi procedure đã được sửa hay đã chạy.

Mốc mô phỏng cố định `2026-12-01 07:00:00` (không dùng GETDATE() thay mốc); thiết bị ví dụ `GATE01`. Các ca độc lập, chạy trên cùng ảnh V2 ban đầu, khôi phục dữ liệu sau ca có ghi log. DV03 là GroupX; CN12 thiếu DV03 nhưng có DV01 (Gym) và DV02 (Yoga). Không được diễn giải là hội viên không thể vào CN12 cho mọi dịch vụ.

| MaHoiVien | MaSoHuuGoi | Dịch vụ còn hiệu lực | Ca sai chi nhánh | Ca đối chứng hợp lệ tại CN12 |
|---:|---:|---|---|---|
| 1 | 13 | DV01, DV03 | CN12 / DV03 | CN12 / DV01 |
| 6 | 18 | DV02, DV03 | CN12 / DV03 | CN12 / DV02 |
| 8 | 20 | DV01, DV03 | CN12 / DV03 | CN12 / DV01 |
| 9 | 21 | DV01, DV03 | CN12 / DV03 | CN12 / DV01 |
| 31 | 35 | DV02, DV03 | CN12 / DV03 | CN12 / DV02 |
| 32 | 36 | DV01, DV03 | CN12 / DV03 | CN12 / DV01 |
| 33 | 39 | DV01, DV03 | CN12 / DV03 | CN12 / DV01 |
| 36 | 42 | DV01, DV03 | CN12 / DV03 | CN12 / DV01 |
| 38 | 44 | DV01, DV03 | CN12 / DV03 | CN12 / DV01 |
| 40 | 47 | DV02, DV03 | CN12 / DV03 | CN12 / DV02 |

| Ca đối chứng | Đầu vào | Kết quả kỳ vọng |
|---|---|---|
| Sai chi nhánh | 10 HV trên; CN12; DV03 | Từ chối vì CN12 không cung cấp dịch vụ yêu cầu; không thêm CHECKIN |
| Đúng quyền, đúng chi nhánh | Cùng 10 HV; CN01; DV03 | Đủ điều kiện xác thực quyền; nếu giao dịch check-in đầy đủ thành công thì ghi một lượt |
| Đúng dịch vụ khác tại CN12 | Cùng 10 HV; CN12; DV01 hoặc DV02 đúng như bảng | Đủ điều kiện xác thực quyền; không dùng quyền này để thay thế DV03 trong ca sai chi nhánh |
| Sai dịch vụ | HV 42006, 42007, 42011, 42024, 42025, 42030, 42033, 42034, 42035, 42036; CN01; DV01 | Từ chối do không có quyền Gym còn hiệu lực dù CN01 cung cấp Gym |

Các nhóm hết hạn, chưa mua gói và đang mở lượt giữ nguyên theo `fixture_index.csv`. Với nhóm đang mở, kiểm tra toàn hệ thống (không giới hạn CN). Bốn nhóm đối chứng trên kiểm tra điều kiện đầu vào, không thay kiểm thử đồng thời. Để đo tải KB01 theo Bảng 1 gốc (10 lượt trong 10 giây tại CN12), có thể dùng 10 hội viên của bảng trên với DV01/DV02 tương ứng; tách ca từ chối ra khỏi phép đo luồng thành công.

**Nội dung đề xuất bổ sung vào KB01.docx, Bảng 1 (gửi Trung review):**

- Điều kiện đầu: Có MaHoiVien, MaCN, MaDV (dịch vụ yêu cầu), thời điểm và mã thiết bị. Dịch vụ yêu cầu là tham số xác thực theo LG18, không lưu thêm vào CHECKIN.
- Bước xác thực trước khi ghi: Kiểm tra hội viên, quyền đúng MaDV tại thời điểm yêu cầu, hiệu lực và hạn mức nếu áp dụng; kiểm tra cặp (MaCN, MaDV) trong CUNGCAP_DICHVU; kiểm tra lượt đang mở của hội viên trên toàn hệ thống theo LG26. Nếu thiếu một điều kiện thì từ chối, không ghi CHECKIN; nếu thỏa thì thực hiện luồng ghi log theo KB01/KB09. Không tự chọn dịch vụ khác thay MaDV.
- Dữ liệu kiểm thử: Sử dụng bốn nhóm ở bảng đối chứng trên, ghi kết quả từng ca. Giữ nguyên mục tiêu tải 10 lượt trong 10 giây tại CN12 và ngưỡng xác thực quyền < 50 ms theo KB01; không tuyên bố đạt khi chưa đo SQL Server.
- Truy vấn minh họa cần dùng cột đúng schema: từ HOADON.MaHoiVien qua CHITIET_HOADON.MaHoaDon, DIEUKIEN_CAPGOI.MaChiTiet và SOHUU_GOI.MaChiTiet đến QUYEN_DICHVU.MaSoHuuGoi; kiểm tra QUYEN_DICHVU.MaDV và DIEUKIEN_CAPGOI.ThoiDiemBatDau/ThoiDiemHetHan. CHECKIN dùng MaCN, ThoiGianVao, TrangThaiLuot; không dùng các tên cột minh họa cũ MaChiNhanh, NgayCheckIn, SOHUU_GOI.MaHoiVien hoặc QUYEN_DICHVU.ThoiGianHetHan.

## 2. KB07 — Ba lịch của NV007 là fixture có chủ đích

**Căn cứ:** GT12, RB23 của báo cáo Phase 1; KB07.docx Bảng 1, Bảng 5 và Q02–Q04. LICHHEN.MaCN là nơi dạy thực tế, không phải nơi công tác. Lịch sử công tác dùng khoảng nửa mở [ThoiDiemBatDau, ThoiDiemKetThuc), NULL ở cận cuối là khoảng đang mở. Chỉ buổi Đã hoàn thành được tính. Không có quy tắc bắt buộc nơi dạy thực tế phải trùng nơi công tác trong ngữ nghĩa KB07.

NV007 chuyển CN01 → CN02 đúng `2026-11-16 10:00:00`. Theo bản hướng dẫn P2.07 được bổ sung, `generate.py` cố ý đổi nơi dạy của PT đầu tiên trong nhóm 8 PT tại ba mốc để phân biệt hai căn cứ. Ba bản ghi và lịch sử công tác đã được đối chiếu với CSV trong repo; mã sinh chưa có trong repo để kiểm tra trực tiếp. Dữ liệu cụ thể:

| MaLichHen | ThoiGianBatDau | Nơi dạy (LICHHEN.MaCN) | Nơi công tác kỳ vọng | Trạng thái |
|---:|---|---|---|---|
| 61869 | 2026-11-15 10:00:00 | CN02 | CN01 | Đã hoàn thành |
| 62496 | 2026-11-16 10:00:00 | CN03 | CN02 | Đã hoàn thành |
| 63123 | 2026-11-17 10:00:00 | CN03 | CN02 | Đã hoàn thành |

Đối chiếu đúng trên riêng ba lịch: CN01 = 1 buổi, CN02 = 2 buổi, CN03 = 0 buổi phân bổ; cả ba đều khớp đúng một khoảng công tác. Nếu dùng đơn giá minh họa 100.000 đồng/buổi (giả định trong KB07, chưa coi là mức nhóm đã chốt), tiền tương ứng 100.000, 200.000 và 0 đồng. Không nhầm với số buổi của toàn tháng hoặc thống kê nơi dạy thực tế. Cách tính sai theo nơi dạy sẽ ra CN02 = 1, CN03 = 2; cách tính sai theo nơi công tác hiện tại sẽ ra CN02 = 3. Giữ nguyên ba bản ghi; không sửa LICHHEN.MaCN thành chi nhánh công tác.

**Nội dung đề xuất bổ sung KB07.docx, Bảng 5:** dùng đúng ba mã lịch trên, kiểm tra mỗi buổi khớp một khoảng công tác và kết quả theo CN01/CN02 là 1/2; đồng thời hiển thị riêng nơi dạy thực tế CN02/CN03/CN03. Chỉ dùng ba lịch để tính tay; kỳ tháng đầy đủ có số liệu thực tế riêng. Gửi Hoàng xác nhận nội dung bổ sung vào tài liệu KB07.

## 3. Kiểm chứng sau nạp

Chạy [sql/tests/03_P207_DoiChieu_KB01_KB07.sql](../../tests/03_P207_DoiChieu_KB01_KB07.sql) trên ảnh V2 mới nạp, chưa chạy các ca ghi. Script tự chọn CSDL `CSDLNC_FITLIFE_HUB`, chỉ đọc bảng nghiệp vụ và sử dụng biến bảng nội bộ; không sửa schema, không ghi CHECKIN hoặc LICHHEN, không gọi procedure Base/Opt. Kỳ vọng 40/40 ca kiểm tra điều kiện KB01, 3/3 lịch KB07 và tổng số buổi 1/2/0. Đây là kiểm chứng fixture, không phải kết quả chạy procedure hoặc benchmark. Điều kiện của các ca được đối chiếu trực tiếp với CSV; kết quả chạy SQL Server cần ghi nhận riêng khi thực thi script thành công.

Kết quả kiểm tra khi tích hợp vào repo:

- Đối chiếu CSV và đọc trực tiếp `CHECKIN.csv` trong ZIP: 40/40 ca KB01 khớp quyền, dịch vụ chi nhánh, ngày đăng ký và điều kiện không mở lượt trên toàn hệ thống. Mười mã sở hữu gói trong bảng cũng khớp hội viên.
- KB07: 3/3 lịch khớp, phân bổ CN01/CN02/CN03 = 1/2/0. Toàn bộ lịch đã hoàn thành đều khớp đúng một khoảng công tác; chỉ ba lịch nêu trên khác nơi công tác.
- Hai script đối chiếu và kiểm tra tình huống đã qua kiểm tra cú pháp bằng SQL Server ScriptDom (TSql170Parser).
- Chưa thực thi truy vấn trên SQL Server: kết nối Windows Authentication báo lỗi SSPI. Cần chạy script trên CSDL đã nạp để xác nhận kết quả SQL; chưa có kết quả đo hiệu năng.
