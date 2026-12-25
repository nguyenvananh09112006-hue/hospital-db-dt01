# Lập trình CSDL theo từng nhóm đối tượng (`database/programmability/`)

Thư mục này tách riêng toàn bộ đối tượng lập trình CSDL của đồ án **DT01 – Quản lý bệnh viện** theo từng loại để thuận tiện tra cứu, kiểm thử trên DBeaver và chấm bài (Slide 16).

> **Lưu ý về Flyway:**
> Ứng dụng Spring Boot chạy migration tự động từ `database/migrations/V1..V8_1` + `R__phan_quyen.sql`. Các file trong thư mục này là **bản tổng hợp tách mục đồng bộ 100%** với các migration hiện hành, không làm thay đổi lịch sử Flyway.

## Cấu trúc từng mục

| File | Nhóm đối tượng | Số lượng | Nội dung chính |
| :--- | :--- | :---: | :--- |
| [`views.sql`](./views.sql) | **View** | 4 | `v_thuoc_kha_dung` (V6), `v_ho_so_benh_nhan_an_danh` (V7 – `security_barrier`), `v_hang_doi_bac_si` (V8 – `security_barrier`), `v_doanh_thu_thang` (V8) |
| [`functions.sql`](./functions.sql) | **Hàm (Function)** | 4 | `fn_ton_kha_dung` (V3), `fn_lich_su_don` (V4), `fn_tinh_vien_phi` (V5), `fn_bac_si_dang_nhap` (V6) |
| [`procedures.sql`](./procedures.sql) | **Thủ tục (Procedure)** | 5 | `sp_ke_don` (V3 – BR03/BR02), `sp_lap_hoa_don` (V5 – BR07), `sp_xuat_kho_fefo` (V6 – FEFO/BR04), `sp_tao_chi_dinh` (V8_1 – BR02), `sp_huy_chi_dinh` (V8_1 – BR09) |
| [`triggers.sql`](./triggers.sql) | **Trigger cốt lõi** | **7 trigger** (5 hàm) | Chỉ giữ 4 nhóm bắt buộc ở tầng bảng: `BR03` (1), `BR05` (2), `BR06` audit JSONB (3), `BR14` (1) |
| [`constraints_and_rls.sql`](./constraints_and_rls.sql) | **CHECK & Row-Level Security** | 3 `CHECK` + 4 bảng `RLS` | Thay thế các trigger dư thừa: `chk_BR15_ngay_sinh`, `chk_BR14_ly_do_huy`, `chk_BR09_ly_do_huy` và chính sách `RLS` cho `BR12` |
| [`../queries.sql`](../queries.sql) | **Truy vấn nghiệp vụ** | 20 câu (`Q01–Q20`) | Phủ đủ 7 kỹ thuật truy vấn bắt buộc |

## Tối ưu giảm trigger (`V8_1`: từ 16 trigger → 7 trigger, giảm 56%)

| Quy tắc | Trước tối ưu (V3–V6) | Sau tối ưu (`V8_1`) | Lý do tối ưu |
| :--- | :--- | :--- | :--- |
| **BR15** (Ngày sinh) | 1 trigger (`trg_br15_ngay_sinh`) | **`CHECK`** (`chk_BR15_ngay_sinh`) | Chỉ kiểm tra 1 cột trên 1 dòng, `CHECK` nhẹ hơn trigger nhiều lần |
| **BR12** (Chủ ca khám) | 4 trigger (`trg_br12_*` trên 4 bảng) | **Row-Level Security (`RLS`)** | Cơ chế bảo mật theo dòng gốc của PostgreSQL, chuẩn và dễ kiểm soát |
| **BR02** (Ca `DANG_KHAM`) | 2 trigger (`trg_br02_*`) | **Stored Procedure** (`sp_ke_don`, `sp_tao_chi_dinh`) | Tránh kiểm tra lặp 2 lần với thủ tục & tầng ứng dụng |
| **BR09** (Hủy chỉ định CLS) | 1 trigger (`trg_br09_chi_dinh`) | **`CHECK` + Procedure** (`sp_huy_chi_dinh`) | Gom toàn bộ quy trình hủy vào 1 thủ tục giao dịch có khóa `FOR UPDATE` |
| **BR04** (Lô hết hạn/vượt tồn) | 1 trigger (`trg_br04_xuat_lo`) | **Procedure + `CHECK`** (`sp_xuat_kho_fefo` + `so_luong_ton >= 0`) | `sp_xuat_kho_fefo` đã lọc lô còn hạn và khóa lô, tránh lặp logic |
| **BR03, BR05, BR06, BR14** | 7 trigger | **Giữ nguyên 7 trigger** | Bắt buộc kiểm tra đa bảng, khóa bất biến hoặc tự động ghi `audit_log` JSONB |

## Thứ tự chạy thủ công trên DBeaver / `psql` (nếu chạy từng mục sau `V1`)

1. `database/migrations/V1__init_schema.sql` *(21 bảng & chỉ mục gốc)*
2. `database/migrations/V2__don_thuoc_hieu_luc.sql`
3. `database/programmability/functions.sql`
4. `database/programmability/views.sql`
5. `database/programmability/procedures.sql`
6. `database/programmability/constraints_and_rls.sql`
7. `database/programmability/triggers.sql`
8. `database/migrations/R__phan_quyen.sql`
