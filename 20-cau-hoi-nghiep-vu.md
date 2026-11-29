# 20 câu hỏi nghiệp vụ và phân công (DT01)

- **Người soạn:** Lương Tiến Dũng (TV3)
- **Liên quan:** issue #7 `[Tuần 1] TV3 – Rà use case bác sĩ, soạn 20 câu hỏi nghiệp vụ, giả mã trigger`
- **Căn cứ:** `docs/specifications.md` (v1.2)

Mỗi thành viên nhận 4 câu và viết 4 truy vấn SQL tương ứng. Tên bảng lấy theo đặc tả, có thể đổi khi ERD của TV2 hoàn thiện.

## 1. Phân công

| Thành viên | Câu hỏi |
| --- | --- |
| TV1 – Nguyễn Vân Anh | Q1, Q2, Q3, Q4 |
| TV2 – Nguyễn Thị Thùy Dung | Q5, Q6, Q7, Q8 |
| TV3 – Lương Tiến Dũng | Q9, Q10, Q11, Q12 |
| TV4 – Phùng Thị Minh Ánh | Q13, Q14, Q15, Q16 |
| TV5 – Đinh Tuấn Cường | Q17, Q18, Q19, Q20 |

## 2. Danh sách câu hỏi

| Mã | Câu hỏi nghiệp vụ | Loại truy vấn | Bảng liên quan | Người viết |
| --- | --- | --- | --- | --- |
| Q1 | Liệt kê mọi bệnh nhân kèm số lần khám trong năm nay, kể cả người chưa khám lần nào | OUTER JOIN, GROUP BY | `benh_nhan`, `ca_kham` | TV1 |
| Q2 | Bệnh nhân nào khám từ 4 lần trở lên trong 30 ngày gần nhất? | GROUP BY, HAVING | `benh_nhan`, `ca_kham` | TV1 |
| Q3 | Lịch hẹn nào đã đặt nhưng chưa có ca khám? | NOT EXISTS | `lich_hen`, `ca_kham` | TV1 |
| Q4 | Bệnh nhân nào đã khám tại tất cả các khoa đang hoạt động? | Phép chia (NOT EXISTS lồng nhau) | `benh_nhan`, `ca_kham`, `khoa_phong` | TV1 |
| Q5 | Liệt kê mọi khoa phòng trực thuộc một khoa, kèm cấp bậc | CTE đệ quy | `khoa_phong` | TV2 |
| Q6 | Dịch vụ cận lâm sàng đang hoạt động nào chưa từng được chỉ định? | NOT EXISTS | `dich_vu_cls`, `chi_tiet_chi_dinh` | TV2 |
| Q7 | Nhân viên nào chưa có tài khoản hoặc tài khoản đã khóa, kèm khoa và vai trò? | OUTER JOIN, JOIN ≥ 3 bảng | `nhan_vien`, `tai_khoan`, `vai_tro`, `khoa_phong` | TV2 |
| Q8 | Biệt dược nào có giá bán cao hơn giá bán trung bình của các biệt dược cùng hoạt chất? | Truy vấn con tương quan | `thuoc` | TV2 |
| Q9 | Lịch sử khám của một bệnh nhân, mới nhất trước, kèm tên bác sĩ và khoa | JOIN ≥ 3 bảng | `benh_nhan`, `ca_kham`, `nhan_vien`, `khoa_phong` | TV3 |
| Q10 | Mỗi tháng, trong từng khoa, bác sĩ nào hoàn thành nhiều ca nhất (xếp hạng)? | CTE, window (`RANK`) | `ca_kham`, `nhan_vien`, `khoa_phong` | TV3 |
| Q11 | Ca khám nào có số dịch vụ cận lâm sàng chỉ định (không tính đã hủy) nhiều hơn mức trung bình của chính bác sĩ phụ trách? | Truy vấn con tương quan | `ca_kham`, `chi_tiet_chi_dinh` | TV3 |
| Q12 | Ca khám `HOAN_THANH` nào không có đơn thuốc còn hiệu lực, hoặc còn chỉ định chưa có kết quả? | NOT EXISTS | `ca_kham`, `don_thuoc`, `chi_tiet_chi_dinh` | TV3 |
| Q13 | Thuốc nào có tồn khả dụng dưới ngưỡng an toàn? | GROUP BY, HAVING | `thuoc`, `lo_thuoc`, `chi_tiet_don_thuoc`, `don_thuoc` | TV4 |
| Q14 | Lô thuốc nào hết hạn trong 30 ngày tới, kèm thuốc, phiếu nhập và nhà cung cấp? | JOIN ≥ 3 bảng | `lo_thuoc`, `thuoc`, `phieu_nhap_kho`, `nha_cung_cap` | TV4 |
| Q15 | Giá trị tồn kho mỗi thuốc chiếm bao nhiêu phần trăm tổng kho? | Window (`SUM OVER`) | `lo_thuoc`, `thuoc` | TV4 |
| Q16 | Chỉ định cận lâm sàng nào quá 24 giờ chưa có kết quả, theo phòng thực hiện? | JOIN ≥ 3 bảng, lọc thời gian | `chi_tiet_chi_dinh`, `dich_vu_cls`, `ca_kham` | TV4 |
| Q17 | Doanh thu từng ngày trong tháng, kèm lũy kế | CTE, window (`SUM OVER ORDER BY`) | `hoa_don` | TV5 |
| Q18 | Hóa đơn nào ở `CHO_THANH_TOAN` quá 3 ngày, kèm bệnh nhân và ca khám? | JOIN ≥ 3 bảng | `hoa_don`, `ca_kham`, `benh_nhan` | TV5 |
| Q19 | Phần BHYT chi trả chiếm bao nhiêu phần trăm doanh thu mỗi tháng? | GROUP BY, HAVING | `hoa_don` | TV5 |
| Q20 | Mỗi tháng, bệnh nhân nào có tổng viện phí cao nhất? | Window (`ROW_NUMBER`, `PARTITION BY`) | `hoa_don`, `ca_kham`, `benh_nhan` | TV5 |

## 3. Mức phủ các loại truy vấn bắt buộc

Theo yêu cầu của issue #7, bộ 20 câu phải có đủ các loại sau:

| Loại bắt buộc | Câu hỏi |
| --- | --- |
| JOIN ≥ 3 bảng | Q7, Q9, Q14, Q16, Q18, Q20 |
| OUTER JOIN | Q1, Q7 |
| GROUP BY + HAVING | Q2, Q13, Q19 |
| Truy vấn con tương quan | Q8, Q11 |
| CTE | Q10, Q17 |
| CTE đệ quy (ít nhất 1) | Q5 |
| Window function | Q10, Q15, Q17, Q20 |
| Phép chia hoặc NOT EXISTS | Q3, Q4, Q6, Q12 |

## 4. Cách làm và nộp

- Viết truy vấn trong `database/queries.sql`. Trước mỗi truy vấn ghi một dòng chú thích gồm mã, nội dung câu hỏi và người viết, ví dụ:

```
-- Q1 (TV1): Liệt kê mọi bệnh nhân kèm số lần khám trong năm nay, kể cả người chưa khám
-- Loại: OUTER JOIN, GROUP BY
SELECT ...
```

- Mỗi người tự viết SQL của mình, chạy thử được trên PostgreSQL với dữ liệu mẫu, và phải giải thích được từng dòng khi vấn đáp.
- Dùng công cụ AI thì khai báo trong phụ lục báo cáo theo quy định học phần.
- Hạn nộp theo lịch trên bảng Kế hoạch 13 tuần của TV1.

## 5. Giả định cần kiểm tra khi có ERD

- Q1, Q2, Q3, Q4, Q9, Q10: `ca_kham` có ngày khám, khoa (qua bác sĩ hoặc phòng khám) và bác sĩ phụ trách.
- Q8: `thuoc` có cột hoạt chất và giá bán.
- Q13: `thuoc` có ngưỡng an toàn.
- Q14: có phiếu nhập kho và nhà cung cấp gắn với lô.
- Q16: chỉ định cận lâm sàng có thời điểm chỉ định và phòng thực hiện.
- Q17 đến Q20: `hoa_don` có ngày lập, `bhyt_chi_tra` và `tong_tien`.

Nếu thấy câu nào không phù hợp với ERD hoặc muốn đổi câu với người khác, trả lời vào bình luận của issue #7 trước khi viết.

## 6. Xác nhận nhận phần

Mỗi người tick khi đã nhận phần của mình:

- [ ] TV1 – Q1 đến Q4
- [ ] TV2 – Q5 đến Q8
- [ ] TV3 – Q9 đến Q12
- [ ] TV4 – Q13 đến Q16
- [ ] TV5 – Q17 đến Q20
