-- =============================================================================
-- V7__view_phan_quyen.sql - View phan quyen an danh (Issue #34 / BR13)
-- =============================================================================

CREATE OR REPLACE VIEW public.v_ho_so_benh_nhan_an_danh
WITH (security_invoker = true) AS
SELECT
    bn.benh_nhan_id,
    bn.ma_benh_nhan,
    bn.ho_ten,
    EXTRACT(YEAR FROM bn.ngay_sinh)::int AS nam_sinh,
    bn.gioi_tinh
FROM public.benh_nhan bn;

COMMENT ON VIEW public.v_ho_so_benh_nhan_an_danh IS
    'BR13: View ho so benh nhan an danh cho duoc si/ky thuat vien; an cccd, so_dien_thoai, dia_chi, chan doan';