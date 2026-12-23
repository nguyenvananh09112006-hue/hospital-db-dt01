-- Test-only compatibility fixture from origin/main V5 + V6
-- ============================================================================
-- V5__hoa_don_va_rang_buoc.sql
-- TV2 - Tuan 3 - DT01
-- BR07: Tinh vien phi va lap hoa don
-- BR14: Bao ve hoa don
-- BR15: Ngay sinh benh nhan khong duoc o tuong lai
-- Phu thuoc V1-V4.
-- ============================================================================

CREATE SEQUENCE IF NOT EXISTS seq_hoa_don_ma
    AS BIGINT START WITH 1 INCREMENT BY 1;


-- ============================================================================
-- 1. BR07 - HAM TINH VIEN PHI
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_tinh_vien_phi(
    p_ca_kham_id BIGINT
)
RETURNS TABLE (
    tien_kham NUMERIC(12,2),
    tien_cls NUMERIC(12,2),
    tien_thuoc NUMERIC(12,2),
    bhyt_chi_tra NUMERIC(12,2)
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_benh_nhan_id BIGINT;
    v_ngay_kham DATE;
    v_muc_huong NUMERIC(5,2) := 0;
    v_cls_bhyt NUMERIC(12,2) := 0;
    v_thuoc_bhyt NUMERIC(12,2) := 0;
    v_tien_bhyt NUMERIC(12,2) := 0;
BEGIN
    SELECT ck.benh_nhan_id,
           ck.thoi_gian_kham::DATE,
           ck.tien_kham
      INTO v_benh_nhan_id, v_ngay_kham, tien_kham
      FROM ca_kham ck
     WHERE ck.ca_kham_id = p_ca_kham_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION
            'BR07: Khong tim thay ca kham %', p_ca_kham_id;
    END IF;

    tien_kham := COALESCE(tien_kham, 0);

    -- Tien CLS, khong tinh chi dinh da huy.
    SELECT COALESCE(SUM(cd.so_luong * cd.don_gia), 0)
      INTO tien_cls
      FROM chi_tiet_chi_dinh cd
     WHERE cd.ca_kham_id = p_ca_kham_id
       AND cd.trang_thai <> 'DA_HUY';

    -- Tien thuoc chi tinh don da xuat.
    SELECT COALESCE(SUM(ct.so_luong * ct.don_gia), 0)
      INTO tien_thuoc
      FROM chi_tiet_don_thuoc ct
      JOIN don_thuoc dt
        ON dt.don_thuoc_id = ct.don_thuoc_id
     WHERE dt.ca_kham_id = p_ca_kham_id
       AND dt.trang_thai = 'DA_XUAT';

    -- Lay muc huong BHYT con hieu luc tai ngay kham.
    SELECT tb.muc_huong
      INTO v_muc_huong
      FROM the_bhyt tb
     WHERE tb.benh_nhan_id = v_benh_nhan_id
       AND tb.is_active = TRUE
       AND v_ngay_kham BETWEEN tb.tu_ngay AND tb.den_ngay
     ORDER BY tb.muc_huong DESC, tb.den_ngay DESC
     LIMIT 1;

    IF NOT FOUND THEN
        v_muc_huong := 0;
    END IF;

    -- CLS thuoc danh muc BHYT.
    SELECT COALESCE(SUM(cd.so_luong * cd.don_gia), 0)
      INTO v_cls_bhyt
      FROM chi_tiet_chi_dinh cd
      JOIN dich_vu_cls dv
        ON dv.dich_vu_cls_id = cd.dich_vu_cls_id
     WHERE cd.ca_kham_id = p_ca_kham_id
       AND cd.trang_thai <> 'DA_HUY'
       AND dv.thuoc_bhyt = TRUE;

    -- Thuoc thuoc danh muc BHYT va da xuat.
    SELECT COALESCE(SUM(ct.so_luong * ct.don_gia), 0)
      INTO v_thuoc_bhyt
      FROM chi_tiet_don_thuoc ct
      JOIN don_thuoc dt
        ON dt.don_thuoc_id = ct.don_thuoc_id
      JOIN thuoc t
        ON t.thuoc_id = ct.thuoc_id
     WHERE dt.ca_kham_id = p_ca_kham_id
       AND dt.trang_thai = 'DA_XUAT'
       AND t.thuoc_bhyt = TRUE;

    v_tien_bhyt :=
        COALESCE(v_cls_bhyt, 0)
        + COALESCE(v_thuoc_bhyt, 0);

    bhyt_chi_tra := ROUND(
        v_tien_bhyt * COALESCE(v_muc_huong, 0) / 100.0,
        2
    );

    tien_cls := COALESCE(tien_cls, 0);
    tien_thuoc := COALESCE(tien_thuoc, 0);

    RETURN NEXT;
END;
$$;

COMMENT ON FUNCTION fn_tinh_vien_phi(BIGINT) IS
    'BR07: Tinh tien kham, CLS, thuoc da xuat va BHYT.';

REVOKE EXECUTE
ON FUNCTION fn_tinh_vien_phi(BIGINT)
FROM PUBLIC;


-- ============================================================================
-- 2. BR07 - THU TUC LAP HOA DON
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_lap_hoa_don(
    p_ca_kham_id BIGINT,
    p_thu_ngan_id BIGINT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_trang_thai_ca VARCHAR(20);
    v_tien_kham NUMERIC(12,2);
    v_tien_cls NUMERIC(12,2);
    v_tien_thuoc NUMERIC(12,2);
    v_bhyt_chi_tra NUMERIC(12,2);
    v_tong_tien NUMERIC(12,2);
    v_ma_hoa_don VARCHAR(25);
    v_error_message TEXT;
    v_error_state TEXT;
BEGIN
    BEGIN
        SELECT ck.trang_thai
          INTO v_trang_thai_ca
          FROM ca_kham ck
         WHERE ck.ca_kham_id = p_ca_kham_id
         FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION
                'BR07: Khong tim thay ca kham %', p_ca_kham_id;
        END IF;

        IF v_trang_thai_ca <> 'HOAN_THANH' THEN
            RAISE EXCEPTION
                'BR07: Chi lap hoa don khi ca kham HOAN_THANH';
        END IF;

        IF p_thu_ngan_id IS NULL
           OR NOT EXISTS (
                SELECT 1
                  FROM nhan_vien nv
                 WHERE nv.nhan_vien_id = p_thu_ngan_id
                   AND nv.is_active = TRUE
           )
        THEN
            RAISE EXCEPTION
                'BR07: Thu ngan khong ton tai hoac da ngung hoat dong';
        END IF;

        IF EXISTS (
            SELECT 1
              FROM hoa_don hd
             WHERE hd.ca_kham_id = p_ca_kham_id
               AND hd.trang_thai <> 'DA_HUY'
        ) THEN
            RAISE EXCEPTION
                'BR07: Ca kham da co hoa don chua huy';
        END IF;

        SELECT f.tien_kham,
               f.tien_cls,
               f.tien_thuoc,
               f.bhyt_chi_tra
          INTO v_tien_kham,
               v_tien_cls,
               v_tien_thuoc,
               v_bhyt_chi_tra
          FROM fn_tinh_vien_phi(p_ca_kham_id) f;

        v_tong_tien :=
            v_tien_kham
            + v_tien_cls
            + v_tien_thuoc
            - v_bhyt_chi_tra;

        IF v_tong_tien < 0 THEN
            RAISE EXCEPTION
                'BR07: Tong tien hoa don khong the am';
        END IF;

        v_ma_hoa_don :=
            'HD'
            || TO_CHAR(CURRENT_DATE, 'YYMMDD')
            || '-'
            || LPAD(NEXTVAL('seq_hoa_don_ma')::TEXT, 6, '0');

        INSERT INTO hoa_don (
            ma_hoa_don,
            ca_kham_id,
            thu_ngan_id,
            tien_kham,
            tien_cls,
            tien_thuoc,
            bhyt_chi_tra,
            tong_tien,
            trang_thai,
            ngay_lap,
            ngay_thanh_toan,
            ly_do_huy
        )
        VALUES (
            v_ma_hoa_don,
            p_ca_kham_id,
            p_thu_ngan_id,
            v_tien_kham,
            v_tien_cls,
            v_tien_thuoc,
            v_bhyt_chi_tra,
            v_tong_tien,
            'CHO_THANH_TOAN',
            CURRENT_TIMESTAMP,
            NULL,
            NULL
        );

        RAISE NOTICE 'Da lap hoa don %', v_ma_hoa_don;

    EXCEPTION
        WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS
                v_error_message = MESSAGE_TEXT,
                v_error_state = RETURNED_SQLSTATE;

            RAISE EXCEPTION
                USING
                    ERRCODE = v_error_state,
                    MESSAGE = v_error_message;
    END;
END;
$$;

COMMENT ON PROCEDURE sp_lap_hoa_don(BIGINT, BIGINT) IS
    'BR07: Lap hoa don cho ca kham HOAN_THANH.';

REVOKE EXECUTE
ON PROCEDURE sp_lap_hoa_don(BIGINT, BIGINT)
FROM PUBLIC;


-- ============================================================================
-- 3. BR14 - BAO VE HOA DON
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_kiem_tra_br14_hoa_don()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    -- Chan xoa hoa don da thanh toan.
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

    -- Hoa don da thanh toan khong duoc sua.
    IF OLD.trang_thai = 'DA_THANH_TOAN' THEN
        RAISE EXCEPTION
            'BR14: Khong duoc sua hoa don da thanh toan';
    END IF;

    -- Hoa don da huy khong duoc sua.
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

    -- Khi thanh toan: khong khoa thu_ngan_id.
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
        -- Khi huy: van khong cho thay doi thu_ngan_id.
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

        -- Bat buoc co ly do huy.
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

DROP TRIGGER IF EXISTS trg_br14_bao_ve_hoa_don
ON hoa_don;

CREATE TRIGGER trg_br14_bao_ve_hoa_don
BEFORE UPDATE OR DELETE ON hoa_don
FOR EACH ROW
EXECUTE FUNCTION fn_kiem_tra_br14_hoa_don();


-- ============================================================================
-- 4. BR15 - NGAY SINH KHONG DUOC O TUONG LAI
-- ============================================================================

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

DROP TRIGGER IF EXISTS trg_br15_ngay_sinh
ON benh_nhan;

CREATE TRIGGER trg_br15_ngay_sinh
BEFORE INSERT OR UPDATE OF ngay_sinh
ON benh_nhan
FOR EACH ROW
EXECUTE FUNCTION fn_kiem_tra_br15_ngay_sinh();


-- ============================================================================
-- COMMENT
-- ============================================================================

COMMENT ON TRIGGER trg_br14_bao_ve_hoa_don ON hoa_don IS
    'BR14: Bao ve hoa don da thanh toan va hoa don da huy; bat buoc ly do huy.';

COMMENT ON TRIGGER trg_br15_ngay_sinh ON benh_nhan IS
    'BR15: Ngay sinh khong duoc lon hon ngay hien tai.';

-- ============================================================================
-- KET THUC V5
-- ============================================================================

-- V6__xuat_kho_va_nghiep_vu_bac_si.sql  (Tuần 3 - TV3, Issue #33)
-- Gồm: BR02, BR04, BR09, BR11 (xuất kho FEFO), BR12 + view v_thuoc_kha_dung
-- Phụ thuộc: V1..V4 (fn_ton_kha_dung ở V3). KHÔNG phụ thuộc V5 (của TV2).
-- Quy ước: các hàm trigger đọc bảng mà vai trò gọi có thể không có quyền => SECURITY DEFINER
-- kèm SET search_path cố định (giống V3/V4) để không bị đánh tráo bảng.

-- ---------------------------------------------------------------------------
-- 0. Hàm phụ: lấy nhân viên đang đăng nhập (ứng dụng set app.current_user_id = tai_khoan_id)
--    Trả NULL nếu chưa set (seed, migration, admin chạy tay) hoặc tài khoản không hợp lệ.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_bac_si_dang_nhap()
RETURNS BIGINT
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_text TEXT := current_setting('app.current_user_id', true); -- true: không lỗi nếu chưa set
    v_nv   BIGINT;
BEGIN
    IF v_text IS NULL OR v_text !~ '^[0-9]+$' THEN
        RETURN NULL;
    END IF;
    -- Chỉ trả về khi tài khoản đang hoạt động VÀ có vai trò BAC_SI
    SELECT tk.nhan_vien_id INTO v_nv
    FROM tai_khoan tk
    JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
    WHERE tk.tai_khoan_id = v_text::BIGINT
      AND tk.is_active
      AND vt.ma_vai_tro = 'BAC_SI';
    RETURN v_nv;
END;
$$;

-- ---------------------------------------------------------------------------
-- 1. BR02: chỉ được kê đơn / chỉ định CLS khi ca khám đang DANG_KHAM
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- 2. BR09: chỉ hủy / xóa chỉ định CLS khi còn CHO_THUC_HIEN
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- 3. BR12: bác sĩ chỉ được tạo/sửa/xóa dữ liệu của ca khám do CHÍNH MÌNH phụ trách
--    Chỉ áp dụng khi người đăng nhập có vai trò BAC_SI (dược sĩ vẫn cần cập nhật don_thuoc).
--    Chủ sở hữu = ca_kham.bac_si_id. Dùng to_jsonb để 1 hàm dùng chung cho 4 bảng.
-- ---------------------------------------------------------------------------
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
        RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END; -- không phải bác sĩ đăng nhập: bỏ qua
    END IF;

    -- Kiểm tra bản ghi CŨ (UPDATE/DELETE) rồi bản ghi MỚI (INSERT/UPDATE)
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
            ELSE -- don_thuoc, chi_tiet_chi_dinh có sẵn ca_kham_id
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

-- Tên trigger "trg_br12_*" xếp SAU "trg_br05_*" và TRƯỚC "trg_chan_ke_vuot_ton" (Postgres chạy theo thứ tự tên)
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

-- ---------------------------------------------------------------------------
-- 4. View thuốc khả dụng cho bác sĩ: không lộ giá nhập/lô, chỉ thuốc còn tồn khả dụng > 0
--    (dùng lại fn_ton_kha_dung nên cùng quy tắc "lô còn hạn: han_su_dung > hôm nay")
-- ---------------------------------------------------------------------------
CREATE OR REPLACE VIEW v_thuoc_kha_dung AS
SELECT t.thuoc_id, t.ma_thuoc, t.ten_thuoc, t.hoat_chat, t.don_vi_tinh, t.gia_ban,
       t.thuoc_bhyt, k.ton_kha_dung
FROM thuoc t
CROSS JOIN LATERAL (SELECT fn_ton_kha_dung(t.thuoc_id) AS ton_kha_dung) k
WHERE t.is_active
  AND k.ton_kha_dung > 0;

-- ---------------------------------------------------------------------------
-- 5. BR04 + BR11: trigger bảo vệ chi_tiet_xuat_lo (chốt chặn cuối, kể cả khi INSERT tay)
--    - Lô hết hạn không được xuất (BR04)
--    - Lô phải đúng thuốc của dòng đơn (BR11)
--    - Không xuất quá tồn lô (BR04). Thủ tục phải INSERT dòng xuất TRƯỚC rồi mới trừ tồn.
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- 6. sp_xuat_kho_fefo: dược sĩ xuất kho cho 1 đơn, lấy lô HẾT HẠN SỚM NHẤT trước (FEFO)
--    Toàn bộ chạy trong 1 giao dịch của lời gọi CALL: lỗi ở đâu thì rollback hết, tồn không đổi.
--    Khóa: don_thuoc rồi các lô theo thứ tự (han_su_dung, lo_thuoc_id) => 2 dược sĩ xuất song song
--    không deadlock và không trừ trùng.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_xuat_kho_fefo(p_don_thuoc_id BIGINT, p_duoc_si_id BIGINT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_tt     VARCHAR(20);
    v_dong   RECORD;
    v_lo     RECORD;
    v_can    INT;   -- số lượng còn cần xuất cho dòng hiện tại
    v_lay    INT;
    v_so_dong INT := 0;
BEGIN
    BEGIN
        SELECT trang_thai INTO v_tt FROM don_thuoc WHERE don_thuoc_id = p_don_thuoc_id FOR UPDATE;
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Đơn thuốc % không tồn tại', p_don_thuoc_id;
        END IF;
        IF v_tt <> 'CHO_XUAT' THEN
            RAISE EXCEPTION 'BR11: Đơn thuốc % đang ở trạng thái %, chỉ xuất được đơn CHO_XUAT', p_don_thuoc_id, v_tt;
        END IF;
        IF NOT EXISTS (SELECT 1 FROM nhan_vien WHERE nhan_vien_id = p_duoc_si_id AND is_active) THEN
            RAISE EXCEPTION 'Dược sĩ % không tồn tại hoặc đã ngừng hoạt động', p_duoc_si_id;
        END IF;

        FOR v_dong IN
            SELECT chi_tiet_dt_id, thuoc_id, so_luong
            FROM chi_tiet_don_thuoc WHERE don_thuoc_id = p_don_thuoc_id
            ORDER BY thuoc_id
        LOOP
            v_so_dong := v_so_dong + 1;
            v_can := v_dong.so_luong;

            FOR v_lo IN
                SELECT lo_thuoc_id, so_luong_ton
                FROM lo_thuoc
                WHERE thuoc_id = v_dong.thuoc_id
                  AND han_su_dung > CURRENT_DATE
                  AND so_luong_ton > 0
                ORDER BY han_su_dung, lo_thuoc_id
                FOR UPDATE
            LOOP
                EXIT WHEN v_can <= 0;
                v_lay := LEAST(v_can, v_lo.so_luong_ton);
                -- Ghi dòng xuất TRƯỚC (trigger BR04 kiểm tra tồn lô lúc này), rồi mới trừ tồn
                INSERT INTO chi_tiet_xuat_lo (chi_tiet_dt_id, lo_thuoc_id, so_luong_xuat)
                VALUES (v_dong.chi_tiet_dt_id, v_lo.lo_thuoc_id, v_lay);
                UPDATE lo_thuoc SET so_luong_ton = so_luong_ton - v_lay WHERE lo_thuoc_id = v_lo.lo_thuoc_id;
                v_can := v_can - v_lay;
            END LOOP;

            IF v_can > 0 THEN
                RAISE EXCEPTION 'BR11: Thuốc % không đủ tồn ở các lô còn hạn, còn thiếu %', v_dong.thuoc_id, v_can;
            END IF;
        END LOOP;

        IF v_so_dong = 0 THEN
            RAISE EXCEPTION 'Đơn thuốc % không có dòng thuốc nào', p_don_thuoc_id;
        END IF;

        UPDATE don_thuoc
        SET trang_thai = 'DA_XUAT', duoc_si_xuat_id = p_duoc_si_id, thoi_gian_xuat = NOW()
        WHERE don_thuoc_id = p_don_thuoc_id;
    EXCEPTION WHEN OTHERS THEN
        -- Giữ nguyên thông báo nghiệp vụ BRxx, các lỗi khác gắn tên thủ tục để dễ truy vết
        IF SQLERRM ~ '^BR[0-9]{2}:' THEN
            RAISE;
        END IF;
        RAISE EXCEPTION 'sp_xuat_kho_fefo: %', SQLERRM;
    END;
END;
$$;

-- Chỉ dược sĩ (qua role_pharmacist) được gọi; việc GRANT làm ở R__phan_quyen.sql của TV4:
--   GRANT EXECUTE ON PROCEDURE sp_xuat_kho_fefo(BIGINT, BIGINT) TO role_pharmacist;
--   GRANT SELECT ON v_thuoc_kha_dung TO role_doctor;
REVOKE EXECUTE ON PROCEDURE sp_xuat_kho_fefo(BIGINT, BIGINT) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION fn_bac_si_dang_nhap() FROM PUBLIC;

-- V3_1 BR05: Bất biến đơn thuốc đã xuất (test-only compat fixture)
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
        SELECT trang_thai, ma_don_thuoc INTO v_trang_thai, v_ma_don
          FROM don_thuoc WHERE don_thuoc_id = OLD.don_thuoc_id FOR SHARE;
        IF v_trang_thai = 'DA_XUAT' THEN
            RAISE EXCEPTION 'BR05: Đơn % đã xuất thuốc, không được thêm, sửa hoặc xóa thuốc trong đơn', v_ma_don;
        END IF;
    END IF;
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        SELECT trang_thai, ma_don_thuoc INTO v_trang_thai, v_ma_don
          FROM don_thuoc WHERE don_thuoc_id = NEW.don_thuoc_id FOR SHARE;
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
