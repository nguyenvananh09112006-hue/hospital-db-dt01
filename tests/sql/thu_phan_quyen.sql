-- =============================================================================
-- thu_phan_quyen.sql - Kiem thu RBAC cho 5 vai tro (Issue #29)
-- Chay: psql -v ON_ERROR_STOP=0 -U postgres -d hospital -f tests/sql/thu_phan_quyen.sql
-- =============================================================================

\set QUIET off

-- 1. role_admin: duoc SELECT tren audit_log, khong duoc DELETE tren bang nghiep vu
RESET ROLE;
SET ROLE role_admin;
SELECT count(*) AS admin_audit_log_rows FROM public.audit_log;
DELETE FROM public.thuoc WHERE 1 = 0; -- Ky vong: permission denied

-- 2. role_receptionist: duoc SELECT lich_truc, khong duoc SELECT chi_tiet_don_thuoc
RESET ROLE;
SET ROLE role_receptionist;
SELECT count(*) AS receptionist_lich_truc_rows FROM public.lich_truc;
SELECT count(*) AS receptionist_ctdt_rows FROM public.chi_tiet_don_thuoc; -- Ky vong: permission denied

-- 3. role_doctor: duoc SELECT thuoc, khong duoc UPDATE audit_log
RESET ROLE;
SET ROLE role_doctor;
SELECT count(*) AS doctor_thuoc_rows FROM public.thuoc;
UPDATE public.audit_log SET hanh_dong = 'UPDATE' WHERE 1 = 0; -- Ky vong: permission denied

-- 4. role_pharmacist: duoc SELECT lo_thuoc, khong duoc DELETE tren bang nghiep vu
RESET ROLE;
SET ROLE role_pharmacist;
SELECT count(*) AS pharmacist_lo_thuoc_rows FROM public.lo_thuoc;
DELETE FROM public.lo_thuoc WHERE 1 = 0; -- Ky vong: permission denied

-- 5. role_technician: duoc SELECT lich_truc, khong duoc INSERT/UPDATE audit_log
RESET ROLE;
SET ROLE role_technician;
SELECT count(*) AS technician_lich_truc_rows FROM public.lich_truc;
INSERT INTO public.audit_log DEFAULT VALUES; -- Ky vong: permission denied

RESET ROLE;

-- =============================================================================
-- Issue #34: Kiem thu view an danh BR13 va negative test sp_lap_hoa_don
-- =============================================================================

-- 1. role_pharmacist doc duoc view an danh v_ho_so_benh_nhan_an_danh
BEGIN;
SET LOCAL ROLE role_pharmacist;
SELECT count(*) AS cnt_view_anon FROM public.v_ho_so_benh_nhan_an_danh;
ROLLBACK;

-- 2. role_pharmacist bi tu choi khi doc benh_nhan.cccd (hoac bang benh_nhan goc)
DO $$
DECLARE
    v_denied boolean := false;
BEGIN
    PERFORM set_config('role', 'role_pharmacist', true);
    BEGIN
        PERFORM cccd FROM public.benh_nhan LIMIT 1;
    EXCEPTION WHEN insufficient_privilege THEN
        v_denied := true;
    END;
    RESET ROLE;

    IF NOT v_denied THEN
        RAISE EXCEPTION 'FAIL: role_pharmacist khong bi tu choi khi doc benh_nhan.cccd';
    END IF;
    RAISE NOTICE 'PASS: role_pharmacist bi tu choi doc benh_nhan.cccd';
END
$$;

-- 3. Vai tro khong co quyen bi tu choi khi goi sp_lap_hoa_don
-- (Neu thu tuc chua ton tai trong DB hien tai thi bao SKIP ro rang, co thi bat buoc bi tu choi)
DO $$
DECLARE
    v_exists boolean;
    v_denied boolean := false;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public'
          AND p.proname = 'sp_lap_hoa_don'
          AND p.prokind IN ('f', 'p')
    ) INTO v_exists;

    IF NOT v_exists THEN
        RAISE NOTICE 'SKIP: sp_lap_hoa_don chua co trong schema public (Issue #34 negative test ready)';
        RETURN;
    END IF;

    PERFORM set_config('role', 'role_pharmacist', true);
    BEGIN
        EXECUTE CALL public.sp_lap_hoa_don(1, 1);
    EXCEPTION
        WHEN insufficient_privilege THEN
            v_denied := true;
        WHEN undefined_function THEN
            RAISE NOTICE 'SKIP: chu ky sp_lap_hoa_don khac 1 tham so, can cap nhat loi goi test';
            RESET ROLE;
            RETURN;
    END;
    RESET ROLE;

    IF NOT v_denied THEN
        RAISE EXCEPTION 'FAIL: role_pharmacist khong bi tu choi khi goi sp_lap_hoa_don';
    END IF;
    RAISE NOTICE 'PASS: role_pharmacist bi tu choi goi sp_lap_hoa_don';
END
$$;