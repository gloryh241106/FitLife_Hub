# KB07: Truy vấn hoa hồng PT theo nơi công tác tại thời điểm dạy – Phần I. Mô tả kịch bản (P1.03)

Bảng 1 tóm tắt kịch bản.

**Bảng 1. Mô tả kịch bản**

| Hạng mục | Nội dung |
|---|---|
| Tác nhân | Quản lý/kế toán; hệ thống tổng hợp hoa hồng (đợt chạy cuối kỳ). |
| Mục tiêu | Tính số buổi dạy và hoa hồng của từng PT theo chi nhánh công tác có hiệu lực tại thời điểm bắt đầu buổi dạy, kể cả khi PT chuyển chi nhánh giữa tháng; giữ riêng chi nhánh thực tế diễn ra buổi dạy để đối chiếu. Đánh giá chi phí đối chiếu 15.156 buổi (tháng 11/2026) với LICHSU_CONGTAC và chứng minh cách tính theo chi nhánh hiện tại cho kết quả sai. |
| Điều kiện đầu (pre-condition) | PT tồn tại trong NHANVIEN (ChucVu = N'PT'). Mỗi nhân viên có ít nhất một khoảng công tác ban đầu (LG31); các khoảng của cùng nhân viên không chồng lấn (LG30). Buổi hẹn nằm trong LICHHEN, trong đó LICHHEN.MaCN là chi nhánh thực tế dạy. Kỳ tổng hợp nửa mở [@TuThoiDiem, @DenThoiDiem) với @TuThoiDiem < @DenThoiDiem. |
| Sự kiện kích hoạt | (1) Chốt kỳ hoa hồng tiêu chuẩn một tháng dương lịch (GT12). (2) Quản lý xem kết quả hoa hồng (CN27). (3) Sự kiện điều chuyển nhân viên (CN21) hoặc tra nơi công tác tại một thời điểm (CN22). |
| Dữ liệu đầu vào | Kỳ [@TuThoiDiem, @DenThoiDiem), mặc định một tháng dương lịch từ đầu ngày đầu tháng đến trước đầu ngày đầu tháng kế tiếp; @MaPT (NULL = tất cả PT); @DonGiaBuoi. **GIẢ ĐỊNH:** @DonGiaBuoi = 100.000 VNĐ/buổi, là "tham số mô phỏng" theo GT12 (GĐ1 không cung cấp đơn giá), chờ nhóm trưởng chốt. Với điều chuyển: MaNhanVien, mốc t, MaCN mới. |
| Các bước thực hiện của kịch bản (technical) | 1. Nhận tham số, kiểm tra @TuThoiDiem < @DenThoiDiem, lấy khóa chống chạy trùng cho kỳ. 2. Lấy các buổi PT đã hoàn thành trong kỳ (Q01). 3. Với mỗi buổi, ghép khoảng công tác chứa ThoiGianBatDau của buổi (Q02). 4. Gom theo (MaPT, chi nhánh công tác): số buổi, số buổi dạy ở chi nhánh khác, tiền hoa hồng (Q03); liệt kê buổi thiếu hoặc chồng lấn căn cứ (Q04); lấy tên PT, tên chi nhánh để hiển thị (Q05). 5. Trong một giao dịch, xóa kết quả cũ của kỳ rồi ghi kết quả mới (Q06). 6. Quản lý xem hoa hồng (Q07), tra nơi công tác tại thời điểm t (Q08). 7. Luồng điều chuyển: đóng khoảng cũ (Q09), mở khoảng mới (Q10) trong cùng giao dịch. 8. Đối chứng với cách tính sai dùng chi nhánh hiện tại (Q11) để chứng minh sai khác. 9. Nền: xác nhận buổi hoàn thành (Q12) cung cấp dữ liệu cho Q01. 10. Đo theo quy định chung. |
| Luồng ngoại lệ | Buổi Hủy hoặc Đã đặt không tính vào số buổi đã dạy. Buổi không tìm thấy khoảng công tác hoặc khớp nhiều hơn một khoảng được liệt kê riêng là "chưa đủ căn cứ phân bổ", không tự gán chi nhánh hiện tại và không coi là 0. @TuThoiDiem ≥ @DenThoiDiem: từ chối. Điều chuyển làm chồng lấn khoảng của cùng nhân viên: trigger báo lỗi 50030 (LG30), giao dịch bị hủy. **GIẢ ĐỊNH:** @MaPT không tồn tại hoặc không phải PT thì trả tập kết quả rỗng. |
| Điều kiện cuối (post-condition) | Kết quả tổng hợp của kỳ được thay thế khi chạy lại, không cộng dồn; mỗi buổi nguồn được tính đúng một lần trong một phép tổng hợp. Sau điều chuyển, mỗi nhân viên có đúng một khoảng đang mở và các khoảng không chồng lấn. |
| Quy trình liên quan | QT08 – Điều chuyển nhân viên và tra công tác; QT10 – Tổng hợp hoa hồng PT. |
| Chức năng liên quan | CN27 – Tổng hợp và xem hoa hồng PT; CN21 – Ghi điều chuyển nhân viên; CN22 – Tra công tác tại một thời điểm. Q12 (nền) thuộc chức năng xác nhận hoàn thành buổi PT của KB02. **GIẢ ĐỊNH:** mã chức năng xác nhận buổi trong GĐ1 chưa được xác minh, chờ nhóm trưởng điền. |
| Truy vấn đọc/ghi | Đọc: LICHHEN, LICHSU_CONGTAC, NHANVIEN, CHINHANH, TH_HOAHONG_THANG. Ghi: TH_HOAHONG_THANG (Q06), LICHSU_CONGTAC (Q09, Q10), LICHHEN (Q12, nền). TH_HOAHONG_THANG là bảng dẫn xuất hoa hồng tháng đề xuất cho Phase 3, nằm ngoài 18 quan hệ của GĐ1. |
| Tần suất | 1 đợt/tháng (15.156 buổi/đợt ở tháng 11/2026); khoảng 24 lượt xem/ngày (720/tháng); 24 lượt tra công tác/ngày (720/tháng); 6 lần điều chuyển/tháng. |
| Căn cứ | Báo cáo GĐ1 mục 3.3.3.f; GT11, GT12; RB21–RB23; LG30, LG31; công thức 5.6.1. Tham số tải là đề xuất. |

**Hình 1.** [Chèn hình ERD trích — Hoàng cắt từ ERD GĐ1]. ERD trích của KB07 gồm LICHHEN, LICHSU_CONGTAC, NHANVIEN, CHINHANH và bảng dẫn xuất đề xuất TH_HOAHONG_THANG.

KB07 đọc LICHHEN, bảng KB02 ghi 600 lịch mới mỗi ngày, nên Q01 và Q12 chịu tải ghi của KB02. LICHSU_CONGTAC do KB07 sở hữu, nạp ở P2.07 và kiểm ở P2.08. KB05 và KB06 cùng nhóm báo cáo (QT09) và cùng đọc CHINHANH nhưng không dùng chung chỉ mục với KB07. KB08 bật ALLOW_SNAPSHOT_ISOLATION cho toàn CSDL nên đợt tổng hợp của KB07 đọc ảnh nhất quán mà không chặn việc xác nhận buổi hoàn thành (xem mục 3 Phần II).

## 1. Phân tích tần suất

Tần suất của KB07 theo GĐ1: một đợt tổng hợp mỗi tháng (CN27) với 15.156 buổi hoàn thành trong kỳ tháng 11/2026 (bình quân 505 buổi/ngày; mục tiêu GĐ1 là 14.400); 24 lượt xem hoa hồng/ngày (CN27); 24 lượt tra nơi công tác/ngày, tức 2 lượt/chi nhánh/ngày (CN22); 6 sự kiện điều chuyển/tháng toàn hệ thống (CN21). LICHHEN có 72.000 dòng từ 04/08 đến 02/12/2026, bình quân ≈ 600 lịch/ngày: 57.520 Đã hoàn thành (79,89%), 14.380 Hủy và 100 Đã đặt (01–02/12/2026). Tháng 11/2026 có 18.820 lịch, gồm 15.156 Đã hoàn thành và 3.664 Hủy.

Giờ cao điểm: GĐ1 không nêu khung giờ cao điểm cho KB07; các giá trị trong Bảng 2 là tham số tải đề xuất (GIẢ ĐỊNH). Đợt tổng hợp chạy một lần vào ngày chốt kỳ. Xem hoa hồng (Q07) và tra công tác (Q08) giả định 4 lượt/giờ cao điểm (khoảng một phần sáu của 24 lượt/ngày dồn vào giờ làm việc). Q12 là truy vấn nền của KB02, 505 buổi/ngày (15.156 / 30) phân đều trong 8 giờ làm việc (LICHHEN.csv có buổi bắt đầu ở 8 khung 07–11h và 14–16h với số buổi gần bằng nhau), tức ≈ 64 buổi/giờ, và không cộng vào tần suất toàn hệ thống.

Lượt tra công tác chủ động (Q08, 24 lượt/ngày) tách khỏi lượt đọc nội bộ trong đợt hoa hồng (Q02, 15.156 lần dò mỗi đợt); GĐ1 ghi rõ lượt đọc nội bộ trong đợt được tính theo khối lượng nguồn. Điều chuyển (Q09, Q10) có tần suất thấp, 6 lần mỗi tháng, nhưng quyết định tính đúng của mọi đợt sau đó nên vẫn được phân tích đầy đủ.

## 2. Danh sách truy vấn đọc/ghi

Quy ước: Đ = đọc, G = ghi, Đ-G = đọc rồi ghi; tần suất theo thứ tự giờ cao điểm / ngày / tháng. Bảng 2 liệt kê 12 truy vấn của KB07. Với các truy vấn của đợt (Q01 đến Q06), "ngày" là ngày chốt kỳ (1 lần); các ngày còn lại trong tháng bằng 0.

**Bảng 2. Danh sách truy vấn đọc/ghi**

| Mã truy vấn | Nội dung | Bảng | Loại | Tần suất (cao điểm/giờ / ngày / tháng) |
|---|---|---|---|---|
| KB07-Q01 | Lấy buổi `TrangThai = N'Đã hoàn thành' AND ThoiGianBatDau >= @Tu AND ThoiGianBatDau < @Den [AND MaPT = @MaPT]`; mỗi đợt quét 15.156 buổi | LICHHEN | Đ | 1 / 1 / 1 (đợt) |
| KB07-Q02 | Ghép nơi công tác tại thời điểm dạy: `LEFT JOIN LICHSU_CONGTAC lc ON lc.MaNhanVien = l.MaPT AND lc.ThoiDiemBatDau <= l.ThoiGianBatDau AND (lc.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < lc.ThoiDiemKetThuc)`; 15.156 lần dò/đợt | LICHSU_CONGTAC | Đ | 1 / 1 / 1 (đợt) |
| KB07-Q03 | Gom theo (MaPT, MaCN công tác): SoBuoi, SoBuoiDayNoiKhac (`l.MaCN <> lc.MaCN`), TienHoaHong = SoBuoi × @DonGiaBuoi | (kết quả Q01–Q02) | Đ | 1 / 1 / 1 (đợt) |
| KB07-Q04 | Liệt kê buổi thiếu hoặc chồng lấn căn cứ (số khoảng khớp = 0 hoặc > 1) | LICHHEN, LICHSU_CONGTAC | Đ | 1 / 1 / 1 (đợt) |
| KB07-Q05 | Lấy tên PT, tên chi nhánh để hiển thị | NHANVIEN, CHINHANH | Đ | 1 / 1 / 1 (đợt) |
| KB07-Q06 | Ghi kết quả đợt (DELETE kỳ rồi INSERT) vào bảng dẫn xuất hoa hồng tháng; đề xuất Phase 3, bảng mới ngoài 18 quan hệ | TH_HOAHONG_THANG | G | 1 / 1 / 1 (đợt) |
| KB07-Q07 | Xem hoa hồng (CN27): đọc TH_HOAHONG_THANG ở bản Opt; ở bản Base chạy lại Q01–Q03 | TH_HOAHONG_THANG (Opt) / LICHHEN, LICHSU_CONGTAC (Base) | Đ | 4 (GIẢ ĐỊNH) / 24 / 720 |
| KB07-Q08 | CN22: tra nơi công tác tại thời điểm t của một nhân viên | LICHSU_CONGTAC | Đ | 4 (GIẢ ĐỊNH) / 24 (2 lượt/chi nhánh/ngày) / 720 |
| KB07-Q09 | CN21: đóng khoảng cũ `UPDATE ... SET ThoiDiemKetThuc = @t WHERE MaNhanVien = @nv AND ThoiDiemKetThuc IS NULL` | LICHSU_CONGTAC | Đ-G | 1 (GIẢ ĐỊNH) / 0,2 / 6 |
| KB07-Q10 | CN21: mở khoảng mới `INSERT (@nv, @t, NULL, @MaCNMoi)` | LICHSU_CONGTAC | G | 1 (GIẢ ĐỊNH) / 0,2 / 6 |
| KB07-Q11 | Đối chứng cách tính SAI: lấy chi nhánh hiện tại (khoảng `ThoiDiemKetThuc IS NULL`) cho mọi buổi; chỉ dùng chứng minh (P3.06) | LICHHEN, LICHSU_CONGTAC | Đ | 0 / 0 / 0 (không thuộc tải hệ thống) |
| KB07-Q12 | Ghi nền: xác nhận buổi hoàn thành `UPDATE LICHHEN SET TrangThai = N'Đã hoàn thành', MocXacNhanKQ = ...`; không cộng thêm vào tần suất hệ thống | LICHHEN | Đ-G | 64 (GIẢ ĐỊNH) / 505 / 15.156 |

Bảng 3 là ma trận tham chiếu truy vấn/quan hệ (transaction/table cross-reference matrix) của 12 truy vấn (hàng là quan hệ, cột là Q01 đến Q12). Ký hiệu: I thêm, R đọc, U sửa, D xóa; ô ghép như R,U.

**Bảng 3. Ma trận tham chiếu truy vấn/quan hệ của KB07**

| Quan hệ | 01 | 02 | 03 | 04 | 05 | 06 | 07 | 08 | 09 | 10 | 11 | 12 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| LICHHEN | R | | | R | | | | | | | R | R,U |
| LICHSU_CONGTAC | | R | | R | | | | R | R,U | I | R | |
| NHANVIEN | | | | | R | | | | | | | |
| CHINHANH | | | | | R | | | | | | | |
| TH_HOAHONG_THANG | | | | | | D,I | R | | | | | |

Nhận xét Bảng 3. LICHSU_CONGTAC được tham chiếu bởi 6 trên 12 truy vấn (Q02, Q04, Q08, Q09, Q10, Q11) và là quan hệ duy nhất có đủ I, R, U, nên khóa chính của nó quyết định chi phí của đa số truy vấn. LICHHEN được tham chiếu bởi 4 truy vấn (Q01, Q04, Q11, Q12) và có khối lượng cập nhật lớn nhất (Q12). NHANVIEN (168 dòng) và CHINHANH (12 dòng) chỉ đọc một lần mỗi đợt để hiển thị. TH_HOAHONG_THANG là quan hệ duy nhất bị xóa và thêm trong cùng một đợt (Q06), nên khóa chính cần cho phép xóa theo kỳ. Q03 chạy trên kết quả trung gian của Q01–Q02. Q07 ở Base thay TH_HOAHONG_THANG bằng LICHHEN và LICHSU_CONGTAC (chạy lại Q01–Q03); ma trận ghi theo bản Opt.

## 3. Tổng hợp truy cập theo bảng

Bảng 4 tổng hợp số lượt truy cập mỗi ngày theo bảng (phần mở rộng ngoài mẫu của slide 27, đơn vị ngày, để so tải đọc với tải ghi; bảng truy xuất theo giờ nằm ở Bảng 18), tính cho ngày chốt kỳ, theo tần suất ngày ở Bảng 2 (Q09 và Q10 lấy bình quân 6/30 = 0,2 lượt/ngày). Q11 không tính vì chỉ dùng đối chứng. Q03 không đọc bảng gốc.

**Bảng 4. Số lượt truy cập theo bảng mỗi ngày**

| Bảng | Số lượt đọc/ngày | Số lượt ghi/ngày | Số lượt Đ/G/ngày |
|---|---|---|---|
| LICHHEN | 2 (Q01, Q04) | 0 | 505 (Q12) |
| LICHSU_CONGTAC | 26 (Q02, Q04, Q08: 1 + 1 + 24) | 0,2 (Q10) | 0,2 (Q09) |
| NHANVIEN | 1 (Q05) | 0 | 0 |
| CHINHANH | 1 (Q05) | 0 | 0 |
| TH_HOAHONG_THANG | 24 (Q07) | 1 (Q06) | 0 |

Nhận xét Bảng 4. LICHHEN có 507 lượt/ngày chỉ vì Q12 (505 lần cập nhật/ngày, thuộc KB02); phần chủ động của KB07 trên LICHHEN là 2 lượt/ngày chốt, nhưng mỗi lượt Q01 và Q02 chạm tới 15.156 dòng, nên khối lượng thực nằm ở một đợt mỗi tháng. LICHSU_CONGTAC có 26,4 lượt/ngày, hầu hết là đọc (Q08), phù hợp với khóa chính hiện có, không cần thêm chỉ mục. Ở Base, Q07 chạy lại Q01–Q03, thêm 24 lượt đọc LICHHEN và 24 lượt đọc LICHSU_CONGTAC mỗi ngày, mỗi lượt tốn bằng một đợt; đây là cơ sở của quyết định lưu kết quả vào TH_HOAHONG_THANG (xem mục 4 Phần II).

## 4. Kết quả mong đợi

Bảng 5 nêu dữ liệu kiểm thử đề xuất và kết quả mong đợi. Dữ liệu dựa trên dữ liệu đã nạp (`LICHHEN.csv`, `LICHSU_CONGTAC.csv`): 8 PT chuyển chi nhánh lúc 16/11/2026 10:00, có buổi hoàn thành trước, đúng và sau mốc chuyển (NV007 có ba lịch fixture 15–17/11, xem `FIXTURE_HUONG_DAN.md`).

**Bảng 5. Dữ liệu kiểm thử và kết quả mong đợi**

| Dữ liệu kiểm thử đề xuất | Kết quả mong đợi | Chỉ tiêu kiểm chứng |
|---|---|---|
| 8 PT chuyển chi nhánh ngày 16/11/2026 10:00; mỗi PT có buổi hoàn thành trước, đúng và sau mốc chuyển t | Buổi trước t tính cho chi nhánh cũ; buổi từ t trở đi tính cho chi nhánh mới | Số buổi theo từng (PT, chi nhánh công tác) khớp tính tay trên tập nhỏ |
| Buổi có ThoiGianBatDau đúng bằng mốc t của một PT | Thuộc chi nhánh mới, vì khoảng gồm đầu, không gồm cuối | Không buổi nào bị tính hai lần hoặc không được tính |
| Buổi Hủy, buổi Đã đặt trong kỳ | Không nằm trong số buổi | SoBuoi chỉ gồm TrangThai = N'Đã hoàn thành' |
| Một PT thử nghiệm bị thiếu khoảng công tác cho một buổi | Buổi được liệt kê "chưa đủ căn cứ phân bổ"; không gán chi nhánh hiện tại | Q04 trả đúng buổi đó; không có dòng chi nhánh hiện tại thay thế |
| Một PT thử nghiệm có hai khoảng chồng lấn, chèn khi tạm tắt trigger trong môi trường thử (GIẢ ĐỊNH) | Buổi nằm trong phần chồng lấn được liệt kê "chưa đủ căn cứ" | Q04 trả buổi có số khoảng khớp > 1; Q03 không cộng trùng buổi đó |
| Toàn bộ kỳ tháng 11/2026 (15.156 buổi hoàn thành) | Tổng buổi theo chi nhánh công tác cộng buổi thiếu căn cứ bằng tổng buổi hoàn thành | Σ SoBuoi + số buổi thiếu căn cứ = 15.156 (số buổi thiếu căn cứ kỳ vọng 0) |
| @DonGiaBuoi = 100.000 (GIẢ ĐỊNH) | TienHoaHong = SoBuoi × 100.000; nếu không có buổi thiếu căn cứ, tổng toàn kỳ = 15.156 × 100.000 = 1.515.600.000 VNĐ | Tổng TienHoaHong khớp |
| Cách tính sai Q11 (chi nhánh hiện tại) so với Q03 | Hai kết quả khác nhau ở đúng các PT đã chuyển chi nhánh; giống nhau ở các PT còn lại | Danh sách PT khác biệt = tập 8 PT chuyển ngày 16/11 (64 PT chuyển từ tháng 7/2026 không khác biệt vì đã ở chi nhánh mới cả kỳ) |
| Chạy lại đợt cho cùng kỳ hai lần liên tiếp | Kết quả thay thế, không nhân đôi | Số dòng và tổng TienHoaHong của kỳ không đổi sau lần chạy thứ hai |
| Điều chuyển chồng lấn, điều chuyển hợp lệ (ca (b), (f) của P2.01) | Chồng lấn bị từ chối với lỗi 50030; điều chuyển đóng khoảng cũ và mở khoảng mới tại cùng t thành công | `sql/tests/P2.01_kiem_tra_LG30.sql` in PASS |
| Bản Opt so với bản Base trên cùng dữ liệu | Hai tập kết quả bằng nhau | EXCEPT hai chiều trả 0 dòng |

---

# Phần II. Phân tích truy vấn mức vật lý (P1.08)

Phân tích dùng khối lượng dữ liệu (KL, data volume) mục tiêu P0.06; các truy vấn và tần suất được xác định ở Phần I. Độ chọn lọc s (selectivity) = số dòng thỏa điều kiện / tổng số dòng N × 100%. Số dòng thỏa điều kiện không đồng nhất với số dòng đọc vật lý; các giá trị là ước lượng trước thực nghiệm.

Khối lượng dữ liệu dùng trong phân tích: LICHHEN N = 72.000; LICHSU_CONGTAC N = 240 (168 khoảng đang mở, 72 khoảng đã đóng; bình quân 240/168 ≈ 1,43 khoảng mỗi nhân viên); NHANVIEN N = 168 (ChucVu: 96 PT, 36 Bán hàng, 24 Lễ tân, 12 Quản lý); CHINHANH N = 12. Bảng dẫn xuất TH_HOAHONG_THANG chưa có trong GĐ1. Sau khi chạy bốn kỳ 08 đến 11/2026 (LICHHEN có buổi hoàn thành từ 04/08 đến 30/11), mỗi kỳ 08, 09, 10 có 96 dòng (72 PT chuyển từ tháng 7/2026 chỉ ở một chi nhánh trong kỳ) và kỳ 11 có 104 dòng (96 PT cộng 8 PT chuyển lúc 16/11), nên N = 3 × 96 + 104 = 392 dòng (tính từ dữ liệu nạp).

Bảng 5.1 nêu khối lượng dữ liệu (KL) của từng bảng và Bảng 5.2 nêu (min, trung bình, max) trên từng cạnh PK–FK mà KB07 đi qua, làm dữ liệu cho Hình 2. Số trung bình lấy từ khối lượng của nhóm; min và max là số đo trên dữ liệu đã nạp (P2.07).

**Bảng 5.1. Khối lượng dữ liệu (KL) của KB07**

| Bảng | KL (N) | Ghi chú |
|---|---|---|
| LICHHEN | 72.000 | 04/08 đến 02/12/2026: 57.520 Đã hoàn thành, 14.380 Hủy, 100 Đã đặt; tháng 11/2026 có 15.156 buổi hoàn thành |
| LICHSU_CONGTAC | 240 | 168 đang mở, 72 đã đóng; bình quân 240 / 168 ≈ 1,43 khoảng mỗi nhân viên |
| NHANVIEN | 168 | Trong đó 96 PT (ChucVu: PT 96, Bán hàng 36, Lễ tân 24, Quản lý 12) |
| CHINHANH | 12 | 12 chi nhánh |
| TH_HOAHONG_THANG | 392 | 3 kỳ × 96 + 1 kỳ × 104 dòng (08 đến 11/2026); bảng dẫn xuất |

**Bảng 5.2. (min, trung bình, max) trên cạnh PK–FK của KB07**

| Cạnh (PK → FK) | Đại lượng | (min; tb; max) | Căn cứ |
|---|---|---|---|
| NHANVIEN.MaNhanVien → LICHSU_CONGTAC.MaNhanVien | Khoảng công tác của một nhân viên | (1; 1,43; 2) | tb = 240 / 168; min 1 theo LG31 (mỗi nhân viên có ít nhất một khoảng); max 2 đo trên `LICHSU_CONGTAC.csv` (96 nhân viên 1 khoảng, 72 PT 2 khoảng) |
| CHINHANH.MaCN → LICHSU_CONGTAC.MaCN | Khoảng công tác của một chi nhánh | (20; 20; 20) | tb = 240 / 12; mỗi chi nhánh đúng 20 khoảng (đo) |
| NHANVIEN.MaNhanVien → LICHHEN.MaPT | Lịch hẹn của một PT trong 120 ngày | (721; 750; 782) | tb = 72.000 / 96; min, max đo. Buổi hoàn thành tháng 11/2026: (143; 157,9; 175), tb = 15.156 / 96 |
| CHINHANH.MaCN → LICHHEN.MaCN | Lịch hẹn của một chi nhánh trong 120 ngày | (5.958; 6.000; 6.058) | tb = 72.000 / 12; min, max đo |
| LICHHEN → LICHSU_CONGTAC (nối theo khoảng ở Q02) | Khoảng công tác khớp một buổi | (0; 1; 1) | LG30 (không chồng lấn) nên tối đa 1; 0 chỉ khi thiếu căn cứ (Q04); đo: cả 57.520 buổi hoàn thành khớp đúng 1 khoảng, Q04 = 0 dòng |
| NHANVIEN.MaNhanVien → TH_HOAHONG_THANG.MaPT | Dòng kết quả của một PT trong một kỳ | (1; 1,08; 2) | Kỳ tháng 11/2026: 104 dòng / 96 PT; 8 PT chuyển lúc 16/11 có 2 dòng, 88 PT có 1 dòng |
| CHINHANH.MaCN → TH_HOAHONG_THANG.MaCNCongTac | Dòng kết quả của một chi nhánh trong một kỳ | (8; 8,7; 9) | Kỳ tháng 11/2026: 104 / 12; đo: 4 chi nhánh 8 dòng, 8 chi nhánh 9 dòng |

## 1. Mẫu phân tích truy vấn

Bảng 6 đến Bảng 17 là mẫu phân tích truy vấn (transaction analysis form, Chap07 slide 27) của KB07-Q01 đến KB07-Q12. Mỗi bảng ghi tần suất (cao điểm/giờ, ngày, tháng), SQL tóm tắt, điều kiện, thuộc tính kết, sắp xếp, gom nhóm, hàm xây dựng, cập nhật ("–" nếu không có), số dòng ước tính, độ chọn lọc và đề xuất; đồ thị đường truy xuất của cả kịch bản là Hình 2.

**KB07-Q01 – Lấy buổi PT hoàn thành trong kỳ**

**Bảng 6. Mẫu phân tích KB07-Q01**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHHEN / Đ / 1 / 1 / 1 (đợt) |
| SQL tóm tắt | `SELECT MaLichHen, MaPT, MaCN, ThoiGianBatDau FROM LICHHEN WHERE TrangThai = N'Đã hoàn thành' AND ThoiGianBatDau >= @Tu AND ThoiGianBatDau < @Den [AND MaPT = @MaPT]` |
| Điều kiện lọc | TrangThai = N'Đã hoàn thành' AND ThoiGianBatDau >= @Tu AND ThoiGianBatDau < @Den [AND MaPT = @MaPT] |
| Thuộc tính kết | – (MaPT dùng nối ở Q02) |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | TrangThai, ThoiGianBatDau, MaPT, MaCN (và MaLichHen) |
| Số dòng ước tính | Cả công ty: 15.156 / 72.000. Một PT: 15.156 / 96 ≈ 158 dòng / 72.000 |
| Độ chọn lọc | Cả công ty: s = 15.156 / 72.000 × 100% = 21,05%. Một PT: s = 157,9 / 72.000 × 100% = 0,22% (0,2193%). Riêng điều kiện khoảng thời gian: 18.820 / 72.000 = 26,14% (15.156 Đã hoàn thành + 3.664 Hủy) |
| Đề xuất index/partition | Chỉ mục có lọc `IX_LICHHEN_ThoiGianBatDau` (khóa ThoiGianBatDau) `WHERE TrangThai = N'Đã hoàn thành'` INCLUDE (MaPT, MaCN); không partition. Xem mục 2. |

**KB07-Q02 – Ghép nơi công tác tại thời điểm dạy**

**Bảng 7. Mẫu phân tích KB07-Q02**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHSU_CONGTAC / Đ / 1 / 1 / 1 (đợt); 15.156 lần dò mỗi đợt |
| SQL tóm tắt | `FROM LICHHEN l LEFT JOIN LICHSU_CONGTAC lc ON lc.MaNhanVien = l.MaPT AND lc.ThoiDiemBatDau <= l.ThoiGianBatDau AND (lc.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < lc.ThoiDiemKetThuc)` |
| Điều kiện lọc | lc.MaNhanVien = l.MaPT AND lc.ThoiDiemBatDau <= l.ThoiGianBatDau AND (lc.ThoiDiemKetThuc IS NULL OR l.ThoiGianBatDau < lc.ThoiDiemKetThuc) |
| Thuộc tính kết | l.MaPT = lc.MaNhanVien (nối theo khoảng thời gian, không phải nối PK–FK thuần) |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | MaNhanVien, ThoiDiemBatDau, ThoiDiemKetThuc, MaCN |
| Số dòng ước tính | Mỗi lần dò khớp 1 dòng / 240; số dòng xét ≈ 1,43 (240 / 168) |
| Độ chọn lọc | s = 1 / 240 × 100% = 0,42% (0,4167%) |
| Đề xuất index/partition | PK clustered (MaNhanVien, ThoiDiemBatDau) đã phục vụ: seek theo MaNhanVien rồi duyệt tối đa vài khoảng của nhân viên đó. Không tạo thêm chỉ mục. |

**KB07-Q03 – Gom theo PT và chi nhánh công tác**

**Bảng 8. Mẫu phân tích KB07-Q03**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | (kết quả Q01–Q02) / Đ / 1 / 1 / 1 (đợt) |
| SQL tóm tắt | `SELECT l.MaPT, lc.MaCN, COUNT(*), SUM(CASE WHEN l.MaCN <> lc.MaCN THEN 1 ELSE 0 END) ... GROUP BY l.MaPT, lc.MaCN`; TienHoaHong = SoBuoi × @DonGiaBuoi |
| Điều kiện lọc | Không áp dụng điều kiện lọc; GROUP BY l.MaPT, lc.MaCN, tổng hợp SoBuoi, SoBuoiDayNoiKhac (l.MaCN <> lc.MaCN), TienHoaHong |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | l.MaPT, lc.MaCN |
| Hàm xây dựng | `COUNT(*)`, `SUM(CASE ...)`; SoBuoi × @DonGiaBuoi |
| Cập nhật | – |
| Cột truy cập | MaPT, MaCN của LICHSU_CONGTAC, MaCN của LICHHEN |
| Số dòng ước tính | Đầu vào 15.156 dòng; đầu ra 104 nhóm (96 PT cộng 8 PT chuyển chi nhánh lúc 16/11/2026) |
| Độ chọn lọc | Không áp dụng (phép gom). Mức nén 15.156 / 104 ≈ 146 dòng nguồn mỗi nhóm |
| Đề xuất index/partition | Không có chỉ mục riêng; làm trên kết quả trung gian của Q01–Q02 trong bộ nhớ. |

**KB07-Q04 – Liệt kê buổi thiếu hoặc chồng lấn căn cứ**

**Bảng 9. Mẫu phân tích KB07-Q04**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHHEN, LICHSU_CONGTAC / Đ / 1 / 1 / 1 (đợt) |
| SQL tóm tắt | `SELECT l.MaLichHen ... GROUP BY l.MaLichHen HAVING COUNT(lc.MaNhanVien) = 0 OR COUNT(lc.MaNhanVien) > 1` |
| Điều kiện lọc | Số khoảng công tác khớp ThoiGianBatDau của buổi bằng 0 hoặc lớn hơn 1 |
| Thuộc tính kết | Như Q02 (l.MaPT = lc.MaNhanVien theo khoảng) |
| Sắp xếp | – |
| Gom nhóm | l.MaLichHen |
| Hàm xây dựng | `COUNT` (đếm số khoảng khớp; có thể dùng `COUNT OVER`) |
| Cập nhật | – |
| Cột truy cập | MaLichHen, MaPT, ThoiGianBatDau; MaNhanVien, ThoiDiemBatDau, ThoiDiemKetThuc |
| Số dòng ước tính | 0 / 15.156 (đo: mọi buổi hoàn thành của dữ liệu nạp khớp đúng 1 khoảng; các buổi cài thêm để kiểm thử sẽ cho thêm vài dòng) |
| Độ chọn lọc | s = 0 / 15.156 × 100% ≈ 0% |
| Đề xuất index/partition | Dùng chung đường truy cập với Q01–Q02 (có thể tính cùng một lượt ghép bằng COUNT OVER); không thêm chỉ mục. |

**KB07-Q05 – Lấy tên PT và chi nhánh**

**Bảng 10. Mẫu phân tích KB07-Q05**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | NHANVIEN, CHINHANH / Đ / 1 / 1 / 1 (đợt) |
| SQL tóm tắt | `SELECT MaNhanVien, HoTen FROM NHANVIEN WHERE MaNhanVien IN (...)`; `SELECT MaCN, TenCN FROM CHINHANH WHERE MaCN IN (...)` |
| Điều kiện lọc | NHANVIEN.MaNhanVien nằm trong tập PT của kết quả; CHINHANH.MaCN nằm trong tập chi nhánh của kết quả |
| Thuộc tính kết | MaPT của kết quả với NHANVIEN.MaNhanVien; MaCN công tác với CHINHANH.MaCN |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | MaNhanVien, HoTen; MaCN, TenCN |
| Số dòng ước tính | NHANVIEN: 96 / 168; CHINHANH: 12 / 12 |
| Độ chọn lọc | NHANVIEN: s = 96 / 168 × 100% = 57,14%; CHINHANH: s = 12 / 12 × 100% = 100% |
| Đề xuất index/partition | Tra theo PK; hai bảng nhỏ (168 và 12 dòng), không tạo thêm chỉ mục. |

**KB07-Q06 – Ghi kết quả đợt**

**Bảng 11. Mẫu phân tích KB07-Q06**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | TH_HOAHONG_THANG / G (DELETE kỳ rồi INSERT) / 1 / 1 / 1 (đợt) |
| SQL tóm tắt | `DELETE FROM TH_HOAHONG_THANG WHERE Thang = @Tu`, rồi `INSERT ... SELECT` từ kết quả Q03 |
| Điều kiện lọc | Phần DELETE: Thang = @Tu. Phần INSERT: không áp dụng điều kiện lọc |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | DELETE rồi INSERT toàn bộ cột của TH_HOAHONG_THANG (không UPDATE) |
| Cột truy cập | Thang, MaPT, MaCNCongTac (khóa); SoBuoi, SoBuoiDayNoiKhac, DonGiaBuoi, TienHoaHong, MocTinh (khớp `sql/solutions/KB07_02_proc_opt.sql`) |
| Số dòng ước tính | INSERT: 104 dòng ghi (tháng 11/2026); N = 392. DELETE khi chạy lại: 104 / 392 |
| Độ chọn lọc | DELETE: s = 104 / 392 × 100% = 26,53%. INSERT: không áp dụng cho INSERT |
| Đề xuất index/partition | PK clustered (Thang, MaPT, MaCNCongTac) vừa là khóa vừa cho phép xóa theo kỳ bằng range seek; không partition. |

**KB07-Q07 – Xem hoa hồng**

**Bảng 12. Mẫu phân tích KB07-Q07**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | TH_HOAHONG_THANG (Opt) / LICHHEN, LICHSU_CONGTAC (Base) / Đ / 4 (GIẢ ĐỊNH) / 24 / 720 |
| SQL tóm tắt | Opt: `SELECT ... FROM TH_HOAHONG_THANG WHERE Thang = @Ky [AND MaPT = @MaPT]`; Base: chạy lại Q01 đến Q03 |
| Điều kiện lọc | Thang = @Ky [AND MaPT = @MaPT] |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – (Base: như Q03) |
| Hàm xây dựng | – (Base: như Q03) |
| Cập nhật | – |
| Cột truy cập | Thang, MaPT, MaCNCongTac, SoBuoi, TienHoaHong |
| Số dòng ước tính | Bản Opt: cả kỳ 104 / 392; một PT 1 đến 2 / 392. Bản Base: 15.156 / 72.000 (chạy lại Q01–Q03) |
| Độ chọn lọc | Bản Opt: cả kỳ s = 104 / 392 × 100% = 26,53%; một PT s = 1 / 392 × 100% = 0,26% đến 2 / 392 × 100% = 0,51%. Bản Base: s = 15.156 / 72.000 × 100% = 21,05% |
| Đề xuất index/partition | Dùng PK clustered của TH_HOAHONG_THANG (tiền tố Thang, MaPT); không thêm chỉ mục. |

**KB07-Q08 – Tra nơi công tác tại thời điểm t**

**Bảng 13. Mẫu phân tích KB07-Q08**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHSU_CONGTAC / Đ / 4 (GIẢ ĐỊNH) / 24 / 720 |
| SQL tóm tắt | `SELECT MaCN FROM LICHSU_CONGTAC WHERE MaNhanVien = @nv AND ThoiDiemBatDau <= @t AND (ThoiDiemKetThuc IS NULL OR @t < ThoiDiemKetThuc)` |
| Điều kiện lọc | MaNhanVien = @nv AND ThoiDiemBatDau <= @t AND (ThoiDiemKetThuc IS NULL OR @t < ThoiDiemKetThuc) |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | – |
| Cột truy cập | MaNhanVien, ThoiDiemBatDau, ThoiDiemKetThuc, MaCN |
| Số dòng ước tính | 1 / 240 |
| Độ chọn lọc | s = 1 / 240 × 100% = 0,42% (0,4167%) |
| Đề xuất index/partition | PK clustered (MaNhanVien, ThoiDiemBatDau) chính là chỉ mục "theo nhân viên, thời gian" mà P3.06 yêu cầu; không tạo thêm. |

**KB07-Q09 – Đóng khoảng công tác cũ**

**Bảng 14. Mẫu phân tích KB07-Q09**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHSU_CONGTAC / Đ-G / 1 (GIẢ ĐỊNH) / 0,2 / 6 |
| SQL tóm tắt | `UPDATE LICHSU_CONGTAC SET ThoiDiemKetThuc = @t WHERE MaNhanVien = @nv AND ThoiDiemKetThuc IS NULL` |
| Điều kiện lọc | MaNhanVien = @nv AND ThoiDiemKetThuc IS NULL |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | ThoiDiemKetThuc |
| Cột truy cập | MaNhanVien, ThoiDiemKetThuc (cập nhật) |
| Số dòng ước tính | 1 / 240 |
| Độ chọn lọc | s = 1 / 240 × 100% = 0,42%. Riêng điều kiện ThoiDiemKetThuc IS NULL: 168 / 240 = 70% (đo: 168 khoảng đang mở, mỗi nhân viên đúng một), nên điều kiện này phải đi kèm MaNhanVien |
| Đề xuất index/partition | PK clustered (MaNhanVien, ThoiDiemBatDau) và chỉ mục unique có lọc `UX_LICHSU_CONGTAC_MaNhanVien_DangMo` (WHERE ThoiDiemKetThuc IS NULL) đã có trong DDL làm ràng buộc LG30; không tạo thêm. |

**KB07-Q10 – Mở khoảng công tác mới**

**Bảng 15. Mẫu phân tích KB07-Q10**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHSU_CONGTAC / G / 1 (GIẢ ĐỊNH) / 0,2 / 6 |
| SQL tóm tắt | `INSERT INTO LICHSU_CONGTAC (MaNhanVien, ThoiDiemBatDau, ThoiDiemKetThuc, MaCN) VALUES (@nv, @t, NULL, @MaCNMoi)` |
| Điều kiện lọc | INSERT; không áp dụng điều kiện lọc |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | INSERT một dòng (toàn bộ cột); trigger LG30 đọc thêm các khoảng của cùng nhân viên |
| Cột truy cập | MaNhanVien, ThoiDiemBatDau, ThoiDiemKetThuc (NULL), MaCN |
| Số dòng ước tính | 1 dòng ghi; N = 240. Trigger trg_LICHSU_CONGTAC_KhongChongLan đọc thêm các khoảng của cùng nhân viên (≈ 1,43 dòng) |
| Độ chọn lọc | Không áp dụng cho INSERT |
| Đề xuất index/partition | Không thêm chỉ mục; kiểm tra chồng lấn dựa vào PK (seek theo MaNhanVien). Chi phí ghi cố định, bảng nhỏ. |

**KB07-Q11 – Đối chứng cách tính sai (chi nhánh hiện tại)**

**Bảng 16. Mẫu phân tích KB07-Q11**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHHEN, LICHSU_CONGTAC / Đ / chỉ dùng chứng minh (P3.06); không cộng vào tải hệ thống |
| SQL tóm tắt | `SELECT l.MaPT, lc.MaCN, COUNT(*) FROM LICHHEN l JOIN LICHSU_CONGTAC lc ON lc.MaNhanVien = l.MaPT AND lc.ThoiDiemKetThuc IS NULL WHERE (như Q01) GROUP BY l.MaPT, lc.MaCN` |
| Điều kiện lọc | LICHHEN: như Q01; LICHSU_CONGTAC: lc.MaNhanVien = l.MaPT AND lc.ThoiDiemKetThuc IS NULL |
| Thuộc tính kết | l.MaPT = lc.MaNhanVien AND lc.ThoiDiemKetThuc IS NULL |
| Sắp xếp | – |
| Gom nhóm | l.MaPT, lc.MaCN |
| Hàm xây dựng | `COUNT(*)` |
| Cập nhật | – |
| Cột truy cập | TrangThai, ThoiGianBatDau, MaPT; MaNhanVien, ThoiDiemKetThuc, MaCN |
| Số dòng ước tính | LICHHEN: 15.156 / 72.000. Mỗi lần dò khoảng đang mở: 1 / 240. Toàn bộ khoảng đang mở của PT: 96 / 240 |
| Độ chọn lọc | LICHHEN: s = 15.156 / 72.000 × 100% = 21,05%. Mỗi lần dò: s = 1 / 240 × 100% = 0,42%. Toàn bộ khoảng đang mở của PT: s = 96 / 240 × 100% = 40% |
| Đề xuất index/partition | Dùng lại `IX_LICHHEN_ThoiGianBatDau` và `UX_LICHSU_CONGTAC_MaNhanVien_DangMo`; không thêm chỉ mục. |

**KB07-Q12 – Xác nhận buổi hoàn thành (ghi nền)**

**Bảng 17. Mẫu phân tích KB07-Q12**

| Hạng mục | Nội dung |
|---|---|
| Bảng / thao tác / tần suất | LICHHEN / Đ-G / 64 (GIẢ ĐỊNH) / 505 / 15.156 |
| SQL tóm tắt | `UPDATE LICHHEN SET TrangThai = N'Đã hoàn thành', MocXacNhanKQ = @moc WHERE MaLichHen = @id [AND TrangThai = (trạng thái hiện tại)]` |
| Điều kiện lọc | MaLichHen = @id (UPDATE TrangThai, MocXacNhanKQ) |
| Thuộc tính kết | – |
| Sắp xếp | – |
| Gom nhóm | – |
| Hàm xây dựng | – |
| Cập nhật | TrangThai, MocXacNhanKQ |
| Cột truy cập | MaLichHen, TrangThai, MocXacNhanKQ |
| Số dòng ước tính | 1 / 72.000 |
| Độ chọn lọc | s = 1 / 72.000 × 100% = 0,0014% |
| Đề xuất index/partition | Tra theo PK. Lưu ý chi phí bảo trì: khi TrangThai chuyển sang Đã hoàn thành, dòng được thêm vào chỉ mục có lọc `IX_LICHHEN_ThoiGianBatDau`, tức 505 thao tác chỉ mục mỗi ngày. Không áp dụng partition. |

Hình 2 là đồ thị đường truy xuất dữ liệu (transaction usage map, Chap07 slide 25–26) của KB07. **[Chèn hình đồ thị đường truy xuất — phải ghi KL từng bảng (Bảng 5.1) và (min, tb, max) từng cạnh PK–FK (Bảng 5.2); Hoàng vẽ]**. Bảng 18 là bảng truy xuất: cột "Trên truy vấn" là số dòng mỗi lần thực thi; cột "Cao điểm/giờ" là số dòng mỗi giờ cao điểm theo tần suất giờ cao điểm GIẢ ĐỊNH ở Bảng 2; cột "Trung bình/giờ" = số dòng × số lượt/ngày ÷ 17 giờ hoạt động (06:00–23:00 theo `CHINHANH.csv`, như KB05, KB06), làm tròn lên; riêng các truy vấn của đợt (1 lần/tháng) chia cho 30 ngày × 17 giờ = 510 giờ. Dòng 14 (Q07 ở Base, chạy lại Q01 đến Q03) được thêm để có tổng cộng của Base. Dòng Tổng cộng cộng các dòng đã làm tròn; dòng 3, 4 (dùng lại kết quả của Q01, Q02) và dòng 12 (Q11, không thuộc tải) không được cộng; dòng Đ-G tính vào ghi.

**Bảng 18. Bảng truy xuất (số dòng truy xuất)**

| STT | Quan hệ | Truy vấn | Loại | Trên truy vấn | Trung bình/giờ | Cao điểm/giờ |
|---|---|---|---|---|---|---|
| 1 | LICHHEN | Q01 | Đ | 15.156 | 30 | 15.156 (1 đợt) |
| 2 | LICHSU_CONGTAC | Q02 | Đ | 15.156 dòng khớp (≈ 21.651 dòng xét) | 30 | 15.156 (1 đợt) |
| 3 | (kết quả Q01–Q02) | Q03 | Đ | 15.156 vào, 104 ra | 30 | 15.156 (1 đợt) |
| 4 | LICHHEN, LICHSU_CONGTAC | Q04 | Đ | 15.156 (dùng chung lượt ghép Q02) | 30 | 15.156 (1 đợt) |
| 5 | NHANVIEN | Q05 | Đ | 96 | 0,2 | 96 (1 đợt) |
| 6 | CHINHANH | Q05 | Đ | 12 | 0,02 | 12 (1 đợt) |
| 7 | TH_HOAHONG_THANG | Q06 | G | 104 dòng ghi (cộng 104 dòng xóa nếu chạy lại) | 0,2 | 104 (1 đợt) |
| 8 | TH_HOAHONG_THANG | Q07 (Opt) | Đ | 104 (cả kỳ); 1 đến 2 (một PT) | 147 | 416 (4 lượt × 104) |
| 9 | LICHSU_CONGTAC | Q08 | Đ | 1 | 1,4 | 4 (4 lượt × 1) |
| 10 | LICHSU_CONGTAC | Q09 | Đ-G | 1 | 0,01 | 1 |
| 11 | LICHSU_CONGTAC | Q10 | G | 1 | 0,01 | 1 |
| 12 | LICHHEN, LICHSU_CONGTAC | Q11 | Đ | 15.156 | 0 | 0 (không thuộc tải hệ thống) |
| 13 | LICHHEN | Q12 | Đ-G | 1 | 30 | 64 (64 lượt × 1) |
| 14 | LICHHEN, LICHSU_CONGTAC | Q07 (Base) | Đ | 15.156 mỗi quan hệ (chạy lại Q01 đến Q03) | 21.397 mỗi quan hệ | 60.624 mỗi quan hệ (4 lượt × 15.156) |
| **Tổng cộng truy xuất** | Base, đọc (dòng 1, 2, 5, 6, 9, 14) | – | Đ | – | 42.856 | 151.672 |
| **Tổng cộng truy xuất** | Base, ghi (dòng 10, 11, 13) | – | G | – | 30,02 | 66 |
| **Tổng cộng truy xuất** | Opt, đọc (dòng 1, 2, 5, 6, 8, 9) | – | Đ | – | 209 | 30.840 |
| **Tổng cộng truy xuất** | Opt, ghi (dòng 7, 10, 11, 13) | – | G | – | 30,22 | 170 |

Số dòng xét ở dòng 2 tính bằng 15.156 × 240 / 168 = 15.156 × 1,4286 ≈ 21.651. Bảng 18 cho thấy KB07 có hai cực: một đợt hằng tháng truy xuất khoảng 15.156 dòng (Q01 đến Q04), và các truy vấn tương tác chỉ truy xuất 1 đến vài chục dòng (Q05, Q08 đến Q10, Q12). Phân tích chỉ mục vì thế tập trung vào đường truy cập của Q01, nơi duy nhất chạm đến bảng lớn LICHHEN theo khoảng thời gian. Ở trung bình/giờ, việc Q07 chạy lại Q01 đến Q03 ở Base (dòng 14) đưa tổng đọc lên 42.856 dòng so với 209 dòng ở Opt; đây là cơ sở của quyết định lưu TH_HOAHONG_THANG.

## 2. Thiết kế chỉ mục và phân hoạch ngang theo khoảng khóa

Bảng 19 trình bày đề xuất chỉ mục và phân hoạch, áp dụng các nguyên tắc: chỉ lập chỉ mục trên bảng lớn; cột khóa có hơn 100 giá trị phân biệt (dưới 30 thì không nên); ưu tiên khóa ngắn và đơn giản; cân nhắc giá trị NULL; cân nhắc chi phí INSERT/UPDATE/DELETE; phân biệt clustered và nonclustered.

**Bảng 19. Đề xuất chỉ mục và phân hoạch**

| Đối tượng / truy vấn | Đề xuất | Lý do và chi phí |
|---|---|---|
| LICHSU_CONGTAC (Q02, Q08, Q09, Q11) | Giữ PK clustered (MaNhanVien, ThoiDiemBatDau); không tạo thêm chỉ mục | PK đã đúng là chỉ mục "theo nhân viên, thời gian" mà P3.06 yêu cầu. Bảng chỉ có 240 dòng nên theo nguyên tắc chỉ lập chỉ mục trên bảng lớn, không thêm chỉ mục; tạo thêm chỉ mục (MaNhanVien, ThoiDiemBatDau) sẽ trùng PK. Chi phí thêm bằng 0. |
| LICHSU_CONGTAC (LG30, Q09, Q11) | Giữ `UX_LICHSU_CONGTAC_MaNhanVien_DangMo`, unique có lọc `WHERE ThoiDiemKetThuc IS NULL` | Là ràng buộc nghiệp vụ (tối đa một khoảng đang mở mỗi nhân viên), có trong DDL của cả Base và Opt; đồng thời phục vụ tra khoảng đang mở ở Q09 và Q11. Chỉ mục chỉ chứa 168 trên 240 dòng. |
| LICHHEN (Q01) | `IX_LICHHEN_ThoiGianBatDau` trên (ThoiGianBatDau) `WHERE TrangThai = N'Đã hoàn thành'` INCLUDE (MaPT, MaCN) | Q01 cần một range seek theo ThoiGianBatDau (hàng chục nghìn giá trị phân biệt, lớn hơn nhiều so với ngưỡng 100) và lấy đủ cột từ chỉ mục, tránh quét 72.000 dòng. TrangThai chỉ có 3 giá trị (dưới 30) nên không làm cột khóa mà chỉ làm điều kiện lọc. MaPT có 96 giá trị phân biệt, gần ngưỡng 100 và không dùng để tìm kiếm trong đợt toàn công ty, nên để ở INCLUDE. Chỉ mục có lọc không chứa dòng Đã đặt và Hủy nên 600 lịch mới/ngày của KB02 (trạng thái Đã đặt) không phải bảo trì chỉ mục này; chi phí còn lại là 505 thao tác chỉ mục/ngày từ Q12. Nhược điểm: tỷ lệ hoàn thành cao (đo: 79,89% toàn bảng, tức 57.520 / 72.000 dòng nằm trong chỉ mục), nên lợi ích của bộ lọc về kích thước chỉ mục là nhỏ; lợi ích chính là range seek và covering. Truy vấn phải dùng đúng hằng N'Đã hoàn thành' để trình tối ưu hóa chọn được chỉ mục có lọc. |
| LICHHEN (phương án so sánh P3.18) | Dùng chung chỉ mục (MaPT, ThoiGianBatDau) của KB02 (Trung) | Giảm số chỉ mục trên LICHHEN, nhưng đợt toàn công ty phải lọc TrangThai sau seek và đọc các dòng Hủy. Cần hỏi Trung tên và cột chỉ mục của KB02 để tránh trùng; chỉ chốt sau khi đo. |
| TH_HOAHONG_THANG (Q06, Q07) | PK clustered (Thang, MaPT, MaCNCongTac) | Bảng 392 dòng, chỉ cần PK; khóa dẫn bằng Thang cho phép DELETE theo kỳ và đọc theo kỳ bằng range seek. Không thêm chỉ mục. |
| NHANVIEN, CHINHANH (Q05) | Không thêm chỉ mục | 168 và 12 dòng, tra theo PK. |
| Phân hoạch | Không đề xuất phân hoạch cho KB07 | LICHHEN chỉ 72.000 dòng và truy vấn theo kỳ đã được phục vụ bằng range seek; LICHSU_CONGTAC (240 dòng) và TH_HOAHONG_THANG (392 dòng) quá nhỏ. |

SQL Server chỉ dùng chỉ mục B-tree cho bảng trên đĩa; KB07 không dùng hash index. Bảng dẫn xuất TH_HOAHONG_THANG dùng clustered index trên PK (Chap07 slide 28–30). KB07 không dùng phân hoạch ngang theo khoảng khóa (key range partitioning, slide 45) cũng không dùng phân hoạch dọc. Chỉ mục có lọc và INCLUDE là mở rộng của SQL Server, ngoài slide.

Bảng 19.1 đối chiếu từng chỉ mục đề xuất với tám hướng dẫn chọn chỉ mục (Chap07 slide 32): G1 bảng lớn; G2 chỉ mục PK; G3 cột tìm kiếm, sắp xếp, gom nhóm; G4 trên 100 giá trị phân biệt (không với dưới 30); G5 giới hạn số chỉ mục; G6 nén khi giá trị dài; G7 NULL không được tham chiếu từ chỉ mục; G8 nhiều chỉ mục cho CSDL ít đổi, hạn chế cho CSDL nhiều biến động.

**Bảng 19.1. Đối chiếu tám hướng dẫn chọn chỉ mục (KB07)**

| Chỉ mục | G1 | G2 | G3 | G4 | G5 | G6 | G7 | G8 | Ghi chú |
|---|---|---|---|---|---|---|---|---|---|
| `IX_LICHHEN_ThoiGianBatDau` | Đạt (72.000) | n/a | Đạt | Đạt | Chờ xác nhận | n/a | Đạt | Đạt | G1: s = 20% (Q01 cả công ty), 0,21% (một PT). G3: range seek theo ThoiGianBatDau. G4: hàng chục nghìn giá trị; TrangThai chỉ 3 giá trị (dưới 30) nên chỉ làm điều kiện lọc; MaPT 96 giá trị chỉ ở INCLUDE. G5: hỏi Trung các chỉ mục KB02 trên LICHHEN. G7: ThoiGianBatDau NOT NULL theo `06_ddl_lichhen_checkin.sql`; bộ lọc loại dòng Đã đặt, Hủy. G8: 600 lịch mới/ngày của KB02 không bảo trì chỉ mục này; còn 505 thao tác/ngày từ Q12. |
| `UX_LICHSU_CONGTAC_MaNhanVien_DangMo` | Ngoại lệ (240 dòng) | n/a | Đạt | n/a | Đạt | n/a | Đặc biệt | Đạt | G1: ngoại lệ vì đây là ràng buộc toàn vẹn LG30 (UNIQUE, slide 13), không phải chỉ mục tối ưu. G3: tra khoảng đang mở ở Q09, Q11. G4: không áp dụng cho ràng buộc (168 giá trị phân biệt). G7: khóa là điều kiện `ThoiDiemKetThuc IS NULL`; chỉ mục có lọc nên NULL được xử lý chủ động. G8: bảng ít ghi (6 điều chuyển/tháng). |
| `PK_LICHSU_CONGTAC` (MaNhanVien, ThoiDiemBatDau), clustered | Lệch (240 dòng, PK bắt buộc) | Đạt | Đạt | n/a | Đạt | n/a | Đạt | Đạt | Không tạo chỉ mục thêm vì (MaNhanVien, ThoiDiemBatDau) đã là PK. |
| `PK_TH_HOAHONG_THANG` (Thang, MaPT, MaCNCongTac), clustered | n/a (392 dòng, PK bắt buộc) | Đạt | Đạt | Ngoại lệ | Đạt | n/a | Đạt | Đạt | G4: Thang chỉ 4 giá trị nhưng khóa ghép với MaPT; là PK nên bắt buộc. Thang dẫn đầu để DELETE và đọc theo kỳ bằng range seek. |

Chỉ mục PK/UNIQUE bảo đảm ràng buộc, được giữ ở cả cấu hình Base và Opt. Không tạo chỉ mục trùng. Cân nhắc số giá trị phân biệt, độ dài khóa, giá trị NULL (ThoiDiemKetThuc NULL là giá trị có nghĩa "đang công tác", được xử lý bằng điều kiện IS NULL và chỉ mục có lọc) và chi phí INSERT/UPDATE/DELETE; chỉ triển khai chỉ mục tùy chọn sau khi đo baseline.

## 3. Cơ chế khóa và giao dịch

Bảng 20 trình bày cơ chế khóa cho các luồng của KB07.

**Bảng 20. Cơ chế khóa và giao dịch**

| Luồng | Mức cô lập | Ghi đồng thời | Tính nguyên tử | Chống xử lý lặp và lỗi | Thứ tự truy cập | Ảnh hưởng từ KB08 |
|---|---|---|---|---|---|---|
| Đợt tổng hợp (Q01–Q06) | SNAPSHOT cho phần đọc | Q12 vẫn cập nhật LICHHEN trong lúc đợt chạy; đợt thấy ảnh dữ liệu tại thời điểm bắt đầu | DELETE kỳ và INSERT kết quả (Q06) trong một giao dịch | `sp_getapplock` (Exclusive, theo giao dịch) với tài nguyên theo kỳ, chặn hai đợt chạy trùng cho cùng kỳ; DELETE trước INSERT nên chạy lại thay thế, không cộng dồn; applock cũng tránh lỗi xung đột cập nhật của SNAPSHOT trên TH_HOAHONG_THANG | LICHHEN, LICHSU_CONGTAC, NHANVIEN, CHINHANH (đọc), rồi TH_HOAHONG_THANG (ghi) | ALLOW_SNAPSHOT_ISOLATION đã bật cho cả CSDL (KB08) nên đợt đọc không bị chặn; đổi lại mỗi dòng bị sửa mang thêm 14 byte phiên bản dòng, ảnh hưởng 505 lần UPDATE LICHHEN mỗi ngày |
| Xem hoa hồng, tra công tác (Q07, Q08) | READ COMMITTED (hoặc SNAPSHOT) | Chỉ đọc; không chặn đợt hoặc điều chuyển nếu dùng SNAPSHOT | Một câu lệnh | Không áp dụng | TH_HOAHONG_THANG hoặc LICHSU_CONGTAC | Có thể dùng SNAPSHOT để không chờ khóa ghi của đợt hoặc điều chuyển |
| Điều chuyển (Q09, Q10) | READ COMMITTED kèm gợi ý khóa | Hai điều chuyển đồng thời cùng một nhân viên phải tuần tự | UPDATE đóng khoảng cũ rồi INSERT khoảng mới trong cùng một giao dịch (LG31) | Đọc khoảng đang mở bằng `WITH (UPDLOCK, HOLDLOCK)` để hai phiên không cùng đóng một khoảng; unique có lọc chặn hai khoảng đang mở; trigger chặn chồng lấn (LG30) | LICHSU_CONGTAC theo MaNhanVien, sau đó trigger đọc cùng nhân viên | Phiên đọc dưới SNAPSHOT không thấy điều chuyển chưa commit; không ảnh hưởng đúng đắn vì LG31 không hồi tố |
| Xác nhận buổi (Q12, nền) | READ COMMITTED | Nhiều phiên cập nhật các buổi khác nhau theo PK; khóa dòng | Một câu lệnh UPDATE | UPDATE có điều kiện trạng thái hiện tại để không xác nhận hai lần | LICHHEN theo MaLichHen | Cần phiên bản dòng cho 505 UPDATE/ngày |

## 4. Dữ liệu dẫn xuất (thuộc tính dẫn xuất, derived attribute)

Bảng 21 trả lời bốn câu hỏi của Chap07 slide 18 cho từng thuộc tính dẫn xuất: thuộc tính nào, công thức tính, lưu hay không, vì sao; cột cuối nêu cơ chế giữ giá trị còn mới. Theo slide 17, lưu thuộc tính dẫn xuất tiết kiệm CPU và thời gian truy cập, giữ được lịch sử, nhưng phải bảo đảm giá trị còn mới. TH_HOAHONG_THANG là dữ liệu dẫn xuất được lưu (không phải phi chuẩn hóa). Ba tiêu chí gộp quan hệ của slide 41 (quan hệ 1–1; quan hệ N–N có thuộc tính không khóa; dữ liệu tham chiếu phía "một" không tham gia quan hệ khác) đã được xét: LICHSU_CONGTAC là thực thể kết hợp N–N giữa NHANVIEN và CHINHANH có thuộc tính không khóa, nhưng không gộp vào NHANVIEN vì mỗi nhân viên có nhiều khoảng công tác theo thời gian (LG30, LG31) và GĐ1 quy định không lặp nơi công tác vào NHANVIEN; không có quan hệ nào được gộp.

**Bảng 21. Dữ liệu dẫn xuất**

| Thuộc tính | Công thức / nguồn | Lưu? | Lý do | Cơ chế giữ giá trị còn mới |
|---|---|---|---|---|
| Nơi công tác tại thời điểm t | Khoảng của LICHSU_CONGTAC thỏa ThoiDiemBatDau <= t AND (ThoiDiemKetThuc IS NULL OR t < ThoiDiemKetThuc) | Không | Thay đổi theo t, tra trực tiếp bằng PK trong 1 seek (Q08). Lưu thêm vào LICHHEN sẽ lặp dữ liệu và dễ lệch khi sửa lịch sử. | Không lưu; tra khi đọc nên luôn mới |
| Chi nhánh hiện tại của PT | Khoảng có ThoiDiemKetThuc IS NULL | Không | Chỉ dùng cho đối chứng (Q11); tra được bằng chỉ mục unique có lọc. Không được dùng để phân bổ hoa hồng (GT12). | Không lưu; tra khi đọc nên luôn mới |
| SoBuoi, SoBuoiDayNoiKhac của PT theo chi nhánh công tác trong kỳ | COUNT các buổi hoàn thành đã ghép khoảng công tác (Q03); SoBuoiDayNoiKhac đếm buổi có l.MaCN <> lc.MaCN | Có, trong TH_HOAHONG_THANG sau khi chốt đợt | Đợt chốt một lần mỗi tháng nhưng kết quả được xem 24 lần/ngày (720/tháng); tính lại mỗi lần xem tốn 15.156 dòng. Kỳ đã chốt không đổi vì GĐ1 không hồi tố. Chạy lại thì thay thế. | Đợt chốt kỳ mỗi tháng (Q06: DELETE kỳ rồi INSERT trong một giao dịch, `sp_getapplock`); chạy lại đợt thì thay thế; không dùng trigger; kỳ đã chốt không đổi vì LG31 không hồi tố |
| TienHoaHong | SoBuoi × DonGiaBuoi | Có, kèm DonGiaBuoi dùng cho kỳ | DonGiaBuoi là tham số mô phỏng có thể đổi; lưu cả hai để kết quả đã chốt tái lập được. | Cùng đợt chốt kỳ; lưu kèm DonGiaBuoi để tái lập khi đơn giá đổi (giữ lịch sử, slide 17) |
| Buổi chưa đủ căn cứ phân bổ | Buổi có số khoảng khớp bằng 0 hoặc lớn hơn 1 (Q04) | Không (GIẢ ĐỊNH) | Là danh sách kiểm tra theo yêu cầu của GĐ1, tính lại nhanh trong cùng đợt; phụ thuộc dữ liệu hiện tại của LICHSU_CONGTAC. | Không lưu; tính lại mỗi đợt (Q04) |

## 5. Ràng buộc nghiệp vụ còn lại (remaining business rules)

Bảng 22 liệt kê các ràng buộc chưa biểu diễn được bằng khóa hoặc CHECK.

**Bảng 22. Ràng buộc nghiệp vụ còn lại**

| Ràng buộc | Phương thức đề xuất | Lý do |
|---|---|---|
| LG30: khoảng công tác của cùng nhân viên không chồng lấn; tối đa một khoảng đang mở | Chỉ mục unique có lọc WHERE ThoiDiemKetThuc IS NULL cùng trigger AFTER INSERT, UPDATE `trg_LICHSU_CONGTAC_KhongChongLan` (đã có trong DDL: `02_ddl_nhanvien.sql`) | Trigger kiểm tra cả INSERT trực tiếp và UPDATE, chỉ xét các nhân viên trong bảng inserted; CHECK kết hợp hàm không phù hợp vì chậm và chỉ kiểm từng dòng; chỉ kiểm trong proc thì INSERT trực tiếp bỏ qua. BULK INSERT mặc định không chạy trigger nên phải dùng FIRE_TRIGGERS hoặc kiểm tra ở P2.08. |
| LG31: điều chuyển đóng khoảng cũ và mở khoảng mới cùng mốc t trong một giao dịch; không hồi tố | Stored procedure điều chuyển (tên đề xuất `usp_KB07_DieuChuyen`, GIẢ ĐỊNH) gồm Q09 và Q10 trong một giao dịch | Cần đóng và mở nguyên tử; trigger riêng lẻ không biết hai thao tác thuộc cùng một sự kiện. Không cung cấp thao tác sửa mốc quá khứ. |
| Mỗi buổi nguồn chỉ được tính một lần trong một phép tổng hợp | Bảo đảm bởi LG30 (mỗi buổi khớp tối đa một khoảng) và khóa chính (Thang, MaPT, MaCNCongTac) của TH_HOAHONG_THANG | Nếu khoảng không chồng lấn thì phép ghép 1 buổi – 1 khoảng không nhân đôi buổi; Q04 phát hiện trường hợp ngoại lệ do dữ liệu nạp lậu. |
| Chạy lại đợt thì thay thế, không cộng dồn | DELETE theo kỳ rồi INSERT trong một giao dịch có `sp_getapplock` | Hậu điều kiện QT10; tránh hai đợt chạy đồng thời. |
| @TuThoiDiem < @DenThoiDiem; @DonGiaBuoi không âm | Kiểm tra tham số đầu proc; CHECK (DonGiaBuoi >= 0) trong TH_HOAHONG_THANG | Đầu vào QT10 yêu cầu bắt đầu trước kết thúc; tiền không âm theo LG01. |

## 6. Phương án kiểm chứng

Bảng 23 nêu các trường hợp kiểm chứng.

**Bảng 23. Phương án kiểm chứng**

| Trường hợp kiểm chứng | Thiết lập – cách đo | Kết quả mong đợi |
|---|---|---|
| Đúng đắn Q03 | Tập nhỏ có PT chuyển chi nhánh giữa tháng; tính tay số buổi từng chi nhánh | Q03 khớp tính tay, kể cả buổi đúng mốc t |
| Baseline `usp_KB07_Base` | Cấu hình Base (chưa có chỉ mục tùy chọn); chạy đợt tháng 11/2026 (15.156 buổi); thu STATISTICS TIME/IO và Actual Execution Plan | Ghi nhận mốc ban đầu (Logical Reads, CPU, Elapsed); plan quét LICHHEN toàn bảng (72.000 dòng) |
| Opt `usp_KB07_Opt` với `IX_LICHHEN_ThoiGianBatDau` | Cùng dữ liệu, cùng điều kiện cache | Plan dùng Index Seek thay Scan trên LICHHEN; Logical Reads giảm; kết quả bằng Base |
| Phương án so sánh (P3.18) | Dùng chỉ mục (MaPT, ThoiGianBatDau) của KB02 thay cho chỉ mục có lọc | Bảng so sánh Logical Reads, kích thước chỉ mục và chi phí ghi Q12 |
| Q08 theo PK | Chạy Q08 với một nhân viên có hai khoảng | Một Clustered Index Seek, 1 dòng trả về |
| Cách sai Q11 so với Q03 | Chạy cả hai trên cùng kỳ | Khác nhau ở đúng các PT đã chuyển chi nhánh |
| Điều chuyển đồng thời hai phiên cho cùng một nhân viên | Hai tab SSMS chạy `usp_KB07_DieuChuyen` luân phiên bằng Alt+X | Một phiên chờ; không có hai khoảng đang mở; không chồng lấn |
| Đợt chạy đồng thời với Q12 (SNAPSHOT) | Một tab chạy đợt, tab khác chạy Q12 liên tục | Q12 không bị chặn; đợt thấy ảnh nhất quán |
| Chạy lại đợt | Chạy hai lần liên tiếp cho cùng kỳ | Số dòng và tổng TienHoaHong không đổi |
| Opt so với Base | EXCEPT hai chiều giữa hai tập kết quả | 0 dòng khác biệt |

Mỗi cấu hình đo theo Quy định đo chung (2 lần; chờ nhóm chốt 2 hay ≥ 3 lần) trong điều kiện bộ nhớ đệm lạnh và ấm trên SQL Server 2025 + SSMS 22; thu Actual Execution Plan, STATISTICS IO/TIME và lưu tệp .sqlplan theo quy định đặt tên chung. KB07 đọc LICHHEN và LICHSU_CONGTAC nên chỉ đo sau khi KB08 bật ALLOW_SNAPSHOT_ISOLATION để điều kiện đo đồng nhất với các kịch bản khác.

## Phụ lục. Cách tính

Bảng 24 liệt kê cách tính các số liệu chính để thành viên kiểm tra.

**Bảng 24. Cách tính các số liệu**

| Số liệu | Cách tính | Kết quả |
|---|---|---|
| Lịch mỗi ngày (bình quân) | 72.000 / 120 ngày (dữ liệu thật trải 04/08–02/12/2026, gồm 100 lịch Đã đặt của 01–02/12) | ≈ 600 |
| Lịch của kỳ tháng 11/2026 (đo) | 15.156 Đã hoàn thành + 3.664 Hủy | 18.820 (26,14% của 72.000) |
| Buổi hoàn thành mỗi ngày (tháng 11/2026) | 15.156 / 30 | 505,2 ≈ 505 |
| Buổi hoàn thành mỗi kỳ | Đếm trên `LICHHEN.csv` (mục tiêu GĐ1: 480 × 30 = 14.400) | 15.156 |
| s của Q01 (cả công ty) | 15.156 / 72.000 × 100% | 21,05% |
| Buổi hoàn thành của một PT mỗi kỳ | 15.156 / 96 PT | 157,9 ≈ 158 |
| s của Q01 (một PT) | 157,9 / 72.000 × 100% | 0,2193% ≈ 0,22% |
| Số khoảng công tác bình quân mỗi nhân viên | 240 / 168 | 1,4286 ≈ 1,43 |
| s của Q02, Q08, Q09 | 1 / 240 × 100% | 0,4167% ≈ 0,42% |
| Số dòng xét của Q02 mỗi đợt | 15.156 × 1,4286 | ≈ 21.651 |
| s của khoảng đang mở (Q09) | 168 / 240 × 100% | 70% (đo: 168 khoảng đang mở) |
| s của khoảng đang mở của PT (Q11) | 96 / 240 × 100% | 40% |
| s của NHANVIEN trong Q05 | 96 / 168 × 100% | 57,14% |
| s của Q12 | 1 / 72.000 × 100% | 0,0014% |
| Dòng của chỉ mục có lọc trên LICHHEN | Đếm TrangThai = N'Đã hoàn thành' | 57.520 (79,89% toàn bảng) |
| Số nhóm của Q03 (tháng 11/2026) | 96 PT + 8 PT chuyển ngày 16/11 | 104 |
| N của TH_HOAHONG_THANG | 3 kỳ × 96 + 1 kỳ × 104 | 392 |
| Tổng tiền hoa hồng kỳ 11/2026 (GIẢ ĐỊNH đơn giá) | 15.156 × 100.000 | 1.515.600.000 VNĐ |
| Bảng 18: trung bình/giờ của đợt | 15.156 / (30 ngày × 17 giờ) = 29,7, làm tròn lên | 30 |
| Bảng 18: Q07 ở Base, trung bình/giờ | 15.156 × 24 lượt/ngày / 17 = 21.396,5 | 21.397 mỗi quan hệ |
| Bảng 18: tổng cộng Base đọc | Trung bình/giờ: 30 + 30 + 0,2 + 0,02 + 1,4 + 2 × 21.397; cao điểm: 15.156 + 15.156 + 96 + 12 + 4 + 2 × 60.624 | 42.856; 151.672 |
| Bảng 18: tổng cộng Opt đọc | Trung bình/giờ: 30 + 30 + 0,2 + 0,02 + 147 + 1,4; cao điểm: 15.156 + 15.156 + 96 + 12 + 416 + 4 | 209; 30.840 |
