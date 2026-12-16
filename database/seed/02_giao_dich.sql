-- ============================================================================
-- DT01 – Quản lý bệnh viện: Dữ liệu mẫu giao dịch quy mô lớn (Tuần 3 – TV5)
-- Bảng: phieu_nhap_kho, lo_thuoc, chi_tiet_phieu_nhap, lich_truc,
--       lich_hen (>= 100.000 bản ghi), ca_kham (>= 10.000 bản ghi),
--       chi_tiet_chi_dinh, don_thuoc, chi_tiet_don_thuoc,
--       chi_tiet_xuat_lo, hoa_don.
-- Yêu cầu tiên quyết: đã chạy migration V1 (+ V2..V7 nếu có) và 01_danh_muc.sql
-- Lưu ý thiết kế:
--   * Truy vấn động danh mục hiện có (không gán cứng ID), chạy lại an toàn.
--   * Giữ nguyên các thuốc tồn ít (<= 20) / chỉ còn lô hết hạn do TV2 tạo (BR03/BR04).
--   * Phân bố bệnh nhân lệch (có nhóm tái khám nhiều lần) để Q08 có ý nghĩa.
--   * Thứ tự hợp lệ với mọi trigger V2–V7:
--       ca_kham DANG_KHAM -> chi_tiet_chi_dinh & don_thuoc (CHO_XUAT)
--       -> chi_tiet_don_thuoc (BR03 <= tồn khả dụng) -> chi_tiet_xuat_lo (FEFO)
--       -> don_thuoc DA_XUAT (BR05) -> ca_kham HOAN_THANH (BR02) -> hoa_don (BR07/BR14).
-- ============================================================================

BEGIN;

DO $$
DECLARE
    v_ncc_ids           BIGINT[];
    v_duoc_si_ids       BIGINT[];
    v_bac_si_ids        BIGINT[];
    v_ktv_ids           BIGINT[];
    v_thu_ngan_ids      BIGINT[];
    v_benh_nhan_ids     BIGINT[];
    v_dich_vu_ids       BIGINT[];
    v_thuoc_san_sang    BIGINT[];
    v_khoa_fallback_id  BIGINT;

    v_n_bs              INT;
    v_n_ds              INT;
    v_n_ktv             INT;
    v_n_tn              INT;
    v_n_bn              INT;
    v_n_dv              INT;
    v_n_ncc             INT;
    v_n_thuoc_ok        INT;

    v_idle_bac_si_id    BIGINT;
    v_week_start        DATE := date_trunc('week', CURRENT_DATE)::DATE;

    v_trieu_chung TEXT[] := ARRAY[
        'Sốt nhẹ, ho khan kéo dài 3 ngày, mệt mỏi',
        'Đau đầu âm ỉ vùng trán, chóng mặt khi thay đổi tư thế',
        'Đau thượng vị sau ăn, ợ chua, đầy bụng',
        'Đau nhức khớp gối hai bên khi đi lại nhiều',
        'Khó thở nhẹ khi gắng sức, hồi hộp đánh trống ngực',
        'Ngứa rát họng, sổ mũi trong, hắt hơi nhiều',
        'Đau vùng thắt lưng lan xuống chân phải',
        'Tê bì đầu ngón tay, ngủ kém, hay tỉnh giấc giữa đêm',
        'Nổi mẩn đỏ ngứa ngoài da vùng cánh tay',
        'Khám định kỳ theo dõi huyết áp và đường huyết'
    ];
    v_chan_doan TEXT[] := ARRAY[
        'Viêm đường hô hấp trên cấp tính',
        'Rối loạn tiền đình ngoại biên',
        'Viêm loét dạ dày - tá tràng',
        'Thoái hóa khớp gối mức độ nhẹ',
        'Tăng huyết áp nguyên phát độ 1',
        'Viêm mũi họng dị ứng theo mùa',
        'Đau thần kinh tọa do thoái hóa cột sống thắt lưng',
        'Rối loạn giấc ngủ không thực tổn',
        'Viêm da cơ địa dị ứng',
        'Đái tháo đường type 2 ổn định'
    ];
    v_huong_dieu_tri TEXT[] := ARRAY[
        'Điều trị ngoại trú theo đơn, uống nhiều nước ấm, tái khám sau 7 ngày',
        'Dùng thuốc đúng liều, hạn chế thức khuya, tái khám sau 14 ngày',
        'Kiêng đồ cay nóng, không uống rượu bia, tái khám sau 10 ngày',
        'Hạn chế vận động mạnh, tập vật lý trị liệu nhẹ nhàng, tái khám sau 14 ngày',
        'Theo dõi huyết áp hằng ngày, ăn nhạt, tái khám định kỳ sau 30 ngày',
        'Tránh tiếp xúc tác nhân dị ứng, vệ sinh mũi họng bằng nước muối sinh lý',
        'Nghỉ ngơi hợp lý, tránh mang vác nặng, tái khám sau 10 ngày',
        'Thư giãn trước khi ngủ, hạn chế cà phê buổi chiều, tái khám sau 14 ngày',
        'Giữ da khô thoáng, tránh gãi, bôi và uống thuốc theo đơn',
        'Tuân thủ chế độ ăn giảm tinh bột, tái khám kiểm tra đường huyết sau 30 ngày'
    ];
    v_ly_do_huy_lh TEXT[] := ARRAY[
        'Bệnh nhân bận việc đột xuất',
        'Bệnh nhân đề nghị đổi sang tuần sau',
        'Bệnh nhân không đến theo khung giờ đăng ký',
        'Bệnh nhân chuyển khám chuyên khoa khác'
    ];
    v_ket_qua_cls TEXT[] := ARRAY[
        'Các chỉ số trong giới hạn bình thường',
        'Bạch cầu tăng nhẹ 11.2 G/L, hồng cầu và tiểu cầu bình thường',
        'Đường huyết lúc đói 6.4 mmol/L, HbA1c 6.2%',
        'Cholesterol toàn phần 5.8 mmol/L, Triglycerid 2.1 mmol/L',
        'Hình ảnh X-quang phổi sáng đều, không thấy tổn thương nhu mô',
        'Siêu âm ổ bụng tổng quát chưa phát hiện bất thường rõ rệt',
        'Điện tâm đồ nhịp xoang đều, tần số 78 lần/phút'
    ];
    v_ket_luan_cls TEXT[] := ARRAY[
        'Chưa phát hiện bất thường đáng kể',
        'Theo dõi tình trạng viêm nhẹ',
        'Cần kiểm soát chế độ ăn và xét nghiệm lại sau 1 tháng',
        'Rối loạn mỡ máu mức độ nhẹ',
        'Hình ảnh tim phổi trong giới hạn bình thường',
        'Chưa ghi nhận tổn thương thực thể',
        'Nhịp tim ổn định'
    ];
    v_lieu_dung TEXT[] := ARRAY[
        'Ngày uống 2 lần, mỗi lần 1 viên',
        'Ngày uống 3 lần, mỗi lần 1 viên',
        'Ngày uống 1 lần buổi sáng, mỗi lần 1 viên',
        'Ngày uống 2 lần sáng - tối, mỗi lần 1 gói'
    ];
    v_cach_dung TEXT[] := ARRAY[
        'Uống sau bữa ăn 30 phút',
        'Uống trước bữa ăn 30 phút',
        'Uống với nhiều nước lọc sau ăn',
        'Hòa tan trong 100ml nước ấm, uống sau ăn'
    ];
    v_ca_arr TEXT[] := ARRAY['SANG', 'CHIEU', 'TOI'];

    v_i                 INT;
    v_j                 INT;
    v_phieu_nhap_ids    BIGINT[] := ARRAY[]::BIGINT[];
    v_pn_id             BIGINT;
    v_lo_id             BIGINT;
    v_thuoc_rec         RECORD;
    v_bs_id             BIGINT;
    v_bs_khoa_id        BIGINT;

    v_cnt_lh            BIGINT;
    v_cnt_ck            BIGINT;
    v_cnt_cd            BIGINT;
    v_cnt_dt            BIGINT;
    v_cnt_ctdt          BIGINT;
    v_cnt_xl            BIGINT;
    v_cnt_hd            BIGINT;
BEGIN
    -- Đảm bảo chạy lại được (idempotent)
    IF EXISTS (SELECT 1 FROM ca_kham WHERE ma_ca_kham LIKE 'CK-SEED-%') THEN
        RAISE NOTICE 'Dữ liệu mẫu giao dịch (02_giao_dich.sql) đã tồn tại, bỏ qua.';
        RETURN;
    END IF;

    -- =========================================================================
    -- 1. ĐỌC DANH MỤC HIỆN CÓ TỪ 01_danh_muc.sql
    -- =========================================================================
    SELECT khoa_phong_id INTO v_khoa_fallback_id
      FROM khoa_phong WHERE is_active = TRUE ORDER BY khoa_phong_id LIMIT 1;

    IF v_khoa_fallback_id IS NULL THEN
        RAISE EXCEPTION 'Chưa có dữ liệu khoa_phong. Hãy chạy database/seed/01_danh_muc.sql trước.';
    END IF;

    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_bac_si_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'BAC_SI';

    IF array_length(v_bac_si_ids, 1) IS NULL THEN
        SELECT COALESCE(ARRAY_AGG(nhan_vien_id ORDER BY nhan_vien_id), ARRAY[]::BIGINT[])
          INTO v_bac_si_ids FROM nhan_vien WHERE is_active = TRUE;
    END IF;

    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_duoc_si_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'DUOC_SI';
    IF array_length(v_duoc_si_ids, 1) IS NULL THEN v_duoc_si_ids := v_bac_si_ids; END IF;

    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_ktv_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'KTV';
    IF array_length(v_ktv_ids, 1) IS NULL THEN v_ktv_ids := v_bac_si_ids; END IF;

    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_thu_ngan_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'HANH_CHINH';
    IF array_length(v_thu_ngan_ids, 1) IS NULL THEN v_thu_ngan_ids := v_bac_si_ids; END IF;

    SELECT COALESCE(ARRAY_AGG(benh_nhan_id ORDER BY benh_nhan_id), ARRAY[]::BIGINT[])
      INTO v_benh_nhan_ids FROM benh_nhan;
    SELECT COALESCE(ARRAY_AGG(dich_vu_cls_id ORDER BY dich_vu_cls_id), ARRAY[]::BIGINT[])
      INTO v_dich_vu_ids FROM dich_vu_cls WHERE is_active = TRUE;
    SELECT COALESCE(ARRAY_AGG(nha_cung_cap_id ORDER BY nha_cung_cap_id), ARRAY[]::BIGINT[])
      INTO v_ncc_ids FROM nha_cung_cap WHERE is_active = TRUE;

    v_n_bs  := COALESCE(array_length(v_bac_si_ids, 1), 0);
    v_n_ds  := COALESCE(array_length(v_duoc_si_ids, 1), 0);
    v_n_ktv := COALESCE(array_length(v_ktv_ids, 1), 0);
    v_n_tn  := COALESCE(array_length(v_thu_ngan_ids, 1), 0);
    v_n_bn  := COALESCE(array_length(v_benh_nhan_ids, 1), 0);
    v_n_dv  := COALESCE(array_length(v_dich_vu_ids, 1), 0);
    v_n_ncc := COALESCE(array_length(v_ncc_ids, 1), 0);

    IF v_n_bs = 0 OR v_n_bn = 0 OR v_n_ncc = 0 THEN
        RAISE EXCEPTION 'Thiếu dữ liệu danh mục (nhan_vien/benh_nhan/nha_cung_cap). Hãy chạy 01_danh_muc.sql trước.';
    END IF;

    -- Chọn 1 bác sĩ riêng có lịch trực tuần hiện tại nhưng 0 lịch hẹn (phục vụ Q17)
    IF v_n_bs >= 2 THEN
        v_idle_bac_si_id := v_bac_si_ids[v_n_bs];
    ELSE
        v_idle_bac_si_id := NULL;
    END IF;

    -- =========================================================================
    -- 2. PHIẾU NHẬP KHO (36 phiếu trong 12 tháng), LÔ THUỐC & CHI TIẾT NHẬP
    --    Giữ nguyên thuốc tồn ít (<= 20) và thuốc chỉ có lô hết hạn do TV2 tạo!
    -- =========================================================================
    FOR v_i IN 1..36 LOOP
        INSERT INTO phieu_nhap_kho (ma_phieu_nhap, nha_cung_cap_id, nguoi_nhap_id, ngay_nhap, ghi_chu)
        VALUES (
            'PNK-SEED-' || LPAD(v_i::TEXT, 4, '0'),
            v_ncc_ids[1 + ((v_i - 1) % v_n_ncc)],
            v_duoc_si_ids[1 + ((v_i - 1) % v_n_ds)],
            (CURRENT_DATE - ((36 - v_i) * 10))::TIMESTAMPTZ + INTERVAL '8 hours 30 minutes',
            'Nhập kho dược phẩm định kỳ đợt ' || v_i
        )
        RETURNING phieu_nhap_id INTO v_pn_id;

        v_phieu_nhap_ids := array_append(v_phieu_nhap_ids, v_pn_id);
    END LOOP;

    -- Bổ sung 2 lô lớn (300.000 + 500.000) cho các thuốc bình thường
    -- (bỏ qua thuốc chỉ có lô hết hạn hoặc tổng tồn còn hạn <= 20 để bảo toàn ca test BR03/BR04)
    v_i := 0;
    FOR v_thuoc_rec IN
        SELECT t.thuoc_id, t.gia_ban
          FROM thuoc t
         WHERE t.is_active = TRUE
           AND (
               NOT EXISTS (SELECT 1 FROM lo_thuoc l WHERE l.thuoc_id = t.thuoc_id)
               OR COALESCE((
                   SELECT SUM(l.so_luong_ton)
                     FROM lo_thuoc l
                    WHERE l.thuoc_id = t.thuoc_id
                      AND l.han_su_dung > CURRENT_DATE
               ), 0) > 20
           )
         ORDER BY t.thuoc_id
    LOOP
        v_i := v_i + 1;

        -- Lô A: hạn gần hơn (một số lô hết hạn trong 20-28 ngày tới phục vụ Q14)
        INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
        VALUES (
            v_thuoc_rec.thuoc_id,
            'LO-SEED-' || LPAD(v_thuoc_rec.thuoc_id::TEXT, 4, '0') || '-A',
            CURRENT_DATE - 180,
            CASE WHEN v_i % 4 = 0 THEN CURRENT_DATE + 20 + (v_i % 8)
                 ELSE CURRENT_DATE + 150 + (v_i % 90)
            END,
            300000
        )
        RETURNING lo_thuoc_id INTO v_lo_id;

        INSERT INTO chi_tiet_phieu_nhap (phieu_nhap_id, lo_thuoc_id, so_luong_nhap, gia_nhap)
        VALUES (
            v_phieu_nhap_ids[1 + ((v_i - 1) % 18)],
            v_lo_id,
            300000,
            ROUND(v_thuoc_rec.gia_ban * 0.72, 2)
        );

        -- Lô B: hạn xa hơn (dự phòng FEFO)
        INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
        VALUES (
            v_thuoc_rec.thuoc_id,
            'LO-SEED-' || LPAD(v_thuoc_rec.thuoc_id::TEXT, 4, '0') || '-B',
            CURRENT_DATE - 45,
            CURRENT_DATE + 420 + (v_i % 180),
            500000
        )
        RETURNING lo_thuoc_id INTO v_lo_id;

        INSERT INTO chi_tiet_phieu_nhap (phieu_nhap_id, lo_thuoc_id, so_luong_nhap, gia_nhap)
        VALUES (
            v_phieu_nhap_ids[19 + ((v_i - 1) % 18)],
            v_lo_id,
            500000,
            ROUND(v_thuoc_rec.gia_ban * 0.75, 2)
        );
    END LOOP;

    -- Danh sách thuốc có tồn dồi dào (>= 100.000) để kê 10.000+ đơn không bao giờ vi phạm BR03
    SELECT COALESCE(ARRAY_AGG(thuoc_id ORDER BY thuoc_id), ARRAY[]::BIGINT[])
      INTO v_thuoc_san_sang
      FROM (
          SELECT l.thuoc_id
            FROM lo_thuoc l
            JOIN thuoc t ON t.thuoc_id = l.thuoc_id
           WHERE t.is_active = TRUE
             AND l.han_su_dung > CURRENT_DATE
           GROUP BY l.thuoc_id
          HAVING SUM(l.so_luong_ton) >= 100000
      ) s;
    v_n_thuoc_ok := COALESCE(array_length(v_thuoc_san_sang, 1), 0);

    -- =========================================================================
    -- 3. LỊCH TRỰC (tuần hiện tại + 24 tuần gần nhất)
    -- =========================================================================
    FOR v_i IN 1..v_n_bs LOOP
        v_bs_id := v_bac_si_ids[v_i];
        SELECT khoa_phong_id INTO v_bs_khoa_id FROM nhan_vien WHERE nhan_vien_id = v_bs_id;

        -- 3 ca trực trong tuần hiện tại (bao gồm cả v_idle_bac_si_id cho Q17)
        FOR v_j IN 0..2 LOOP
            INSERT INTO lich_truc (nhan_vien_id, khoa_phong_id, ngay_truc, ca_truc, phong_kham)
            VALUES (
                v_bs_id,
                v_bs_khoa_id,
                v_week_start + ((v_i + v_j * 2) % 6),
                v_ca_arr[1 + ((v_i + v_j) % 2)],
                'Phòng khám ' || LPAD((100 + v_i)::TEXT, 3, '0')
            )
            ON CONFLICT (nhan_vien_id, ngay_truc, ca_truc) DO NOTHING;
        END LOOP;

        -- Trực quá khứ 24 tuần
        FOR v_j IN 1..24 LOOP
            INSERT INTO lich_truc (nhan_vien_id, khoa_phong_id, ngay_truc, ca_truc, phong_kham)
            VALUES (
                v_bs_id,
                v_bs_khoa_id,
                v_week_start - (v_j * 7) + (v_i % 5),
                v_ca_arr[1 + ((v_i + v_j) % 3)],
                'Phòng khám ' || LPAD((100 + v_i)::TEXT, 3, '0')
            )
            ON CONFLICT (nhan_vien_id, ngay_truc, ca_truc) DO NOTHING;
        END LOOP;
    END LOOP;

    -- =========================================================================
    -- 4. LỊCH HẸN: 105.000 BẢN GHI (bảng >= 100.000 bản ghi đo hiệu năng)
    --    Sinh theo tập hợp (set-based), phân bố bệnh nhân lệch (có tái khám).
    -- =========================================================================
    WITH raw_lh AS (
        SELECT
            g AS seq,
            (CURRENT_DATE - (((105000 - g) * 360) / 105000))::DATE AS ngay_kham,
            v_ca_arr[1 + ((g - 1) % 3)] AS ca_kham,
            -- Phân bố bệnh nhân lệch: 45% rơi vào nhóm 15% BN mạn tính (tái khám nhiều cho Q08)
            CASE
                WHEN (g % 20) < 9  THEN v_benh_nhan_ids[1 + ((g * 7) % GREATEST(1, (v_n_bn * 15) / 100))]
                WHEN (g % 20) < 16 THEN v_benh_nhan_ids[1 + ((v_n_bn * 15) / 100)
                                                        + ((g * 13) % GREATEST(1, (v_n_bn * 35) / 100))]
                ELSE                    v_benh_nhan_ids[1 + ((g * 17) % v_n_bn)]
            END AS benh_nhan_id
        FROM generate_series(1, 105000) AS g
    ),
    assigned_lh AS (
        SELECT
            r.seq,
            r.benh_nhan_id,
            r.ngay_kham,
            r.ca_kham,
            -- Tránh gán lịch hẹn trong tuần hiện tại cho v_idle_bac_si_id (phục vụ Q17)
            CASE
                WHEN v_idle_bac_si_id IS NOT NULL
                     AND r.ngay_kham >= v_week_start
                     AND r.ngay_kham < v_week_start + 7
                THEN v_bac_si_ids[1 + ((r.seq - 1) % (v_n_bs - 1))]
                ELSE v_bac_si_ids[1 + ((r.seq - 1) % v_n_bs)]
            END AS bac_si_id
        FROM raw_lh r
    ),
    numbered_lh AS (
        SELECT
            a.seq,
            a.benh_nhan_id,
            a.bac_si_id,
            nv.khoa_phong_id,
            a.ngay_kham,
            a.ca_kham,
            ROW_NUMBER() OVER (PARTITION BY a.bac_si_id, a.ngay_kham, a.ca_kham ORDER BY a.seq)::INT AS so_thu_tu,
            -- Tỉ lệ hủy khác nhau theo bác sĩ (~12-18%) để Q20 đa dạng
            CASE
                WHEN ((a.seq + (a.bac_si_id::INT * 3)) % (6 + (a.bac_si_id::INT % 4)) = 0) THEN 'DA_HUY'
                WHEN a.ngay_kham < CURRENT_DATE - 3 THEN 'HOAN_THANH'
                WHEN a.ngay_kham < CURRENT_DATE     THEN 'DANG_KHAM'
                ELSE 'CHO_KHAM'
            END AS trang_thai
        FROM assigned_lh a
        JOIN nhan_vien nv ON nv.nhan_vien_id = a.bac_si_id
    )
    INSERT INTO lich_hen (
        benh_nhan_id, bac_si_id, khoa_phong_id,
        ngay_kham, ca_kham, so_thu_tu, trang_thai, ly_do_huy
    )
    SELECT
        n.benh_nhan_id,
        n.bac_si_id,
        n.khoa_phong_id,
        n.ngay_kham,
        n.ca_kham,
        n.so_thu_tu,
        n.trang_thai,
        CASE WHEN n.trang_thai = 'DA_HUY'
             THEN v_ly_do_huy_lh[1 + (n.seq % array_length(v_ly_do_huy_lh, 1))]
             ELSE NULL
        END
    FROM numbered_lh n;

    GET DIAGNOSTICS v_cnt_lh = ROW_COUNT;

    -- =========================================================================
    -- 5. CA KHÁM: 12.000 BẢN GHI (>= 10.000), RẢI ĐỀU 12 THÁNG & CÓ TÁI KHÁM
    --    Chèn trạng thái DANG_KHAM trước (để thỏa trigger BR02 khi chèn CLS/đơn thuốc),
    --    sau đó mới chuyển các ca đã xong sang HOAN_THANH.
    -- =========================================================================
    CREATE TEMP TABLE tmp_seed_ca_kham (
        seq             INT PRIMARY KEY,
        ca_kham_id      BIGINT,
        lich_hen_id     BIGINT NOT NULL,
        benh_nhan_id    BIGINT NOT NULL,
        bac_si_id       BIGINT NOT NULL,
        khoa_phong_id   BIGINT NOT NULL,
        ngay_kham       DATE NOT NULL,
        thoi_gian_kham  TIMESTAMPTZ NOT NULL,
        tien_kham       NUMERIC(12,2) NOT NULL,
        target_status   VARCHAR(20) NOT NULL
    ) ON COMMIT DROP;

    -- Lấy đều 12.000 lịch hẹn không hủy trên toàn bộ 12 tháng
    WITH valid_lh AS (
        SELECT
            lh.lich_hen_id,
            lh.benh_nhan_id,
            lh.bac_si_id,
            lh.khoa_phong_id,
            lh.ngay_kham,
            lh.ca_kham,
            lh.so_thu_tu,
            lh.trang_thai AS target_status,
            ROW_NUMBER() OVER (ORDER BY lh.ngay_kham, lh.lich_hen_id) AS rn,
            COUNT(*) OVER () AS total_valid
        FROM lich_hen lh
        WHERE lh.trang_thai <> 'DA_HUY'
    ),
    sampled_lh AS (
        SELECT
            ROW_NUMBER() OVER (ORDER BY rn)::INT AS seq,
            lich_hen_id,
            benh_nhan_id,
            bac_si_id,
            khoa_phong_id,
            ngay_kham,
            ca_kham,
            so_thu_tu,
            target_status
        FROM valid_lh
        WHERE ((rn * 12000) / total_valid) > (((rn - 1) * 12000) / total_valid)
        LIMIT 12000
    )
    INSERT INTO tmp_seed_ca_kham (
        seq, lich_hen_id, benh_nhan_id, bac_si_id, khoa_phong_id,
        ngay_kham, thoi_gian_kham, tien_kham, target_status
    )
    SELECT
        s.seq,
        s.lich_hen_id,
        s.benh_nhan_id,
        s.bac_si_id,
        s.khoa_phong_id,
        s.ngay_kham,
        s.ngay_kham::TIMESTAMPTZ
            + CASE s.ca_kham
                WHEN 'SANG'  THEN INTERVAL '8 hours'
                WHEN 'CHIEU' THEN INTERVAL '13 hours 30 minutes'
                ELSE              INTERVAL '18 hours'
              END
            + ((LEAST(s.so_thu_tu, 180) * 2) || ' minutes')::INTERVAL,
        (150000 + ((s.seq % 4) * 50000))::NUMERIC(12,2),
        CASE
            WHEN s.target_status = 'HOAN_THANH' AND s.seq <= 10800 THEN 'HOAN_THANH'
            WHEN s.seq <= 11400 THEN 'DANG_KHAM'
            ELSE 'CHO_KHAM'
        END
    FROM sampled_lh s;

    -- Chèn 12.000 ca_kham (ca sẽ có CLS/đơn thuốc đặt DANG_KHAM trước cho BR02)
    WITH inserted_ck AS (
        INSERT INTO ca_kham (
            ma_ca_kham, benh_nhan_id, bac_si_id, khoa_phong_id, lich_hen_id,
            thoi_gian_kham, trieu_chung, chan_doan, huong_dieu_tri,
            tien_kham, trang_thai, ly_do_huy
        )
        SELECT
            'CK-SEED-' || LPAD(t.seq::TEXT, 6, '0'),
            t.benh_nhan_id,
            t.bac_si_id,
            t.khoa_phong_id,
            t.lich_hen_id,
            t.thoi_gian_kham,
            CASE WHEN t.target_status = 'CHO_KHAM' THEN NULL
                 ELSE v_trieu_chung[1 + (t.seq % array_length(v_trieu_chung, 1))]
            END,
            CASE WHEN t.target_status = 'CHO_KHAM' THEN NULL
                 ELSE v_chan_doan[1 + (t.seq % array_length(v_chan_doan, 1))]
            END,
            NULL,
            t.tien_kham,
            CASE WHEN t.target_status = 'CHO_KHAM' THEN 'CHO_KHAM' ELSE 'DANG_KHAM' END,
            NULL
        FROM tmp_seed_ca_kham t
        ORDER BY t.seq
        RETURNING ca_kham_id, lich_hen_id
    )
    UPDATE tmp_seed_ca_kham t
       SET ca_kham_id = i.ca_kham_id
      FROM inserted_ck i
     WHERE t.lich_hen_id = i.lich_hen_id;

    SELECT COUNT(*) INTO v_cnt_ck FROM tmp_seed_ca_kham;

    -- =========================================================================
    -- 6. CHI TIẾT CHỈ ĐỊNH CẬN LÂM SÀNG (~16.500 dòng, chèn lúc ca DANG_KHAM)
    -- =========================================================================
    IF v_n_dv > 0 THEN
        INSERT INTO chi_tiet_chi_dinh (
            ca_kham_id, dich_vu_cls_id, ktv_id, so_luong, don_gia,
            ket_qua, ket_luan, trang_thai, ly_do_huy
        )
        SELECT
            t.ca_kham_id,
            dv.dich_vu_cls_id,
            CASE WHEN x.tt_cd IN ('CO_KET_QUA', 'DANG_THUC_HIEN')
                 THEN v_ktv_ids[1 + ((t.seq + x.slot) % v_n_ktv)]
                 ELSE NULL
            END,
            1,
            dv.don_gia,
            CASE WHEN x.tt_cd = 'CO_KET_QUA'
                 THEN v_ket_qua_cls[1 + ((t.seq + x.slot) % array_length(v_ket_qua_cls, 1))]
                 ELSE NULL
            END,
            CASE WHEN x.tt_cd = 'CO_KET_QUA'
                 THEN v_ket_luan_cls[1 + ((t.seq + x.slot) % array_length(v_ket_luan_cls, 1))]
                 ELSE NULL
            END,
            x.tt_cd,
            CASE WHEN x.tt_cd = 'DA_HUY' THEN 'Bác sĩ điều chỉnh chỉ định phù hợp chẩn đoán' ELSE NULL END
        FROM tmp_seed_ca_kham t
        CROSS JOIN LATERAL (
            SELECT
                s.slot,
                v_dich_vu_ids[1 + ((t.seq + s.slot - 1) % v_n_dv)] AS dv_id,
                CASE
                    WHEN t.target_status = 'HOAN_THANH' THEN
                        CASE WHEN (t.seq % 25 = 0 AND s.slot = 2) THEN 'DA_HUY' ELSE 'CO_KET_QUA' END
                    ELSE
                        CASE WHEN s.slot = 1 THEN 'CO_KET_QUA' ELSE 'CHO_THUC_HIEN' END
                END AS tt_cd
            FROM generate_series(1, 1 + (t.seq % LEAST(2, v_n_dv))) AS s(slot)
        ) x
        JOIN dich_vu_cls dv ON dv.dich_vu_cls_id = x.dv_id
        WHERE t.target_status IN ('HOAN_THANH', 'DANG_KHAM')
          AND (t.seq % 4 <> 0)
        ON CONFLICT (ca_kham_id, dich_vu_cls_id) DO NOTHING;

        GET DIAGNOSTICS v_cnt_cd = ROW_COUNT;
    ELSE
        v_cnt_cd := 0;
    END IF;

    -- =========================================================================
    -- 7. ĐƠN THUỐC (~9.100 đơn), CHI TIẾT ĐƠN THUỐC (~22.000 dòng) & XUẤT LÔ FEFO
    --    Tạo đơn CHO_XUAT -> chèn chi tiết (qua trigger BR03) -> xuất lô FEFO
    --    -> cập nhật DA_XUAT/DA_HUY (thỏa trigger BR05).
    -- =========================================================================
    v_cnt_dt   := 0;
    v_cnt_ctdt := 0;
    v_cnt_xl   := 0;

    IF v_n_thuoc_ok > 0 THEN
        CREATE TEMP TABLE tmp_seed_don_thuoc (
            dt_seq          INT PRIMARY KEY,
            don_thuoc_id    BIGINT,
            ca_kham_id      BIGINT NOT NULL,
            bac_si_id       BIGINT NOT NULL,
            duoc_si_id      BIGINT NOT NULL,
            thoi_gian_kham  TIMESTAMPTZ NOT NULL,
            target_dt_tt    VARCHAR(20) NOT NULL
        ) ON COMMIT DROP;

        INSERT INTO tmp_seed_don_thuoc (
            dt_seq, ca_kham_id, bac_si_id, duoc_si_id, thoi_gian_kham, target_dt_tt
        )
        SELECT
            ROW_NUMBER() OVER (ORDER BY t.seq)::INT AS dt_seq,
            t.ca_kham_id,
            t.bac_si_id,
            v_duoc_si_ids[1 + (t.seq % v_n_ds)],
            t.thoi_gian_kham,
            CASE
                WHEN t.target_status = 'HOAN_THANH' THEN
                    CASE WHEN t.seq % 35 = 0 THEN 'DA_HUY' ELSE 'DA_XUAT' END
                ELSE 'CHO_XUAT'
            END
        FROM tmp_seed_ca_kham t
        WHERE t.target_status IN ('HOAN_THANH', 'DANG_KHAM')
          AND (t.seq % 5 <> 0);

        -- 7a. Chèn đơn thuốc ở trạng thái CHO_XUAT trước
        WITH inserted_dt AS (
            INSERT INTO don_thuoc (
                ma_don_thuoc, ca_kham_id, bac_si_id, duoc_si_xuat_id,
                ngay_ke, thoi_gian_xuat, loi_dan, trang_thai, ly_do_huy
            )
            SELECT
                'DT-SEED-' || LPAD(d.dt_seq::TEXT, 6, '0'),
                d.ca_kham_id,
                d.bac_si_id,
                NULL,
                d.thoi_gian_kham + INTERVAL '20 minutes',
                NULL,
                'Uống thuốc đúng giờ, đủ liều theo chỉ dẫn của bác sĩ',
                'CHO_XUAT',
                NULL
            FROM tmp_seed_don_thuoc d
            ORDER BY d.dt_seq
            RETURNING don_thuoc_id, ca_kham_id
        )
        UPDATE tmp_seed_don_thuoc d
           SET don_thuoc_id = i.don_thuoc_id
          FROM inserted_dt i
         WHERE d.ca_kham_id = i.ca_kham_id;

        SELECT COUNT(*) INTO v_cnt_dt FROM tmp_seed_don_thuoc;

        -- 7b. Chèn chi tiết đơn thuốc (1-3 thuốc/đơn, số lượng 5..14, tổng << tồn khả dụng 800k)
        INSERT INTO chi_tiet_don_thuoc (
            don_thuoc_id, thuoc_id, so_luong, don_gia,
            lieu_dung, so_ngay_dung, cach_dung
        )
        SELECT
            d.don_thuoc_id,
            th.thuoc_id,
            5 + ((d.dt_seq + s.slot) % 10),
            th.gia_ban,
            v_lieu_dung[1 + ((d.dt_seq + s.slot) % array_length(v_lieu_dung, 1))],
            5 + ((d.dt_seq + s.slot) % 6),
            v_cach_dung[1 + ((d.dt_seq + s.slot) % array_length(v_cach_dung, 1))]
        FROM tmp_seed_don_thuoc d
        CROSS JOIN LATERAL (
            SELECT
                gs AS slot,
                v_thuoc_san_sang[1 + ((d.dt_seq * 3 + gs - 1) % v_n_thuoc_ok)] AS thuoc_id
            FROM generate_series(1, 1 + (d.dt_seq % LEAST(3, v_n_thuoc_ok))) AS gs
        ) s
        JOIN thuoc th ON th.thuoc_id = s.thuoc_id
        ON CONFLICT (don_thuoc_id, thuoc_id) DO NOTHING;

        GET DIAGNOSTICS v_cnt_ctdt = ROW_COUNT;

        -- 7c. Phân bổ xuất lô FEFO (lô hạn gần nhất còn hạn, tồn >= 100.000) cho các đơn DA_XUAT
        WITH fefo_lo AS (
            SELECT DISTINCT ON (l.thuoc_id)
                l.thuoc_id,
                l.lo_thuoc_id
            FROM lo_thuoc l
            WHERE l.han_su_dung > CURRENT_DATE
              AND l.so_luong_ton >= 100000
            ORDER BY l.thuoc_id, l.han_su_dung ASC, l.lo_thuoc_id ASC
        ),
        xuat_rows AS (
            INSERT INTO chi_tiet_xuat_lo (chi_tiet_dt_id, lo_thuoc_id, so_luong_xuat)
            SELECT
                ct.chi_tiet_dt_id,
                fl.lo_thuoc_id,
                ct.so_luong
            FROM tmp_seed_don_thuoc d
            JOIN chi_tiet_don_thuoc ct ON ct.don_thuoc_id = d.don_thuoc_id
            JOIN fefo_lo fl ON fl.thuoc_id = ct.thuoc_id
            WHERE d.target_dt_tt = 'DA_XUAT'
            RETURNING lo_thuoc_id, so_luong_xuat
        ),
        tong_xuat_lo AS (
            SELECT lo_thuoc_id, SUM(so_luong_xuat)::INT AS tong_xuat
            FROM xuat_rows
            GROUP BY lo_thuoc_id
        )
        UPDATE lo_thuoc l
           SET so_luong_ton = l.so_luong_ton - tx.tong_xuat
          FROM tong_xuat_lo tx
         WHERE l.lo_thuoc_id = tx.lo_thuoc_id;

        SELECT COUNT(*) INTO v_cnt_xl
          FROM chi_tiet_xuat_lo xl
          JOIN chi_tiet_don_thuoc ct ON ct.chi_tiet_dt_id = xl.chi_tiet_dt_id
          JOIN tmp_seed_don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id;

        -- 7d. Chuyển trạng thái đơn sang DA_XUAT / DA_HUY sau khi đã hoàn tất chi tiết
        UPDATE don_thuoc dt
           SET trang_thai = 'DA_XUAT',
               duoc_si_xuat_id = d.duoc_si_id,
               thoi_gian_xuat = d.thoi_gian_kham + INTERVAL '40 minutes'
          FROM tmp_seed_don_thuoc d
         WHERE dt.don_thuoc_id = d.don_thuoc_id
           AND d.target_dt_tt = 'DA_XUAT';

        UPDATE don_thuoc dt
           SET trang_thai = 'DA_HUY',
               ly_do_huy = 'Bệnh nhân tự mua thuốc ngoài hoặc đổi phác đồ'
          FROM tmp_seed_don_thuoc d
         WHERE dt.don_thuoc_id = d.don_thuoc_id
           AND d.target_dt_tt = 'DA_HUY';
    END IF;

    -- =========================================================================
    -- 8. CHUYỂN CÁC CA KHÁM ĐÃ HOÀN TẤT SANG HOAN_THANH
    -- =========================================================================
    UPDATE ca_kham ck
       SET trang_thai = 'HOAN_THANH',
           huong_dieu_tri = v_huong_dieu_tri[1 + (t.seq % array_length(v_huong_dieu_tri, 1))]
      FROM tmp_seed_ca_kham t
     WHERE ck.ca_kham_id = t.ca_kham_id
       AND t.target_status = 'HOAN_THANH';

    -- =========================================================================
    -- 9. HÓA ĐƠN VIỆN PHÍ (~10.800 dòng, đúng công thức BR07 & duy nhất BR14)
    -- =========================================================================
    WITH cls_sum AS (
        SELECT
            cd.ca_kham_id,
            COALESCE(SUM(cd.so_luong * cd.don_gia), 0)::NUMERIC(12,2) AS tien_cls,
            COALESCE(SUM(CASE WHEN dv.thuoc_bhyt THEN cd.so_luong * cd.don_gia ELSE 0 END), 0)::NUMERIC(12,2) AS cls_bhyt
        FROM chi_tiet_chi_dinh cd
        JOIN dich_vu_cls dv ON dv.dich_vu_cls_id = cd.dich_vu_cls_id
        WHERE cd.trang_thai <> 'DA_HUY'
        GROUP BY cd.ca_kham_id
    ),
    thuoc_sum AS (
        SELECT
            d.ca_kham_id,
            COALESCE(SUM(ct.so_luong * ct.don_gia), 0)::NUMERIC(12,2) AS tien_thuoc,
            COALESCE(SUM(CASE WHEN th.thuoc_bhyt THEN ct.so_luong * ct.don_gia ELSE 0 END), 0)::NUMERIC(12,2) AS thuoc_bhyt
        FROM don_thuoc d
        JOIN chi_tiet_don_thuoc ct ON ct.don_thuoc_id = d.don_thuoc_id
        JOIN thuoc th ON th.thuoc_id = ct.thuoc_id
        WHERE d.trang_thai <> 'DA_HUY'
        GROUP BY d.ca_kham_id
    ),
    hoa_don_calc AS (
        SELECT
            ROW_NUMBER() OVER (ORDER BY t.seq)::INT AS hd_seq,
            t.ca_kham_id,
            v_thu_ngan_ids[1 + (t.seq % v_n_tn)] AS thu_ngan_id,
            t.thoi_gian_kham,
            t.tien_kham,
            COALESCE(cs.tien_cls, 0)::NUMERIC(12,2) AS tien_cls,
            COALESCE(ts.tien_thuoc, 0)::NUMERIC(12,2) AS tien_thuoc,
            LEAST(
                t.tien_kham + COALESCE(cs.tien_cls, 0) + COALESCE(ts.tien_thuoc, 0),
                ROUND(
                    (t.tien_kham + COALESCE(cs.cls_bhyt, 0) + COALESCE(ts.thuoc_bhyt, 0))
                    * COALESCE(bh.muc_huong, 0) / 100.0,
                    2
                )
            )::NUMERIC(12,2) AS bhyt_chi_tra
        FROM tmp_seed_ca_kham t
        LEFT JOIN cls_sum cs ON cs.ca_kham_id = t.ca_kham_id
        LEFT JOIN thuoc_sum ts ON ts.ca_kham_id = t.ca_kham_id
        LEFT JOIN LATERAL (
            SELECT b.muc_huong
            FROM the_bhyt b
            WHERE b.benh_nhan_id = t.benh_nhan_id
              AND b.is_active = TRUE
              AND t.ngay_kham BETWEEN b.tu_ngay AND b.den_ngay
            ORDER BY b.muc_huong DESC
            LIMIT 1
        ) bh ON TRUE
        WHERE t.target_status = 'HOAN_THANH'
    )
    INSERT INTO hoa_don (
        ma_hoa_don, ca_kham_id, thu_ngan_id,
        tien_kham, tien_cls, tien_thuoc, bhyt_chi_tra, tong_tien,
        trang_thai, ngay_lap, ngay_thanh_toan, ly_do_huy
    )
    SELECT
        'HD-SEED-' || LPAD(h.hd_seq::TEXT, 6, '0'),
        h.ca_kham_id,
        h.thu_ngan_id,
        h.tien_kham,
        h.tien_cls,
        h.tien_thuoc,
        h.bhyt_chi_tra,
        (h.tien_kham + h.tien_cls + h.tien_thuoc - h.bhyt_chi_tra)::NUMERIC(12,2),
        CASE
            WHEN h.hd_seq % 45 = 0 THEN 'DA_HUY'
            WHEN h.hd_seq % 20 = 0 THEN 'CHO_THANH_TOAN'
            ELSE 'DA_THANH_TOAN'
        END,
        h.thoi_gian_kham + INTERVAL '45 minutes',
        CASE
            WHEN h.hd_seq % 45 = 0 OR h.hd_seq % 20 = 0 THEN NULL
            ELSE h.thoi_gian_kham + INTERVAL '55 minutes'
        END,
        CASE
            WHEN h.hd_seq % 45 = 0 THEN 'Lập lại hóa đơn do cập nhật thông tin thẻ BHYT'
            ELSE NULL
        END
    FROM hoa_don_calc h;

    GET DIAGNOSTICS v_cnt_hd = ROW_COUNT;

    RAISE NOTICE 'Đã sinh dữ liệu mẫu giao dịch Tuần 3: % lịch hẹn, % ca khám, % chỉ định CLS, % đơn thuốc (% chi tiết, % xuất lô), % hóa đơn.',
        v_cnt_lh, v_cnt_ck, v_cnt_cd, v_cnt_dt, v_cnt_ctdt, v_cnt_xl, v_cnt_hd;
END $$;

COMMIT;
