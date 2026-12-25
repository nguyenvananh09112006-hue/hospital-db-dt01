-- =============================================================================
-- database/programmability/functions.sql
-- Tổng hợp tách riêng toàn bộ 4 Hàm nghiệp vụ & hỗ trợ của đồ án DT01
--
-- Lưu ý Flyway:
--   - Các file phiên bản trong database/migrations/ (V1 → V8) vẫn là nguồn chạy
--     tự động của Flyway/Spring Boot.
--   - File này tách riêng nhóm Function để thuận tiện tra cứu, kiểm thử và chấm bài.
--   - Các hàm trigger nằm riêng ở database/programmability/triggers.sql.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. fn_ton_kha_dung(p_thuoc_id BIGINT) (Nguồn: V3__ke_don_ton_kho.sql – TV3)
--    Tồn khả dụng = tổng tồn các lô CÒN HẠN - tổng số lượng trong đơn CHO_XUAT
-- -----------------------------------------------------------------------------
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

COMMENT ON FUNCTION fn_ton_kha_dung(BIGINT) IS
    'Tồn khả dụng của thuốc: lô còn hạn trừ số lượng trong các đơn CHO_XUAT (BR03).';

-- -----------------------------------------------------------------------------
-- 2. fn_lich_su_don(p_don_thuoc_id BIGINT) (Nguồn: V4__audit_log.sql – TV3)
--    Truy lịch sử sửa/xóa của một đơn thuốc và các dòng chi tiết từ audit_log JSONB
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- 3. fn_tinh_vien_phi(p_ca_kham_id BIGINT) (Nguồn: V5__hoa_don_va_rang_buoc.sql – TV2)
--    Tính tiền khám, tiền CLS chưa hủy, tiền thuốc đã xuất và phần BHYT chi trả (BR07)
-- -----------------------------------------------------------------------------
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

REVOKE EXECUTE ON FUNCTION fn_tinh_vien_phi(BIGINT) FROM PUBLIC;

-- -----------------------------------------------------------------------------
-- 4. fn_bac_si_dang_nhap() (Nguồn: V6__xuat_kho_va_nghiep_vu_bac_si.sql – TV3)
--    Trả về nhan_vien_id của bác sĩ đang đăng nhập qua app.current_user_id (BR12)
-- -----------------------------------------------------------------------------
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

REVOKE EXECUTE ON FUNCTION fn_bac_si_dang_nhap() FROM PUBLIC;
