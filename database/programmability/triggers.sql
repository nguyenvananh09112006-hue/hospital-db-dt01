-- =============================================================================
-- database/programmability/triggers.sql
-- Tổng hợp tách riêng 7 Trigger cốt lõi (5 hàm trigger) sau tối ưu V8_1
--
-- Danh mục 7 trigger ĐƯỢC GIỮ LẠI (bắt buộc ở tầng trigger, không thay bằng CHECK/RLS):
--   1. BR03 (1 trigger  – V3  ): trg_chan_ke_vuot_ton (tồn khả dụng đa bảng + FOR UPDATE)
--   2. BR05 (2 trigger  – V3_1): trg_br05_don_thuoc, trg_br05_chi_tiet_don_thuoc (bất biến đơn DA_XUAT)
--   3. BR06 (3 trigger  – V4  ): trg_audit_don_thuoc, trg_audit_chi_tiet_don_thuoc,
--                                trg_audit_chi_tiet_chi_dinh (audit_log JSONB tự động)
--   4. BR14 (1 trigger  – V5  ): trg_br14_bao_ve_hoa_don (bất biến hóa đơn DA_THANH_TOAN / DA_HUY)
--
-- 9 trigger ĐÃ ĐƯỢC GỠ & THAY THẾ ở V8_1__toi_uu_thay_the_trigger.sql:
--   - BR15 (1): trg_br15_ngay_sinh         -> CHECK "chk_BR15_ngay_sinh" (constraints_and_rls.sql)
--   - BR12 (4): trg_br12_* (4 bảng)        -> Row-Level Security / POLICY (constraints_and_rls.sql)
--   - BR02 (2): trg_br02_don_thuoc/chi_dinh -> sp_ke_don + sp_tao_chi_dinh (procedures.sql)
--   - BR09 (1): trg_br09_chi_dinh          -> CHECK "chk_BR09_ly_do_huy" + sp_huy_chi_dinh (procedures.sql)
--   - BR04 (1): trg_br04_xuat_lo           -> sp_xuat_kho_fefo + CHECK so_luong_ton >= 0 (V1)
-- =============================================================================

-- =============================================================================
-- 1. BR03 – Chặn kê đơn vượt tồn kho khả dụng (Nguồn: V3__ke_don_ton_kho.sql – TV3)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_chan_ke_vuot_ton()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_trang_thai_don VARCHAR(20);
    v_trang_thai_cu  VARCHAR(20);
    v_ten_thuoc      VARCHAR(150);
    v_ton            INT;
BEGIN
    SELECT trang_thai INTO v_trang_thai_don
    FROM don_thuoc
    WHERE don_thuoc_id = NEW.don_thuoc_id;

    IF v_trang_thai_don IS DISTINCT FROM 'CHO_XUAT' THEN
        RETURN NEW;
    END IF;

    SELECT ten_thuoc INTO v_ten_thuoc
    FROM thuoc
    WHERE thuoc_id = NEW.thuoc_id
    FOR UPDATE;

    v_ton := fn_ton_kha_dung(NEW.thuoc_id);

    IF TG_OP = 'UPDATE' AND OLD.thuoc_id = NEW.thuoc_id THEN
        SELECT trang_thai INTO v_trang_thai_cu
        FROM don_thuoc
        WHERE don_thuoc_id = OLD.don_thuoc_id;

        IF v_trang_thai_cu = 'CHO_XUAT' THEN
            v_ton := v_ton + OLD.so_luong;
        END IF;
    END IF;

    IF NEW.so_luong > v_ton THEN
        RAISE EXCEPTION 'BR03: Thuốc % chỉ còn % đơn vị khả dụng, không đủ kê %',
            v_ten_thuoc, GREATEST(v_ton, 0), NEW.so_luong;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_chan_ke_vuot_ton ON chi_tiet_don_thuoc;
CREATE TRIGGER trg_chan_ke_vuot_ton
    BEFORE INSERT OR UPDATE OF so_luong, thuoc_id ON chi_tiet_don_thuoc
    FOR EACH ROW
    EXECUTE FUNCTION fn_chan_ke_vuot_ton();

-- =============================================================================
-- 2. BR05 – Bất biến đơn thuốc đã xuất (Nguồn: V3_1__br05_don_da_xuat.sql – TV1)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_br05_chan_sua_don_da_xuat()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.trang_thai = 'DA_XUAT' THEN
        RAISE EXCEPTION 'BR05: Đơn % đã xuất thuốc, không được sửa hoặc xóa', OLD.ma_don_thuoc;
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_br05_don_thuoc ON don_thuoc;
CREATE TRIGGER trg_br05_don_thuoc
    BEFORE UPDATE OR DELETE ON don_thuoc
    FOR EACH ROW
    EXECUTE FUNCTION fn_br05_chan_sua_don_da_xuat();

CREATE OR REPLACE FUNCTION fn_br05_chan_sua_chi_tiet_don_da_xuat()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai don_thuoc.trang_thai%TYPE;
    v_ma_don     don_thuoc.ma_don_thuoc%TYPE;
BEGIN
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        SELECT trang_thai, ma_don_thuoc
          INTO v_trang_thai, v_ma_don
          FROM don_thuoc
         WHERE don_thuoc_id = OLD.don_thuoc_id
           FOR SHARE;

        IF v_trang_thai = 'DA_XUAT' THEN
            RAISE EXCEPTION 'BR05: Đơn % đã xuất thuốc, không được thêm, sửa hoặc xóa thuốc trong đơn', v_ma_don;
        END IF;
    END IF;

    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        SELECT trang_thai, ma_don_thuoc
          INTO v_trang_thai, v_ma_don
          FROM don_thuoc
         WHERE don_thuoc_id = NEW.don_thuoc_id
           FOR SHARE;

        IF v_trang_thai = 'DA_XUAT' THEN
            RAISE EXCEPTION 'BR05: Đơn % đã xuất thuốc, không được thêm, sửa hoặc xóa thuốc trong đơn', v_ma_don;
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_br05_chi_tiet_don_thuoc ON chi_tiet_don_thuoc;
CREATE TRIGGER trg_br05_chi_tiet_don_thuoc
    BEFORE INSERT OR UPDATE OR DELETE ON chi_tiet_don_thuoc
    FOR EACH ROW
    EXECUTE FUNCTION fn_br05_chan_sua_chi_tiet_don_da_xuat();

-- =============================================================================
-- 3. BR06 – Tự động ghi nhật ký audit_log dạng JSONB (Nguồn: V4__audit_log.sql – TV3)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_ghi_audit()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_old     JSONB := to_jsonb(OLD);
    v_new     JSONB;
    v_changed JSONB := '{}'::jsonb;
    v_user    BIGINT;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        v_new := to_jsonb(NEW);

        SELECT COALESCE(
                   jsonb_object_agg(o.key,
                                    jsonb_build_object('old', o.value, 'new', n.value)),
                   '{}'::jsonb)
          INTO v_changed
          FROM jsonb_each(v_old) AS o
          JOIN jsonb_each(v_new) AS n ON n.key = o.key
         WHERE o.value IS DISTINCT FROM n.value;

        IF v_changed = '{}'::jsonb THEN
            RETURN NULL;
        END IF;
    END IF;

    v_user := NULLIF(current_setting('app.current_user_id', true), '')::BIGINT;

    INSERT INTO audit_log (ten_bang, ban_ghi_id, hanh_dong, nguoi_thuc_hien, data_changes)
    VALUES (TG_TABLE_NAME,
            v_old ->> TG_ARGV[0],
            TG_OP,
            v_user,
            jsonb_build_object('old', v_old, 'new', v_new, 'changed', v_changed));

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_audit_don_thuoc ON don_thuoc;
CREATE TRIGGER trg_audit_don_thuoc
    AFTER UPDATE OR DELETE ON don_thuoc
    FOR EACH ROW EXECUTE FUNCTION fn_ghi_audit('don_thuoc_id');

DROP TRIGGER IF EXISTS trg_audit_chi_tiet_don_thuoc ON chi_tiet_don_thuoc;
CREATE TRIGGER trg_audit_chi_tiet_don_thuoc
    AFTER UPDATE OR DELETE ON chi_tiet_don_thuoc
    FOR EACH ROW EXECUTE FUNCTION fn_ghi_audit('chi_tiet_dt_id');

DROP TRIGGER IF EXISTS trg_audit_chi_tiet_chi_dinh ON chi_tiet_chi_dinh;
CREATE TRIGGER trg_audit_chi_tiet_chi_dinh
    AFTER UPDATE OR DELETE ON chi_tiet_chi_dinh
    FOR EACH ROW EXECUTE FUNCTION fn_ghi_audit('chi_tiet_cd_id');

-- =============================================================================
-- 4. BR14 – Bảo vệ bất biến hóa đơn (Nguồn: V5__hoa_don_va_rang_buoc.sql – TV2)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_kiem_tra_br14_hoa_don()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        IF OLD.trang_thai = 'DA_THANH_TOAN' THEN
            RAISE EXCEPTION
                'BR14: Khong duoc xoa hoa don da thanh toan';
        END IF;

        IF OLD.trang_thai = 'DA_HUY' THEN
            RAISE EXCEPTION
                'BR14: Khong duoc xoa hoa don da huy';
        END IF;

        RETURN OLD;
    END IF;

    IF OLD.trang_thai = 'DA_THANH_TOAN' THEN
        RAISE EXCEPTION
            'BR14: Khong duoc sua hoa don da thanh toan';
    END IF;

    IF OLD.trang_thai = 'DA_HUY' THEN
        RAISE EXCEPTION
            'BR14: Khong duoc sua hoa don da huy';
    END IF;

    IF NEW.trang_thai NOT IN (
        'DA_THANH_TOAN',
        'DA_HUY'
    ) THEN
        RAISE EXCEPTION
            'BR14: Hoa don CHO_THANH_TOAN chi duoc chuyen sang DA_THANH_TOAN hoac DA_HUY';
    END IF;

    IF NEW.trang_thai = 'DA_THANH_TOAN' THEN
        IF ROW(
            NEW.hoa_don_id,
            NEW.ma_hoa_don,
            NEW.ca_kham_id,
            NEW.tien_kham,
            NEW.tien_cls,
            NEW.tien_thuoc,
            NEW.bhyt_chi_tra,
            NEW.tong_tien,
            NEW.ngay_lap
        ) IS DISTINCT FROM ROW(
            OLD.hoa_don_id,
            OLD.ma_hoa_don,
            OLD.ca_kham_id,
            OLD.tien_kham,
            OLD.tien_cls,
            OLD.tien_thuoc,
            OLD.bhyt_chi_tra,
            OLD.tong_tien,
            OLD.ngay_lap
        ) THEN
            RAISE EXCEPTION
                'BR14: Khong duoc sua thong tin hoa don khi thanh toan';
        END IF;

        NEW.ngay_thanh_toan :=
            COALESCE(NEW.ngay_thanh_toan, CURRENT_TIMESTAMP);

        NEW.ly_do_huy := NULL;
    ELSE
        IF ROW(
            NEW.hoa_don_id,
            NEW.ma_hoa_don,
            NEW.ca_kham_id,
            NEW.thu_ngan_id,
            NEW.tien_kham,
            NEW.tien_cls,
            NEW.tien_thuoc,
            NEW.bhyt_chi_tra,
            NEW.tong_tien,
            NEW.ngay_lap
        ) IS DISTINCT FROM ROW(
            OLD.hoa_don_id,
            OLD.ma_hoa_don,
            OLD.ca_kham_id,
            OLD.thu_ngan_id,
            OLD.tien_kham,
            OLD.tien_cls,
            OLD.tien_thuoc,
            OLD.bhyt_chi_tra,
            OLD.tong_tien,
            OLD.ngay_lap
        ) THEN
            RAISE EXCEPTION
                'BR14: Khong duoc sua thong tin hoa don khi huy';
        END IF;

        IF NEW.ly_do_huy IS NULL
           OR BTRIM(NEW.ly_do_huy) = '' THEN
            RAISE EXCEPTION
                'BR14: Ly do huy hoa don khong duoc de trong';
        END IF;

        NEW.ngay_thanh_toan := NULL;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_br14_bao_ve_hoa_don ON hoa_don;
CREATE TRIGGER trg_br14_bao_ve_hoa_don
    BEFORE UPDATE OR DELETE ON hoa_don
    FOR EACH ROW
    EXECUTE FUNCTION fn_kiem_tra_br14_hoa_don();

COMMENT ON TRIGGER trg_br14_bao_ve_hoa_don ON hoa_don IS
    'BR14: Bao ve hoa don da thanh toan va hoa don da huy; bat buoc ly do huy.';
