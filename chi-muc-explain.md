# Đánh giá hiệu năng & Chỉ mục – `EXPLAIN (ANALYZE, BUFFERS)`

## Phần TV3 – Lương Tiến Dũng (Issue #50)

### 1. Môi trường đo & Chỉ mục bổ sung (`V9__chi_muc_kho_va_audit.sql`)
- **Hệ quản trị:** PostgreSQL 18.7 (`postgres:18-alpine` trên Docker).
- **Tập dữ liệu đo (≥ 100.000 bản ghi):** Nạp từ `database/migrations/V1..V6` + `database/seed/01_danh_muc.sql` + `02_giao_dich.sql`:
  - `lich_hen`: **105.000** bản ghi
  - `chi_tiet_don_thuoc`: **18.240** bản ghi
  - `chi_tiet_xuat_lo`: **17.280** bản ghi
  - `don_thuoc`: **9.120** bản ghi
  - `audit_log`: **8.640** bản ghi
  - `lo_thuoc`: **20** bản ghi
- **3 chỉ mục tạo trong `V9__chi_muc_kho_va_audit.sql` (kiểm tra không trùng tên với V4):**
  1. `idx_lo_thuoc_fefo_covering` trên `lo_thuoc (thuoc_id, han_su_dung) INCLUDE (so_luong_ton)` *(Covering Index)*.
  2. `idx_ct_don_thuoc_tam_giu_covering` trên `chi_tiet_don_thuoc (thuoc_id) INCLUDE (don_thuoc_id, so_luong)` *(Covering Index)*.
  3. `idx_audit_log_data_changes_gin` trên `audit_log USING gin (data_changes jsonb_path_ops)` *(GIN Index)*.

---

### 2. Bảng tổng hợp kết quả đo Trước / Sau `V9`

| Truy vấn | Kế hoạch TRƯỚC V9 | Thời gian TRƯỚC (ms) | Buffers TRƯỚC (`shared hit/read`) | Kế hoạch SAU V9 | Thời gian SAU (ms) | Buffers SAU (`shared hit/read`) | Mức cải thiện |
| --- | --- | ---: | ---: | --- | ---: | ---: | ---: |
| **Q10** (toàn bộ 12 thuốc gọi `fn_ton_kha_dung`) | `Seq Scan` trên `thuoc` + gọi `fn_ton_kha_dung` quét lệch cột trên `chi_tiet_don_thuoc` | **79,060** | **25.887** | `Seq Scan` trên `thuoc` + `fn_ton_kha_dung` dùng Covering Index `idx_ct_don_thuoc_tam_giu_covering` | **50,184** | **13.772** (`hit=13681, read=91`) | **Nhanh hơn 36,5%**, giảm **46,8%** buffers |
| **Q10 (lõi `fn_ton_kha_dung(1)`)** | `Index Scan` trên `chi_tiet_don_thuoc_don_thuoc_id_thuoc_id_key` (`thuoc_id` là cột thứ 2) | **0,558** | **75** | **`Index Only Scan`** trên `idx_ct_don_thuoc_tam_giu_covering` (`Heap Fetches: 0`) | **0,102** | **3** | **Nhanh gấp 5,5 lần** (-81,7%), giảm **96,0%** buffers |
| **Q12** (Audit JSONB `@>` trên 8.640 dòng `audit_log`) | **`Seq Scan`** trên `audit_log` (`Rows Removed by Filter: 8640`) | **3,184** | **1.092** | **`Bitmap Index Scan`** trên `idx_audit_log_data_changes_gin` + `Bitmap Heap Scan` | **0,129** | **4** | **Nhanh gấp 24,7 lần** (-95,9%), giảm **99,6%** buffers |
| **Q09** (Window `RANK()` toàn bảng theo tháng) | `Seq Scan` (`chi_tiet_don_thuoc` + `don_thuoc`) + `Hash Join` + `HashAggregate` + `WindowAgg` | **15,032** | **749** | Giữ nguyên `Seq Scan` + `Hash Join` + `HashAggregate` + `WindowAgg` (xem giải thích bên dưới) | **15,067** | **749** | Tương đương (~0%) — CBO chọn đúng `Seq Scan` vì đọc 100% bảng |

---

### 3. Chi tiết `EXPLAIN (ANALYZE, BUFFERS)` và giải thích kế hoạch thực thi

#### 3.1. Truy vấn Q10 – Tồn khả dụng (`fn_ton_kha_dung`)

**A. Q10 toàn bộ (12 thuốc đang hoạt động):**

*Trước V9:*
```text
Sort  (cost=57.47..57.59 rows=45 width=420) (actual time=79.034..79.034 rows=12.00 loops=1)
  Sort Key: ((fn_ton_kha_dung(t.thuoc_id) - t.nguong_canh_bao)), t.ten_thuoc
  Sort Method: quicksort  Memory: 25kB
  Buffers: shared hit=25887
  ->  Seq Scan on thuoc t  (cost=0.00..56.24 rows=45 width=420) (actual time=4.291..79.003 rows=12.00 loops=1)
        Filter: is_active
        Buffers: shared hit=25887
Planning Time: 0.560 ms
Execution Time: 79.060 ms
```

*Sau V9 (sau `VACUUM ANALYZE`):*
```text
Sort  (cost=57.47..57.59 rows=45 width=420) (actual time=50.159..50.160 rows=12.00 loops=1)
  Sort Key: ((fn_ton_kha_dung(t.thuoc_id) - t.nguong_canh_bao)), t.ten_thuoc
  Sort Method: quicksort  Memory: 25kB
  Buffers: shared hit=13681 read=91
  ->  Seq Scan on thuoc t  (cost=0.00..56.24 rows=45 width=420) (actual time=1.980..50.125 rows=12.00 loops=1)
        Filter: is_active
        Buffers: shared hit=13681 read=91
Planning Time: 0.066 ms
Execution Time: 50.184 ms
```

**B. Truy vấn lõi bên trong `fn_ton_kha_dung(1)` (để quan sát rõ chuyển đổi kế hoạch):**

*Trước V9:*
```text
Result  (cost=436.56..436.58 rows=1 width=4) (actual time=0.515..0.516 rows=1.00 loops=1)
  Buffers: shared hit=75
  InitPlan 1
    ->  Aggregate  (cost=1.35..1.36 rows=1 width=8) (actual time=0.009..0.010 rows=1.00 loops=1)
          Buffers: shared hit=1
          ->  Seq Scan on lo_thuoc l  (cost=0.00..1.35 rows=1 width=4) (actual time=0.006..0.007 rows=1.00 loops=1)
                Filter: ((thuoc_id = 1) AND (han_su_dung > CURRENT_DATE))
                Rows Removed by Filter: 19
                Buffers: shared hit=1
  InitPlan 2
    ->  Aggregate  (cost=435.19..435.20 rows=1 width=8) (actual time=0.503..0.504 rows=1.00 loops=1)
          Buffers: shared hit=74
          ->  Nested Loop  (cost=0.57..435.19 rows=1 width=4) (actual time=0.502..0.502 rows=0.00 loops=1)
                Buffers: shared hit=74
                ->  Index Scan using chi_tiet_don_thuoc_don_thuoc_id_thuoc_id_key on chi_tiet_don_thuoc ct  (cost=0.29..426.85 rows=1 width=12) (actual time=0.502..0.502 rows=0.00 loops=1)
                      Index Cond: (thuoc_id = 1)
                      Index Searches: 1
                      Buffers: shared hit=74
                ->  Index Scan using don_thuoc_pkey on don_thuoc d  (cost=0.29..8.30 rows=1 width=8) (never executed)
                      Index Cond: (don_thuoc_id = ct.don_thuoc_id)
                      Filter: ((trang_thai)::text = 'CHO_XUAT'::text)
                      Index Searches: 0
Planning Time: 0.331 ms
Execution Time: 0.558 ms
```

*Sau V9:*
```text
Result  (cost=14.02..14.03 rows=1 width=4) (actual time=0.046..0.046 rows=1.00 loops=1)
  Buffers: shared hit=3
  InitPlan 1
    ->  Aggregate  (cost=1.35..1.36 rows=1 width=8) (actual time=0.009..0.009 rows=1.00 loops=1)
          Buffers: shared hit=1
          ->  Seq Scan on lo_thuoc l  (cost=0.00..1.35 rows=1 width=4) (actual time=0.006..0.007 rows=1.00 loops=1)
                Filter: ((thuoc_id = 1) AND (han_su_dung > CURRENT_DATE))
                Rows Removed by Filter: 19
                Buffers: shared hit=1
  InitPlan 2
    ->  Aggregate  (cost=12.65..12.66 rows=1 width=8) (actual time=0.035..0.035 rows=1.00 loops=1)
          Buffers: shared hit=2
          ->  Nested Loop  (cost=0.57..12.64 rows=1 width=4) (actual time=0.035..0.035 rows=0.00 loops=1)
                Buffers: shared hit=2
                ->  Index Only Scan using idx_ct_don_thuoc_tam_giu_covering on chi_tiet_don_thuoc ct  (cost=0.29..4.30 rows=1 width=12) (actual time=0.034..0.034 rows=0.00 loops=1)
                      Index Cond: (thuoc_id = 1)
                      Heap Fetches: 0
                      Index Searches: 1
                      Buffers: shared hit=2
                ->  Index Scan using don_thuoc_pkey on don_thuoc d  (cost=0.29..8.30 rows=1 width=8) (never executed)
                      Index Cond: (don_thuoc_id = ct.don_thuoc_id)
                      Filter: ((trang_thai)::text = 'CHO_XUAT'::text)
                      Index Searches: 0
Planning Time: 0.394 ms
Execution Time: 0.102 ms
```

**Giải thích kế hoạch thực thi:**
- **Trước V9:** Bảng `chi_tiet_don_thuoc` (18.240 dòng) chỉ có chỉ mục `UNIQUE(don_thuoc_id, thuoc_id)` với cột dẫn đầu là `don_thuoc_id`. Khi lọc `WHERE ct.thuoc_id = 1`, PostgreSQL phải quét 74 trang chỉ mục (`cost=426.85`, `0.558 ms`).
- **Sau V9:** Với **Covering Index** `idx_ct_don_thuoc_tam_giu_covering (thuoc_id) INCLUDE (don_thuoc_id, so_luong)` kết hợp `VACUUM ANALYZE`, PostgreSQL chuyển sang **`Index Only Scan`** (`Heap Fetches: 0`), không cần chạm bảng gốc (heap). Số trang buffer giảm **96%** (`75 → 3`) và thời gian thực thi lõi giảm **5,5 lần** (`0,558 ms → 0,102 ms`); truy vấn Q10 toàn bộ giảm từ **79,06 ms → 50,18 ms** và buffers giảm gần một nửa (`25.887 → 13.772`).
- *(Lưu ý về `lo_thuoc`: tập seed hiện chỉ có 20 lô nằm trọn trong 1 trang dữ liệu nên CBO chọn `Seq Scan` 1 trang là tối ưu; khi kho phát sinh hàng nghìn lô thuốc theo thời gian, `idx_lo_thuoc_fefo_covering` sẽ kích hoạt `Index Only Scan` tương tự.)*

---

#### 3.2. Truy vấn Q12 – Truy vết thay đổi số lượng trong JSONB (`audit_log` – 8.640 bản ghi)

**Trước V9 (chưa có GIN index, lọc theo JSONB `@>`):**
```text
Sort  (cost=1200.03..1200.03 rows=1 width=80) (actual time=3.151..3.152 rows=0.00 loops=1)
  Sort Key: thoi_diem DESC
  Sort Method: quicksort  Memory: 25kB
  Buffers: shared hit=1092
  ->  Seq Scan on audit_log a  (cost=0.00..1200.02 rows=1 width=80) (actual time=3.143..3.144 rows=0.00 loops=1)
        Filter: (data_changes @> '{"changed": {"so_luong": {"old": 10}}}'::jsonb)
        Rows Removed by Filter: 8640
        Buffers: shared hit=1092
Planning Time: 0.444 ms
Execution Time: 3.184 ms
```

**Sau V9 (có `idx_audit_log_data_changes_gin` dùng `jsonb_path_ops`):**
```text
Sort  (cost=21.13..21.13 rows=1 width=80) (actual time=0.079..0.079 rows=0.00 loops=1)
  Sort Key: thoi_diem DESC
  Sort Method: quicksort  Memory: 25kB
  Buffers: shared hit=4
  ->  Bitmap Heap Scan on audit_log a  (cost=17.09..21.12 rows=1 width=80) (actual time=0.064..0.064 rows=0.00 loops=1)
        Recheck Cond: (data_changes @> '{"changed": {"so_luong": {"old": 10}}}'::jsonb)
        Buffers: shared hit=4
        ->  Bitmap Index Scan on idx_audit_log_data_changes_gin  (cost=0.00..17.09 rows=1 width=0) (actual time=0.054..0.054 rows=0.00 loops=1)
              Index Cond: (data_changes @> '{"changed": {"so_luong": {"old": 10}}}'::jsonb)
              Index Searches: 1
              Buffers: shared hit=4
Planning Time: 0.445 ms
Execution Time: 0.129 ms
```

**Giải thích kế hoạch thực thi:**
- **Trước V9:** Không có chỉ mục cho cột JSONB `data_changes`, nên khi truy vết theo nội dung thay đổi bên trong JSONB, PostgreSQL buộc phải **`Seq Scan`** đọc toàn bộ **1.092 trang** của `audit_log` và giải mã JSONB trên cả **8.640 bản ghi** (`Rows Removed by Filter: 8640`, mất `3,184 ms`).
- **Sau V9:** Chỉ mục GIN `idx_audit_log_data_changes_gin (data_changes jsonb_path_ops)` lập chỉ mục trực tiếp các cặp đường dẫn–giá trị JSONB (kích thước gọn hơn `jsonb_ops` mặc định). PostgreSQL chuyển hẳn sang **`Bitmap Index Scan`** trên `idx_audit_log_data_changes_gin`, chỉ đọc **4 trang buffer** (giảm **99,6%**, từ `1.092 → 4`) và rút ngắn thời gian thực thi **24,7 lần** (`3,184 ms → 0,129 ms`).
- *(Ghi chú bổ sung: khi Q12 đi kèm bộ lọc hẹp theo thời gian trong tuần `ten_bang = 'chi_tiet_don_thuoc' AND thoi_diem >= date_trunc('week', NOW())`, CBO có thể kết hợp hoặc chọn chỉ mục B-tree `idx_audit_log_truy_vet` đã tạo ở V4 — đo thực tế đạt `0,095 ms`, `2 buffers`; còn khi truy vết trên toàn lịch sử JSONB bằng `@>`, GIN `jsonb_path_ops` phát huy hiệu quả vượt trội.)*

---

#### 3.3. Truy vấn Q09 – Top 5 thuốc kê nhiều nhất theo tháng (Window Function `RANK()`)

**Trước V9:**
```text
Sort  (cost=11633.50..11679.10 rows=18240 width=396) (actual time=14.732..14.736 rows=65.00 loops=1)
  Sort Key: x.thang DESC, x.hang, x.ten_thuoc
  Sort Method: quicksort  Memory: 29kB
  Buffers: shared hit=749
  ->  Subquery Scan on x  (cost=6487.91..7035.09 rows=18240 width=396) (actual time=14.669..14.708 rows=65.00 loops=1)
        Buffers: shared hit=749
        ->  WindowAgg  (cost=6487.91..6852.69 rows=18240 width=404) (actual time=14.669..14.703 rows=65.00 loops=1)
              Window: w1 AS (PARTITION BY tt.thang ORDER BY tt.tong_so_luong ROWS UNBOUNDED PRECEDING)
              Run Condition: (rank() OVER w1 <= 5)
              Storage: Memory  Maximum Storage: 17kB
              Buffers: shared hit=749
              ->  Sort  (cost=6487.89..6533.49 rows=18240 width=388) (actual time=14.659..14.665 rows=104.00 loops=1)
                    Sort Key: tt.thang, tt.tong_so_luong DESC
                    Sort Method: quicksort  Memory: 30kB
                    Buffers: shared hit=749
                    ->  Subquery Scan on tt  (cost=1450.87..1952.47 rows=18240 width=388) (actual time=14.572..14.626 rows=104.00 loops=1)
                          Buffers: shared hit=749
                          ->  HashAggregate  (cost=1450.87..1770.07 rows=18240 width=404) (actual time=14.571..14.617 rows=104.00 loops=1)
                                Group Key: date_trunc('month'::text, d.ngay_ke), t.ma_thuoc
                                Batches: 1  Memory Usage: 289kB
                                Buffers: shared hit=749
                                ->  Hash Join  (cost=635.02..1314.07 rows=18240 width=404) (actual time=2.697..11.881 rows=18240.00 loops=1)
                                      Hash Cond: (ct.thuoc_id = t.thuoc_id)
                                      Buffers: shared hit=749
                                      ->  Hash Join  (cost=623.00..1206.30 rows=18240 width=20) (actual time=2.657..7.527 rows=18240.00 loops=1)
                                            Hash Cond: (ct.don_thuoc_id = d.don_thuoc_id)
                                            Buffers: shared hit=748
                                            ->  Seq Scan on chi_tiet_don_thuoc ct  (cost=0.00..535.40 rows=18240 width=20) (actual time=0.003..1.099 rows=18240.00 loops=1)
                                                  Buffers: shared hit=353
                                            ->  Hash  (cost=509.00..509.00 rows=9120 width=16) (actual time=2.603..2.603 rows=9120.00 loops=1)
                                                  Buckets: 16384  Batches: 1  Memory Usage: 556kB
                                                  Buffers: shared hit=395
                                                  ->  Seq Scan on don_thuoc d  (cost=0.00..509.00 rows=9120 width=16) (actual time=0.092..1.416 rows=9120.00 loops=1)
                                                        Filter: ((trang_thai)::text <> 'DA_HUY'::text)
                                                        Buffers: shared hit=395
                                      ->  Hash  (cost=10.90..10.90 rows=90 width=384) (actual time=0.021..0.021 rows=12.00 loops=1)
                                            Buckets: 1024  Batches: 1  Memory Usage: 9kB
                                            Buffers: shared hit=1
                                            ->  Seq Scan on thuoc t  (cost=0.00..10.90 rows=90 width=384) (actual time=0.011..0.013 rows=12.00 loops=1)
                                                  Buffers: shared hit=1
Planning Time: 0.471 ms
Execution Time: 15.032 ms
```

**Sau V9:**
```text
Sort  (cost=11633.50..11679.10 rows=18240 width=396) (actual time=14.731..14.736 rows=65.00 loops=1)
  ...
  ->  WindowAgg  (cost=6487.91..6852.69 rows=18240 width=404) (actual time=14.659..14.697 rows=65.00 loops=1)
        Window: w1 AS (PARTITION BY tt.thang ORDER BY tt.tong_so_luong ROWS UNBOUNDED PRECEDING)
        Run Condition: (rank() OVER w1 <= 5)
        Storage: Memory  Maximum Storage: 17kB
        Buffers: shared hit=749
        ...
        ->  Hash Join  (cost=623.00..1206.30 rows=18240 width=20) (actual time=2.481..7.151 rows=18240.00 loops=1)
              ->  Seq Scan on chi_tiet_don_thuoc ct  (actual time=0.004..1.075 rows=18240.00 loops=1)
                    Buffers: shared hit=353
              ->  Hash (don_thuoc d, 9120 rows, Buffers: shared hit=395)
Planning Time: 0.453 ms
Execution Time: 15.067 ms
```

**Giải thích kế hoạch thực thi:**
- Q09 là truy vấn phân tích tổng hợp (OLAP) trên **toàn bộ** `chi_tiet_don_thuoc` (18.240 dòng) và `don_thuoc` (9.120 dòng, tỷ lệ `trang_thai <> 'DA_HUY'` là 100%), không có mệnh đề `WHERE` chọn lọc hẹp theo `thuoc_id` hay khoảng ngày.
- Do đó, cả trước và sau V9, bộ tối ưu chi phí (Cost-Based Optimizer) của PostgreSQL 18 đều chọn **`Seq Scan` + `Hash Join` + `HashAggregate` + `WindowAgg`** với tối ưu `Run Condition: (rank() OVER w1 <= 5)` (dừng sớm mỗi partition ngay khi đủ hạng 5), chỉ tốn **15,0 ms** và **749 buffers** (`289 kB` bộ nhớ cho `HashAggregate`, `17 kB` cho `WindowAgg`, không tràn đĩa).
- Đây là hành vi chuẩn của PostgreSQL: khi phải đọc 100% bảng, đọc tuần tự (`Seq Scan`) kết hợp `Hash Join` nhanh hơn duyệt cây B-tree. Các chỉ mục trong V9 phục vụ đúng các truy vấn có độ chọn lọc cao (Q10 lọc theo `thuoc_id`, Q12 lọc theo JSONB) mà không làm chậm truy vấn báo cáo tổng hợp Q09.
