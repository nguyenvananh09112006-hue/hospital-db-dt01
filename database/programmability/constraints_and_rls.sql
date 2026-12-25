-- =============================================================================
-- database/programmability/constraints_and_rls.sql
-- Tách riêng các CHECK constraint và chính sách Row-Level Security (RLS / POLICY)
-- dùng để thay thế các trigger không cần thiết (Nguồn: V8_1__toi_uu_thay_the_trigger.sql)
-- =============================================================================

-- =============================================================================
-- 1. CHECK CONSTRAINTS (thay trg_br15_ngay_sinh & siết lý do hủy BR09, BR14)
-- =============================================================================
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
-- 2. ROW-LEVEL SECURITY (RLS) CHO BR12 (thay 4 trigger trg_br12_*)
--    Bác sĩ chỉ được INSERT / UPDATE / DELETE dữ liệu thuộc ca khám do chính mình phụ trách.
-- =============================================================================
GRANT EXECUTE ON FUNCTION public.fn_bac_si_dang_nhap() TO PUBLIC;

-- 2.1. ca_kham
ALTER TABLE public.ca_kham ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_ca_kham_select ON public.ca_kham;
CREATE POLICY pol_ca_kham_select ON public.ca_kham
    FOR SELECT USING (true);

DROP POLICY IF EXISTS pol_ca_kham_br12_insert ON public.ca_kham;
CREATE POLICY pol_ca_kham_br12_insert ON public.ca_kham
    FOR INSERT WITH CHECK (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap());

DROP POLICY IF EXISTS pol_ca_kham_br12_update ON public.ca_kham;
CREATE POLICY pol_ca_kham_br12_update ON public.ca_kham
    FOR UPDATE
    USING (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap())
    WITH CHECK (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap());

DROP POLICY IF EXISTS pol_ca_kham_br12_delete ON public.ca_kham;
CREATE POLICY pol_ca_kham_br12_delete ON public.ca_kham
    FOR DELETE USING (fn_bac_si_dang_nhap() IS NULL OR bac_si_id = fn_bac_si_dang_nhap());

-- 2.2. don_thuoc
ALTER TABLE public.don_thuoc ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_don_thuoc_select ON public.don_thuoc;
CREATE POLICY pol_don_thuoc_select ON public.don_thuoc
    FOR SELECT USING (true);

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

-- 2.3. chi_tiet_chi_dinh
ALTER TABLE public.chi_tiet_chi_dinh ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_chi_dinh_select ON public.chi_tiet_chi_dinh;
CREATE POLICY pol_chi_dinh_select ON public.chi_tiet_chi_dinh
    FOR SELECT USING (true);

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

-- 2.4. chi_tiet_don_thuoc
ALTER TABLE public.chi_tiet_don_thuoc ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS pol_ct_don_thuoc_select ON public.chi_tiet_don_thuoc;
CREATE POLICY pol_ct_don_thuoc_select ON public.chi_tiet_don_thuoc
    FOR SELECT USING (true);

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
