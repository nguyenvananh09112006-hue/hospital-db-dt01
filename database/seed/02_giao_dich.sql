-- ============================================================================
-- DT01 – Quản lý bệnh viện: Dữ liệu mẫu giao dịch (Tuần 2 – TV5)
-- Bảng: phieu_nhap_kho, lo_thuoc, chi_tiet_phieu_nhap, lich_truc, lich_hen,
--       ca_kham (>= 1.000), chi_tiet_chi_dinh, don_thuoc, chi_tiet_don_thuoc,
--       chi_tiet_xuat_lo, hoa_don.
-- Yêu cầu tiên quyết: đã chạy migration V1 (+ V2..V4 nếu có) và 01_danh_muc.sql
-- Lưu ý:
--   * Truy vấn động danh mục hiện có (không gán cứng ID), chạy lại an toàn.
--   * Số lượng kê luôn <= tồn khả dụng lô còn hạn (an toàn với trigger BR03).
--   * Tạo đơn ở CHO_XUAT rồi mới thêm chi tiết và chuyển DA_XUAT (an toàn BR05).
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
    v_thuoc_ids         BIGINT[];
    v_khoa_ls_ids       BIGINT[];
    v_khoa_fallback_id  BIGINT;

    v_idle_bac_si_id    BIGINT;
    v_week_start        DATE := date_trunc('week', CURRENT_DATE)::DATE;

    -- Mảng nội dung tiếng Việt sinh tự động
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

    -- Biến vòng lặp & trung gian
    v_i                 INT;
    v_j                 INT;
    v_phieu_nhap_ids    BIGINT[] := ARRAY[]::BIGINT[];
    v_pn_id             BIGINT;
    v_lo_id             BIGINT;
    v_thuoc_rec         RECORD;
    v_thuoc_san_sang    BIGINT[];

    v_bs_id             BIGINT;
    v_bs_khoa_id        BIGINT;
    v_bn_id             BIGINT;
    v_ngay_kham         DATE;
    v_ca_kham           VARCHAR(20);
    v_stt               INT;
    v_trang_thai_lh     VARCHAR(20);
    v_lich_hen_id       BIGINT;

    v_ca_kham_id        BIGINT;
    v_ck_seq            INT := 0;
    v_trang_thai_ck     VARCHAR(20);
    v_tien_kham         NUMERIC(12,2);
    v_thoi_gian_kham    TIMESTAMPTZ;

    v_dv_id             BIGINT;
    v_dv_gia            NUMERIC(12,2);
    v_so_dv             INT;
    v_ktv_id            BIGINT;
    v_tt_cd             VARCHAR(20);

    v_dt_seq            INT := 0;
    v_don_thuoc_id      BIGINT;
    v_duoc_si_id        BIGINT;
    v_target_dt_tt      VARCHAR(20);
    v_so_thuoc_ke       INT;
    v_picked_thuoc_id   BIGINT;
    v_thuoc_gia         NUMERIC(12,2);
    v_sl_ke             INT;
    v_ton_kha_dung      INT;
    v_chi_tiet_dt_id    BIGINT;
    v_con_can_xuat      INT;
    v_xuat_lo           INT;
    v_lo_rec            RECORD;

    v_hd_seq            INT := 0;
    v_tien_cls          NUMERIC(12,2);
    v_tien_thuoc        NUMERIC(12,2);
    v_tien_bhyt_base    NUMERIC(12,2);
    v_muc_huong         NUMERIC(5,2);
    v_bhyt_chi_tra      NUMERIC(12,2);
    v_tong_tien         NUMERIC(12,2);
    v_tt_hd             VARCHAR(20);
    v_thu_ngan_id       BIGINT;
    v_ngay_tt           TIMESTAMPTZ;
    v_hd_ly_do_huy      VARCHAR(255);
BEGIN
    -- Đảm bảo chạy lại được (idempotent)
    IF EXISTS (SELECT 1 FROM ca_kham WHERE ma_ca_kham LIKE 'CK-SEED-%') THEN
        RAISE NOTICE 'Dữ liệu mẫu giao dịch (02_giao_dich.sql) đã tồn tại, bỏ qua.';
        RETURN;
    END IF;

    -- 1. Đọc danh mục hiện có do 01_danh_muc.sql tạo ra
    SELECT COALESCE(ARRAY_AGG(khoa_phong_id ORDER BY khoa_phong_id), ARRAY[]::BIGINT[])
      INTO v_khoa_ls_ids
      FROM khoa_phong
     WHERE is_active = TRUE AND loai_khoa = 'KHOA_LAM_SANG';

    SELECT khoa_phong_id INTO v_khoa_fallback_id
      FROM khoa_phong
     WHERE is_active = TRUE
     ORDER BY khoa_phong_id
     LIMIT 1;

    IF v_khoa_fallback_id IS NULL THEN
        RAISE EXCEPTION 'Chưa có dữ liệu khoa_phong. Hãy chạy database/seed/01_danh_muc.sql trước.';
    END IF;

    IF array_length(v_khoa_ls_ids, 1) IS NULL THEN
        v_khoa_ls_ids := ARRAY[v_khoa_fallback_id];
    END IF;

    -- Lấy danh sách bác sĩ theo vai_tro (fallback theo chuc_danh nếu chưa gán tài khoản đủ)
    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_bac_si_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'BAC_SI';

    IF array_length(v_bac_si_ids, 1) IS NULL THEN
        SELECT COALESCE(ARRAY_AGG(nhan_vien_id ORDER BY nhan_vien_id), ARRAY[]::BIGINT[])
          INTO v_bac_si_ids
          FROM nhan_vien
         WHERE is_active = TRUE;
    END IF;

    -- Dược sĩ
    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_duoc_si_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'DUOC_SI';
    IF array_length(v_duoc_si_ids, 1) IS NULL THEN v_duoc_si_ids := v_bac_si_ids; END IF;

    -- Kỹ thuật viên CLS
    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_ktv_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'KTV';
    IF array_length(v_ktv_ids, 1) IS NULL THEN v_ktv_ids := v_bac_si_ids; END IF;

    -- Nhân viên hành chính / thu ngân
    SELECT COALESCE(ARRAY_AGG(nv.nhan_vien_id ORDER BY nv.nhan_vien_id), ARRAY[]::BIGINT[])
      INTO v_thu_ngan_ids
      FROM nhan_vien nv
      JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
      JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
     WHERE nv.is_active = TRUE AND vt.ma_vai_tro = 'HANH_CHINH';
    IF array_length(v_thu_ngan_ids, 1) IS NULL THEN v_thu_ngan_ids := v_bac_si_ids; END IF;

    -- Bệnh nhân, dịch vụ CLS, nhà cung cấp, thuốc
    SELECT COALESCE(ARRAY_AGG(benh_nhan_id ORDER BY benh_nhan_id), ARRAY[]::BIGINT[])
      INTO v_benh_nhan_ids FROM benh_nhan;
    SELECT COALESCE(ARRAY_AGG(dich_vu_cls_id ORDER BY dich_vu_cls_id), ARRAY[]::BIGINT[])
      INTO v_dich_vu_ids FROM dich_vu_cls WHERE is_active = TRUE;
    SELECT COALESCE(ARRAY_AGG(nha_cung_cap_id ORDER BY nha_cung_cap_id), ARRAY[]::BIGINT[])
      INTO v_ncc_ids FROM nha_cung_cap WHERE is_active = TRUE;
    SELECT COALESCE(ARRAY_AGG(thuoc_id ORDER BY thuoc_id), ARRAY[]::BIGINT[])
      INTO v_thuoc_ids FROM thuoc WHERE is_active = TRUE;

    IF array_length(v_bac_si_ids, 1) IS NULL
       OR array_length(v_benh_nhan_ids, 1) IS NULL
       OR array_length(v_ncc_ids, 1) IS NULL
       OR array_length(v_thuoc_ids, 1) IS NULL THEN
        RAISE EXCEPTION 'Thiếu dữ liệu danh mục (nhan_vien/benh_nhan/nha_cung_cap/thuoc). Hãy chạy 01_danh_muc.sql trước.';
    END IF;

    -- Chọn 1 bác sĩ riêng (nếu có >= 2 bác sĩ) để có lịch trực trong tuần nhưng 0 lịch hẹn (phục vụ Q17)
    IF array_length(v_bac_si_ids, 1) >= 2 THEN
        v_idle_bac_si_id := v_bac_si_ids[array_length(v_bac_si_ids, 1)];
    ELSE
        v_idle_bac_si_id := NULL;
    END IF;

    -- =========================================================================
    -- 2. PHIẾU NHẬP KHO, LÔ THUỐC & CHI TIẾT PHIẾU NHẬP
    -- =========================================================================
    FOR v_i IN 1..24 LOOP
        INSERT INTO phieu_nhap_kho (ma_phieu_nhap, nha_cung_cap_id, nguoi_nhap_id, ngay_nhap, ghi_chu)
        VALUES (
            'PNK-SEED-' || LPAD(v_i::TEXT, 4, '0'),
            v_ncc_ids[1 + ((v_i - 1) % array_length(v_ncc_ids, 1))],
            v_duoc_si_ids[1 + ((v_i - 1) % array_length(v_duoc_si_ids, 1))],
            (CURRENT_DATE - ((24 - v_i) * 7))::TIMESTAMPTZ + INTERVAL '8 hours 30 minutes',
            'Nhập kho dược phẩm định kỳ đợt ' || v_i
        )
        RETURNING phieu_nhap_id INTO v_pn_id;

        v_phieu_nhap_ids := array_append(v_phieu_nhap_ids, v_pn_id);
    END LOOP;

    -- Tạo 2 lô còn hạn (tồn lớn) cho các thuốc chưa có lô riêng từ 01_danh_muc.sql
    -- (giữ nguyên các thuốc tồn ít / hết hạn nếu TV2 đã tạo sẵn cho test BR03/BR04)
    v_i := 0;
    FOR v_thuoc_rec IN
        SELECT t.thuoc_id, t.gia_ban
          FROM thuoc t
         WHERE t.is_active = TRUE
           AND NOT EXISTS (SELECT 1 FROM lo_thuoc l WHERE l.thuoc_id = t.thuoc_id)
         ORDER BY t.thuoc_id
    LOOP
        v_i := v_i + 1;

        -- Lô 1: hạn gần hơn (một số lô hết hạn trong 20-28 ngày tới để Q14 có dữ liệu)
        INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
        VALUES (
            v_thuoc_rec.thuoc_id,
            'LO-SEED-' || LPAD(v_thuoc_rec.thuoc_id::TEXT, 4, '0') || '-A',
            CURRENT_DATE - 180,
            CASE WHEN v_i % 5 = 0 THEN CURRENT_DATE + 20 + (v_i % 8)
                 ELSE CURRENT_DATE + 120 + (v_i % 90)
            END,
            3000
        )
        RETURNING lo_thuoc_id INTO v_lo_id;

        INSERT INTO chi_tiet_phieu_nhap (phieu_nhap_id, lo_thuoc_id, so_luong_nhap, gia_nhap)
        VALUES (
            v_phieu_nhap_ids[1 + ((v_i - 1) % 12)],
            v_lo_id,
            3000,
            ROUND(v_thuoc_rec.gia_ban * 0.72, 2)
        );

        -- Lô 2: hạn xa hơn (dùng làm nguồn dự phòng FEFO)
        INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
        VALUES (
            v_thuoc_rec.thuoc_id,
            'LO-SEED-' || LPAD(v_thuoc_rec.thuoc_id::TEXT, 4, '0') || '-B',
            CURRENT_DATE - 45,
            CURRENT_DATE + 400 + (v_i % 180),
            5000
        )
        RETURNING lo_thuoc_id INTO v_lo_id;

        INSERT INTO chi_tiet_phieu_nhap (phieu_nhap_id, lo_thuoc_id, so_luong_nhap, gia_nhap)
        VALUES (
            v_phieu_nhap_ids[13 + ((v_i - 1) % 12)],
            v_lo_id,
            5000,
            ROUND(v_thuoc_rec.gia_ban * 0.75, 2)
        );
    END LOOP;

    -- Danh sách thuốc có tồn khả dụng dồi dào (>= 500) để kê đơn an toàn với BR03
    SELECT COALESCE(ARRAY_AGG(thuoc_id ORDER BY thuoc_id), ARRAY[]::BIGINT[])
      INTO v_thuoc_san_sang
      FROM (
          SELECT l.thuoc_id
            FROM lo_thuoc l
            JOIN thuoc t ON t.thuoc_id = l.thuoc_id
           WHERE t.is_active = TRUE
             AND l.han_su_dung > CURRENT_DATE
           GROUP BY l.thuoc_id
          HAVING SUM(l.so_luong_ton) >= 500
      ) s;

    -- =========================================================================
    -- 3. LỊCH TRỰC (tuần hiện tại + các tuần trước đó)
    -- =========================================================================
    FOR v_i IN 1..array_length(v_bac_si_ids, 1) LOOP
        v_bs_id := v_bac_si_ids[v_i];
        SELECT khoa_phong_id INTO v_bs_khoa_id FROM nhan_vien WHERE nhan_vien_id = v_bs_id;

        -- Trực tuần hiện tại (3 ca trong tuần cho mỗi bác sĩ, bao gồm bác sĩ không có lịch hẹn Q17)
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

        -- Trực quá khứ (12 tuần trước)
        FOR v_j IN 1..12 LOOP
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
    -- 4. LỊCH HẸN (~1.420 dòng) & CA KHÁM (1.200 dòng >= 1.000)
    --    Kèm CHI TIẾT CHỈ ĐỊNH, ĐƠN THUỐC, CHI TIẾT ĐƠN THUỐC, XUẤT LÔ, HÓA ĐƠN
    -- =========================================================================
    FOR v_i IN 1..1420 LOOP
        -- Phân bổ bác sĩ: tránh xếp lịch hẹn trong tuần hiện tại cho v_idle_bac_si_id (phục vụ Q17)
        v_ngay_kham := CURRENT_DATE - ((1420 - v_i) / 8);

        IF v_idle_bac_si_id IS NOT NULL AND v_ngay_kham >= v_week_start AND v_ngay_kham < v_week_start + 7 THEN
            v_bs_id := v_bac_si_ids[1 + ((v_i - 1) % (array_length(v_bac_si_ids, 1) - 1))];
        ELSE
            v_bs_id := v_bac_si_ids[1 + ((v_i - 1) % array_length(v_bac_si_ids, 1))];
        END IF;

        SELECT khoa_phong_id INTO v_bs_khoa_id FROM nhan_vien WHERE nhan_vien_id = v_bs_id;
        v_bn_id := v_benh_nhan_ids[1 + ((v_i * 7 - 1) % array_length(v_benh_nhan_ids, 1))];
        v_ca_kham := v_ca_arr[1 + ((v_i - 1) % 3)];

        -- Tỉ lệ hủy lịch hẹn khác nhau theo từng bác sĩ (~15% phân bổ đều) để Q20 đa dạng
        -- và vẫn đảm bảo các bác sĩ khác có lịch hẹn hoạt động trong tuần hiện tại (Q17)
        IF ((v_i + (v_bs_id::INT * 3)) % (6 + (v_bs_id::INT % 4)) = 0) THEN
            v_trang_thai_lh := 'DA_HUY';
        ELSIF v_ngay_kham < CURRENT_DATE - 10 THEN
            v_trang_thai_lh := 'HOAN_THANH';
        ELSIF v_ngay_kham < CURRENT_DATE - 3 THEN
            v_trang_thai_lh := 'DANG_KHAM';
        ELSE
            v_trang_thai_lh := 'CHO_KHAM';
        END IF;

        -- Tính so_thu_tu an toàn không trùng uq_lich_hen_bac_si_khung_gio
        SELECT COALESCE(MAX(so_thu_tu), 0) + 1
          INTO v_stt
          FROM lich_hen
         WHERE bac_si_id = v_bs_id
           AND ngay_kham = v_ngay_kham
           AND ca_kham = v_ca_kham;

        INSERT INTO lich_hen (
            benh_nhan_id, bac_si_id, khoa_phong_id,
            ngay_kham, ca_kham, so_thu_tu, trang_thai, ly_do_huy
        )
        VALUES (
            v_bn_id,
            v_bs_id,
            v_bs_khoa_id,
            v_ngay_kham,
            v_ca_kham,
            v_stt,
            v_trang_thai_lh,
            CASE WHEN v_trang_thai_lh = 'DA_HUY'
                 THEN v_ly_do_huy_lh[1 + (v_i % array_length(v_ly_do_huy_lh, 1))]
                 ELSE NULL
            END
        )
        RETURNING lich_hen_id INTO v_lich_hen_id;

        -- Bỏ qua tạo ca_kham nếu lịch hẹn bị hủy
        IF v_trang_thai_lh = 'DA_HUY' THEN
            CONTINUE;
        END IF;

        v_ck_seq := v_ck_seq + 1;
        v_trang_thai_ck := v_trang_thai_lh;
        v_tien_kham := (150000 + ((v_ck_seq % 4) * 50000))::NUMERIC(12,2);
        v_thoi_gian_kham := v_ngay_kham::TIMESTAMPTZ
            + CASE v_ca_kham
                WHEN 'SANG'  THEN INTERVAL '8 hours'  + ((v_stt * 10) || ' minutes')::INTERVAL
                WHEN 'CHIEU' THEN INTERVAL '13 hours 30 minutes' + ((v_stt * 10) || ' minutes')::INTERVAL
                ELSE              INTERVAL '18 hours' + ((v_stt * 10) || ' minutes')::INTERVAL
              END;

        INSERT INTO ca_kham (
            ma_ca_kham, benh_nhan_id, bac_si_id, khoa_phong_id, lich_hen_id,
            thoi_gian_kham, trieu_chung, chan_doan, huong_dieu_tri,
            tien_kham, trang_thai, ly_do_huy
        )
        VALUES (
            'CK-SEED-' || LPAD(v_ck_seq::TEXT, 5, '0'),
            v_bn_id,
            v_bs_id,
            v_bs_khoa_id,
            v_lich_hen_id,
            v_thoi_gian_kham,
            CASE WHEN v_trang_thai_ck = 'CHO_KHAM' THEN NULL
                 ELSE v_trieu_chung[1 + (v_ck_seq % array_length(v_trieu_chung, 1))]
            END,
            CASE WHEN v_trang_thai_ck = 'CHO_KHAM' THEN NULL
                 ELSE v_chan_doan[1 + (v_ck_seq % array_length(v_chan_doan, 1))]
            END,
            CASE WHEN v_trang_thai_ck = 'HOAN_THANH'
                 THEN v_huong_dieu_tri[1 + (v_ck_seq % array_length(v_huong_dieu_tri, 1))]
                 ELSE NULL
            END,
            v_tien_kham,
            v_trang_thai_ck,
            NULL
        )
        RETURNING ca_kham_id INTO v_ca_kham_id;

        -- 4a. Chi tiết chỉ định cận lâm sàng (cho các ca đã/đang khám)
        IF v_trang_thai_ck IN ('HOAN_THANH', 'DANG_KHAM')
           AND array_length(v_dich_vu_ids, 1) IS NOT NULL
           AND (v_ck_seq % 4 <> 0) THEN
            v_so_dv := 1 + (v_ck_seq % LEAST(2, array_length(v_dich_vu_ids, 1)));
            FOR v_j IN 1..v_so_dv LOOP
                v_dv_id := v_dich_vu_ids[1 + ((v_ck_seq + v_j - 1) % array_length(v_dich_vu_ids, 1))];
                SELECT don_gia INTO v_dv_gia FROM dich_vu_cls WHERE dich_vu_cls_id = v_dv_id;
                v_ktv_id := v_ktv_ids[1 + ((v_ck_seq + v_j) % array_length(v_ktv_ids, 1))];

                IF v_trang_thai_ck = 'HOAN_THANH' THEN
                    v_tt_cd := CASE WHEN (v_ck_seq % 25 = 0 AND v_j = 2) THEN 'DA_HUY' ELSE 'CO_KET_QUA' END;
                ELSE
                    v_tt_cd := CASE WHEN v_j = 1 THEN 'CO_KET_QUA' ELSE 'CHO_THUC_HIEN' END;
                END IF;

                INSERT INTO chi_tiet_chi_dinh (
                    ca_kham_id, dich_vu_cls_id, ktv_id, so_luong, don_gia,
                    ket_qua, ket_luan, trang_thai, ly_do_huy
                )
                VALUES (
                    v_ca_kham_id,
                    v_dv_id,
                    CASE WHEN v_tt_cd IN ('CO_KET_QUA', 'DANG_THUC_HIEN') THEN v_ktv_id ELSE NULL END,
                    1,
                    v_dv_gia,
                    CASE WHEN v_tt_cd = 'CO_KET_QUA'
                         THEN v_ket_qua_cls[1 + ((v_ck_seq + v_j) % array_length(v_ket_qua_cls, 1))]
                         ELSE NULL
                    END,
                    CASE WHEN v_tt_cd = 'CO_KET_QUA'
                         THEN v_ket_luan_cls[1 + ((v_ck_seq + v_j) % array_length(v_ket_luan_cls, 1))]
                         ELSE NULL
                    END,
                    v_tt_cd,
                    CASE WHEN v_tt_cd = 'DA_HUY' THEN 'Bác sĩ điều chỉnh chỉ định phù hợp chẩn đoán' ELSE NULL END
                )
                ON CONFLICT (ca_kham_id, dich_vu_cls_id) DO NOTHING;
            END LOOP;
        END IF;

        -- 4b. Đơn thuốc, chi tiết đơn thuốc & chi tiết xuất lô (FEFO)
        IF v_trang_thai_ck IN ('HOAN_THANH', 'DANG_KHAM')
           AND array_length(v_thuoc_san_sang, 1) IS NOT NULL
           AND (v_ck_seq % 5 <> 0) THEN
            v_dt_seq := v_dt_seq + 1;
            v_duoc_si_id := v_duoc_si_ids[1 + (v_dt_seq % array_length(v_duoc_si_ids, 1))];

            IF v_trang_thai_ck = 'HOAN_THANH' THEN
                v_target_dt_tt := CASE WHEN v_dt_seq % 30 = 0 THEN 'DA_HUY' ELSE 'DA_XUAT' END;
            ELSE
                v_target_dt_tt := 'CHO_XUAT';
            END IF;

            -- Luôn tạo ở trạng thái CHO_XUAT trước (tương thích trigger BR03 & BR05)
            INSERT INTO don_thuoc (
                ma_don_thuoc, ca_kham_id, bac_si_id, duoc_si_xuat_id,
                ngay_ke, thoi_gian_xuat, loi_dan, trang_thai, ly_do_huy
            )
            VALUES (
                'DT-SEED-' || LPAD(v_dt_seq::TEXT, 5, '0'),
                v_ca_kham_id,
                v_bs_id,
                NULL,
                v_thoi_gian_kham + INTERVAL '20 minutes',
                NULL,
                'Uống thuốc đúng giờ, đủ liều theo chỉ dẫn của bác sĩ',
                'CHO_XUAT',
                NULL
            )
            RETURNING don_thuoc_id INTO v_don_thuoc_id;

            v_so_thuoc_ke := 1 + (v_dt_seq % LEAST(3, array_length(v_thuoc_san_sang, 1)));
            FOR v_j IN 1..v_so_thuoc_ke LOOP
                v_picked_thuoc_id := v_thuoc_san_sang[1 + ((v_dt_seq * 3 + v_j - 1) % array_length(v_thuoc_san_sang, 1))];
                v_sl_ke := 5 + ((v_dt_seq + v_j) % 10); -- 5..14 đơn vị mỗi dòng

                -- Kiểm tra tồn khả dụng động trước khi kê (đảm bảo không bao giờ vi phạm BR03)
                SELECT COALESCE((
                           SELECT SUM(l.so_luong_ton)
                             FROM lo_thuoc l
                            WHERE l.thuoc_id = v_picked_thuoc_id
                              AND l.han_su_dung > CURRENT_DATE
                       ), 0)
                       - COALESCE((
                           SELECT SUM(ct.so_luong)
                             FROM chi_tiet_don_thuoc ct
                             JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
                            WHERE ct.thuoc_id = v_picked_thuoc_id
                              AND d.trang_thai = 'CHO_XUAT'
                       ), 0)
                  INTO v_ton_kha_dung;

                IF v_ton_kha_dung < v_sl_ke THEN
                    CONTINUE;
                END IF;

                SELECT gia_ban INTO v_thuoc_gia FROM thuoc WHERE thuoc_id = v_picked_thuoc_id;

                INSERT INTO chi_tiet_don_thuoc (
                    don_thuoc_id, thuoc_id, so_luong, don_gia,
                    lieu_dung, so_ngay_dung, cach_dung
                )
                VALUES (
                    v_don_thuoc_id,
                    v_picked_thuoc_id,
                    v_sl_ke,
                    v_thuoc_gia,
                    v_lieu_dung[1 + ((v_dt_seq + v_j) % array_length(v_lieu_dung, 1))],
                    5 + ((v_dt_seq + v_j) % 6),
                    v_cach_dung[1 + ((v_dt_seq + v_j) % array_length(v_cach_dung, 1))]
                )
                ON CONFLICT (don_thuoc_id, thuoc_id) DO NOTHING
                RETURNING chi_tiet_dt_id INTO v_chi_tiet_dt_id;

                -- Nếu đơn đã xuất: phân bổ FEFO (hạn dùng gần nhất trước) và trừ tồn lô
                IF v_chi_tiet_dt_id IS NOT NULL AND v_target_dt_tt = 'DA_XUAT' THEN
                    v_con_can_xuat := v_sl_ke;
                    FOR v_lo_rec IN
                        SELECT lo_thuoc_id, so_luong_ton
                          FROM lo_thuoc
                         WHERE thuoc_id = v_picked_thuoc_id
                           AND han_su_dung > CURRENT_DATE
                           AND so_luong_ton > 0
                         ORDER BY han_su_dung ASC, lo_thuoc_id ASC
                    LOOP
                        EXIT WHEN v_con_can_xuat <= 0;
                        v_xuat_lo := LEAST(v_con_can_xuat, v_lo_rec.so_luong_ton);

                        UPDATE lo_thuoc
                           SET so_luong_ton = so_luong_ton - v_xuat_lo
                         WHERE lo_thuoc_id = v_lo_rec.lo_thuoc_id;

                        INSERT INTO chi_tiet_xuat_lo (chi_tiet_dt_id, lo_thuoc_id, so_luong_xuat)
                        VALUES (v_chi_tiet_dt_id, v_lo_rec.lo_thuoc_id, v_xuat_lo);

                        v_con_can_xuat := v_con_can_xuat - v_xuat_lo;
                    END LOOP;
                END IF;
            END LOOP;

            -- Chuyển trạng thái đích sau khi hoàn tất chi tiết & xuất lô
            IF v_target_dt_tt = 'DA_XUAT' THEN
                UPDATE don_thuoc
                   SET trang_thai = 'DA_XUAT',
                       duoc_si_xuat_id = v_duoc_si_id,
                       thoi_gian_xuat = v_thoi_gian_kham + INTERVAL '40 minutes'
                 WHERE don_thuoc_id = v_don_thuoc_id;
            ELSIF v_target_dt_tt = 'DA_HUY' THEN
                UPDATE don_thuoc
                   SET trang_thai = 'DA_HUY',
                       ly_do_huy = 'Bệnh nhân tự mua thuốc ngoài hoặc đổi phác đồ'
                 WHERE don_thuoc_id = v_don_thuoc_id;
            END IF;
        END IF;

        -- 4c. Hóa đơn viện phí (tính chính xác theo BR07 cho các ca HOAN_THANH)
        IF v_trang_thai_ck = 'HOAN_THANH' THEN
            v_hd_seq := v_hd_seq + 1;
            v_thu_ngan_id := v_thu_ngan_ids[1 + (v_hd_seq % array_length(v_thu_ngan_ids, 1))];

            SELECT COALESCE(SUM(so_luong * don_gia), 0)
              INTO v_tien_cls
              FROM chi_tiet_chi_dinh
             WHERE ca_kham_id = v_ca_kham_id
               AND trang_thai <> 'DA_HUY';

            SELECT COALESCE(SUM(ct.so_luong * ct.don_gia), 0)
              INTO v_tien_thuoc
              FROM chi_tiet_don_thuoc ct
              JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
             WHERE d.ca_kham_id = v_ca_kham_id
               AND d.trang_thai <> 'DA_HUY';

            -- Tìm thẻ BHYT còn hiệu lực tại ngày khám (nếu có)
            SELECT muc_huong
              INTO v_muc_huong
              FROM the_bhyt
             WHERE benh_nhan_id = v_bn_id
               AND is_active = TRUE
               AND v_ngay_kham BETWEEN tu_ngay AND den_ngay
             ORDER BY muc_huong DESC
             LIMIT 1;

            IF v_muc_huong IS NOT NULL AND v_muc_huong > 0 THEN
                SELECT v_tien_kham
                       + COALESCE((
                           SELECT SUM(cd.so_luong * cd.don_gia)
                             FROM chi_tiet_chi_dinh cd
                             JOIN dich_vu_cls dv ON dv.dich_vu_cls_id = cd.dich_vu_cls_id
                            WHERE cd.ca_kham_id = v_ca_kham_id
                              AND cd.trang_thai <> 'DA_HUY'
                              AND dv.thuoc_bhyt = TRUE
                       ), 0)
                       + COALESCE((
                           SELECT SUM(ct.so_luong * ct.don_gia)
                             FROM chi_tiet_don_thuoc ct
                             JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
                             JOIN thuoc t ON t.thuoc_id = ct.thuoc_id
                            WHERE d.ca_kham_id = v_ca_kham_id
                              AND d.trang_thai <> 'DA_HUY'
                              AND t.thuoc_bhyt = TRUE
                       ), 0)
                  INTO v_tien_bhyt_base;

                v_bhyt_chi_tra := LEAST(
                    v_tien_kham + v_tien_cls + v_tien_thuoc,
                    ROUND(v_tien_bhyt_base * v_muc_huong / 100.0, 2)
                );
            ELSE
                v_bhyt_chi_tra := 0;
            END IF;

            v_tong_tien := v_tien_kham + v_tien_cls + v_tien_thuoc - v_bhyt_chi_tra;

            IF v_hd_seq % 40 = 0 THEN
                v_tt_hd := 'DA_HUY';
                v_ngay_tt := NULL;
                v_hd_ly_do_huy := 'Lập lại hóa đơn do cập nhật thông tin thẻ BHYT';
            ELSIF v_hd_seq % 18 = 0 THEN
                v_tt_hd := 'CHO_THANH_TOAN';
                v_ngay_tt := NULL;
                v_hd_ly_do_huy := NULL;
            ELSE
                v_tt_hd := 'DA_THANH_TOAN';
                v_ngay_tt := v_thoi_gian_kham + INTERVAL '55 minutes';
                v_hd_ly_do_huy := NULL;
            END IF;

            INSERT INTO hoa_don (
                ma_hoa_don, ca_kham_id, thu_ngan_id,
                tien_kham, tien_cls, tien_thuoc, bhyt_chi_tra, tong_tien,
                trang_thai, ngay_lap, ngay_thanh_toan, ly_do_huy
            )
            VALUES (
                'HD-SEED-' || LPAD(v_hd_seq::TEXT, 5, '0'),
                v_ca_kham_id,
                v_thu_ngan_id,
                v_tien_kham,
                v_tien_cls,
                v_tien_thuoc,
                v_bhyt_chi_tra,
                v_tong_tien,
                v_tt_hd,
                v_thoi_gian_kham + INTERVAL '45 minutes',
                v_ngay_tt,
                v_hd_ly_do_huy
            );
        END IF;
    END LOOP;

    RAISE NOTICE 'Đã sinh dữ liệu mẫu giao dịch: % ca khám, % đơn thuốc, % hóa đơn.', v_ck_seq, v_dt_seq, v_hd_seq;
END $$;

COMMIT;
