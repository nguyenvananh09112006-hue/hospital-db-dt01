# Truy vết quy tắc nghiệp vụ và yêu cầu chung – DT01

Đề tài DT01 – Hệ thống quản lý bệnh viện. Nhóm 1 – Lớp 75DCHT23.
Người lập: TV1 – Nguyễn Vân Anh. Cập nhật lần cuối: 08/12/2026.

File này trả lời hai câu hỏi:

1. Mỗi quy tắc nghiệp vụ (BR01–BR15) được CSDL bảo đảm bằng cơ chế nào, nằm ở file nào, được kiểm thử ở đâu.
2. Mỗi hạng mục trong 17 hạng mục yêu cầu chung (slide 03) được đáp ứng bằng sản phẩm nào.

**Cách cập nhật:** ai làm xong một dòng thì sửa cột “Trạng thái” trong PR của mình. Các giá trị dùng chung: **Xong**, **Đang làm** (ghi số PR hoặc issue), **Chưa làm** (ghi tuần dự kiến). TV1 rà lại file vào cuối mỗi tuần và trước mỗi lần gắn tag.

---

## Bảng 1 – 15 quy tắc nghiệp vụ

Tên quy tắc theo `docs/specifications.md` (bản 1.4). Hai dòng **in đậm** là yêu cầu riêng của đề tài DT01.

| BR | Quy tắc | Cơ chế CSDL | Đối tượng | File | Kiểm thử | Người | Trạng thái |
|---|---|---|---|---|---|---|---|
| BR01 | Không trùng lịch bác sĩ | UNIQUE có điều kiện (lịch đã hủy không chiếm chỗ) | `uq_lich_hen_bac_si_khung_gio` | `V1__init_schema.sql` | JUnit TV2 (trùng lịch); JUnit TV5 (đặt lịch trùng trả 409); `tests/concurrency/` (đặt trùng đồng thời) | TV2 | Ràng buộc: Xong. Kiểm thử: Chưa làm (tuần 4) |
| BR02 | Chỉ kê đơn, chỉ định khi ca khám đang khám | Trigger | Trigger trên `don_thuoc`, `chi_tiet_chi_dinh` | `V6__xuat_kho_va_nghiep_vu_bac_si.sql` | `tests/sql/thu_br02_br04_br09_br11_br12.sql` | TV3 | Chưa làm (tuần 3) |
| **BR03** | **Chặn kê đơn vượt tồn kho** | Trigger + khóa dòng `FOR UPDATE`; tồn khả dụng tính động (QĐ02) | `trg_chan_ke_vuot_ton`, `fn_ton_kha_dung`, `sp_ke_don` | `V3__ke_don_ton_kho.sql` | `tests/sql/thu_yeu_cau_dt01.sql` (có ca kê đồng thời); JUnit TV3 (BR03); JUnit TV5 (API trả 409); `tests/concurrency/` | TV3 | Chưa làm (issue #28) |
| BR04 | Kiểm soát hạn dùng | Hàm chỉ tính lô còn hạn; view; trigger chặn xuất lô hết hạn | `fn_ton_kha_dung`, `v_thuoc_kha_dung` | `V3__ke_don_ton_kho.sql`, `V6__xuat_kho_va_nghiep_vu_bac_si.sql` | `tests/sql/thu_yeu_cau_dt01.sql` (lô hết hạn không tính); `tests/sql/thu_br02_br04_br09_br11_br12.sql` | TV3 | Chưa làm (tuần 2–3) |
| BR05 | Đơn đã xuất không được sửa | Trigger trên đơn và chi tiết đơn | `trg_br05_don_thuoc`, `trg_br05_chi_tiet_don_thuoc` | `V3_1__br05_don_da_xuat.sql` | `tests/sql/thu_br05.sql` (8 ca); JUnit TV3 (BR05) | TV1 | Đang làm (issue #26, chờ V3 merge) |
| **BR06** | **Kiểm toán sửa đơn bằng JSONB** | Trigger AFTER UPDATE OR DELETE; người sửa lấy từ `app.current_user_id` (QĐ03); chỉ mục GIN | `fn_ghi_audit`, `fn_lich_su_don`, GIN trên `audit_log.data_changes` | `V4__audit_log.sql`, `V9__chi_muc_kho_va_audit.sql` | `tests/sql/thu_yeu_cau_dt01.sql`; JUnit TV3 (BR06); JUnit TV5 (sửa đơn rồi tra lịch sử) | TV3 | Chưa làm (issue #28) |
| BR07 | Nhất quán tiền hóa đơn | CHECK công thức tổng tiền; hàm tính viện phí; thủ tục lập hóa đơn | CHECK trên `hoa_don`, `fn_tinh_vien_phi`, `sp_lap_hoa_don` | `V1__init_schema.sql`, `V5__hoa_don_va_rang_buoc.sql` | `tests/sql/thu_br07_br14_br15.sql`; JUnit TV5 (lập hóa đơn đúng số tiền) | TV2 | CHECK: Xong. Hàm, thủ tục: Chưa làm (tuần 3) |
| BR08 | Định danh bệnh nhân | UNIQUE + CHECK định dạng CCCD (12 số) và mã BHYT | Ràng buộc trên `benh_nhan.cccd`, `the_bhyt.ma_bhyt` | `V1__init_schema.sql` | JUnit TV2 (mã BHYT sai định dạng) | TV2 | Ràng buộc: Xong. Kiểm thử: Chưa làm (tuần 4) |
| BR09 | Chỉ hủy chỉ định đang chờ thực hiện | Trigger | Trigger trên `chi_tiet_chi_dinh` | `V6__xuat_kho_va_nghiep_vu_bac_si.sql` | `tests/sql/thu_br02_br04_br09_br11_br12.sql` | TV3 | Chưa làm (tuần 3) |
| BR10 | Xóa logic | Cờ `is_active`; khóa ngoại `ON DELETE RESTRICT`; không cấp quyền DELETE | 32 khóa ngoại, cột `is_active` | `V1__init_schema.sql`, `R__phan_quyen.sql` | `tests/sql/thu_phan_quyen.sql` | TV2, TV4 | Ràng buộc: Xong. Quyền: Đang làm (issue #29) |
| BR11 | Xuất kho FEFO, tồn lô không âm | Thủ tục khóa lô `FOR UPDATE` theo hạn dùng; CHECK `so_luong_ton >= 0` | `sp_xuat_kho_fefo`, CHECK trên `lo_thuoc` | `V1__init_schema.sql`, `V6__xuat_kho_va_nghiep_vu_bac_si.sql` | `tests/sql/thu_br02_br04_br09_br11_br12.sql`; JUnit TV3 (FEFO); `tests/concurrency/` (âm tồn) | TV3 | CHECK: Xong. Thủ tục: Chưa làm (tuần 3) |
| BR12 | Bác sĩ chỉ thao tác ca khám của mình | Trigger so `bac_si_id` với nhân viên của tài khoản đang đăng nhập; view lọc hàng | Trigger trên `ca_kham`, `don_thuoc`; `v_hang_doi_bac_si` | `V6__xuat_kho_va_nghiep_vu_bac_si.sql`, `V8__views_bao_cao.sql` | `tests/sql/thu_br02_br04_br09_br11_br12.sql` | TV3, TV1 | Chưa làm (tuần 3) |
| BR13 | Bảo vệ dữ liệu nhạy cảm | 5 vai trò, GRANT/REVOKE quyền tối thiểu; view ẩn cột CCCD, điện thoại, địa chỉ | `role_*`, `hospital_app_user`, `v_ho_so_benh_nhan_an_danh` | `database/security/01_roles.sh`, `R__phan_quyen.sql`, `V7__view_phan_quyen.sql` | `tests/sql/thu_phan_quyen.sql`; JUnit TV4 (3 ca) | TV4 | Đang làm (issue #29) |
| BR14 | Một hóa đơn hiệu lực mỗi ca khám; đã thanh toán thì không sửa | UNIQUE có điều kiện; trigger chặn sửa hóa đơn đã thanh toán | `uq_hoa_don_ca_kham_hieu_luc`, trigger trên `hoa_don` | `V1__init_schema.sql`, `V5__hoa_don_va_rang_buoc.sql` | `tests/sql/thu_br07_br14_br15.sql`; JUnit TV2 (hai hóa đơn hiệu lực) | TV2 | Chỉ mục: Xong. Trigger: Chưa làm (tuần 3) |
| BR15 | Số lượng, đơn giá, ngày hợp lệ | CHECK; trigger kiểm tra ngày sinh không ở tương lai (CHECK không dùng được `CURRENT_DATE`) | CHECK trên các bảng; trigger trên `benh_nhan` | `V1__init_schema.sql`, `V5__hoa_don_va_rang_buoc.sql` | `tests/sql/thu_br07_br14_br15.sql` | TV2 | CHECK: Xong. Trigger: Chưa làm (tuần 3) |

---

## Bảng 2 – 17 hạng mục yêu cầu chung (slide 03)

Thiếu một hạng mục thì điểm hạng mục đó không quá 50%. Trạng thái tính đến 08/12/2026.

| # | Hạng mục | Ngưỡng tối thiểu | Sản phẩm đáp ứng | File minh chứng | Người phụ trách | Trạng thái |
|---|---|---|---|---|---|---|
| 1 | Đặc tả yêu cầu | ≥ 3 tác nhân, ≥ 15 use case, ≥ 10 quy tắc | 5 tác nhân, 22 use case, 15 quy tắc, 10 yêu cầu phi chức năng | `docs/specifications.md`, `docs/uc-tong-quat.png` | TV1 | Xong (tag `m1`, `m2`) |
| 2 | Mô hình khái niệm | ERD ≥ 10 thực thể; có 1–1, 1–n, n–n, thực thể yếu hoặc phân cấp | 21 thực thể; 1–1 `nhan_vien`–`tai_khoan`; n–n qua bảng nối; thực thể yếu `the_bhyt`, `lo_thuoc`; phân cấp `khoa_phong` | `docs/erd/` | TV2 | Xong (tag `m2`) |
| 3 | Chuẩn hóa | Mọi bảng ≥ 3NF; chứng minh ≥ 3 bảng; phi chuẩn hóa phải nêu lý do | Chứng minh 6 bảng, tổng hợp 21 bảng (20 đạt BCNF); `hoa_don` phi chuẩn hóa có lý do | `docs/normalization_3nf.md` | TV2 | Xong (tag `m2`) |
| 4 | Lược đồ vật lý | ≥ 12 bảng; PK, FK (ON DELETE/UPDATE), UNIQUE, CHECK, NOT NULL, DEFAULT; migration | 21 bảng, 32 khóa ngoại, 23 UNIQUE, 2 UNIQUE có điều kiện, 37 CHECK; Flyway | `database/migrations/` | TV2 | V1: Xong (tag `m2`). V2–V10: Đang làm |
| 5 | Từ điển dữ liệu | Mọi cột: kiểu, ràng buộc, ý nghĩa, ví dụ | Đủ 21 bảng, bảng 32 khóa ngoại kèm chính sách ON DELETE/ON UPDATE | `docs/data_dictionary.md` | TV2 | Đang làm (issue #27) |
| 6 | Dữ liệu mẫu | ≥ 10.000 bản ghi ở bảng giao dịch chính; ≥ 100.000 ở 1 bảng; sinh bằng script; tiếng Việt; đúng ràng buộc | Dữ liệu danh mục (TV2) và giao dịch (TV5) | `database/seed/` | TV2, TV5 | Đang làm: giao dịch trong PR #36; danh mục chưa có (issue #27) |
| 7 | Truy vấn nghiệp vụ | ≥ 20 câu; JOIN ≥ 3 bảng, OUTER JOIN, GROUP BY + HAVING, con tương quan, CTE (có 1 đệ quy), window, phép chia/NOT EXISTS | 20 câu Q01–Q20, bảng đối chiếu kỹ thuật ở đầu file | `database/queries.sql` | Cả nhóm (TV1 tổng hợp) | Đang làm: Q01–Q04 (TV1), Q17–Q20 (PR #36); còn Q05–Q16 |
| 8 | View | ≥ 3 view, có 1 view phân quyền | `v_thuoc_kha_dung`, `v_ho_so_benh_nhan_an_danh` (phân quyền, ẩn cột), `v_hang_doi_bac_si` (lọc hàng), `v_doanh_thu_thang` | `V6`, `V7`, `V8` | TV3, TV4, TV1 | Chưa làm (tuần 3) |
| 9 | Thủ tục, hàm | ≥ 3 thủ tục, ≥ 2 hàm; có tham số, xử lý lỗi, giao dịch | Thủ tục `sp_ke_don`, `sp_xuat_kho_fefo`, `sp_lap_hoa_don`; hàm `fn_ton_kha_dung`, `fn_lich_su_don`, `fn_tinh_vien_phi` | `V3`, `V4`, `V5`, `V6` | TV3, TV2 | Chưa làm (tuần 2–3) |
| 10 | Trigger | ≥ 2: 1 quy tắc CHECK không làm được, 1 nhật ký kiểm toán | `trg_chan_ke_vuot_ton` (BR03), `fn_ghi_audit` (BR06), thêm BR02, BR05, BR09, BR12, BR14, BR15 | `V3`, `V3_1`, `V4`, `V5`, `V6` | TV3, TV1, TV2 | Đang làm: BR05 (TV1, chờ V3); các trigger khác chưa làm |
| 11 | Chỉ mục, hiệu năng | ≥ 5 chỉ mục có lý do (có composite, covering hoặc partial); EXPLAIN trước/sau ≥ 3 truy vấn chậm | 6 chỉ mục: composite, partial, covering, GIN; đo 5 truy vấn | `V9`, `V10`, `docs/chi-muc-explain.md` | TV3, TV2 | Chưa làm (tuần 4) |
| 12 | Giao dịch, đồng thời | Tái hiện ≥ 1 lỗi thật, khắc phục; minh chứng bằng 2 phiên SQL hoặc k6/JMeter | 3 kịch bản: kê vượt tồn (BR03), âm tồn khi xuất lô (BR11), đặt trùng lịch (BR01) | `tests/concurrency/` | TV4, TV3 | Kịch bản: Xong (tuần 1). Đo đạc: Chưa làm (tuần 4) |
| 13 | Bảo mật, phân quyền | ≥ 3 vai trò, GRANT/REVOKE tối thiểu; ứng dụng không dùng tài khoản quản trị; truy vấn tham số hóa; băm mật khẩu; bí mật trong biến môi trường | 5 vai trò + `hospital_app_user`; BCrypt; truy vấn tham số hóa; `.env` | `database/security/`, `R__phan_quyen.sql`, `app/` | TV4, TV5 | Đang làm: vai trò (issue #29), BCrypt và đăng nhập (PR #36) |
| 14 | Sao lưu, phục hồi | Script sao lưu/phục hồi bằng công cụ chuẩn; trình diễn phục hồi sau khi xóa nhầm | `pg_dump -F c`, `pg_restore`; quy trình 5 bước | `database/backup/`, `docs/backup-restore.md` | TV4 | Script: Xong (tuần 1). Trình diễn: Chưa làm (tuần 4) |
| 15 | Ứng dụng tích hợp | ≥ 6 nghiệp vụ qua ORM, gọi ≥ 1 thủ tục; OpenAPI/Swagger; giao diện đủ dùng | 6 nghiệp vụ JPA, gọi `sp_ke_don`, `sp_xuat_kho_fefo`, `sp_lap_hoa_don`; Swagger; giao diện web | `app/` | TV5, TV1 | Đang làm: entity, đăng nhập (PR #36) |
| 16 | Kiểm thử | ≥ 15 ca tự động ở tầng dữ liệu, Testcontainers, có ca vi phạm ràng buộc | 16 ca: TV5 6, TV2 3, TV3 4, TV4 3 | `app/src/test/` | Cả nhóm (TV5 tổng hợp) | Đang làm: 2 ca đầu (PR #36) |
| 17 | Triển khai | `docker compose up` dựng CSDL, migration, dữ liệu mẫu, ứng dụng trên máy sạch | Dockerfile + compose đủ dịch vụ; README chạy trong ≤ 5 lệnh | `docker-compose.yml`, `app/Dockerfile`, `README.md` | TV5 | Đang làm: compose mới có CSDL; ứng dụng (tuần 4) |
