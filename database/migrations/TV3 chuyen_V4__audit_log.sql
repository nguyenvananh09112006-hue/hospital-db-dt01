-- V4__audit_log.sql
-- TV3 - Tuần 2 - DT01: truy lịch sử sửa đơn từ audit JSONB (BR06)
-- Gồm: fn_ghi_audit + trigger, fn_lich_su_don, chỉ mục truy vết
-- Phụ thuộc: V1 (audit_log, don_thuoc, chi_tiet_don_thuoc, chi_tiet_chi_dinh, tai_khoan, nhan_vien)

-- ---------------------------------------------------------------------------
-- 1. Hàm trigger ghi nhật ký kiểm toán (dùng chung cho nhiều bảng)
--    Tham số trigger TG_ARGV[0] = tên cột khóa chính của bảng được theo dõi.
--    data_changes = { "old": {...}, "new": {...}|null, "changed": { "<trường>": {"old":..,"new":..} } }
--    Người thực hiện lấy từ biến phiên app.current_user_id (= tai_khoan_id đăng nhập):
--        SELECT set_config('app.current_user_id', '<tai_khoan_id>', true);
--    SECURITY DEFINER để role nghiệp vụ không cần quyền INSERT trực tiếp trên audit_log
--    (thống nhất với TV4 về quyền; nếu không dùng DEFINER thì phải GRANT INSERT).
-- ---------------------------------------------------------------------------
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

        -- UPDATE không làm đổi giá trị nào thì không ghi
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

    RETURN NULL;   -- trigger AFTER: giá trị trả về bị bỏ qua
END;
$$;

-- ---------------------------------------------------------------------------
-- 2. Gắn trigger vào các bảng cần truy vết
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- 3. Chỉ mục phục vụ truy vết
-- ---------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_audit_log_truy_vet
    ON audit_log (ten_bang, ban_ghi_id, thoi_diem DESC);

-- Tìm nhanh các thay đổi dòng chi tiết thuộc một đơn (dùng trong fn_lich_su_don)
CREATE INDEX IF NOT EXISTS idx_audit_log_ct_don_thuoc
    ON audit_log ((data_changes -> 'old' ->> 'don_thuoc_id'))
    WHERE ten_bang = 'chi_tiet_don_thuoc';

-- ---------------------------------------------------------------------------
-- 4. Hàm truy lịch sử sửa đơn: mỗi dòng kết quả là một trường bị đổi
--    (hoặc một dòng chi tiết bị xóa), gồm cả don_thuoc và chi_tiet_don_thuoc của đơn.
-- ---------------------------------------------------------------------------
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
        -- UPDATE: mỗi trường đổi là một dòng
        SELECT n.audit_log_id, n.thoi_diem, n.nguoi_thuc_hien, n.ten_bang, n.hanh_dong,
               c.key                AS truong,
               c.value ->> 'old'    AS gia_tri_cu,
               c.value ->> 'new'    AS gia_tri_moi
        FROM nhat_ky n
        CROSS JOIN LATERAL jsonb_each(n.data_changes -> 'changed') AS c
        WHERE n.hanh_dong = 'UPDATE'
        UNION ALL
        -- DELETE: một dòng, giá trị cũ là toàn bộ bản ghi đã xóa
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

COMMENT ON FUNCTION fn_lich_su_don(BIGINT) IS
    'Lịch sử sửa/xóa của một đơn thuốc và các dòng chi tiết, truy từ audit_log (BR06).';
