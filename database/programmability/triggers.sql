-- =============================================================================
-- database/programmability/triggers.sql
-- Tổng hợp tách riêng toàn bộ 16 Trigger (và 10 hàm trigger) phủ 9 quy tắc BR
--
-- Danh mục quy tắc nghiệp vụ (BR):
--   1. BR03 (V3   – TV3): trg_chan_ke_vuot_ton
--   2. BR05 (V3_1 – TV1): trg_br05_don_thuoc, trg_br05_chi_tiet_don_thuoc
--   3. BR06 (V4   – TV3): trg_audit_don_thuoc, trg_audit_chi_tiet_don_thuoc, trg_audit_chi_tiet_chi_dinh
--   4. BR14 (V5   – TV2): trg_br14_bao_ve_hoa_don
--   5. BR15 (V5   – TV2): trg_br15_ngay_sinh
--   6. BR02 (V6   – TV3): trg_br02_don_thuoc, trg_br02_chi_dinh
--   7. BR09 (V6   – TV3): trg_br09_chi_dinh
--   8. BR12 (V6   – TV3): trg_br12_ca_kham, trg_br12_don_thuoc, trg_br12_chi_dinh, trg_br12_chi_tiet_don_thuoc
--   9. BR04/BR11 (V6 – TV3): trg_br04_xuat_lo
--
-- Lưu ý Flyway:
--   - Các file phiên bản trong database/migrations/ (V1 → V8) vẫn là nguồn chạy
--     tự động của Flyway/Spring Boot.
--   - File này tách riêng nhóm Trigger để thuận tiện tra cứu, kiểm thử và chấm bài.
--   - Phụ thuộc: V1 và functions.sql (fn_ton_kha_dung, fn_bac_si_dang_nhap).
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
-- 4. BR14 – Bảo vệ hóa đơn (Nguồn: V5__hoa_don_va_rang_buoc.sql – TV2)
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

-- =============================================================================
-- 5. BR15 – Ngày sinh không được ở tương lai (Nguồn: V5__hoa_don_va_rang_buoc.sql – TV2)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_kiem_tra_br15_ngay_sinh()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.ngay_sinh > CURRENT_DATE THEN
        RAISE EXCEPTION
            'BR15: Ngay sinh khong duoc o tuong lai';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_br15_ngay_sinh ON benh_nhan;
CREATE TRIGGER trg_br15_ngay_sinh
    BEFORE INSERT OR UPDATE OF ngay_sinh ON benh_nhan
    FOR EACH ROW
    EXECUTE FUNCTION fn_kiem_tra_br15_ngay_sinh();

COMMENT ON TRIGGER trg_br15_ngay_sinh ON benh_nhan IS
    'BR15: Ngay sinh khong duoc lon hon ngay hien tai.';

-- =============================================================================
-- 6. BR02 – Chỉ kê đơn / chỉ định CLS khi ca khám DANG_KHAM (Nguồn: V6 – TV3)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_br02_ca_kham_dang_kham()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_tt VARCHAR(20);
BEGIN
    SELECT trang_thai INTO v_tt FROM ca_kham WHERE ca_kham_id = NEW.ca_kham_id;
    IF v_tt IS DISTINCT FROM 'DANG_KHAM' THEN
        RAISE EXCEPTION 'BR02: Ca khám % đang ở trạng thái %, chỉ được kê đơn/chỉ định khi DANG_KHAM',
            NEW.ca_kham_id, COALESCE(v_tt, 'không tồn tại')
            USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_br02_don_thuoc ON don_thuoc;
CREATE TRIGGER trg_br02_don_thuoc
    BEFORE INSERT ON don_thuoc
    FOR EACH ROW EXECUTE FUNCTION fn_br02_ca_kham_dang_kham();

DROP TRIGGER IF EXISTS trg_br02_chi_dinh ON chi_tiet_chi_dinh;
CREATE TRIGGER trg_br02_chi_dinh
    BEFORE INSERT ON chi_tiet_chi_dinh
    FOR EACH ROW EXECUTE FUNCTION fn_br02_ca_kham_dang_kham();

-- =============================================================================
-- 7. BR09 – Chỉ hủy / xóa chỉ định CLS khi còn CHO_THUC_HIEN (Nguồn: V6 – TV3)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_br09_huy_chi_dinh()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.trang_thai <> 'CHO_THUC_HIEN' THEN
        IF TG_OP = 'DELETE' THEN
            RAISE EXCEPTION 'BR09: Không được xóa chỉ định đang ở trạng thái % (chỉ xóa khi CHO_THUC_HIEN)', OLD.trang_thai
                USING ERRCODE = 'check_violation';
        ELSIF NEW.trang_thai = 'DA_HUY' THEN
            RAISE EXCEPTION 'BR09: Không được hủy chỉ định đang ở trạng thái % (chỉ hủy khi CHO_THUC_HIEN)', OLD.trang_thai
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_br09_chi_dinh ON chi_tiet_chi_dinh;
CREATE TRIGGER trg_br09_chi_dinh
    BEFORE UPDATE OF trang_thai OR DELETE ON chi_tiet_chi_dinh
    FOR EACH ROW EXECUTE FUNCTION fn_br09_huy_chi_dinh();

-- =============================================================================
-- 8. BR12 – Bác sĩ chỉ thao tác dữ liệu ca khám của chính mình (Nguồn: V6 – TV3)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_br12_chu_ca_kham()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_me    BIGINT := fn_bac_si_dang_nhap();
    v_row   JSONB;
    v_ca    BIGINT;
    v_chu   BIGINT;
BEGIN
    IF v_me IS NULL THEN
        RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
    END IF;

    FOR i IN 1..2 LOOP
        IF i = 1 THEN
            IF TG_OP = 'INSERT' THEN CONTINUE; END IF;
            v_row := to_jsonb(OLD);
        ELSE
            IF TG_OP = 'DELETE' THEN CONTINUE; END IF;
            v_row := to_jsonb(NEW);
        END IF;

        IF TG_TABLE_NAME = 'ca_kham' THEN
            v_chu := (v_row->>'bac_si_id')::BIGINT;
        ELSE
            IF TG_TABLE_NAME = 'chi_tiet_don_thuoc' THEN
                SELECT ca_kham_id INTO v_ca FROM don_thuoc
                WHERE don_thuoc_id = (v_row->>'don_thuoc_id')::BIGINT;
            ELSE
                v_ca := (v_row->>'ca_kham_id')::BIGINT;
            END IF;
            SELECT bac_si_id INTO v_chu FROM ca_kham WHERE ca_kham_id = v_ca;
        END IF;

        IF v_chu IS DISTINCT FROM v_me THEN
            RAISE EXCEPTION 'BR12: Bác sĩ % không được thao tác (%) trên dữ liệu của ca khám do bác sĩ % phụ trách',
                v_me, TG_OP, COALESCE(v_chu::TEXT, '?')
                USING ERRCODE = 'insufficient_privilege';
        END IF;
    END LOOP;

    RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END;
$$;

DROP TRIGGER IF EXISTS trg_br12_ca_kham ON ca_kham;
CREATE TRIGGER trg_br12_ca_kham
    BEFORE INSERT OR UPDATE OR DELETE ON ca_kham
    FOR EACH ROW EXECUTE FUNCTION fn_br12_chu_ca_kham();

DROP TRIGGER IF EXISTS trg_br12_don_thuoc ON don_thuoc;
CREATE TRIGGER trg_br12_don_thuoc
    BEFORE INSERT OR UPDATE OR DELETE ON don_thuoc
    FOR EACH ROW EXECUTE FUNCTION fn_br12_chu_ca_kham();

DROP TRIGGER IF EXISTS trg_br12_chi_dinh ON chi_tiet_chi_dinh;
CREATE TRIGGER trg_br12_chi_dinh
    BEFORE INSERT OR UPDATE OR DELETE ON chi_tiet_chi_dinh
    FOR EACH ROW EXECUTE FUNCTION fn_br12_chu_ca_kham();

DROP TRIGGER IF EXISTS trg_br12_chi_tiet_don_thuoc ON chi_tiet_don_thuoc;
CREATE TRIGGER trg_br12_chi_tiet_don_thuoc
    BEFORE INSERT OR UPDATE OR DELETE ON chi_tiet_don_thuoc
    FOR EACH ROW EXECUTE FUNCTION fn_br12_chu_ca_kham();

-- =============================================================================
-- 9. BR04 & BR11 – Bảo vệ chi tiết xuất lô (Nguồn: V6 – TV3)
-- =============================================================================
CREATE OR REPLACE FUNCTION fn_br04_chi_tiet_xuat_lo()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_lo       lo_thuoc%ROWTYPE;
    v_thuoc_dt BIGINT;
BEGIN
    SELECT * INTO v_lo FROM lo_thuoc WHERE lo_thuoc_id = NEW.lo_thuoc_id;
    SELECT thuoc_id INTO v_thuoc_dt FROM chi_tiet_don_thuoc WHERE chi_tiet_dt_id = NEW.chi_tiet_dt_id;

    IF v_lo.han_su_dung <= CURRENT_DATE THEN
        RAISE EXCEPTION 'BR04: Lô % (thuốc %) đã hết hạn ngày %, không được xuất',
            v_lo.so_lo, v_lo.thuoc_id, v_lo.han_su_dung USING ERRCODE = 'check_violation';
    END IF;
    IF v_lo.thuoc_id IS DISTINCT FROM v_thuoc_dt THEN
        RAISE EXCEPTION 'BR11: Lô % thuộc thuốc % nhưng dòng đơn kê thuốc %',
            v_lo.so_lo, v_lo.thuoc_id, v_thuoc_dt USING ERRCODE = 'check_violation';
    END IF;
    IF TG_OP = 'INSERT' AND v_lo.so_luong_ton < NEW.so_luong_xuat THEN
        RAISE EXCEPTION 'BR04: Lô % chỉ còn % nhưng yêu cầu xuất %',
            v_lo.so_lo, v_lo.so_luong_ton, NEW.so_luong_xuat USING ERRCODE = 'check_violation';
    END IF;
    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_br04_xuat_lo ON chi_tiet_xuat_lo;
CREATE TRIGGER trg_br04_xuat_lo
    BEFORE INSERT OR UPDATE OF lo_thuoc_id, so_luong_xuat ON chi_tiet_xuat_lo
    FOR EACH ROW EXECUTE FUNCTION fn_br04_chi_tiet_xuat_lo();
