-- =====================================================================
-- Thử BR05 – Đơn thuốc đã xuất không được thêm, sửa, xóa
-- Người viết: TV1 – Nguyễn Vân Anh (issue #26)
--
-- Cách chạy (CSDL đã chạy migration đến V3_1):
--   psql -U postgres -d hospital -f tests/sql/thu_br05.sql
--   hoặc mở file trong DBeaver và bấm Execute SQL Script (Alt + X).
-- Kết quả đọc ở thông báo NOTICE (DBeaver: tab Output).
--
-- Script tự tạo dữ liệu thử (mã bắt đầu bằng T05_) trong một giao dịch
-- và ROLLBACK ở cuối, nên không để lại dữ liệu.
-- Dữ liệu thử được tạo sao cho vẫn chạy được khi đã có các trigger khác:
-- ca khám DANG_KHAM (BR02), có lô thuốc còn hạn và đủ tồn (BR03, BR04),
-- người đăng nhập là chính bác sĩ của ca khám (BR12).
-- =====================================================================
BEGIN;

DO $$
DECLARE
    v_khoa   BIGINT;  v_vai_tro BIGINT;  v_bac_si BIGINT;  v_tai_khoan BIGINT;
    v_bn     BIGINT;  v_ca_1    BIGINT;  v_ca_2   BIGINT;
    v_thuoc_1 BIGINT; v_thuoc_2 BIGINT;
    v_don_xuat BIGINT; v_don_cho BIGINT;
    v_ct_xuat  BIGINT; v_ct_cho  BIGINT;
    v_dat  INT := 0;
    v_tong INT := 0;
BEGIN
    -- ---------- Dữ liệu thử ----------
    INSERT INTO khoa_phong (ma_khoa, ten_khoa, loai_khoa)
    VALUES ('T05_KHOA', 'Khoa thử BR05', 'KHOA_LAM_SANG')
    RETURNING khoa_phong_id INTO v_khoa;

    SELECT vai_tro_id INTO v_vai_tro FROM vai_tro WHERE ma_vai_tro = 'BAC_SI';
    IF v_vai_tro IS NULL THEN
        INSERT INTO vai_tro (ma_vai_tro, ten_vai_tro, db_role_name)
        VALUES ('BAC_SI', 'Bác sĩ', 'role_doctor')
        RETURNING vai_tro_id INTO v_vai_tro;
    END IF;

    INSERT INTO nhan_vien (ma_nhan_vien, ho_ten, chuc_danh, khoa_phong_id)
    VALUES ('T05_BS', 'Bác sĩ thử BR05', 'Bác sĩ', v_khoa)
    RETURNING nhan_vien_id INTO v_bac_si;

    INSERT INTO tai_khoan (nhan_vien_id, vai_tro_id, ten_dang_nhap, mat_khau_hash)
    VALUES (v_bac_si, v_vai_tro, 't05_bacsi', 'khong-dung-de-dang-nhap')
    RETURNING tai_khoan_id INTO v_tai_khoan;

    -- người đang thao tác = bác sĩ của ca khám (cho BR12, BR06 nếu đã có)
    PERFORM set_config('app.current_user_id', v_tai_khoan::text, true);

    INSERT INTO benh_nhan (ma_benh_nhan, ho_ten, ngay_sinh, gioi_tinh)
    VALUES ('T05_BN', 'Bệnh nhân thử BR05', DATE '1990-01-01', 'NAM')
    RETURNING benh_nhan_id INTO v_bn;

    -- hai ca khám, vì mỗi ca khám chỉ có tối đa 1 đơn còn hiệu lực (V2)
    INSERT INTO ca_kham (ma_ca_kham, benh_nhan_id, bac_si_id, khoa_phong_id, trang_thai)
    VALUES ('T05_CK1', v_bn, v_bac_si, v_khoa, 'DANG_KHAM') RETURNING ca_kham_id INTO v_ca_1;
    INSERT INTO ca_kham (ma_ca_kham, benh_nhan_id, bac_si_id, khoa_phong_id, trang_thai)
    VALUES ('T05_CK2', v_bn, v_bac_si, v_khoa, 'DANG_KHAM') RETURNING ca_kham_id INTO v_ca_2;

    INSERT INTO thuoc (ma_thuoc, ten_thuoc, don_vi_tinh, gia_ban)
    VALUES ('T05_TH1', 'Thuốc thử BR05 số 1', 'Viên', 1000) RETURNING thuoc_id INTO v_thuoc_1;
    INSERT INTO thuoc (ma_thuoc, ten_thuoc, don_vi_tinh, gia_ban)
    VALUES ('T05_TH2', 'Thuốc thử BR05 số 2', 'Viên', 2000) RETURNING thuoc_id INTO v_thuoc_2;

    INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
    VALUES (v_thuoc_1, 'T05_LO1', CURRENT_DATE - 30, CURRENT_DATE + 365, 100),
           (v_thuoc_2, 'T05_LO2', CURRENT_DATE - 30, CURRENT_DATE + 365, 100);

    -- đơn 1: sẽ chuyển sang DA_XUAT; đơn 2: giữ CHO_XUAT
    INSERT INTO don_thuoc (ma_don_thuoc, ca_kham_id, bac_si_id)
    VALUES ('T05_DON_XUAT', v_ca_1, v_bac_si) RETURNING don_thuoc_id INTO v_don_xuat;
    INSERT INTO chi_tiet_don_thuoc (don_thuoc_id, thuoc_id, so_luong, don_gia, lieu_dung, so_ngay_dung, cach_dung)
    VALUES (v_don_xuat, v_thuoc_1, 4, 1000, '1 viên/lần, 2 lần/ngày', 2, 'Uống sau ăn')
    RETURNING chi_tiet_dt_id INTO v_ct_xuat;

    INSERT INTO don_thuoc (ma_don_thuoc, ca_kham_id, bac_si_id)
    VALUES ('T05_DON_CHO', v_ca_2, v_bac_si) RETURNING don_thuoc_id INTO v_don_cho;
    INSERT INTO chi_tiet_don_thuoc (don_thuoc_id, thuoc_id, so_luong, don_gia, lieu_dung, so_ngay_dung, cach_dung)
    VALUES (v_don_cho, v_thuoc_1, 2, 1000, '1 viên/lần, 2 lần/ngày', 1, 'Uống sau ăn')
    RETURNING chi_tiet_dt_id INTO v_ct_cho;

    -- ---------- Ca 1 (hợp lệ): chuyển CHO_XUAT → DA_XUAT phải được phép ----------
    v_tong := v_tong + 1;
    BEGIN
        UPDATE don_thuoc SET trang_thai = 'DA_XUAT', thoi_gian_xuat = NOW()
         WHERE don_thuoc_id = v_don_xuat;
        v_dat := v_dat + 1;
        RAISE NOTICE 'ĐẠT  1: chuyển đơn CHO_XUAT sang DA_XUAT được phép';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'LỖI  1: chuyển sang DA_XUAT bị chặn – %', SQLERRM;
    END;

    -- ---------- Ca 2 (vi phạm): sửa đơn đã xuất ----------
    v_tong := v_tong + 1;
    BEGIN
        UPDATE don_thuoc SET loi_dan = 'Sửa sau khi đã xuất' WHERE don_thuoc_id = v_don_xuat;
        RAISE NOTICE 'LỖI  2: sửa đơn đã xuất vẫn được';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE 'BR05:%' THEN v_dat := v_dat + 1; RAISE NOTICE 'ĐẠT  2: sửa đơn đã xuất bị chặn – %', SQLERRM;
        ELSE RAISE NOTICE 'LỖI  2: bị chặn nhưng không do BR05 – %', SQLERRM; END IF;
    END;

    -- ---------- Ca 3 (vi phạm): xóa đơn đã xuất ----------
    v_tong := v_tong + 1;
    BEGIN
        DELETE FROM don_thuoc WHERE don_thuoc_id = v_don_xuat;
        RAISE NOTICE 'LỖI  3: xóa đơn đã xuất vẫn được';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE 'BR05:%' THEN v_dat := v_dat + 1; RAISE NOTICE 'ĐẠT  3: xóa đơn đã xuất bị chặn – %', SQLERRM;
        ELSE RAISE NOTICE 'LỖI  3: bị chặn nhưng không do BR05 – %', SQLERRM; END IF;
    END;

    -- ---------- Ca 4 (vi phạm): sửa số lượng thuốc trong đơn đã xuất ----------
    v_tong := v_tong + 1;
    BEGIN
        UPDATE chi_tiet_don_thuoc SET so_luong = 10 WHERE chi_tiet_dt_id = v_ct_xuat;
        RAISE NOTICE 'LỖI  4: sửa số lượng trong đơn đã xuất vẫn được';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE 'BR05:%' THEN v_dat := v_dat + 1; RAISE NOTICE 'ĐẠT  4: sửa số lượng trong đơn đã xuất bị chặn – %', SQLERRM;
        ELSE RAISE NOTICE 'LỖI  4: bị chặn nhưng không do BR05 – %', SQLERRM; END IF;
    END;

    -- ---------- Ca 5 (vi phạm): xóa dòng thuốc của đơn đã xuất ----------
    v_tong := v_tong + 1;
    BEGIN
        DELETE FROM chi_tiet_don_thuoc WHERE chi_tiet_dt_id = v_ct_xuat;
        RAISE NOTICE 'LỖI  5: xóa dòng thuốc của đơn đã xuất vẫn được';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE 'BR05:%' THEN v_dat := v_dat + 1; RAISE NOTICE 'ĐẠT  5: xóa dòng thuốc của đơn đã xuất bị chặn – %', SQLERRM;
        ELSE RAISE NOTICE 'LỖI  5: bị chặn nhưng không do BR05 – %', SQLERRM; END IF;
    END;

    -- ---------- Ca 6 (vi phạm): thêm thuốc vào đơn đã xuất ----------
    v_tong := v_tong + 1;
    BEGIN
        INSERT INTO chi_tiet_don_thuoc (don_thuoc_id, thuoc_id, so_luong, don_gia, lieu_dung, so_ngay_dung, cach_dung)
        VALUES (v_don_xuat, v_thuoc_2, 1, 2000, '1 viên/lần', 1, 'Uống sau ăn');
        RAISE NOTICE 'LỖI  6: thêm thuốc vào đơn đã xuất vẫn được';
    EXCEPTION WHEN OTHERS THEN
        IF SQLERRM LIKE 'BR05:%' THEN v_dat := v_dat + 1; RAISE NOTICE 'ĐẠT  6: thêm thuốc vào đơn đã xuất bị chặn – %', SQLERRM;
        ELSE RAISE NOTICE 'LỖI  6: bị chặn nhưng không do BR05 – %', SQLERRM; END IF;
    END;

    -- ---------- Ca 7 (hợp lệ): đơn CHO_XUAT vẫn sửa được số lượng ----------
    v_tong := v_tong + 1;
    BEGIN
        UPDATE chi_tiet_don_thuoc SET so_luong = 3 WHERE chi_tiet_dt_id = v_ct_cho;
        v_dat := v_dat + 1;
        RAISE NOTICE 'ĐẠT  7: đơn CHO_XUAT vẫn sửa được số lượng';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'LỖI  7: đơn CHO_XUAT bị chặn sửa – %', SQLERRM;
    END;

    -- ---------- Ca 8 (hợp lệ): đơn CHO_XUAT vẫn sửa được lời dặn ----------
    v_tong := v_tong + 1;
    BEGIN
        UPDATE don_thuoc SET loi_dan = 'Tái khám sau 7 ngày' WHERE don_thuoc_id = v_don_cho;
        v_dat := v_dat + 1;
        RAISE NOTICE 'ĐẠT  8: đơn CHO_XUAT vẫn sửa được lời dặn';
    EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'LỖI  8: đơn CHO_XUAT bị chặn sửa – %', SQLERRM;
    END;

    RAISE NOTICE '==> Kết quả BR05: % / % ca đạt', v_dat, v_tong;
END;
$$;

ROLLBACK;
