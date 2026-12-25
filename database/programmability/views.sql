-- =============================================================================
-- database/programmability/views.sql
-- Tổng hợp tách riêng toàn bộ 4 View của đồ án DT01 – Quản lý bệnh viện
--
-- Lưu ý Flyway:
--   - Các file phiên bản trong database/migrations/ (V1 → V8) vẫn là nguồn chạy
--     tự động của Flyway/Spring Boot.
--   - File này tách riêng nhóm View để thuận tiện tra cứu, kiểm thử và chấm bài.
--   - Phụ thuộc: V1 (bảng gốc) và functions.sql (fn_ton_kha_dung cho View 1).
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. v_thuoc_kha_dung (Nguồn: V6__xuat_kho_va_nghiep_vu_bac_si.sql – TV3)
--    View thuốc khả dụng cho bác sĩ: không lộ giá nhập/lô, chỉ thuốc còn tồn
--    khả dụng > 0 (dùng lại fn_ton_kha_dung, chỉ tính lô han_su_dung > hôm nay).
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_thuoc_kha_dung AS
SELECT t.thuoc_id, t.ma_thuoc, t.ten_thuoc, t.hoat_chat, t.don_vi_tinh, t.gia_ban,
       t.thuoc_bhyt, k.ton_kha_dung
FROM thuoc t
CROSS JOIN LATERAL (SELECT fn_ton_kha_dung(t.thuoc_id) AS ton_kha_dung) k
WHERE t.is_active
  AND k.ton_kha_dung > 0;

-- -----------------------------------------------------------------------------
-- 2. v_ho_so_benh_nhan_an_danh (Nguồn: V7__view_phan_quyen.sql – TV4, BR13)
--    View hồ sơ bệnh nhân ẩn danh cho dược sĩ / kỹ thuật viên; ẩn CCCD, SĐT,
--    địa chỉ, chẩn đoán; bật security_barrier = true.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW public.v_ho_so_benh_nhan_an_danh
WITH (security_barrier = true) AS
SELECT
    bn.benh_nhan_id,
    bn.ma_benh_nhan,
    bn.ho_ten,
    EXTRACT(YEAR FROM bn.ngay_sinh)::int AS nam_sinh,
    bn.gioi_tinh
FROM public.benh_nhan bn;

COMMENT ON VIEW public.v_ho_so_benh_nhan_an_danh IS
    'BR13: View ho so benh nhan an danh cho duoc si/ky thuat vien; an cccd, so_dien_thoai, dia_chi, chan doan';

-- -----------------------------------------------------------------------------
-- 3. v_hang_doi_bac_si (Nguồn: V8__views_bao_cao.sql – TV1, UC06 & BR12)
--    Lọc hàng ca khám (CHO_KHAM, DANG_KHAM) của đúng bác sĩ đang đăng nhập
--    thông qua biến phiên app.current_user_id; bật security_barrier = true.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_hang_doi_bac_si
WITH (security_barrier = true) AS
SELECT
    ck.ca_kham_id,
    ck.ma_ca_kham,
    ck.trang_thai,
    lh.ngay_kham,
    lh.ca_kham          AS buoi_kham,
    lh.so_thu_tu,
    ck.thoi_gian_kham,
    kp.ma_khoa,
    kp.ten_khoa,
    bn.benh_nhan_id,
    bn.ma_benh_nhan,
    bn.ho_ten           AS ten_benh_nhan,
    bn.ngay_sinh,
    bn.gioi_tinh
FROM ca_kham ck
JOIN tai_khoan tk
  ON tk.nhan_vien_id = ck.bac_si_id
 AND tk.tai_khoan_id = NULLIF(current_setting('app.current_user_id', true), '')::BIGINT
 AND tk.is_active = TRUE
JOIN benh_nhan bn
  ON bn.benh_nhan_id = ck.benh_nhan_id
JOIN khoa_phong kp
  ON kp.khoa_phong_id = ck.khoa_phong_id
LEFT JOIN lich_hen lh
  ON lh.lich_hen_id = ck.lich_hen_id
WHERE ck.trang_thai IN ('CHO_KHAM', 'DANG_KHAM')
ORDER BY
    CASE ck.trang_thai WHEN 'DANG_KHAM' THEN 1 ELSE 2 END,
    lh.so_thu_tu NULLS LAST,
    ck.thoi_gian_kham;

COMMENT ON VIEW v_hang_doi_bac_si IS
    'Hàng đợi ca khám (CHO_KHAM, DANG_KHAM) của bác sĩ đang đăng nhập qua app.current_user_id (UC06, BR12).';

-- -----------------------------------------------------------------------------
-- 4. v_doanh_thu_thang (Nguồn: V8__views_bao_cao.sql – TV1)
--    Tổng hợp doanh thu hóa đơn đã thanh toán theo tháng và khoa phòng.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_doanh_thu_thang AS
SELECT
    date_trunc('month', COALESCE(hd.ngay_thanh_toan, hd.ngay_lap))::DATE AS thang,
    kp.khoa_phong_id,
    kp.ma_khoa,
    kp.ten_khoa,
    COUNT(hd.hoa_don_id)        AS so_hoa_don,
    SUM(hd.tien_kham)           AS tong_tien_kham,
    SUM(hd.tien_cls)            AS tong_tien_cls,
    SUM(hd.tien_thuoc)          AS tong_tien_thuoc,
    SUM(hd.bhyt_chi_tra)        AS tong_bhyt_chi_tra,
    SUM(hd.tong_tien)           AS tong_doanh_thu
FROM hoa_don hd
JOIN ca_kham ck
  ON ck.ca_kham_id = hd.ca_kham_id
JOIN khoa_phong kp
  ON kp.khoa_phong_id = ck.khoa_phong_id
WHERE hd.trang_thai = 'DA_THANH_TOAN'
GROUP BY
    date_trunc('month', COALESCE(hd.ngay_thanh_toan, hd.ngay_lap))::DATE,
    kp.khoa_phong_id,
    kp.ma_khoa,
    kp.ten_khoa
ORDER BY thang DESC, tong_doanh_thu DESC;

COMMENT ON VIEW v_doanh_thu_thang IS
    'Doanh thu hóa đơn đã thanh toán tổng hợp theo tháng và khoa.';
