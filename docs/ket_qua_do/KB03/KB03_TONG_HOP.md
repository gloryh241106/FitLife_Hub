# P3.05 – KB03: tổng hợp từ CSV thực nghiệm

Các dòng dưới được tính từ *_summary.csv. Mỗi cấu hình được tách theo máy chủ, CSDL, phiên bản, index, quy mô, cache, độ trễ và số cặp sản phẩm.

| Nhóm | Bản | Phiên | Cache | Trễ ms | Cặp SP | Index phủ | Lượt | TB thành công/hết hàng | TB TC/giây | TB p50 ms | TB p95 ms | TB chờ khóa ms | Tổng deadlock/retry | Lỗi kỹ thuật | Đối chiếu |
|---:|---|---:|---|---:|---:|---:|---:|---|---:|---:|---:|---:|---|---:|---|
| 1 | Base | 2 | AsIs | 0 | 1 | 0 | 1 | 30 / 10 | 46.804 | 19.63 | 43.375 | 81 | 0 / 0 | 0 | PASS |
| 2 | Base | 2 | Warm | 0 | 1 | 0 | 2 | 30 / 10 | 67.111 | 20.323 | 30.845 | 19 | 0 / 0 | 0 | PASS |
| 3 | Opt | 2 | Warm | 0 | 1 | 1 | 2 | 30 / 10 | 450.904 | 1.648 | 5.151 | 6.5 | 0 / 0 | 0 | PASS |
| 4 | Base | 10 | Warm | 0 | 1 | 0 | 2 | 30 / 10 | 135.756 | 37.701 | 68.421 | 278.5 | 0 / 0 | 0 | PASS |
| 5 | Opt | 10 | Warm | 0 | 1 | 1 | 2 | 30 / 10 | 408.189 | 8.552 | 13.284 | 249 | 0 / 0 | 0 | PASS |
| 6 | Base | 20 | Warm | 0 | 1 | 0 | 2 | 30 / 10 | 139.526 | 62.233 | 148.474 | 909 | 0 / 0 | 0 | PASS |
| 7 | Opt | 20 | Warm | 0 | 1 | 1 | 2 | 30 / 10 | 451.577 | 17.56 | 24.255 | 533.5 | 0 / 0 | 0 | PASS |
| 8 | Base | 40 | Warm | 0 | 1 | 0 | 2 | 30 / 10 | 65.621 | 314.805 | 449.368 | 3798.5 | 0 / 0 | 0 | PASS |
| 9 | Opt | 40 | Warm | 0 | 1 | 1 | 2 | 30 / 10 | 289.559 | 30.851 | 40.728 | 899.5 | 0 / 0 | 0 | PASS |

TB là trung bình cộng giữa các lượt của cùng cấu hình. TB p50/p95 là trung bình percentile từng lượt, không phải percentile của dữ liệu gộp. Chờ khóa là tổng thời gian chờ của các session, có thể lớn hơn thời gian cả đợt; trống nghĩa là chưa thu đủ, không thay bằng 0.

So Base/Opt với cùng số phiên, dữ liệu, cache, độ trễ, số cặp sản phẩm và tùy chọn CSDL; ghi rõ thay đổi index. Các lượt có lỗi vẫn hiện trong bảng, không loại bỏ âm thầm. Kết quả dùng độ trễ mô phỏng phải trình bày riêng với DelayMs=0.

## Cấu hình từng nhóm

- Nhóm 1 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 2 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 3 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; CHITIET_HOADON.IX_CHITIET_HOADON_MaHoaDon; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 4 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 5 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; CHITIET_HOADON.IX_CHITIET_HOADON_MaHoaDon; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 6 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 7 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; CHITIET_HOADON.IX_CHITIET_HOADON_MaHoaDon; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 8 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.
- Nhóm 9 : LAPTOP-M27287RA / CSDLNC_FITLIFE_HUB; SQL 17.0.1000.7; Snapshot ON, RCSI False; HOADON 72042, CHITIET_HOADON 129642; 40 yêu cầu, tồn đầu 30. Index: CHITIET_HOADON.PK_CHITIET_HOADON; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaGoi; CHITIET_HOADON.UX_CHITIET_HOADON_MaHoaDon_MaSP; CHITIET_HOADON.IX_CHITIET_HOADON_MaHoaDon; TONKHO.PK_TONKHO; HOIVIEN.PK_HOIVIEN; HOIVIEN.UQ_HOIVIEN_CCCD; HOADON.PK_HOADON; HOADON.UX_HOADON_NguonThanhToan.

## Tệp nguồn

- KB03_Base_10sessions_1pairs_Warm_20261219_210018_901_summary.csv
- KB03_Base_20sessions_1pairs_Warm_20261219_210027_996_summary.csv
- KB03_Base_2sessions_1pairs_AsIs_20261219_205733_778_summary.csv
- KB03_Base_2sessions_1pairs_Warm_20261219_205944_048_summary.csv
- KB03_Base_40sessions_1pairs_Warm_20261219_210042_614_summary.csv
- KB03_Opt_10sessions_1pairs_Warm_20261222_163314_599_summary.csv
- KB03_Opt_20sessions_1pairs_Warm_20261222_163320_229_summary.csv
- KB03_Opt_2sessions_1pairs_Warm_20261222_163309_224_summary.csv
- KB03_Opt_40sessions_1pairs_Warm_20261222_163327_403_summary.csv
