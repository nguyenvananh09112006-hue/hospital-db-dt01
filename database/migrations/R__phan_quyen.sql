-- =============================================================================
-- R__phan_quyen.sql - Cau hinh RBAC theo ma tran 2.7.2 va Issue #29
-- =============================================================================

-- 1. Tao 5 role an toan (idempotent)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_admin') THEN
        CREATE ROLE role_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_receptionist') THEN
        CREATE ROLE role_receptionist NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_doctor') THEN
        CREATE ROLE role_doctor NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_pharmacist') THEN
        CREATE ROLE role_pharmacist NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_technician') THEN
        CREATE ROLE role_technician NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'hospital_app_user') THEN
    CREATE ROLE hospital_app_user NOLOGIN;
END IF;
END
$$;

-- 2. Thu hoi quyen mac dinh cua PUBLIC
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC;

-- Quyen schema co ban
GRANT USAGE ON SCHEMA public TO role_admin, role_receptionist, role_doctor, role_pharmacist, role_technician, hospital_app_user;

-- Thu hoi toan bo quyen cu tren 21 bang that truoc khi cap lai (bao gom DELETE theo BR10)
DO $$
DECLARE
    tbl text;
    r text;
    all_tables text[] := ARRAY[
        'audit_log', 'benh_nhan', 'ca_kham', 'chi_tiet_chi_dinh',
        'chi_tiet_don_thuoc', 'chi_tiet_phieu_nhap', 'chi_tiet_xuat_lo',
        'dich_vu_cls', 'don_thuoc', 'hoa_don', 'khoa_phong', 'lich_hen',
        'lich_truc', 'lo_thuoc', 'nha_cung_cap', 'nhan_vien',
        'phieu_nhap_kho', 'tai_khoan', 'the_bhyt', 'thuoc', 'vai_tro'
    ];
    roles text[] := ARRAY[
        'role_admin', 'role_receptionist', 'role_doctor',
        'role_pharmacist', 'role_technician', 'hospital_app_user'
    ];
BEGIN
    FOREACH tbl IN ARRAY all_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            FOREACH r IN ARRAY roles LOOP
                EXECUTE format('REVOKE ALL PRIVILEGES ON TABLE public.%I FROM %I;', tbl, r);
            END LOOP;
        END IF;
    END LOOP;
END
$$;

-- 3. Quyen cho role_admin (dung Ma tran 2.7.2: chi quan tri, KHONG truy cap lam sang/kho)
DO $$
DECLARE
    tbl text;
    admin_cru_tables text[] := ARRAY[
        'khoa_phong',
        'dich_vu_cls',
        'nhan_vien',
        'vai_tro',
        'tai_khoan',
        'lich_truc',
        'thuoc',
        'nha_cung_cap'
    ];
BEGIN
    FOREACH tbl IN ARRAY admin_cru_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT, INSERT, UPDATE ON TABLE public.%I TO role_admin;', tbl);
        END IF;
    END LOOP;

    IF to_regclass('public.audit_log') IS NOT NULL THEN
        GRANT SELECT ON TABLE public.audit_log TO role_admin;
    END IF;
END
$$;

-- Cap quyen doc de app dang nhap
GRANT SELECT ON TABLE public.tai_khoan, public.vai_tro, public.nhan_vien TO hospital_app_user;

-- 4. Quyen nghiep vu cho role_receptionist
DO $$
DECLARE
    tbl text;
    reception_cru_tables text[] := ARRAY[
        'benh_nhan',
        'the_bhyt',
        'lich_hen',
        'ca_kham',
        'hoa_don'
    ];
    reception_read_tables text[] := ARRAY[
        'khoa_phong',
        'dich_vu_cls',
        'lich_truc'
    ];
BEGIN
    FOREACH tbl IN ARRAY reception_cru_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT, INSERT, UPDATE ON TABLE public.%I TO role_receptionist;', tbl);
        END IF;
    END LOOP;

    FOREACH tbl IN ARRAY reception_read_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT ON TABLE public.%I TO role_receptionist;', tbl);
        END IF;
    END LOOP;
END
$$;

-- 5. Quyen nghiep vu cho role_doctor
DO $$
DECLARE
    tbl text;
    doctor_read_tables text[] := ARRAY[
    'khoa_phong',
    'dich_vu_cls',
    'thuoc',
    'benh_nhan',
    'the_bhyt',
    'lich_hen',
    'lich_truc'
    ];
    doctor_ru_tables text[] := ARRAY[
        'ca_kham'
    ];
    doctor_cru_tables text[] := ARRAY[
        'chi_tiet_chi_dinh',
        'don_thuoc',
        'chi_tiet_don_thuoc'
    ];
BEGIN
    FOREACH tbl IN ARRAY doctor_read_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT ON TABLE public.%I TO role_doctor;', tbl);
        END IF;
    END LOOP;

    FOREACH tbl IN ARRAY doctor_ru_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT, UPDATE ON TABLE public.%I TO role_doctor;', tbl);
        END IF;
    END LOOP;

    FOREACH tbl IN ARRAY doctor_cru_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT, INSERT, UPDATE ON TABLE public.%I TO role_doctor;', tbl);
        END IF;
    END LOOP;
END
$$;
-- 6. Quyen nghiep vu kho cho role_pharmacist
DO $$
DECLARE
    tbl text;
    pharma_read_tables text[] := ARRAY[
        'khoa_phong',
        'dich_vu_cls',
        'thuoc',
        'nha_cung_cap',
        'lich_truc'
    ];
    pharma_ru_tables text[] := ARRAY[
        'don_thuoc',
        'chi_tiet_don_thuoc'
    ];
    pharma_cr_tables text[] := ARRAY[
        'chi_tiet_xuat_lo'
    ];
BEGIN
    FOREACH tbl IN ARRAY pharma_read_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT ON TABLE public.%I TO role_pharmacist;', tbl);
        END IF;
    END LOOP;

    FOREACH tbl IN ARRAY pharma_ru_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT, UPDATE ON TABLE public.%I TO role_pharmacist;', tbl);
        END IF;
    END LOOP;

    FOREACH tbl IN ARRAY pharma_cr_tables LOOP
      IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
        EXECUTE format('GRANT SELECT, INSERT, UPDATE ON TABLE public.%I TO role_pharmacist;', tbl);
      END IF;
    END LOOP;

    IF to_regclass('public.lo_thuoc') IS NOT NULL THEN
      GRANT SELECT, INSERT, UPDATE ON TABLE public.lo_thuoc TO role_pharmacist;
    END IF;
    IF to_regclass('public.phieu_nhap_kho') IS NOT NULL THEN
      GRANT SELECT, INSERT, UPDATE ON TABLE public.phieu_nhap_kho TO role_pharmacist;
    END IF;
    IF to_regclass('public.chi_tiet_phieu_nhap') IS NOT NULL THEN
      GRANT SELECT, INSERT, UPDATE ON TABLE public.chi_tiet_phieu_nhap TO role_pharmacist;
    END IF;
  END
$$;

-- 7. Quyen nghiep vu cho role_technician (BR13: khong cap SELECT truc tiep benh_nhan)
DO $$
DECLARE
    tbl text;
    tech_read_tables text[] := ARRAY[
        'khoa_phong',
        'dich_vu_cls',
        'lich_truc'
    ];
BEGIN
    FOREACH tbl IN ARRAY tech_read_tables LOOP
        IF to_regclass(format('public.%I', tbl)) IS NOT NULL THEN
            EXECUTE format('GRANT SELECT ON TABLE public.%I TO role_technician;', tbl);
        END IF;
    END LOOP;

    IF to_regclass('public.chi_tiet_chi_dinh') IS NOT NULL THEN
        GRANT SELECT, UPDATE ON TABLE public.chi_tiet_chi_dinh TO role_technician;
    END IF;
END
$$;

-- 8. Sequence USAGE/SELECT cho cac role co INSERT
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO role_admin, role_receptionist, role_doctor, role_pharmacist;

-- 9. Cap quyen thuc thi ham / thu tuc
DO $$
DECLARE
    fn_rec record;
    obj_kind text;
BEGIN
    FOR fn_rec IN
        SELECT p.oid::regprocedure AS sig, p.proname, p.prokind
        FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'public'
          AND p.proname IN ('sp_ke_don', 'fn_lich_su_don')
          AND p.prokind IN ('f', 'p')
    LOOP
        obj_kind := CASE WHEN fn_rec.prokind = 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END;
        IF fn_rec.proname = 'sp_ke_don' THEN
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_doctor;', obj_kind, fn_rec.sig);
        ELSE
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_admin;', obj_kind, fn_rec.sig);
        END IF;
    END LOOP;
END
$$;
-- 10. Quyen SELECT tren view phan quyen (Issue #34 / BR13)
-- 10. Quyền SELECT trên view phân quyền (Issue #34 / BR13)
DO $$
DECLARE
    v_name text;
    anon_views text[] := ARRAY[
        'v_ho_so_benh_nhan_an_danh'
    ];
BEGIN
    FOREACH v_name IN ARRAY anon_views LOOP
        IF to_regclass(format('public.%I', v_name)) IS NOT NULL THEN
            EXECUTE format(
                'GRANT SELECT ON TABLE public.%I TO role_pharmacist, role_technician;',
                v_name
            );
        END IF;
    END LOOP;

    IF to_regclass('public.v_thuoc_kha_dung') IS NOT NULL THEN
        GRANT SELECT ON TABLE public.v_thuoc_kha_dung TO role_doctor, role_pharmacist;
    END IF;

    IF to_regclass('public.v_hang_doi_bac_si') IS NOT NULL THEN
        GRANT SELECT ON TABLE public.v_hang_doi_bac_si TO role_doctor;
    END IF;

    IF to_regclass('public.v_doanh_thu_thang') IS NOT NULL THEN
        GRANT SELECT ON TABLE public.v_doanh_thu_thang TO role_admin, role_receptionist;
    END IF;
END $$;
-- 11. Cap quyen EXECUTE cho ham / thu tuc V3-V6 (an toan theo ten co that)
DO $$
DECLARE
    fn_rec record;
    obj_kind text;
BEGIN
    FOR fn_rec IN
        SELECT p.oid::regprocedure AS sig, p.proname, p.prokind
        FROM pg_proc p
        JOIN pg_namespace n ON n.oid = p.pronamespace
       WHERE n.nspname = 'public'
          AND p.proname IN (
              'sp_ke_don',
              'fn_lich_su_don',
              'sp_lap_hoa_don',
              'sp_xuat_kho_fefo',
              'fn_ton_kha_dung',
              'fn_tinh_vien_phi'
          )
          AND p.prokind IN ('f', 'p')
    LOOP
        obj_kind := CASE WHEN fn_rec.prokind = 'p' THEN 'PROCEDURE' ELSE 'FUNCTION' END;

        EXECUTE format('REVOKE EXECUTE ON %s %s FROM PUBLIC;', obj_kind, fn_rec.sig);

        IF fn_rec.proname = 'sp_ke_don' THEN
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_doctor;', obj_kind, fn_rec.sig);
        ELSIF fn_rec.proname = 'sp_lap_hoa_don' THEN
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_cashier') THEN
                EXECUTE format('REVOKE EXECUTE ON %s %s FROM role_cashier;', obj_kind, fn_rec.sig);
            END IF;
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_receptionist;', obj_kind, fn_rec.sig);
        ELSIF fn_rec.proname = 'sp_xuat_kho_fefo' THEN
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_pharmacist;', obj_kind, fn_rec.sig);
        ELSIF fn_rec.proname = 'fn_ton_kha_dung' THEN
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_doctor, role_pharmacist;', obj_kind, fn_rec.sig);
        ELSIF fn_rec.proname = 'fn_tinh_vien_phi' THEN
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_receptionist;', obj_kind, fn_rec.sig);
        ELSE
            EXECUTE format('GRANT EXECUTE ON %s %s TO role_admin;', obj_kind, fn_rec.sig);
        END IF;
    END LOOP;
END
$$;