# Thùy – KB03/KB04: tình trạng và thứ tự làm tiếp

Đối chiếu danh sách thiếu do người thực hiện cung cấp ngày 19/12/2026. Trạng thái phản ánh file/bằng chứng đang có trong workspace, không tự đánh dấu đã merge hoặc nghiệm thu trên máy khác.

| Mục | Đã có | Còn cần làm |
|---|---|---|
| P4.01 – ưu tiên khung app | Express + React, Base/Opt, API/registry/component chung, mock và SQL adapter, npm lockfile, README, test API/browser | Review và chia sẻ code cho nhóm qua Git khi được yêu cầu; kiểm tra trên máy thành viên |
| P4.02 – màn hình/proc/tham số | Bảng riêng KB03/KB04; giữ bảng Hoàng, chốt cơ chế Base/Opt trong tài liệu P4.01 | Nhóm gộp KB01/02/08/09/10 và các màn hình/job còn lại |
| P3.05 – code KB03 | Base/Opt, index dùng chung, script tải, đối chiếu và tổng hợp Markdown | Chạy Opt và review số đo trước/sau; code KB03 hiện chưa commit/push trong phiên này |
| P2.09/P3.13 – đo KB03 | Base: 8 lượt Warm ở 2/10/20/40 phiên, log + 360 request gồm lượt thử được kiểm tra | Opt cùng điều kiện; ca deadlock/rollback và giữ bằng chứng thật; không gọi Base KB03 là lỗi bán vượt tồn vì cả hai bản đã bảo vệ tồn |
| P3.04 – đúng đắn KB04 | Base bán 2 khi tồn 1, FAIL; Opt 1 thành công/1 hết hàng, PASS, đủ 6 ảnh | Bổ sung IO/TIME và Actual Plan theo yêu cầu nhóm |
| P3.18/P3.19 | Chưa có bộ số đo phương án thay thế của Thùy | So sánh phương án khóa thay thế; đối chiếu Base=Opt trên ca tuần tự hợp lệ, còn ca Base cố ý lỗi KB04 phải so với bất biến chuẩn, không ép Opt tái tạo kết quả sai |
| P4.05/P4.07 | Form KB03/KB04, danh mục sản phẩm/tồn kho, hợp đồng API; báo cáo KB05–08/10 đã đăng ký | Lập hóa đơn, tải đồng thời trên UI nếu cần; kết nối SQL thật; ghép màn hình của các bạn và nghiệm thu toàn app |
| P5.03 – cài CSDL/sinh dữ liệu | DDL/CSV và hướng dẫn nhóm có sẵn | Viết chương mô tả từ nguồn hiện có, phiên bản/seed/quy mô/thứ tự nạp và kiểm chứng; không đổi dữ liệu để làm báo cáo |
| P3.17/P5.06 – giải pháp | Báo cáo KB04 và Base KB03 có số liệu thật | Chương giải pháp KB03/04, phần Opt/giới hạn/phương án thay thế sau khi đo |
| Thiết kế vật lý các bảng được giao | DDL và index nghiệp vụ trong repo | Gom bảng trường/kiểu/ràng buộc/index/chi phí, đối chiếu tài liệu nhóm; không tự thêm index trước Baseline |
| P5.12 – đóng gói/README | app/README có npm ci/dev/build/start và .env.example | Chạy trên máy khác, lưu log, hoàn thiện source + README toàn bộ; không coi local test là nghiệm thu máy khác |

## Làm ngay sau khung

1. Chạy thử UI mock bằng `cd app`, `npm ci`, `npm run dev`; các bạn có thể ghép màn hình theo [P4.01](P4.01_khung_ung_dung.md) ngay, không phụ thuộc số đo Opt.
2. P3.05 đã lưu xong Base: trong SSMS mở `sql/solutions/KB03_02_index.sql`, chạy và giữ Messages. Chạy `KB03_truoc_khi_do.sql` để ghi cấu hình sau index. Không chạy lại Base với nhãn trước index sau bước này.
3. Chạy bốn cấu hình Opt, lưu CSV và terminal để tổng hợp giống Base. Hướng dẫn cụ thể ở [KB03](../ket_qua_do/KB03/README.md). Không cần chụp từng bảng terminal; giữ TXT/CSV/Markdown.
4. Sau khi có Opt, làm IO/TIME/plan, kiểm thử lỗi và phương án thay thế; cuối cùng cập nhật kết luận và tài liệu đóng gói.

## Quy tắc đối chiếu P3.19

Không áp dụng “Opt = Base” máy móc cho KB04 Base cố ý sai: trên hai phiên tồn 1, Base bán vượt tồn phải FAIL, Opt phải đúng theo LG35. Đối chiếu bằng nhau áp dụng ca chạy tuần tự, đủ tồn và cùng tham số khi cả hai bản thực hiện nghiệp vụ hợp lệ, sau khi khôi phục cùng điều kiện đầu. Trường hợp cạnh tranh so sánh số giao dịch chấp nhận, bất biến tồn và ảnh hưởng doanh thu/Loyalty với kỳ vọng chuẩn.
