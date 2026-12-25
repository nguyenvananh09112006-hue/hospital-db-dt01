-- =============================================================================
-- V8_1__toi_uu_thay_the_trigger.sql
-- Tối ưu kiến trúc CSDL: giảm từ 16 trigger xuống còn 7 trigger cốt lõi
-- bằng các cơ chế chuẩn của PostgreSQL 18 (CHECK, Row-Level Security, Procedure).
--
-- Tổng hợp 9 trigger được gỡ bỏ & thay thế:
--   1. BR15 (1 trigger: trg_br15_ngay_sinh)
--      -> Thay bằng CHECK constraint "chk_BR15_ngay_sinh" trên benh_nhan.
--   2. BR12 (4 trigger: trg_br12_ca_kham, trg_br12_don_thuoc,
--            trg_br12_chi_dinh, trg_br12_chi_tiet_don_thuoc)
--      -> Thay bằng Row-Level Security (ENABLE ROW LEVEL SECURITY + POLICY).
--   3. BR02 (2 trigger: trg_br02_don_thuoc, trg_br02_chi_dinh)
--      -> Thay bằng Stored Procedure (sp_ke_don đã kiểm tra sẵn + sp_tao_chi_dinh mới).
--   4. BR09 (1 trigger: trg_br09_chi_dinh)
--      -> Thay bằng CHECK "chk_BR09_ly_do_huy" + Stored Procedure sp_huy_chi_dinh.
--   5. BR04 (1 trigger: trg_br04_xuat_lo)
--      -> Đã được sp_xuat_kho_fefo (V6) và CHECK (so_luong_ton >= 0) (V1) đảm bảo.
--   (Bổ sung thêm CHECK "chk_BR14_ly_do_huy" trên hoa_don.)
--
-- 7 trigger cốt lõi ĐƯỢC GIỮ LẠI (không thể thay bằng CHECK/RLS):
--   - BR03 (1): trg_chan_ke_vuot_ton (yêu cầu đặc biệt #1 DT01: tồn khả dụng đa bảng + FOR UPDATE)
--   - BR05 (2): trg_br05_don_thuoc, trg_br05_chi_tiet_don_thuoc (bất biến đơn thuốc đã xuất)
--   - BR06 (3): trg_audit_don_thuoc, trg_audit_chi_tiet_don_thuoc, trg_audit_chi_tiet_chi_dinh
--               (yêu cầu đặc biệt #2 DT01: ghi vết JSONB tự động vào audit_log)
--   - BR14 (1): trg_br14_bao_ve_hoa_don (bất biến hóa đơn đã thanh toán / đã hủy)
--
-- Phiên bản V8_1 chạy ngay sau V8 và trước V9/V10 (không sửa V1..V8 đã merge).
-- =============================================================================

-- =============================================================================
-- PHẦN 1: THAY TRIGGER BR15 BẰNG CHECK CONSTRAINT (+ CHECK LÝ DO HỦY BR09, BR14)
-- =============================================================================
DROP TRIGGER IF EXISTS trg_br15_ngay_sinh ON benh_nhan;
DROP FUNCTION IF EXISTS fn_kiem_tra_br15_ngay_sinh();

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'public.benh_nhan'::regclass
          AND conname = 'chk_BR15_ngay_sinh'
    ) THEN
        ALTER TABLE public.benh_nhan
            ADD CONSTRAINT "chk_BR15_ngay_sinh"
            CHECK (ngay_sinh <= CURRENT_DATE);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'public.hoa_don'::regclass
          AND conname = 'chk_BR14_ly_do_huy'
    ) THEN
        ALTER TABLE public.hoa_don
            ADD CONSTRAINT "chk_BR14_ly_do_huy"
            CHECK (trang_thai <> 'DA_HUY' OR NULLIF(BTRIM(ly_do_huy), '') IS NOT NULL);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conrelid = 'public.chi_tiet_chi_dinh'::regclass
          AND conname = 'chk_BR09_ly_do_huy'
    ) THEN
        ALTER TABLE public.chi_tiet_chi_dinh
            ADD CONSTRAINT "chk_BR09_ly_do_huy"
            CHECK (trang_thai <> 'DA_HUY' OR NULLIF(BTRIM(ly_do_huy), '') IS NOT NULL);
    END IF;
END
$$;

-- =============================================================================
-- PHẦN 2: THAY 4 TRIGGER BR12 BẰNG ROW-LEVEL SECURITY (RLS / POLICY)
-- =============================================================================
DROP TRIGGER IF EXISTS trg_br12_ca_kham ON ca_kham;
DROP TRIGGER IF EXISTS trg_br12_don_thuoc ON don_thuoc;
DROP TRIGGER IF EXISTS trg_br12_chi_dinh ON chi_tiet_chi_dinh;
DROP TRIGGER IF EXISTS trg_br12_chi_tiet_don_thuoc ON chi_tiet_don_thuoc;
DROP FUNCTION IF EXISTS fn_br12_chu_ca_kham();

-- Cho phép các chính sách RLS gọi fn_bac_si_dang_nhap() (chỉ trả về nhan_vien_id của
-- chính bác sĩ trong biến phiên app.current_user_id, hoặc NULL với vai trò khác).
GRANT EXECUTE ON FUNCTION public.fn_bac_si_dang_nhap() TO PUBLIC;

-- 2.1. RLS trên ca_kham
ALTER TABLE public.ca_kham ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_ca_kham_select ON public.ca_kham;
CREATE POLICY pol_ca_kham_select ON public.ca_kham
    FOR SELECT
    USING (true);

DROP POLICY IF EXISTS pol_ca_kham_br12_insert ON public.ca_kham;
CREATE POLICY pol_ca_kham_br12_insert ON public.ca_kham
    FOR INSERT
    WITH CHECK (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap());

DROP POLICY IF EXISTS pol_ca_kham_br12_update ON public.ca_kham;
CREATE POLICY pol_ca_kham_br12_update ON public.ca_kham
    FOR UPDATE
    USING (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap())
    WITH CHECK (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap());

DROP POLICY IF EXISTS pol_ca_kham_br12_delete ON public.ca_kham;
CREATE POLICY pol_ca_kham_br12_delete ON public.ca_kham
    FOR DELETE
    USING (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap());

-- 2.2. RLS trên don_thuoc
ALTER TABLE public.don_thuoc ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_don_thuoc_select ON public.don_thuoc;
CREATE POLICY pol_don_thuoc_select ON public.don_thuoc
    FOR SELECT
    USING (true);

DROP POLICY IF EXISTS pol_don_thuoc_br12_insert ON public.don_thuoc;
CREATE POLICY pol_don_thuoc_br12_insert ON public.don_thuoc
    FOR INSERT
    WITH CHECK (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = don_thuoc.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

DROP POLICY IF EXISTS pol_don_thuoc_br12_update ON public.don_thuoc;
CREATE POLICY pol_don_thuoc_br12_update ON public.don_thuoc
    FOR UPDATE
    USING (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = don_thuoc.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    )
    WITH CHECK (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = don_thuoc.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

DROP POLICY IF EXISTS pol_don_thuoc_br12_delete ON public.don_thuoc;
CREATE POLICY pol_don_thuoc_br12_delete ON public.don_thuoc
    FOR DELETE
    USING (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = don_thuoc.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

-- 2.3. RLS trên chi_tiet_chi_dinh
ALTER TABLE public.chi_tiet_chi_dinh ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_chi_dinh_select ON public.chi_tiet_chi_dinh;
CREATE POLICY pol_chi_dinh_select ON public.chi_tiet_chi_dinh
    FOR SELECT
    USING (true);

DROP POLICY IF EXISTS pol_chi_dinh_br12_insert ON public.chi_tiet_chi_dinh;
CREATE POLICY pol_chi_dinh_br12_insert ON public.chi_tiet_chi_dinh
    FOR INSERT
    WITH CHECK (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = chi_tiet_chi_dinh.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

DROP POLICY IF EXISTS pol_chi_dinh_br12_update ON public.chi_tiet_chi_dinh;
CREATE POLICY pol_chi_dinh_br12_update ON public.chi_tiet_chi_dinh
    FOR UPDATE
    USING (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = chi_tiet_chi_dinh.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    )
    WITH CHECK (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = chi_tiet_chi_dinh.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

DROP POLICY IF EXISTS pol_chi_dinh_br12_delete ON public.chi_tiet_chi_dinh;
CREATE POLICY pol_chi_dinh_br12_delete ON public.chi_tiet_chi_dinh
    FOR DELETE
    USING (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1 FROM public.ca_kham ck
            WHERE ck.ca_kham_id = chi_tiet_chi_dinh.ca_kham_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

-- 2.4. RLS trên chi_tiet_don_thuoc
ALTER TABLE public.chi_tiet_don_thuoc ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_ct_don_thuoc_select ON public.chi_tiet_don_thuoc;
CREATE POLICY pol_ct_don_thuoc_select ON public.chi_tiet_don_thuoc
    FOR SELECT
    USING (true);

DROP POLICY IF EXISTS pol_ct_don_thuoc_br12_insert ON public.chi_tiet_don_thuoc;
CREATE POLICY pol_ct_don_thuoc_br12_insert ON public.chi_tiet_don_thuoc
    FOR INSERT
    WITH CHECK (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1
            FROM public.don_thuoc dt
            JOIN public.ca_kham ck ON ck.ca_kham_id = dt.ca_kham_id
            WHERE dt.don_thuoc_id = chi_tiet_don_thuoc.don_thuoc_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

DROP POLICY IF EXISTS pol_ct_don_thuoc_br12_update ON public.chi_tiet_don_thuoc;
CREATE POLICY pol_ct_don_thuoc_br12_update ON public.chi_tiet_don_thuoc
    FOR UPDATE
    USING (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1
            FROM public.don_thuoc dt
            JOIN public.ca_kham ck ON ck.ca_kham_id = dt.ca_kham_id
            WHERE dt.don_thuoc_id = chi_tiet_don_thuoc.don_thuoc_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    )
    WITH CHECK (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1
            FROM public.don_thuoc dt
            JOIN public.ca_kham ck ON ck.ca_kham_id = dt.ca_kham_id
            WHERE dt.don_thuoc_id = chi_tiet_don_thuoc.don_thuoc_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

DROP POLICY IF EXISTS pol_ct_don_thuoc_br12_delete ON public.chi_tiet_don_thuoc;
CREATE POLICY pol_ct_don_thuoc_br12_delete ON public.chi_tiet_don_thuoc
    FOR DELETE
    USING (
        fn_bac_si_dang_nhap() IS NULL
        OR EXISTS (
            SELECT 1
            FROM public.don_thuoc dt
            JOIN public.ca_kham ck ON ck.ca_kham_id = dt.ca_kham_id
            WHERE dt.don_thuoc_id = chi_tiet_don_thuoc.don_thuoc_id
              AND ck.bac_si_id = fn_bac_si_dang_nhap()
        )
    );

-- =============================================================================
-- PHẦN 3: THAY 4 TRIGGER BR02, BR09, BR04 BẰNG STORED PROCEDURE
-- =============================================================================
-- 3.1. Gỡ 2 trigger BR02 (sp_ke_don đã kiểm tra DANG_KHAM cho don_thuoc;
--      chi_tiet_chi_dinh chuyển sang sp_tao_chi_dinh)
DROP TRIGGER IF EXISTS trg_br02_don_thuoc ON don_thuoc;
DROP TRIGGER IF EXISTS trg_br02_chi_dinh ON chi_tiet_chi_dinh;
DROP FUNCTION IF EXISTS fn_br02_ca_kham_dang_kham();

-- 3.2. Gỡ trigger BR09 (chuyển sang sp_huy_chi_dinh + CHECK chk_BR09_ly_do_huy)
DROP TRIGGER IF EXISTS trg_br09_chi_dinh ON chi_tiet_chi_dinh;
DROP FUNCTION IF EXISTS fn_br09_huy_chi_dinh();

-- 3.3. Gỡ trigger BR04 (sp_xuat_kho_fefo đã lọc lô còn hạn & đủ tồn, kết hợp
--      CHECK so_luong_ton >= 0 ở V1)
DROP TRIGGER IF EXISTS trg_br04_xuat_lo ON chi_tiet_xuat_lo;
DROP FUNCTION IF EXISTS fn_br04_chi_tiet_xuat_lo();

-- 3.4. Thủ tục tạo chỉ định CLS (thay trg_br02_chi_dinh)
CREATE OR REPLACE PROCEDURE public.sp_tao_chi_dinh(
    p_ca_kham_id       BIGINT,
    p_bac_si_id        BIGINT,
    p_dich_vu_cls_id   BIGINT,
    p_so_luong         INT DEFAULT 1,
    INOUT p_chi_tiet_cd_id BIGINT DEFAULT NULL
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_trang_thai VARCHAR(20);
    v_bac_si_ca  BIGINT;
    v_don_gia    NUMERIC(12,2);
    v_active     BOOLEAN;
BEGIN
    IF p_so_luong IS NULL OR p_so_luong <= 0 THEN
        RAISE EXCEPTION 'sp_tao_chi_dinh: số lượng phải lớn hơn 0';
    END IF;

    SELECT trang_thai, bac_si_id
      INTO v_trang_thai, v_bac_si_ca
      FROM ca_kham
     WHERE ca_kham_id = p_ca_kham_id
     FOR SHARE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'sp_tao_chi_dinh: không tìm thấy ca khám %', p_ca_kham_id;
    END IF;

    IF v_trang_thai <> 'DANG_KHAM' THEN
        RAISE EXCEPTION 'BR02: Ca khám % đang ở trạng thái %, chỉ được chỉ định CLS khi DANG_KHAM',
            p_ca_kham_id, v_trang_thai
            USING ERRCODE = 'check_violation';
    END IF;

    IF v_bac_si_ca IS DISTINCT FROM p_bac_si_id THEN
        RAISE EXCEPTION 'BR12: Bác sĩ % không phụ trách ca khám %', p_bac_si_id, p_ca_kham_id
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    SELECT don_gia, is_active
      INTO v_don_gia, v_active
      FROM dich_vu_cls
     WHERE dich_vu_cls_id = p_dich_vu_cls_id;

    IF NOT FOUND OR NOT v_active THEN
        RAISE EXCEPTION 'sp_tao_chi_dinh: dịch vụ CLS % không tồn tại hoặc đã ngừng sử dụng', p_dich_vu_cls_id;
    END IF;

    INSERT INTO chi_tiet_chi_dinh (ca_kham_id, dich_vu_cls_id, so_luong, don_gia, trang_thai)
    VALUES (p_ca_kham_id, p_dich_vu_cls_id, p_so_luong, v_don_gia, 'CHO_THUC_HIEN')
    RETURNING chi_tiet_cd_id INTO p_chi_tiet_cd_id;
END;
$$;

COMMENT ON PROCEDURE public.sp_tao_chi_dinh(BIGINT, BIGINT, BIGINT, INT, BIGINT) IS
    'BR02/BR12: Tạo chỉ định CLS khi ca khám DANG_KHAM và đúng bác sĩ phụ trách (thay trg_br02_chi_dinh).';

REVOKE EXECUTE ON PROCEDURE public.sp_tao_chi_dinh(BIGINT, BIGINT, BIGINT, INT, BIGINT) FROM PUBLIC;

-- 3.5. Thủ tục hủy chỉ định CLS (thay trg_br09_chi_dinh)
CREATE OR REPLACE PROCEDURE public.sp_huy_chi_dinh(
    p_chi_tiet_cd_id BIGINT,
    p_bac_si_id      BIGINT,
    p_ly_do_huy      VARCHAR(255)
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_trang_thai VARCHAR(20);
    v_bac_si_ca  BIGINT;
BEGIN
    IF p_ly_do_huy IS NULL OR BTRIM(p_ly_do_huy) = '' THEN
        RAISE EXCEPTION 'BR09: Lý do hủy chỉ định không được để trống'
            USING ERRCODE = 'check_violation';
    END IF;

    SELECT cd.trang_thai, ck.bac_si_id
      INTO v_trang_thai, v_bac_si_ca
      FROM chi_tiet_chi_dinh cd
      JOIN ca_kham ck ON ck.ca_kham_id = cd.ca_kham_id
     WHERE cd.chi_tiet_cd_id = p_chi_tiet_cd_id
     FOR UPDATE OF cd;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'sp_huy_chi_dinh: không tìm thấy chỉ định %', p_chi_tiet_cd_id;
    END IF;

    IF v_bac_si_ca IS DISTINCT FROM p_bac_si_id THEN
        RAISE EXCEPTION 'BR12: Bác sĩ % không phụ trách ca khám của chỉ định %', p_bac_si_id, p_chi_tiet_cd_id
            USING ERRCODE = 'insufficient_privilege';
    END IF;

    IF v_trang_thai <> 'CHO_THUC_HIEN' THEN
        RAISE EXCEPTION 'BR09: Không được hủy chỉ định đang ở trạng thái % (chỉ hủy khi CHO_THUC_HIEN)', v_trang_thai
            USING ERRCODE = 'check_violation';
    END IF;

    UPDATE chi_tiet_chi_dinh
       SET trang_thai = 'DA_HUY',
           ly_do_huy  = BTRIM(p_ly_do_huy)
     WHERE chi_tiet_cd_id = p_chi_tiet_cd_id;
END;
$$;

COMMENT ON PROCEDURE public.sp_huy_chi_dinh(BIGINT, BIGINT, VARCHAR) IS
    'BR09/BR12: Hủy chỉ định CLS khi còn CHO_THUC_HIEN và bắt buộc lý do hủy (thay trg_br09_chi_dinh).';

REVOKE EXECUTE ON PROCEDURE public.sp_huy_chi_dinh(BIGINT, BIGINT, VARCHAR) FROM PUBLIC;
