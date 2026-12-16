-- Fixture tương thích tạm cho Testcontainers khi PR #43 (V3 + V4 của TV3) chưa merge vào main.
-- Chỉ được DonThuocIntegrationTest nạp nếu sp_ke_don / fn_lich_su_don chưa tồn tại.

CREATE SEQUENCE IF NOT EXISTS seq_ma_don_thuoc;

CREATE OR REPLACE FUNCTION fn_ton_kha_dung(p_thuoc_id BIGINT)
RETURNS INT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
    SELECT (
        COALESCE((SELECT SUM(l.so_luong_ton)
                  FROM lo_thuoc l
                  WHERE l.thuoc_id = p_thuoc_id
                    AND l.han_su_dung > CURRENT_DATE), 0)
      - COALESCE((SELECT SUM(ct.so_luong)
                  FROM chi_tiet_don_thuoc ct
                  JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
                  WHERE ct.thuoc_id = p_thuoc_id
                    AND d.trang_thai = 'CHO_XUAT'), 0)
    )::INT;
$$;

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
    IF p_ds_thuoc IS NULL OR jsonb_typeof(p_ds_thuoc) <> 'array' OR jsonb_array_length(p_ds_thuoc) = 0 THEN
        RAISE EXCEPTION 'sp_ke_don: danh sách thuốc không được rỗng';
    END IF;

    SELECT trang_thai, bac_si_id INTO v_trang_thai_ca, v_bac_si_ca
    FROM ca_kham
    WHERE ca_kham_id = p_ca_kham_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'sp_ke_don: không tìm thấy ca khám %', p_ca_kham_id;
    END IF;
    IF v_trang_thai_ca <> 'DANG_KHAM' THEN
        RAISE EXCEPTION 'sp_ke_don: ca khám % đang ở trạng thái %, chỉ kê đơn khi ca khám DANG_KHAM (BR02)',
            p_ca_kham_id, v_trang_thai_ca;
    END IF;
    IF v_bac_si_ca <> p_bac_si_id THEN
        RAISE EXCEPTION 'sp_ke_don: bác sĩ % không phụ trách ca khám % (BR12)', p_bac_si_id, p_ca_kham_id;
    END IF;
    IF EXISTS (SELECT 1 FROM don_thuoc
               WHERE ca_kham_id = p_ca_kham_id AND trang_thai <> 'DA_HUY') THEN
        RAISE EXCEPTION 'sp_ke_don: ca khám % đã có đơn thuốc chưa hủy, hãy sửa đơn đó thay vì kê đơn mới',
            p_ca_kham_id;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM nhan_vien WHERE nhan_vien_id = p_bac_si_id AND is_active) THEN
        RAISE EXCEPTION 'sp_ke_don: bác sĩ % không tồn tại hoặc đã ngừng hoạt động', p_bac_si_id;
    END IF;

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
                RAISE EXCEPTION 'sp_ke_don: dòng thuốc % thiếu hoặc sai thông tin',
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
                RAISE EXCEPTION '%', SQLERRM;
            END IF;
            RAISE EXCEPTION 'sp_ke_don: không kê được đơn - %', SQLERRM;
    END;
END;
$$;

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

CREATE OR REPLACE FUNCTION fn_lich_su_don(p_don_thuoc_id BIGINT)
RETURNS TABLE (
    thoi_diem   TIMESTAMPTZ,
    nguoi_sua   TEXT,
    ten_bang    TEXT,
    hanh_dong   TEXT,
    truong      TEXT,
    gia_tri_cu  TEXT,
    gia_tri_moi TEXT
)
LANGUAGE sql
STABLE
AS $$
    WITH nhat_ky AS (
        SELECT a.audit_log_id, a.thoi_diem, a.ten_bang, a.hanh_dong,
               a.nguoi_thuc_hien, a.data_changes
        FROM audit_log a
        WHERE (a.ten_bang = 'don_thuoc'
               AND a.ban_ghi_id = p_don_thuoc_id::TEXT)
           OR (a.ten_bang = 'chi_tiet_don_thuoc'
               AND a.data_changes -> 'old' ->> 'don_thuoc_id' = p_don_thuoc_id::TEXT)
    ),
    chi_tiet AS (
        SELECT n.audit_log_id, n.thoi_diem, n.nguoi_thuc_hien, n.ten_bang, n.hanh_dong,
               c.key                AS truong,
               c.value ->> 'old'    AS gia_tri_cu,
               c.value ->> 'new'    AS gia_tri_moi
        FROM nhat_ky n
        CROSS JOIN LATERAL jsonb_each(n.data_changes -> 'changed') AS c
        WHERE n.hanh_dong = 'UPDATE'
        UNION ALL
        SELECT n.audit_log_id, n.thoi_diem, n.nguoi_thuc_hien, n.ten_bang, n.hanh_dong,
               '(xóa bản ghi)',
               (n.data_changes -> 'old')::TEXT,
               NULL
        FROM nhat_ky n
        WHERE n.hanh_dong = 'DELETE'
    )
    SELECT s.thoi_diem,
           COALESCE(nv.ho_ten || ' (' || tk.ten_dang_nhap || ')', 'Không xác định'),
           s.ten_bang::TEXT,
           s.hanh_dong::TEXT,
           s.truong,
           s.gia_tri_cu,
           s.gia_tri_moi
    FROM chi_tiet s
    LEFT JOIN tai_khoan tk ON tk.tai_khoan_id = s.nguoi_thuc_hien
    LEFT JOIN nhan_vien nv ON nv.nhan_vien_id = tk.nhan_vien_id
    ORDER BY s.thoi_diem, s.audit_log_id, s.truong;
$$;
