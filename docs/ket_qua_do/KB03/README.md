# P3.05 – KB03: Flash sale nhiều phiên

Người thực hiện: Mai Phương Thùy. Nguồn yêu cầu: Chương 5 `TongHop_KB01-KB10.docx` và mục 2.3 `MaTran_ThamChieu_KB01-KB10.docx`. Bộ file này chuẩn bị procedure, chạy tải, tổng hợp và đối chiếu; số liệu báo cáo chỉ điền sau khi chạy thực tế.

## 1. Mục tiêu và thiết kế

40 yêu cầu cùng mua một sản phẩm giá 200.000 đồng, giảm 20%, mỗi đơn một sản phẩm; tồn đầu 30. Thử 2, 10, 20, 40 kết nối. Mỗi lượt không có lỗi kỹ thuật phải đạt **30 thành công / 10 hết hàng, tồn cuối 0, doanh thu và chi tiêu 4.800.000 đồng, 30 điểm Loyalty**.

Giữ các PK/FK/CHECK/UNIQUE ở cả hai cấu hình. Tận dụng PK_TONKHO(MaCN,MaSP), PK_HOADON và UNIQUE nguồn; không thêm chỉ mục số lượng tồn hoặc trạng thái hóa đơn. Chỉ mục tùy chọn Q10 là `IX_CHITIET_HOADON_MaHoaDon`, dùng chung đúng tên/cấu trúc với KB08/KB10.

Base và Opt đều dùng phép trừ tồn nguyên tử và cùng transaction thanh toán/Loyalty đã kiểm chứng ở P3.04, để không so hiệu suất với một bản bán vượt tồn. READ COMMITTED, thứ tự HOADON → CHITIET_HOADON → TONKHO theo MaSP → HOIVIEN. Opt thử lại tối đa 3 lần cho deadlock 1205 sau rollback; không thử lại hết hàng. Mỗi transaction chỉ có một nơi trừ tồn và một lời gọi helper Loyalty.

Với `DelayMs=0`, Base/Opt khác cấu hình index được ghi nhận và chính sách retry. Không cam kết Opt nhanh hơn khi chưa có số đo. Thí nghiệm bổ sung `DelayMs=50` dùng cùng thời gian xử lý mô phỏng: Base giữ khóa trong thời gian này, Opt thực hiện trước transaction. Phải trình bày riêng, không quy lợi ích WAITFOR mô phỏng thành lợi ích SQL thuần.

## 2. Cài procedure trước, giữ index để đo sau

Trên CSDL `CSDLNC_FITLIFE_HUB` hiện có, chạy trong SSMS:

1. `sql/solutions/KB10_01_proc.sql` nếu chưa có helper tính tiền/Loyalty.
2. `sql/solutions/KB03_00_lap_hoa_don.sql`, `sql/solutions/KB04_01_proc.sql`, `sql/tests/KB03_KB04_fixture.sql` — các phụ thuộc chung đã có trong P3.04, chỉ cần cài lại nếu database chưa có hoặc dùng phiên bản cũ.
3. **`sql/solutions/KB03_01_proc.sql`** — tạo hai procedure KB03, chưa tạo index.
4. `sql/tests/KB03_truoc_khi_do.sql` — chỉ đọc cấu hình, thủ tục, ràng buộc và index để chụp ảnh trước đo.

**Chưa chạy `KB03_02_index.sql` trước khi lưu xong Base.** Nếu index cùng tên đã có từ KB08/KB10, ghi nhận cấu hình đó: chỉ so procedure với cùng index, hoặc đo trên ảnh baseline đã chuẩn bị của nhóm. Driver không tự xóa index dùng chung. Cần ALLOW_SNAPSHOT_ISOLATION ON ở cả Base/Opt như KB08; giữ nguyên RCSI và ghi thêm optimized locking theo cấu hình thực tế.

## 3. Chạy thử một cấu hình trước

Mở PowerShell hoặc Command Prompt tại thư mục `D:\Phuong Thuy\Project\FitLifeHub`. Mặc định kết nối `localhost` bằng Windows Authentication; không cần module SqlServer. Các script PowerShell lưu UTF-8 BOM để chạy trên Windows PowerShell 5.1.

```powershell
# Chỉ kiểm tra cấu hình và thủ tục; chưa reset/chạy thanh toán.
powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/KB03_chay_tai.ps1 -Version Base -ValidateOnly -RequireNoCoveringIndex

# Chạy thử 40 yêu cầu bằng 2 kết nối, một lượt, không làm ấm trước.
powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/KB03_chay_tai.ps1 -Version Base -Sessions 2 -Runs 1 -RequireNoCoveringIndex
```

Driver chỉ reset vùng demo KB03: chi nhánh KBTEST_CN, sản phẩm KB03_TEST_SP (và SP_B khi dùng đối chứng), hóa đơn/hội viên 930030001–930030040; giá giảm đúng 20%. Không chạy reset hoặc script khác trên vùng này khi đang có tải. Helper chuẩn bị bảo vệ vùng mã bị trùng và khôi phục tồn, hóa đơn, nguồn, Loyalty trước mỗi lượt. Dữ liệu CSV và vùng demo KB04 được giữ riêng.

Sau lượt thử, chạy **`sql/tests/KB03_doi_chieu.sql`** trong SSMS. Kỳ vọng PASS và các số đúng mục 1. Trạng thái từng yêu cầu `THANH_CONG`/`HET_HANG` nằm trong `_requests.csv`; bảng HOADON của yêu cầu hết hàng vẫn là Chưa thanh toán.

## 4. Đo trước/sau

Đo 2 lượt mỗi cấu hình. Ví dụ dưới dùng một lượt warmup không tính số đo, sau đó reset trước từng lượt có đo. Mỗi kết nối nhận yêu cầu tiếp theo sau khi hoàn tất yêu cầu trước; tổng mỗi lượt vẫn là 40 yêu cầu.

```powershell
# Dán vào PowerShell: Base trước khi tạo index phủ.
foreach ($s in 2,10,20,40) {
    powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/KB03_chay_tai.ps1 -Version Base -Sessions $s -Cache Warm -RequireNoCoveringIndex
    if ($LASTEXITCODE -ne 0) { throw 'Có lượt Base lỗi, kiểm tra trước khi chạy tiếp.' }
}
```

Lưu kết quả Base, rồi chạy **`sql/solutions/KB03_02_index.sql` trong SSMS**. Chạy lại `KB03_truoc_khi_do.sql`, lưu cấu hình Opt. Sau đó:

```powershell
foreach ($s in 2,10,20,40) {
    powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/KB03_chay_tai.ps1 -Version Opt -Sessions $s -Cache Warm
    if ($LASTEXITCODE -ne 0) { throw 'Có lượt Opt lỗi, kiểm tra trước khi chạy tiếp.' }
}
powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/KB03_tong_hop.ps1
```

Nếu so Base/Opt với cùng index đã có, bỏ `-RequireNoCoveringIndex` và ghi đúng `CoveringIndex`/`IndexNames`. Không gọi trường hợp đó là trước/sau tạo index. Không thay tùy chọn CSDL, dữ liệu hoặc phần cứng giữa hai cấu hình.

Đối chứng mức tranh chấp: thêm `-ProductPairs 2` cho **cả Base và Opt**, giữ tổng tồn 30 chia hai sản phẩm, mỗi sản phẩm 15, mỗi sản phẩm nhận 20 yêu cầu. Thí nghiệm transaction dài: thêm `-DelayMs 50` cho cả hai bản, cùng index, tách khỏi kết quả DelayMs=0.

`-Cache AsIs` giữ trạng thái cache hiện có, không gắn nhãn lạnh. Chế độ `-Cache Cold -AllowInstanceCacheFlush` chỉ dùng khi được phép trên **instance test riêng**, vì `DBCC DROPCLEANBUFFERS` tác động toàn instance; driver xóa procedure cache trong phạm vi CSDL. Không dùng chế độ đó trên localhost dùng chung với database khác. Chưa có số đo lạnh thì để trống, không suy ra từ AsIs hoặc Warm.

## 5. Đọc CSV và thu bằng chứng

Mặc định kết quả ghi vào thư mục này; có thể đặt `-OutputDirectory`. Mỗi lần chạy tạo tên riêng, `BatchId` và số lượt:

- `_requests.csv`: từng yêu cầu, thời gian phản hồi, trạng thái, retry và lỗi.
- `_summary.csv`: mỗi lượt, cấu hình, số dòng, index, thông lượng, p50/p95, chờ khóa, đối chiếu.
- `_average.csv`: trung bình cộng các lượt trong lần chạy đó.
- `KB03_TONG_HOP.md`: tạo bằng `KB03_tong_hop.ps1` từ các summary CSV; không sửa tay để thay số đo.

TC/giây = số giao dịch Thành công / thời gian từ phát tải đến yêu cầu cuối hoàn tất. Thời gian phản hồi tính từ lúc gọi procedure đến nhận xong kết quả, gồm chờ khóa/retry, không gồm lập hóa đơn hoặc mở kết nối. p50/p95 là nearest-rank trên 40 thời gian phản hồi; số trung bình p50/p95 là trung bình percentile từng lượt, không phải percentile gộp.

LockWaitMs là tổng độ tăng `LCK_M_*` của từng session tải, không phải elapsed time. Nếu không đọc được `sys.dm_exec_session_wait_stats`, để trống; không thay bằng 0. Cần tài khoản đo có quyền xem DMV phù hợp nếu phải thu đầy đủ chỉ số chờ khóa. Deadlocks gồm số lần dẫn đến retry và số lần cuối đã hết ngân sách; lỗi khác sau một lần retry có thể không cung cấp đủ số retry trước đó, nên lượt lỗi không dùng để kết luận hiệu năng thành công.

Giữ cả lượt lỗi trong CSV. Driver báo lỗi nếu sai đối chiếu, lỗi kỹ thuật, số đơn thành công/hết hàng khác kỳ vọng. Bộ tổng hợp giữ các lượt FAIL, tách cấu hình khác nhau và từ chối bản sao trùng BatchId/lượt.

Kết quả báo cáo: [KB03_AVR.md](KB03_AVR.md). [Thư mục bằng chứng P3.05](../../evidence/P3.05_KB03/README.md) đã có Base dạng TXT/CSV/Markdown theo yêu cầu của Thùy; không cần chụp từng bảng terminal. Tiếp tục lưu CSV và terminal khi chạy Opt để tổng hợp theo cùng cách. Ảnh minh họa hoặc Actual Plan bổ sung theo yêu cầu nộp của nhóm.

## 6. IO/TIME, kế hoạch thực thi và kiểm tra lỗi

Trong SSMS, mở `sql/tests/KB03_do_IO_TIME.sql`, bật Ctrl+M. File reset vùng demo KB03; đo riêng một lần lập hóa đơn Q01–Q07, Q09/Q10 và Q08–Q13. Chọn Base/Opt đúng cấu hình, chạy 2 lần mỗi cấu hình, lưu Messages `.rpt` và Actual Plan `.sqlplan`. Phần reset không được tính thành chi phí INSERT. Chỉ kết luận index có lợi sau khi xét cả chi phí duy trì index lúc ghi.

`sql/tests/KB03_kiem_thu.sql` kiểm riêng Base/Opt về gửi lặp, hết hàng, nguồn trùng, sai tiền và rollback khi Loyalty lỗi. Chỉ tác động vùng demo KB03; cuối cùng chuẩn bị lại bộ 40 yêu cầu/tồn 30. Chạy ngoài thời gian đo tải.

```powershell
# Ca đối chứng cố ý tạo deadlock, không phải tần suất deadlock tự nhiên của tải.
powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/KB03_deadlock.ps1
```

Ca này dùng riêng 2 đơn/tồn 1 của KB03. Một phiên đối chứng cố ý khóa TONKHO trước HOADON, ngược thứ tự chuẩn, đặt ưu tiên để Opt bị chọn làm nạn nhân. Kỳ vọng THANH_CONG sau 1–3 retry, đối chiếu PASS với tồn đầu 1. Driver chính luôn chuẩn bị lại 40 đơn/tồn 30 trước phép đo. Không chạy ca deadlock đồng thời với driver hoặc phiên SSMS khác.

## 7. Trạng thái bàn giao

Ngày 19/12/2026, Thùy đã chạy Base trên CSDL chính thức: một lượt thử AsIs và 8 lượt Warm, tất cả đúng 30 thành công/10 hết hàng, tồn cuối 0 và PASS. Terminal và 15 CSV đã được lưu nguyên bản, kiểm tra chéo và tổng hợp trong [bằng chứng Base](../../evidence/P3.05_KB03/Base/P305_Base_BangChung.md). Phần xử lý bằng chứng chỉ đọc file có sẵn, không chạy lại SQL. Ngày 22/12/2026 đã đo [Opt](../../evidence/P3.05_KB03/Opt/) sau khi thêm chỉ mục. Tất cả 8 lượt Warm đều PASS. Trên CSDL này hiện đã có index, giữ nguyên khi demo. Muốn tái lập Base trước index cần CSDL nền riêng. Không xóa chỉ mục dùng chung.

Tổng hợp lại từ thư mục bằng chứng và kiểm tra cả 640 yêu cầu Warm bằng Python 3.10 trở lên tại thư mục gốc.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File sql/tests/KB03_tong_hop.ps1 -InputDirectory docs/evidence/P3.05_KB03 -OutputPath docs/ket_qua_do/KB03/KB03_TONG_HOP.md
python sql/tests/KB0304_doc_bang_chung.py
```

Thu plan tự động bằng [KB0304_do_plan.ps1](../../../sql/tests/KB0304_do_plan.ps1) với -KB KB03 hoặc KB04, -Version Base hoặc Opt, -OutputDirectory trỏ tới thư mục trống mới. Đo lần lượt KB03 Base, KB04 Base, KB04 Opt trước index, sau đó KB03 Opt sau index. Mỗi lần đặt lại vùng demo tương ứng, lưu hai lượt và các câu lệnh thành file riêng. Xem [P5.06](../../bao_cao/P5.06_giai_phap_ket_qua_KB03_04.md).
