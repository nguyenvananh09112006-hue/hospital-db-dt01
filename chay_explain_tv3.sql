-- =====================================================================
-- chay_explain_tv3.sql (Tuần 4 - TV3, Issue #50)
-- Hướng dẫn chạy trong DBeaver để lấy số liệu EXPLAIN (ANALYZE, BUFFERS)
-- TRƯỚC và SAU khi áp dụng V9__chi_muc_kho_va_audit.sql
--
-- Điều kiện: DB đã chạy V1..V6 + seed 01_danh_muc.sql + 02_giao_dich.sql
--            (dữ liệu mẫu lớn >= 100.000 bản ghi).
-- =====================================================================

-- BƯỚC 0: Kiểm tra số lượng bản ghi hiện có
SELECT 'lo_thuoc' AS bang, COUNT(*) AS so_ban_ghi FROM lo_thuoc
UNION ALL SELECT 'chi_tiet_don_thuoc', COUNT(*) FROM chi_tiet_don_thuoc
UNION ALL SELECT 'don_thuoc', COUNT(*) FROM don_thuoc
UNION ALL SELECT 'audit_log', COUNT(*) FROM audit_log
UNION ALL SELECT 'lich_hen', COUNT(*) FROM lich_hen;

-- =====================================================================
-- PHẦN A: CHẠY TRƯỚC KHI TẠO V9 (nếu đã lỡ tạo V9 thì DROP tạm 3 index)
-- =====================================================================
DROP INDEX IF EXISTS idx_lo_thuoc_fefo_covering;
DROP INDEX IF EXISTS idx_ct_don_thuoc_tam_giu_covering;
DROP INDEX IF EXISTS idx_audit_log_data_changes_gin;

ANALYZE lo_thuoc;
ANALYZE chi_tiet_don_thuoc;
ANALYZE don_thuoc;
ANALYZE audit_log;

-- 1A. TRƯỚC V9 - Q10 (tồn khả dụng / phần lõi fn_ton_kha_dung)
-- Ghi chú: EXPLAIN trên SELECT fn_ton_kha_dung(...) không bung chi tiết kế hoạch bên trong hàm SQL
-- có SECURITY DEFINER, nên chạy cả Q10 tổng thể VÀ câu truy vấn lõi bên trong fn_ton_kha_dung:
EXPLAIN (ANALYZE, BUFFERS)
SELECT t.ma_thuoc, t.ten_thuoc, k.ton_kha_dung, t.nguong_canh_bao,
       CASE
           WHEN k.ton_kha_dung <= 0                 THEN 'HET_HANG'
           WHEN k.ton_kha_dung <= t.nguong_canh_bao THEN 'SAP_HET'
           ELSE 'DU'
       END AS canh_bao
FROM thuoc t
CROSS JOIN LATERAL (SELECT fn_ton_kha_dung(t.thuoc_id) AS ton_kha_dung) k
WHERE t.is_active
ORDER BY (k.ton_kha_dung - t.nguong_canh_bao), t.ten_thuoc;

-- 1A-bis. TRƯỚC V9 - Truy vấn lõi bên trong fn_ton_kha_dung(1) để thấy rõ Seq Scan vs Index Only Scan
EXPLAIN (ANALYZE, BUFFERS)
SELECT (
    COALESCE((SELECT SUM(l.so_luong_ton)
              FROM lo_thuoc l
              WHERE l.thuoc_id = 1
                AND l.han_su_dung > CURRENT_DATE), 0)
  - COALESCE((SELECT SUM(ct.so_luong)
              FROM chi_tiet_don_thuoc ct
              JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
              WHERE ct.thuoc_id = 1
                AND d.trang_thai = 'CHO_XUAT'), 0)
)::INT AS ton_kha_dung;

-- 2A. TRƯỚC V9 - Q12 (lọc JSONB trên audit_log bằng toán tử @? tương thích jsonb_path_ops)
EXPLAIN (ANALYZE, BUFFERS)
SELECT d.ma_don_thuoc,
       th.ten_thuoc,
       a.thoi_diem,
       COALESCE(nv.ho_ten || ' (' || tk.ten_dang_nhap || ')', 'Không xác định') AS nguoi_sua,
       (a.data_changes -> 'changed' -> 'so_luong' ->> 'old')::INT AS so_luong_cu,
       (a.data_changes -> 'changed' -> 'so_luong' ->> 'new')::INT AS so_luong_moi
FROM audit_log a
JOIN don_thuoc d ON d.don_thuoc_id = (a.data_changes -> 'old' ->> 'don_thuoc_id')::BIGINT
JOIN thuoc th    ON th.thuoc_id    = (a.data_changes -> 'old' ->> 'thuoc_id')::BIGINT
LEFT JOIN tai_khoan tk ON tk.tai_khoan_id = a.nguoi_thuc_hien
LEFT JOIN nhan_vien nv ON nv.nhan_vien_id = tk.nhan_vien_id
WHERE a.ten_bang  = 'chi_tiet_don_thuoc'
  AND a.hanh_dong = 'UPDATE'
  AND a.data_changes @? '$.changed.so_luong'
  AND a.thoi_diem >= date_trunc('week', NOW())
ORDER BY a.thoi_diem DESC;

-- 3A. TRƯỚC V9 - Q09 (Window function RANK() top 5 thuốc kê nhiều nhất theo tháng)
EXPLAIN (ANALYZE, BUFFERS)
WITH thang_thuoc AS (
    SELECT date_trunc('month', d.ngay_ke)::DATE AS thang,
           t.thuoc_id, t.ma_thuoc, t.ten_thuoc,
           SUM(ct.so_luong) AS tong_so_luong
    FROM chi_tiet_don_thuoc ct
    JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
    JOIN thuoc t     ON t.thuoc_id     = ct.thuoc_id
    WHERE d.trang_thai <> 'DA_HUY'
    GROUP BY date_trunc('month', d.ngay_ke), t.thuoc_id, t.ma_thuoc, t.ten_thuoc
)
SELECT thang, hang, ma_thuoc, ten_thuoc, tong_so_luong
FROM (
    SELECT tt.*,
           RANK() OVER (PARTITION BY tt.thang ORDER BY tt.tong_so_luong DESC) AS hang
    FROM thang_thuoc tt
) x
WHERE hang <= 5
ORDER BY thang DESC, hang, ten_thuoc;

-- =====================================================================
-- PHẦN B: TẠO 3 CHỈ MỤC CỦA V9, CHẠY ANALYZE + VACUUM (cho Visibility Map
--         để PostgreSQL kích hoạt Index Only Scan), RỒI CHẠY LẠI EXPLAIN
-- =====================================================================
CREATE INDEX IF NOT EXISTS idx_lo_thuoc_fefo_covering
    ON lo_thuoc (thuoc_id, han_su_dung) INCLUDE (so_luong_ton);

CREATE INDEX IF NOT EXISTS idx_ct_don_thuoc_tam_giu_covering
    ON chi_tiet_don_thuoc (thuoc_id) INCLUDE (don_thuoc_id, so_luong);

CREATE INDEX IF NOT EXISTS idx_audit_log_data_changes_gin
    ON audit_log USING gin (data_changes jsonb_path_ops);

VACUUM ANALYZE lo_thuoc;
VACUUM ANALYZE chi_tiet_don_thuoc;
VACUUM ANALYZE don_thuoc;
VACUUM ANALYZE audit_log;

-- 1B. SAU V9 - Q10 tổng thể
EXPLAIN (ANALYZE, BUFFERS)
SELECT t.ma_thuoc, t.ten_thuoc, k.ton_kha_dung, t.nguong_canh_bao,
       CASE
           WHEN k.ton_kha_dung <= 0                 THEN 'HET_HANG'
           WHEN k.ton_kha_dung <= t.nguong_canh_bao THEN 'SAP_HET'
           ELSE 'DU'
       END AS canh_bao
FROM thuoc t
CROSS JOIN LATERAL (SELECT fn_ton_kha_dung(t.thuoc_id) AS ton_kha_dung) k
WHERE t.is_active
ORDER BY (k.ton_kha_dung - t.nguong_canh_bao), t.ten_thuoc;

-- 1B-bis. SAU V9 - Truy vấn lõi fn_ton_kha_dung(1)
EXPLAIN (ANALYZE, BUFFERS)
SELECT (
    COALESCE((SELECT SUM(l.so_luong_ton)
              FROM lo_thuoc l
              WHERE l.thuoc_id = 1
                AND l.han_su_dung > CURRENT_DATE), 0)
  - COALESCE((SELECT SUM(ct.so_luong)
              FROM chi_tiet_don_thuoc ct
              JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
              WHERE ct.thuoc_id = 1
                AND d.trang_thai = 'CHO_XUAT'), 0)
)::INT AS ton_kha_dung;

-- 2B. SAU V9 - Q12 (dùng GIN idx_audit_log_data_changes_gin)
EXPLAIN (ANALYZE, BUFFERS)
SELECT d.ma_don_thuoc,
       th.ten_thuoc,
       a.thoi_diem,
       COALESCE(nv.ho_ten || ' (' || tk.ten_dang_nhap || ')', 'Không xác định') AS nguoi_sua,
       (a.data_changes -> 'changed' -> 'so_luong' ->> 'old')::INT AS so_luong_cu,
       (a.data_changes -> 'changed' -> 'so_luong' ->> 'new')::INT AS so_luong_moi
FROM audit_log a
JOIN don_thuoc d ON d.don_thuoc_id = (a.data_changes -> 'old' ->> 'don_thuoc_id')::BIGINT
JOIN thuoc th    ON th.thuoc_id    = (a.data_changes -> 'old' ->> 'thuoc_id')::BIGINT
LEFT JOIN tai_khoan tk ON tk.tai_khoan_id = a.nguoi_thuc_hien
LEFT JOIN nhan_vien nv ON nv.nhan_vien_id = tk.nhan_vien_id
WHERE a.ten_bang  = 'chi_tiet_don_thuoc'
  AND a.hanh_dong = 'UPDATE'
  AND a.data_changes @? '$.changed.so_luong'
  AND a.thoi_diem >= date_trunc('week', NOW())
ORDER BY a.thoi_diem DESC;

-- 3B. SAU V9 - Q09 (Window function)
EXPLAIN (ANALYZE, BUFFERS)
WITH thang_thuoc AS (
    SELECT date_trunc('month', d.ngay_ke)::DATE AS thang,
           t.thuoc_id, t.ma_thuoc, t.ten_thuoc,
           SUM(ct.so_luong) AS tong_so_luong
    FROM chi_tiet_don_thuoc ct
    JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
    JOIN thuoc t     ON t.thuoc_id     = ct.thuoc_id
    WHERE d.trang_thai <> 'DA_HUY'
    GROUP BY date_trunc('month', d.ngay_ke), t.thuoc_id, t.ma_thuoc, t.ten_thuoc
)
SELECT thang, hang, ma_thuoc, ten_thuoc, tong_so_luong
FROM (
    SELECT tt.*,
           RANK() OVER (PARTITION BY tt.thang ORDER BY tt.tong_so_luong DESC) AS hang
    FROM thang_thuoc tt
) x
WHERE hang <= 5
ORDER BY thang DESC, hang, ten_thuoc;
