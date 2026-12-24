-- V3__ke_don_ton_kho.sql
-- TV3 - Tuần 2 - DT01: chặn kê đơn vượt tồn kho (BR03)
-- Gồm: fn_ton_kha_dung, trigger trg_chan_ke_vuot_ton, thủ tục sp_ke_don
-- Phụ thuộc: V1 (thuoc, lo_thuoc, don_thuoc, chi_tiet_don_thuoc, ca_kham, nhan_vien)
--
-- Về quyền: theo đặc tả 2.7.2, r_bac_si chỉ ĐỌC thuoc, xem lo_thuoc và nhan_vien qua view.
-- Nhưng khóa "SELECT ... FOR UPDATE" cần quyền UPDATE trên thuoc, và tồn khả dụng phải đọc lo_thuoc.
-- Vì vậy 3 đối tượng dưới dùng SECURITY DEFINER (chạy bằng quyền chủ sở hữu schema, như
-- fn_ghi_audit ở V4) kèm SET search_path cố định để không bị đánh tráo bảng qua search_path.

-- Sinh mã đơn thuốc: DTyyyymmdd-nnnnnn (tối đa 17 ký tự, cột ma_don_thuoc là VARCHAR(25))
CREATE SEQUENCE IF NOT EXISTS seq_ma_don_thuoc;

-- ---------------------------------------------------------------------------
-- 1. Tồn khả dụng = tổng tồn các lô CÒN HẠN - tổng số lượng trong đơn CHO_XUAT
--    (QĐ02: tạm giữ tính động, không có cột so_luong_tam_giu)
-- ---------------------------------------------------------------------------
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

-- ---------------------------------------------------------------------------
-- 2. Trigger BR03: chặn kê vượt tồn (CHECK không diễn đạt được vì cần đọc nhiều bảng)
-- ---------------------------------------------------------------------------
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
    -- Chỉ đơn CHO_XUAT mới giữ tồn; đơn đã xuất / đã hủy bỏ qua
    -- (sửa đơn đã xuất do trigger BR05 của TV1 chặn)
    SELECT trang_thai INTO v_trang_thai_don
    FROM don_thuoc
    WHERE don_thuoc_id = NEW.don_thuoc_id;

    IF v_trang_thai_don IS DISTINCT FROM 'CHO_XUAT' THEN
        RETURN NEW;
    END IF;

    -- Khóa dòng thuốc: hai người kê đồng thời cùng một thuốc phải xếp hàng,
    -- người sau sẽ tính lại tồn sau khi người trước COMMIT.
    -- Lấy luôn tên thuốc để thông báo lỗi ghi tên (đặc tả UC10 4a: "BR03: Thuốc X chỉ còn N ...").
    SELECT ten_thuoc INTO v_ten_thuoc
    FROM thuoc
    WHERE thuoc_id = NEW.thuoc_id
    FOR UPDATE;

    v_ton := fn_ton_kha_dung(NEW.thuoc_id);

    -- UPDATE cùng thuốc: dòng cũ đang nằm trong phần bị trừ, cộng lại số lượng cũ
    IF TG_OP = 'UPDATE' AND OLD.thuoc_id = NEW.thuoc_id THEN
        SELECT trang_thai INTO v_trang_thai_cu
        FROM don_thuoc
        WHERE don_thuoc_id = OLD.don_thuoc_id;

        IF v_trang_thai_cu = 'CHO_XUAT' THEN
            v_ton := v_ton + OLD.so_luong;
        END IF;
    END IF;

    IF NEW.so_luong > v_ton THEN
        -- Giữ tiền tố 'BR03:' để ứng dụng nhận ra và trả HTTP 409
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

-- ---------------------------------------------------------------------------
-- 3. Thủ tục kê đơn: tạo đơn + các dòng chi tiết trong một giao dịch
--
--    p_ds_thuoc có dạng:
--    [ {"thuoc_id": 1, "so_luong": 2, "lieu_dung": "1 viên x 2 lần/ngày",
--       "so_ngay_dung": 5, "cach_dung": "Uống sau ăn"}, ... ]
--
--    Gọi:  CALL sp_ke_don(<ca_kham_id>, <bac_si_id>, '<json>'::jsonb, 'lời dặn', NULL);
--    Kết quả: p_don_thuoc_id trả về id đơn mới. Lỗi => hoàn tác toàn bộ đơn.
-- ---------------------------------------------------------------------------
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
    -- Giả định 1.4: mỗi ca khám tối đa một đơn còn hiệu lực. Kiểm tra trước để báo lỗi dễ hiểu;
    -- chỉ mục duy nhất uq_don_thuoc_ca_kham_hieu_luc (V2 của TV2) mới là chốt chặn khi chạy đồng thời.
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

-- sp_ke_don chạy bằng quyền chủ sở hữu nên mặc định ai cũng gọi được (PUBLIC có EXECUTE).
-- Thu hồi ngay tại đây; chỉ vai trò bác sĩ được cấp lại (ở file phân quyền của TV4).
REVOKE EXECUTE ON PROCEDURE sp_ke_don(BIGINT, BIGINT, JSONB, TEXT, BIGINT) FROM PUBLIC;

-- Cấp quyền KHÔNG đặt ở đây: TV4 ghi trong database/migrations/R__phan_quyen.sql, ví dụ
--   GRANT EXECUTE ON PROCEDURE sp_ke_don(BIGINT, BIGINT, JSONB, TEXT, BIGINT) TO role_doctor;
-- (fn_ton_kha_dung vẫn để PUBLIC gọi được: chỉ trả về một con số tồn, không lộ giá nhập/nhà cung cấp.)