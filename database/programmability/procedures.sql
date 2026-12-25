-- =============================================================================
-- database/programmability/procedures.sql
-- Tổng hợp tách riêng toàn bộ 5 Thủ tục lưu trữ (Stored Procedures) của DT01
--
-- Lưu ý Flyway:
--   - Các file phiên bản trong database/migrations/ (V1 → V8) vẫn là nguồn chạy
--     tự động của Flyway/Spring Boot.
--   - File này tách riêng nhóm Procedure để thuận tiện tra cứu, kiểm thử và chấm bài.
--   - Phụ thuộc: V1, functions.sql (fn_tinh_vien_phi) và triggers.sql (BR03/BR04).
-- =============================================================================

CREATE SEQUENCE IF NOT EXISTS seq_ma_don_thuoc;
CREATE SEQUENCE IF NOT EXISTS seq_hoa_don_ma AS BIGINT START WITH 1 INCREMENT BY 1;

-- -----------------------------------------------------------------------------
-- 1. sp_ke_don (Nguồn: V3__ke_don_ton_kho.sql – TV3, BR03)
--    Kê đơn thuốc + các dòng chi tiết trong 1 giao dịch; vượt tồn thì rollback toàn bộ.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE PROCEDURE sp_ke_don(
    p_ca_kham_id    BIGINT,
    p_bac_si_id     BIGINT,
    p_ds_thuoc      JSONB,
    p_loi_dan       TEXT,
    INOUT p_don_thuoc_id BIGINT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    r                RECORD;
    v_trang_thai_ca  VARCHAR(20);
    v_bac_si_ca      BIGINT;
    v_gia            NUMERIC(12,2);
    v_active         BOOLEAN;
    v_so_dong        INT;
    v_so_thuoc_khac  INT;
BEGIN
    -- 1. Kiểm tra đầu vào
    IF p_ds_thuoc IS NULL THEN
        RAISE EXCEPTION 'sp_ke_don: danh sách thuốc không được rỗng';
    END IF;
    IF jsonb_typeof(p_ds_thuoc) <> 'array' THEN
        RAISE EXCEPTION 'sp_ke_don: danh sách thuốc phải là mảng JSON';
    END IF;
    IF jsonb_array_length(p_ds_thuoc) = 0 THEN
        RAISE EXCEPTION 'sp_ke_don: danh sách thuốc không được rỗng';
    END IF;

    SELECT trang_thai, bac_si_id INTO v_trang_thai_ca, v_bac_si_ca
    FROM ca_kham
    WHERE ca_kham_id = p_ca_kham_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'sp_ke_don: không tìm thấy ca khám %', p_ca_kham_id;
    END IF;
    -- Đặc tả UC10 bước 4d: ca khám không ở DANG_KHAM hoặc không do bác sĩ này phụ trách thì chặn
    IF v_trang_thai_ca <> 'DANG_KHAM' THEN
        RAISE EXCEPTION 'sp_ke_don: ca khám % đang ở trạng thái %, chỉ kê đơn khi ca khám DANG_KHAM (BR02)',
            p_ca_kham_id, v_trang_thai_ca;
    END IF;
    IF v_bac_si_ca <> p_bac_si_id THEN
        RAISE EXCEPTION 'sp_ke_don: bác sĩ % không phụ trách ca khám % (BR12)', p_bac_si_id, p_ca_kham_id;
    END IF;
    -- Giả định 1.4: mỗi ca khám tối đa một đơn còn hiệu lực.
    IF EXISTS (SELECT 1 FROM don_thuoc
               WHERE ca_kham_id = p_ca_kham_id AND trang_thai <> 'DA_HUY') THEN
        RAISE EXCEPTION 'sp_ke_don: ca khám % đã có đơn thuốc chưa hủy, hãy sửa đơn đó thay vì kê đơn mới',
            p_ca_kham_id;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM nhan_vien
                   WHERE nhan_vien_id = p_bac_si_id AND is_active) THEN
        RAISE EXCEPTION 'sp_ke_don: bác sĩ % không tồn tại hoặc đã ngừng hoạt động', p_bac_si_id;
    END IF;

    -- 2. Tạo đơn + dòng chi tiết; mọi lỗi (kể cả BR03) hoàn tác toàn bộ khối này
    BEGIN
        SELECT COUNT(*), COUNT(DISTINCT x.thuoc_id)
          INTO v_so_dong, v_so_thuoc_khac
          FROM jsonb_to_recordset(p_ds_thuoc) AS x(thuoc_id BIGINT);

        IF v_so_dong <> v_so_thuoc_khac THEN
            RAISE EXCEPTION 'sp_ke_don: một thuốc chỉ được xuất hiện một lần trong đơn';
        END IF;

        INSERT INTO don_thuoc (ma_don_thuoc, ca_kham_id, bac_si_id, loi_dan)
        VALUES ('DT' || to_char(NOW(), 'YYYYMMDD') || '-'
                     || LPAD(nextval('seq_ma_don_thuoc')::TEXT, 6, '0'),
                p_ca_kham_id, p_bac_si_id, p_loi_dan)
        RETURNING don_thuoc_id INTO p_don_thuoc_id;

        -- Sắp theo thuoc_id để mọi giao dịch khóa thuốc theo cùng thứ tự (tránh deadlock)
        FOR r IN
            SELECT x.*
            FROM jsonb_to_recordset(p_ds_thuoc)
                 AS x(thuoc_id BIGINT, so_luong INT, lieu_dung TEXT,
                      so_ngay_dung INT, cach_dung TEXT)
            ORDER BY x.thuoc_id
        LOOP
            IF r.thuoc_id IS NULL OR r.so_luong IS NULL OR r.so_luong <= 0
               OR r.lieu_dung IS NULL OR r.so_ngay_dung IS NULL OR r.so_ngay_dung <= 0
               OR r.cach_dung IS NULL THEN
                RAISE EXCEPTION 'sp_ke_don: dòng thuốc % thiếu hoặc sai thông tin (so_luong, lieu_dung, so_ngay_dung, cach_dung)',
                    COALESCE(r.thuoc_id::TEXT, '?');
            END IF;

            SELECT gia_ban, is_active INTO v_gia, v_active
            FROM thuoc
            WHERE thuoc_id = r.thuoc_id;

            IF NOT FOUND THEN
                RAISE EXCEPTION 'sp_ke_don: không tìm thấy thuốc %', r.thuoc_id;
            END IF;
            IF NOT v_active THEN
                RAISE EXCEPTION 'sp_ke_don: thuốc % đã ngừng sử dụng', r.thuoc_id;
            END IF;

            -- Trigger trg_chan_ke_vuot_ton kiểm tra BR03 tại đây
            INSERT INTO chi_tiet_don_thuoc
                (don_thuoc_id, thuoc_id, so_luong, don_gia, lieu_dung, so_ngay_dung, cach_dung)
            VALUES
                (p_don_thuoc_id, r.thuoc_id, r.so_luong, v_gia,
                 r.lieu_dung, r.so_ngay_dung, r.cach_dung);
        END LOOP;
    EXCEPTION
        WHEN OTHERS THEN
            p_don_thuoc_id := NULL;
            IF SQLERRM LIKE 'BR03:%' THEN
                RAISE EXCEPTION '%', SQLERRM;      -- giữ nguyên thông báo BR03
            END IF;
            RAISE EXCEPTION 'sp_ke_don: không kê được đơn - %', SQLERRM;
    END;
END;
$$;

COMMENT ON PROCEDURE sp_ke_don(BIGINT, BIGINT, JSONB, TEXT, BIGINT) IS
    'Kê đơn thuốc trong một giao dịch; vượt tồn (BR03) thì hoàn tác toàn bộ đơn.';

REVOKE EXECUTE ON PROCEDURE sp_ke_don(BIGINT, BIGINT, JSONB, TEXT, BIGINT) FROM PUBLIC;

-- -----------------------------------------------------------------------------
-- 2. sp_lap_hoa_don (Nguồn: V5__hoa_don_va_rang_buoc.sql – TV2, BR07)
--    Lập hóa đơn cho ca khám đã HOAN_THANH, gọi fn_tinh_vien_phi và tính BHYT.
-- -----------------------------------------------------------------------------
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

REVOKE EXECUTE ON PROCEDURE sp_lap_hoa_don(BIGINT, BIGINT) FROM PUBLIC;

-- -----------------------------------------------------------------------------
-- 3. sp_xuat_kho_fefo (Nguồn: V6__xuat_kho_va_nghiep_vu_bac_si.sql – TV3, BR11)
--    Dược sĩ xuất kho cho 1 đơn CHO_XUAT theo quy tắc FEFO (lô hết hạn sớm trước).
-- -----------------------------------------------------------------------------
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

REVOKE EXECUTE ON PROCEDURE sp_xuat_kho_fefo(BIGINT, BIGINT) FROM PUBLIC;

-- -----------------------------------------------------------------------------
-- 4. sp_tao_chi_dinh (Nguồn: V8_1__toi_uu_thay_the_trigger.sql – TV1, BR02/BR12)
--    Tạo chỉ định CLS khi ca khám DANG_KHAM và đúng bác sĩ phụ trách (thay trg_br02_chi_dinh).
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- 5. sp_huy_chi_dinh (Nguồn: V8_1__toi_uu_thay_the_trigger.sql – TV1, BR09/BR12)
--    Hủy chỉ định CLS khi còn CHO_THUC_HIEN và bắt buộc lý do hủy (thay trg_br09_chi_dinh).
-- -----------------------------------------------------------------------------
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
