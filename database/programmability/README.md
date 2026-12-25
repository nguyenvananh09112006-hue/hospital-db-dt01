# Lập trình CSDL theo từng nhóm đối tượng (`database/programmability/`)

Thư mục này tách riêng toàn bộ đối tượng lập trình CSDL của đồ án **DT01 – Quản lý bệnh viện** theo từng loại để thuận tiện tra cứu, kiểm thử trên DBeaver và chấm bài (Slide 16).

> **Lưu ý về Flyway:**
> Ứng dụng Spring Boot chạy migration tự động từ `database/migrations/V1..V8` + `R__phan_quyen.sql`. Các file trong thư mục này là **bản tổng hợp tách mục đồng bộ 100%** với `V3 → V8`, không thay thế và không làm thay đổi lịch sử Flyway.

## Cấu trúc từng mục

| File | Nhóm đối tượng | Số lượng | Nội dung chính |
| :--- | :--- | :---: | :--- |
| [`views.sql`](./views.sql) | **View** | 4 | `v_thuoc_kha_dung` (V6), `v_ho_so_benh_nhan_an_danh` (V7 – `security_barrier`), `v_hang_doi_bac_si` (V8 – `security_barrier`), `v_doanh_thu_thang` (V8) |
| [`functions.sql`](./functions.sql) | **Hàm (Function)** | 4 | `fn_ton_kha_dung` (V3), `fn_lich_su_don` (V4), `fn_tinh_vien_phi` (V5), `fn_bac_si_dang_nhap` (V6) |
| [`procedures.sql`](./procedures.sql) | **Thủ tục (Procedure)** | 3 | `sp_ke_don` (V3 – BR03), `sp_lap_hoa_don` (V5 – BR07), `sp_xuat_kho_fefo` (V6 – FEFO) |
| [`triggers.sql`](./triggers.sql) | **Trigger & hàm trigger** | 16 trigger (10 hàm) | Phủ 9 quy tắc nghiệp vụ: `BR02`, `BR03`, `BR04/BR11`, `BR05`, `BR06` (audit JSONB), `BR09`, `BR12`, `BR14`, `BR15` |
| [`../queries.sql`](../queries.sql) | **Truy vấn nghiệp vụ** | 20 câu (`Q01–Q20`) | Phủ đủ 7 kỹ thuật truy vấn bắt buộc (JOIN nhiều bảng, GROUP BY/HAVING, Subquery, CTE + Window Function, EXISTS/NOT EXISTS, Phép chia, JSONB) |

## Thứ tự chạy thủ công trên DBeaver / `psql` (nếu chạy từng mục sau `V1`)

1. `database/migrations/V1__init_schema.sql` *(21 bảng & chỉ mục gốc)*
2. `database/migrations/V2__don_thuoc_hieu_luc.sql`
3. `database/programmability/functions.sql`
4. `database/programmability/views.sql`
5. `database/programmability/procedures.sql`
6. `database/programmability/triggers.sql`
7. `database/migrations/R__phan_quyen.sql`
