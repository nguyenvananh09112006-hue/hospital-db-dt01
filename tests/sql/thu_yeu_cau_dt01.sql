-- thu_yeu_cau_dt01.sql
-- TV3 - Tuần 2 - DT01: chứng minh BR03 (chặn kê vượt tồn) và BR06 (lịch sử sửa đơn)
--
-- Chạy trên CSDL dev đã có V1 -> V4 (có hoặc chưa có V2 đều chạy được):
--     psql -v ON_ERROR_STOP=1 -d <ten_csdl> -f tests/sql/thu_yeu_cau_dt01.sql
-- Phần A chạy trong MỘT giao dịch và ROLLBACK ở cuối, nên chạy bao nhiêu lần cũng được.
-- Chạy đến hết sẽ in dòng: TẤT CẢ ĐẠT: [1] [2] [3] [4] [5a] [5b] [6] [7a] [7b] [7c] [8]
-- Phần B (kê đồng thời) chạy tay bằng nhiều cửa sổ, hướng dẫn ở cuối file.
--
-- Lưu ý: mỗi đơn thuốc dùng MỘT ca khám riêng (CK01-CK04), vì V3 chỉ cho mỗi ca khám
-- một đơn chưa hủy (chỉ mục uq_don_thuoc_ca_kham_hieu_luc của V2 cũng chặn như vậy).

BEGIN;

CREATE TEMP TABLE t_ctx (k TEXT PRIMARY KEY, v BIGINT) ON COMMIT DROP;

-- ---------------------------------------------------------------------------
-- Hàm phụ (chỉ tồn tại trong phiên này, tự mất khi đóng kết nối)
-- ---------------------------------------------------------------------------
CREATE FUNCTION pg_temp.dong_thuoc(p_thuoc BIGINT, p_sl INT) RETURNS JSONB
LANGUAGE sql AS $$
    SELECT jsonb_build_object('thuoc_id', p_thuoc, 'so_luong', p_sl,
                              'lieu_dung', '1 viên x 2 lần/ngày',
                              'so_ngay_dung', 3, 'cach_dung', 'Uống sau ăn');
$$;

CREATE FUNCTION pg_temp.thuoc_id(p TEXT) RETURNS BIGINT
LANGUAGE sql AS $$ SELECT thuoc_id FROM thuoc WHERE ma_thuoc = p $$;

CREATE FUNCTION pg_temp.ca_id(p TEXT) RETURNS BIGINT
LANGUAGE sql AS $$ SELECT ca_kham_id FROM ca_kham WHERE ma_ca_kham = p $$;

CREATE FUNCTION pg_temp.bs_id(p TEXT) RETURNS BIGINT
LANGUAGE sql AS $$ SELECT nhan_vien_id FROM nhan_vien WHERE ma_nhan_vien = p $$;

-- Gọi sp_ke_don và MONG ĐỢI bị chặn với thông báo khớp mẫu p_mau (LIKE).
-- Trả về thông báo lỗi nếu đúng; báo FAIL nếu kê thành công hoặc lỗi khác mẫu.
CREATE FUNCTION pg_temp.mong_loi_ke(p_ca BIGINT, p_bs BIGINT, p_ds JSONB, p_mau TEXT)
RETURNS TEXT
LANGUAGE plpgsql AS $$
DECLARE
    v_don BIGINT;
BEGIN
    BEGIN
        CALL sp_ke_don(p_ca, p_bs, p_ds, NULL, v_don);
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE p_mau THEN
            RETURN SQLERRM;
        END IF;
        RAISE EXCEPTION 'FAIL: lỗi không đúng mẫu "%": %', p_mau, SQLERRM;
    END;
    RAISE EXCEPTION 'FAIL: mong đợi bị chặn (mẫu "%") nhưng kê thành công', p_mau;
END $$;

-- ===========================================================================
-- SEED (mã đều có tiền tố TEST- để không đụng dữ liệu thật)
-- ===========================================================================
INSERT INTO khoa_phong (ma_khoa, ten_khoa, loai_khoa)
VALUES ('TEST-KP', 'Khoa thử DT01', 'KHOA_LAM_SANG');

INSERT INTO vai_tro (ma_vai_tro, ten_vai_tro, db_role_name)
VALUES ('TEST_BS', 'Bác sĩ thử', 'role_test_bs_dt01');

-- Hai bác sĩ: NV01 phụ trách các ca khám; NV02 dùng để thử "sai bác sĩ" (ca [7b])
INSERT INTO nhan_vien (ma_nhan_vien, ho_ten, chuc_danh, khoa_phong_id)
SELECT v.ma, v.ten, 'Bác sĩ', kp.khoa_phong_id
FROM (VALUES ('TEST-NV01', 'Bác sĩ Thử'),
             ('TEST-NV02', 'Bác sĩ Thử Hai')) AS v(ma, ten),
     khoa_phong kp
WHERE kp.ma_khoa = 'TEST-KP';

INSERT INTO tai_khoan (nhan_vien_id, vai_tro_id, ten_dang_nhap, mat_khau_hash)
SELECT nv.nhan_vien_id, vt.vai_tro_id, 'test_bs_dt01', 'x'
FROM nhan_vien nv, vai_tro vt
WHERE nv.ma_nhan_vien = 'TEST-NV01' AND vt.ma_vai_tro = 'TEST_BS';

INSERT INTO benh_nhan (ma_benh_nhan, ho_ten, ngay_sinh, gioi_tinh)
VALUES ('TEST-BN01', 'Bệnh nhân Thử', DATE '1990-01-01', 'NAM');

-- CK01..CK03 đang khám (DANG_KHAM); CK04 còn CHO_KHAM để thử bị chặn (ca [7a])
INSERT INTO ca_kham (ma_ca_kham, benh_nhan_id, bac_si_id, khoa_phong_id, trang_thai)
SELECT v.ma_ck, bn.benh_nhan_id, nv.nhan_vien_id, kp.khoa_phong_id, v.tt
FROM (VALUES ('TEST-CK01', 'DANG_KHAM'),
             ('TEST-CK02', 'DANG_KHAM'),
             ('TEST-CK03', 'DANG_KHAM'),
             ('TEST-CK04', 'CHO_KHAM')) AS v(ma_ck, tt),
     benh_nhan bn, nhan_vien nv, khoa_phong kp
WHERE bn.ma_benh_nhan = 'TEST-BN01'
  AND nv.ma_nhan_vien = 'TEST-NV01'
  AND kp.ma_khoa = 'TEST-KP';

INSERT INTO thuoc (ma_thuoc, ten_thuoc, don_vi_tinh, gia_ban) VALUES
    ('TEST-A', 'Thuốc thử A', 'viên', 1000),
    ('TEST-B', 'Thuốc thử B', 'viên', 2000);

-- A: lô còn hạn tồn 10 + lô HẾT HẠN tồn 100 (không được tính); B: tồn 20
INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
SELECT thuoc_id, 'LO-CON-HAN', CURRENT_DATE - 30, CURRENT_DATE + 365, 10
  FROM thuoc WHERE ma_thuoc = 'TEST-A'
UNION ALL
SELECT thuoc_id, 'LO-HET-HAN', DATE '2020-01-01', DATE '2021-01-01', 100
  FROM thuoc WHERE ma_thuoc = 'TEST-A'
UNION ALL
SELECT thuoc_id, 'LO-B', CURRENT_DATE - 30, CURRENT_DATE + 365, 20
  FROM thuoc WHERE ma_thuoc = 'TEST-B';

-- Một chỉ định cận lâm sàng cho CK01 (dùng ở ca [8])
INSERT INTO dich_vu_cls (ma_dich_vu, ten_dich_vu, loai_dich_vu, don_gia)
VALUES ('TEST-DV01', 'Xét nghiệm thử', 'XET_NGHIEM', 50000);

INSERT INTO chi_tiet_chi_dinh (ca_kham_id, dich_vu_cls_id, so_luong, don_gia)
SELECT pg_temp.ca_id('TEST-CK01'), dv.dich_vu_cls_id, 1, 50000
FROM dich_vu_cls dv WHERE dv.ma_dich_vu = 'TEST-DV01';

-- Báo người đăng nhập (tai_khoan_id) cho CẢ giao dịch, để audit ghi đúng người sửa
DO $$
BEGIN
    PERFORM set_config('app.current_user_id',
                       (SELECT tai_khoan_id::TEXT FROM tai_khoan WHERE ten_dang_nhap = 'test_bs_dt01'),
                       true);
END $$;

-- ===========================================================================
-- PHẦN A
-- ===========================================================================

-- [4] Lô hết hạn không được tính; [1] Kê <= tồn khả dụng -> lưu được
DO $$
DECLARE
    v_a   BIGINT := pg_temp.thuoc_id('TEST-A');
    v_b   BIGINT := pg_temp.thuoc_id('TEST-B');
    v_don BIGINT;
BEGIN
    IF fn_ton_kha_dung(v_a) <> 10 THEN
        RAISE EXCEPTION 'FAIL [4]: tồn khả dụng A = %, mong đợi 10 (lô hết hạn 100 không được tính)',
            fn_ton_kha_dung(v_a);
    END IF;
    RAISE NOTICE 'PASS [4] lô hết hạn không được tính: tồn khả dụng A = 10';

    CALL sp_ke_don(pg_temp.ca_id('TEST-CK01'), pg_temp.bs_id('TEST-NV01'),
                   jsonb_build_array(pg_temp.dong_thuoc(v_a, 2), pg_temp.dong_thuoc(v_b, 5)),
                   'Lời dặn ban đầu', v_don);

    IF v_don IS NULL OR fn_ton_kha_dung(v_a) <> 8 OR fn_ton_kha_dung(v_b) <> 15 THEN
        RAISE EXCEPTION 'FAIL [1]: sau khi kê A=2, B=5 tồn khả dụng phải là A=8, B=15';
    END IF;
    INSERT INTO t_ctx VALUES ('don1', v_don);
    RAISE NOTICE 'PASS [1] kê trong giới hạn tồn: đơn % đã lưu, tồn khả dụng A=8, B=15', v_don;
END $$;

-- [2] Kê > tồn khả dụng -> bị chặn, thông báo ghi tên thuốc, không còn đơn dở dang
DO $$
DECLARE
    v_a   BIGINT := pg_temp.thuoc_id('TEST-A');
    v_msg TEXT;
    v_n   INT;
BEGIN
    v_msg := pg_temp.mong_loi_ke(
                 pg_temp.ca_id('TEST-CK02'), pg_temp.bs_id('TEST-NV01'),
                 jsonb_build_array(pg_temp.dong_thuoc(v_a, 9)),
                 'BR03:%Thuốc thử A%chỉ còn 8 đơn vị%không đủ kê 9');
    RAISE NOTICE 'PASS [2] kê vượt tồn bị chặn: %', v_msg;

    SELECT COUNT(*) INTO v_n FROM don_thuoc WHERE ca_kham_id = pg_temp.ca_id('TEST-CK02');
    IF v_n <> 0 THEN
        RAISE EXCEPTION 'FAIL [2]: đơn lỗi không được hoàn tác (CK02 còn % đơn)', v_n;
    END IF;
    RAISE NOTICE 'PASS [2] đơn lỗi đã được hoàn tác toàn bộ (CK02 không có đơn nào)';
END $$;

-- [3] Sửa tăng số lượng vượt tồn -> bị chặn
DO $$
DECLARE
    v_a   BIGINT := pg_temp.thuoc_id('TEST-A');
    v_don BIGINT;
BEGIN
    SELECT v INTO v_don FROM t_ctx WHERE k = 'don1';
    BEGIN
        UPDATE chi_tiet_don_thuoc SET so_luong = 11
        WHERE don_thuoc_id = v_don AND thuoc_id = v_a;      -- 11 > 8 + 2 = 10
        RAISE EXCEPTION 'FAIL [3]: sửa 2 -> 11 vượt tồn mà không bị chặn';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE 'BR03:%' THEN
            RAISE NOTICE 'PASS [3] sửa tăng vượt tồn bị chặn: %', SQLERRM;
        ELSE
            RAISE;
        END IF;
    END;
END $$;

-- [6] Lịch sử sửa đơn: sửa so_luong 2 -> 3, xóa 1 dòng chi tiết, đổi loi_dan
--     Kiểm tra đủ 3 thay đổi, đúng GIÁ TRỊ cũ/mới và đúng người sửa
DO $$
DECLARE
    v_a   BIGINT := pg_temp.thuoc_id('TEST-A');
    v_b   BIGINT := pg_temp.thuoc_id('TEST-B');
    v_don BIGINT;
    v_n   INT;
BEGIN
    SELECT v INTO v_don FROM t_ctx WHERE k = 'don1';

    UPDATE chi_tiet_don_thuoc SET so_luong = 3
        WHERE don_thuoc_id = v_don AND thuoc_id = v_a;
    DELETE FROM chi_tiet_don_thuoc
        WHERE don_thuoc_id = v_don AND thuoc_id = v_b;
    UPDATE don_thuoc SET loi_dan = 'Lời dặn đã sửa' WHERE don_thuoc_id = v_don;

    SELECT COUNT(*) INTO v_n FROM fn_lich_su_don(v_don);
    IF v_n <> 3 THEN
        RAISE EXCEPTION 'FAIL [6]: lịch sử đơn có % thay đổi, mong đợi 3', v_n;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM fn_lich_su_don(v_don) h
                   WHERE h.ten_bang = 'chi_tiet_don_thuoc' AND h.hanh_dong = 'UPDATE'
                     AND h.truong = 'so_luong' AND h.gia_tri_cu = '2' AND h.gia_tri_moi = '3') THEN
        RAISE EXCEPTION 'FAIL [6]: thiếu dòng so_luong 2 -> 3';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM fn_lich_su_don(v_don) h
                   WHERE h.ten_bang = 'chi_tiet_don_thuoc' AND h.hanh_dong = 'DELETE') THEN
        RAISE EXCEPTION 'FAIL [6]: thiếu dòng xóa chi tiết thuốc B';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM fn_lich_su_don(v_don) h
                   WHERE h.ten_bang = 'don_thuoc' AND h.hanh_dong = 'UPDATE'
                     AND h.truong = 'loi_dan'
                     AND h.gia_tri_cu = 'Lời dặn ban đầu' AND h.gia_tri_moi = 'Lời dặn đã sửa') THEN
        RAISE EXCEPTION 'FAIL [6]: thiếu dòng loi_dan cũ -> mới';
    END IF;

    SELECT COUNT(*) INTO v_n FROM fn_lich_su_don(v_don) h WHERE h.nguoi_sua LIKE '%test_bs_dt01%';
    IF v_n <> 3 THEN
        RAISE EXCEPTION 'FAIL [6]: chỉ % / 3 dòng ghi đúng người sửa', v_n;
    END IF;
    RAISE NOTICE 'PASS [6] lịch sử đơn % đủ 3 thay đổi, đúng giá trị cũ/mới, đúng người sửa', v_don;
END $$;

-- Xem lịch sử (đối chiếu bằng mắt, chụp ảnh cho báo cáo)
SELECT * FROM fn_lich_su_don((SELECT v FROM t_ctx WHERE k = 'don1'));

-- [5a] Biên: kê đúng bằng tồn còn lại thì được; [5b] kê thêm 1 thì bị chặn
DO $$
DECLARE
    v_a   BIGINT := pg_temp.thuoc_id('TEST-A');
    v_don BIGINT;
    v_msg TEXT;
BEGIN
    -- Sau bước [6] đơn 1 giữ A=3, nên khả dụng còn 7
    CALL sp_ke_don(pg_temp.ca_id('TEST-CK02'), pg_temp.bs_id('TEST-NV01'),
                   jsonb_build_array(pg_temp.dong_thuoc(v_a, 7)), NULL, v_don);
    IF fn_ton_kha_dung(v_a) <> 0 THEN
        RAISE EXCEPTION 'FAIL [5a]: sau khi kê hết, tồn khả dụng phải là 0, hiện %', fn_ton_kha_dung(v_a);
    END IF;
    RAISE NOTICE 'PASS [5a] kê đúng bằng tồn còn lại (7) được chấp nhận';

    v_msg := pg_temp.mong_loi_ke(
                 pg_temp.ca_id('TEST-CK03'), pg_temp.bs_id('TEST-NV01'),
                 jsonb_build_array(pg_temp.dong_thuoc(v_a, 1)),
                 'BR03:%chỉ còn 0 đơn vị%không đủ kê 1');
    RAISE NOTICE 'PASS [5b] hết tồn khả dụng thì bị chặn: %', v_msg;
END $$;

-- [7a] Ca khám chưa DANG_KHAM (CK04 đang CHO_KHAM) -> không kê được (BR02)
-- [7b] Bác sĩ không phụ trách ca khám (NV02 kê cho ca của NV01)  -> bị chặn (BR12)
-- [7c] Ca khám đã có đơn chưa hủy (CK01 đã có đơn 1)             -> báo lỗi dễ hiểu
DO $$
DECLARE
    v_a   BIGINT := pg_temp.thuoc_id('TEST-A');
    v_msg TEXT;
BEGIN
    v_msg := pg_temp.mong_loi_ke(
                 pg_temp.ca_id('TEST-CK04'), pg_temp.bs_id('TEST-NV01'),
                 jsonb_build_array(pg_temp.dong_thuoc(v_a, 1)), '%BR02%');
    RAISE NOTICE 'PASS [7a] ca khám CHO_KHAM bị chặn: %', v_msg;

    v_msg := pg_temp.mong_loi_ke(
                 pg_temp.ca_id('TEST-CK03'), pg_temp.bs_id('TEST-NV02'),
                 jsonb_build_array(pg_temp.dong_thuoc(v_a, 1)), '%BR12%');
    RAISE NOTICE 'PASS [7b] sai bác sĩ bị chặn: %', v_msg;

    v_msg := pg_temp.mong_loi_ke(
                 pg_temp.ca_id('TEST-CK01'), pg_temp.bs_id('TEST-NV01'),
                 jsonb_build_array(pg_temp.dong_thuoc(v_a, 1)), '%đã có đơn thuốc chưa hủy%');
    RAISE NOTICE 'PASS [7c] ca khám đã có đơn bị chặn: %', v_msg;
END $$;

-- [8] Hủy chỉ định cận lâm sàng phải ghi audit (trigger trên chi_tiet_chi_dinh)
DO $$
DECLARE
    v_cd BIGINT;
    v_n  INT;
BEGIN
    SELECT cd.chi_tiet_cd_id INTO v_cd
    FROM chi_tiet_chi_dinh cd
    WHERE cd.ca_kham_id = pg_temp.ca_id('TEST-CK01');

    UPDATE chi_tiet_chi_dinh
       SET trang_thai = 'DA_HUY', ly_do_huy = 'Hủy thử DT01'
     WHERE chi_tiet_cd_id = v_cd;

    SELECT COUNT(*) INTO v_n
    FROM audit_log a
    WHERE a.ten_bang = 'chi_tiet_chi_dinh'
      AND a.ban_ghi_id = v_cd::TEXT
      AND a.hanh_dong = 'UPDATE'
      AND a.data_changes -> 'changed' -> 'trang_thai' ->> 'old' = 'CHO_THUC_HIEN'
      AND a.data_changes -> 'changed' -> 'trang_thai' ->> 'new' = 'DA_HUY'
      AND a.nguoi_thuc_hien IS NOT NULL;
    IF v_n <> 1 THEN
        RAISE EXCEPTION 'FAIL [8]: hủy chỉ định không ghi đúng 1 dòng audit (có % dòng)', v_n;
    END IF;
    RAISE NOTICE 'PASS [8] hủy chỉ định CLS đã ghi audit (CHO_THUC_HIEN -> DA_HUY, có người sửa)';
END $$;

DO $$
BEGIN
    RAISE NOTICE 'TẤT CẢ ĐẠT: [1] [2] [3] [4] [5a] [5b] [6] [7a] [7b] [7c] [8]';
END $$;

-- Không để lại dữ liệu thử
ROLLBACK;

-- ===========================================================================
-- PHẦN B: kê đồng thời (chạy tay, nhiều cửa sổ) - chứng minh khóa FOR UPDATE hoạt động
--
-- Dùng 3 tab SQL, mỗi tab một KẾT NỐI RIÊNG, cả 3 chuyển sang chế độ Manual commit
-- (DBeaver) hoặc dùng BEGIN/COMMIT (psql). Chạy từng khối: bỏ dấu "-- " ở đầu dòng rồi chạy.
-- Mỗi bên kê cho một ca khám và một bác sĩ riêng (vì mỗi ca khám chỉ có 1 đơn chưa hủy),
-- nhưng CÙNG MỘT thuốc TESTB-C chỉ còn tồn 5.
--
-- ---- B0. SEED RIÊNG CHO PHẦN B (chạy 1 lần ở tab bất kỳ, rồi COMMIT) ----
-- INSERT INTO khoa_phong (ma_khoa, ten_khoa, loai_khoa)
-- VALUES ('TESTB-KP', 'Khoa thử phần B', 'KHOA_LAM_SANG');
--
-- INSERT INTO nhan_vien (ma_nhan_vien, ho_ten, chuc_danh, khoa_phong_id)
-- SELECT v.ma, v.ten, 'Bác sĩ', kp.khoa_phong_id
-- FROM (VALUES ('TESTB-NV01', 'Bác sĩ thử B1'), ('TESTB-NV02', 'Bác sĩ thử B2')) AS v(ma, ten),
--      khoa_phong kp
-- WHERE kp.ma_khoa = 'TESTB-KP';
--
-- INSERT INTO benh_nhan (ma_benh_nhan, ho_ten, ngay_sinh, gioi_tinh)
-- VALUES ('TESTB-BN01', 'Bệnh nhân thử B', DATE '1990-01-01', 'NAM');
--
-- INSERT INTO ca_kham (ma_ca_kham, benh_nhan_id, bac_si_id, khoa_phong_id, trang_thai)
-- SELECT v.ma_ck, bn.benh_nhan_id, nv.nhan_vien_id, kp.khoa_phong_id, 'DANG_KHAM'
-- FROM (VALUES ('TESTB-CK01', 'TESTB-NV01'), ('TESTB-CK02', 'TESTB-NV02')) AS v(ma_ck, ma_nv)
-- JOIN nhan_vien nv ON nv.ma_nhan_vien = v.ma_nv
-- CROSS JOIN benh_nhan bn
-- CROSS JOIN khoa_phong kp
-- WHERE bn.ma_benh_nhan = 'TESTB-BN01' AND kp.ma_khoa = 'TESTB-KP';
--
-- INSERT INTO thuoc (ma_thuoc, ten_thuoc, don_vi_tinh, gia_ban)
-- VALUES ('TESTB-C', 'Thuốc thử B-C', 'viên', 3000);
--
-- INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
-- SELECT thuoc_id, 'LO-TESTB-C', CURRENT_DATE - 30, CURRENT_DATE + 365, 5
-- FROM thuoc WHERE ma_thuoc = 'TESTB-C';
--
-- COMMIT;
-- Kiểm tra: SELECT fn_ton_kha_dung(thuoc_id) FROM thuoc WHERE ma_thuoc = 'TESTB-C';   -- phải ra 5
--
-- ---- B1. CỬA SỔ 1 (Manual commit): kê toàn bộ tồn 5, CHƯA COMMIT ----
-- DO $$
-- DECLARE v_ck BIGINT; v_bs BIGINT; v_tc BIGINT; v_don BIGINT;
-- BEGIN
--     SELECT ca_kham_id, bac_si_id INTO v_ck, v_bs FROM ca_kham WHERE ma_ca_kham = 'TESTB-CK01';
--     SELECT thuoc_id INTO v_tc FROM thuoc WHERE ma_thuoc = 'TESTB-C';
--     CALL sp_ke_don(v_ck, v_bs,
--          jsonb_build_array(jsonb_build_object('thuoc_id', v_tc, 'so_luong', 5,
--               'lieu_dung', '1 viên x 2 lần/ngày', 'so_ngay_dung', 5, 'cach_dung', 'Uống sau ăn')),
--          'CC-1', v_don);
--     RAISE NOTICE 'Cửa sổ 1: đã kê đơn %', v_don;
-- END $$;
-- (để nguyên, chưa bấm Commit)
--
-- ---- B2. CỬA SỔ 2 (Manual commit): cùng thuốc, ca khám và bác sĩ khác ----
-- DO $$
-- DECLARE v_ck BIGINT; v_bs BIGINT; v_tc BIGINT; v_don BIGINT;
-- BEGIN
--     SELECT ca_kham_id, bac_si_id INTO v_ck, v_bs FROM ca_kham WHERE ma_ca_kham = 'TESTB-CK02';
--     SELECT thuoc_id INTO v_tc FROM thuoc WHERE ma_thuoc = 'TESTB-C';
--     CALL sp_ke_don(v_ck, v_bs,
--          jsonb_build_array(jsonb_build_object('thuoc_id', v_tc, 'so_luong', 5,
--               'lieu_dung', '1 viên x 2 lần/ngày', 'so_ngay_dung', 5, 'cach_dung', 'Uống sau ăn')),
--          'CC-2', v_don);
--     RAISE NOTICE 'Cửa sổ 2: đã kê đơn %', v_don;
-- END $$;
-- Kỳ vọng: lệnh bị TREO (không trả về), vì đang chờ khóa dòng thuốc TESTB-C của cửa sổ 1.
--
-- ---- B3. CỬA SỔ 3 (tab khác): chụp trạng thái chờ khóa trong lúc cửa sổ 2 đang treo ----
-- SELECT pid, state, wait_event_type, wait_event, left(query, 70) AS query
-- FROM pg_stat_activity
-- WHERE datname = current_database() AND pid <> pg_backend_pid()
--   AND state IN ('active', 'idle in transaction')
-- ORDER BY state;
-- Kỳ vọng: cửa sổ 2 có state = active, wait_event_type = Lock; cửa sổ 1 là idle in transaction.
--
-- ---- B4. Cửa sổ 1: bấm COMMIT. Cửa sổ 2 ngay sau đó phải báo lỗi: ----
--      BR03: Thuốc Thuốc thử B-C chỉ còn 0 đơn vị khả dụng, không đủ kê 5
--      rồi bấm ROLLBACK ở cửa sổ 2. Chụp ảnh kết quả đưa vào PR.
--
-- ---- B5. TÁI HIỆN LỖI KHI KHÔNG KHÓA (để đặc tả BR03 "tái hiện rồi khắc phục") ----
-- Bước 1: xóa đơn của lần chạy trước để chạy lại (xem khối "xóa đơn" ở B6).
-- Bước 2: thay trigger bằng bản KHÔNG khóa:
--   CREATE OR REPLACE FUNCTION fn_thu_khong_khoa() RETURNS trigger LANGUAGE plpgsql AS $$
--   BEGIN
--       IF NEW.so_luong > fn_ton_kha_dung(NEW.thuoc_id) THEN
--           RAISE EXCEPTION 'BR03: (bản thử không khóa) không đủ tồn';
--       END IF;
--       RETURN NEW;
--   END $$;
--   DROP TRIGGER trg_chan_ke_vuot_ton ON chi_tiet_don_thuoc;
--   CREATE TRIGGER trg_chan_ke_vuot_ton BEFORE INSERT OR UPDATE OF so_luong, thuoc_id
--       ON chi_tiet_don_thuoc FOR EACH ROW EXECUTE FUNCTION fn_thu_khong_khoa();
-- Bước 3: chạy lại B1, B2 (cửa sổ 2 KHÔNG bị treo), rồi COMMIT cả hai cửa sổ.
--         Cả hai đơn đều lưu được và: SELECT fn_ton_kha_dung(thuoc_id) FROM thuoc
--         WHERE ma_thuoc = 'TESTB-C';  cho ra -5. Đây là lỗi đồng thời. Chụp ảnh.
-- Bước 4: KHÔI PHỤC trigger đúng (bắt buộc):
--   DROP TRIGGER trg_chan_ke_vuot_ton ON chi_tiet_don_thuoc;
--   CREATE TRIGGER trg_chan_ke_vuot_ton BEFORE INSERT OR UPDATE OF so_luong, thuoc_id
--       ON chi_tiet_don_thuoc FOR EACH ROW EXECUTE FUNCTION fn_chan_ke_vuot_ton();
--   DROP FUNCTION fn_thu_khong_khoa();
--
-- ---- B6. DỌN DỮ LIỆU PHẦN B ----
-- Khối "xóa đơn" (dùng giữa các lần chạy lại):
--   DO $$
--   DECLARE v_dons BIGINT[]; v_cts BIGINT[];
--   BEGIN
--       SELECT array_agg(d.don_thuoc_id) INTO v_dons
--       FROM don_thuoc d JOIN ca_kham ck ON ck.ca_kham_id = d.ca_kham_id
--       WHERE ck.ma_ca_kham LIKE 'TESTB-%';
--       SELECT array_agg(ct.chi_tiet_dt_id) INTO v_cts
--       FROM chi_tiet_don_thuoc ct WHERE ct.don_thuoc_id = ANY(v_dons);
--       DELETE FROM chi_tiet_don_thuoc WHERE don_thuoc_id = ANY(v_dons);
--       DELETE FROM don_thuoc WHERE don_thuoc_id = ANY(v_dons);
--       -- xóa luôn dòng audit do chính việc dọn này sinh ra
--       DELETE FROM audit_log
--       WHERE (ten_bang = 'don_thuoc' AND ban_ghi_id IN (SELECT unnest(v_dons)::TEXT))
--          OR (ten_bang = 'chi_tiet_don_thuoc' AND ban_ghi_id IN (SELECT unnest(v_cts)::TEXT));
--   END $$;
-- Khối "xóa seed" (chạy SAU khối xóa đơn, khi đã xong hẳn phần B):
--   DELETE FROM lo_thuoc  WHERE so_lo = 'LO-TESTB-C';
--   DELETE FROM thuoc     WHERE ma_thuoc = 'TESTB-C';
--   DELETE FROM ca_kham   WHERE ma_ca_kham LIKE 'TESTB-%';
--   DELETE FROM benh_nhan WHERE ma_benh_nhan = 'TESTB-BN01';
--   DELETE FROM nhan_vien WHERE ma_nhan_vien LIKE 'TESTB-%';
--   DELETE FROM khoa_phong WHERE ma_khoa = 'TESTB-KP';
-- ===========================================================================
