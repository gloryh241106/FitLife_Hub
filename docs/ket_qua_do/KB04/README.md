# P3.04 – KB04: cách chạy và bằng chứng

Người thực hiện: Mai Phương Thùy. Kiểm chứng hai giao dịch cùng mua khi tồn kho còn 1, theo LG35. Kết quả thực nghiệm và sáu ảnh do Thùy cung cấp nằm trong [KB04_AVR.md](KB04_AVR.md); ảnh gốc và hash ở [thư mục evidence](../../evidence/P3.04_KB04/README.md).

[Bổ sung IO/TIME và Actual Plan ngày 22/12](../../bao_cao/P5.06_giai_phap_ket_qua_KB03_04.md) · [So sánh phương án khóa](../KB03/KB0304_PA_thay_the.md).

## Cài đặt

Trên CSDL `CSDLNC_FITLIFE_HUB` đã có đủ bảng từ DDL 01–06, chọn đúng database trong SSMS và chạy theo thứ tự:

1. `sql/solutions/KB10_01_proc.sql`: hàm tính tiền và helper `usp_KB10_CongLoyalty` đã có của KB10.
2. `sql/solutions/KB03_00_lap_hoa_don.sql`: thủ tục lập hóa đơn sản phẩm dùng chung, cần cho fixture KB04.
3. `sql/solutions/KB04_01_proc.sql`: core thanh toán và hai thủ tục `usp_KB04_Base`, `usp_KB04_Opt`.
4. `sql/tests/KB03_KB04_fixture.sql`: helper chuẩn bị và đối chiếu dùng chung, chỉ cài thủ tục khi chạy file này.
5. `sql/solutions/KB04_02_index.sql`: chỉ kiểm tra CHECK tồn đang bật và trusted, không thêm index tối ưu.

Không cần procedure hoặc index tối ưu của KB03 để chạy P3.04. Hai file có tiền tố KB03/KB03_KB04 ở trên là phụ thuộc dùng chung của P3.04. Phần thanh toán KB04 đã gọi helper Loyalty trong cùng transaction, không gọi tiếp `usp_KB10_Opt` cho cùng hóa đơn.

## Chạy hai phiên

Các thao tác sau chỉ dành cho vùng mã demo `KBTEST_*` và hóa đơn KB04 `930040001`, `930040002`. Không chạy chuẩn bị/reset khi hai phiên trước còn hoạt động.

1. Chạy `sql/tests/KB04_chuan_bi.sql`. Kỳ vọng hai yêu cầu và tồn đầu bằng 1.
2. Mở `sql/tests/KB04_phien_A.sql`, `sql/tests/KB04_phien_B.sql` ở hai tab/kết nối độc lập. Đặt `@Ban='Base'` ở cả hai; chạy A rồi B trong vòng 3 giây.
3. Đợi cả hai kết thúc. Đặt `@Ban='Base'` trong `sql/tests/KB04_doi_chieu.sql` rồi chạy. Khi tái hiện tranh chấp, hai hóa đơn cùng Thành công, tồn cuối 0, chênh lệch −1, kết quả FAIL.
4. Chạy lại chuẩn bị để khôi phục điều kiện đầu. Đặt `@Ban='Opt'` ở cả hai phiên, chạy lại cùng cách.
5. Đặt `@Ban='Opt'` trong file đối chiếu rồi chạy. Phải có một THANH_CONG, một HET_HANG; tồn cuối 0, chênh lệch 0, doanh thu/chi tiêu 200.000 đồng, 2 điểm, PASS; CHECK vẫn bật và trusted.

Các file phiên/đối chiếu hiện lưu lựa chọn Opt từ lượt chạy của người thực hiện; cần đổi rõ lựa chọn khi thử Base. Phiên thắng không cố định. Độ trễ mặc định 3 giây phục vụ đồng bộ khi thao tác bằng tay; không dùng thời gian đó để kết luận hiệu năng.

## Đọc kết quả

`CHECK SoLuongHienCo >= 0` chưa đủ phát hiện bán vượt tồn. Phải đối chiếu `tồn đầu = lượng bán thành công + tồn cuối`. [Báo cáo](KB04_AVR.md) ghi kết quả thực tế, phân tích Base/Opt, phạm vi bằng chứng và nhúng đủ sáu ảnh. Không suy ra phép đo thông lượng, trung bình thời gian, gửi lặp hoặc deadlock từ bộ ảnh này.
