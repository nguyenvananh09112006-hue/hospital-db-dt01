-- ============================================================
-- database/seed/01_danh_muc.sql
-- Du lieu mau danh muc - He thong quan ly benh vien
-- PostgreSQL - chay bang DBeaver sau V1__init_schema.sql
--
-- Luu y:
-- 1) Chay tren database moi / cac bang ben duoi dang rong.
-- 2) Tai khoan mau dung chung mat khau: BenhVien@123
--    Hash BCrypt (cost 10), co the kiem tra bang BCryptPasswordEncoder.
-- 3) Tao 2.000 benh nhan bang generate_series.
-- 4) Co lo thuoc ton it va thuoc chi co lo da het han de TV3 kiem thu.
-- ============================================================

BEGIN;

-- 1. KHOA_PHONG: co khoa cha va khoa con
INSERT INTO khoa_phong
    (khoa_phong_id, ma_khoa, ten_khoa, loai_khoa, parent_id, is_active)
VALUES
    (1, 'BGD', 'Ban Giam doc', 'QUAN_TRI', NULL, TRUE),
    (2, 'KHOA_NOI', 'Khoa Noi tong hop', 'KHOA_LAM_SANG', NULL, TRUE),
    (3, 'KHOA_NGOAI', 'Khoa Ngoai tong hop', 'KHOA_LAM_SANG', NULL, TRUE),
    (4, 'KHOA_NHI', 'Khoa Nhi', 'KHOA_LAM_SANG', NULL, TRUE),
    (5, 'KHOA_XN', 'Khoa Xet nghiem', 'CAN_LAM_SANG', NULL, TRUE),
    (6, 'KHOA_CĐHA', 'Khoa Chan doan hinh anh', 'CAN_LAM_SANG', NULL, TRUE),
    (7, 'KHOA_DUOC', 'Khoa Duoc', 'DUOC', NULL, TRUE),
    (8, 'PHONG_KHAM_NOI', 'Phong kham Noi 01', 'KHOA_LAM_SANG', 2, TRUE),
    (9, 'PHONG_KHAM_NHI', 'Phong kham Nhi 01', 'KHOA_LAM_SANG', 4, TRUE),
    (10, 'PHONG_LAY_MAU', 'Phong lay mau', 'CAN_LAM_SANG', 5, TRUE);

-- 2. VAI_TRO
INSERT INTO vai_tro (vai_tro_id, ma_vai_tro, ten_vai_tro, db_role_name)
VALUES
    (1, 'ADMIN', 'Quan tri he thong', 'role_admin'),
    (2, 'HANH_CHINH', 'Nhan vien hanh chinh', 'role_receptionist'),
    (3, 'BAC_SI', 'Bac si', 'role_doctor'),
    (4, 'DUOC_SI', 'Duoc si', 'role_pharmacist'),
    (5, 'KTV', 'Ky thuat vien', 'role_technician');

-- 3. NHAN_VIEN
INSERT INTO nhan_vien
    (nhan_vien_id, ma_nhan_vien, ho_ten, so_dien_thoai, email, chuc_danh, khoa_phong_id, is_active)
VALUES
    (1, 'NV0001', 'Nguyen Van Minh', '0901000001', 'minh.nv@example.test', 'Quan tri vien', 1, TRUE),
    (2, 'NV0002', 'Tran Thi Lan', '0901000002', 'lan.tt@example.test', 'Bac si Noi', 2, TRUE),
    (3, 'NV0003', 'Le Quang Huy', '0901000003', 'huy.lq@example.test', 'Bac si Ngoai', 3, TRUE),
    (4, 'NV0004', 'Pham Thu Ha', '0901000004', 'ha.pt@example.test', 'Bac si Nhi', 4, TRUE),
    (5, 'NV0005', 'Do Van Kien', '0901000005', 'kien.dv@example.test', 'Duoc si', 7, TRUE),
    (6, 'NV0006', 'Vu Thi Mai', '0901000006', 'mai.vt@example.test', 'Ky thuat vien xet nghiem', 5, TRUE),
    (7, 'NV0007', 'Hoang Duc Long', '0901000007', 'long.hd@example.test', 'Ky thuat vien CDHA', 6, TRUE),
    (8, 'NV0008', 'Bui Ngoc Anh', '0901000008', 'anh.bn@example.test', 'Nhan vien tiep don', 2, TRUE),
    (9, 'NV0009', 'Dang Thi Hoa', '0901000009', 'hoa.dt@example.test', 'Thu ngan', 2, TRUE),
    (10, 'NV0010', 'Ngo Tuan Anh', '0901000010', 'tuananh.nt@example.test', 'Bac si Noi', 8, TRUE),
    (11, 'NV0011', 'Mai Phuong Thao', '0901000011', 'thao.mp@example.test', 'Bac si Nhi', 9, TRUE),
    (12, 'NV0012', 'Tran Van Duc', '0901000012', 'duc.tv@example.test', 'Ky thuat vien lay mau', 10, TRUE);

-- 4. TAI_KHOAN
-- Mat khau tat ca tai khoan mau: BenhVien@123
INSERT INTO tai_khoan
    (tai_khoan_id, nhan_vien_id, vai_tro_id, ten_dang_nhap, mat_khau_hash, is_active)
VALUES
    (1, 1, 1, 'admin', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (2, 2, 3, 'bacsi.noi', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (3, 3, 3, 'bacsi.ngoai', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (4, 4, 3, 'bacsi.nhi', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (5, 5, 4, 'duocsi', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (6, 6, 5, 'ktv.xetnghiem', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (7, 7, 5, 'ktv.cdha', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (8, 8, 2, 'tiepdon', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (9, 9, 2, 'thungan', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (10, 10, 3, 'bacsi.noi2', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (11, 11, 3, 'bacsi.nhi2', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE),
    (12, 12, 5, 'ktv.laymau', '$2a$10$6UWanVTTsJU/51/miyAKuOnRztP2xVDRJi.W8c8nkeNPFON6SE4Pi', TRUE);

-- 5. BENH_NHAN: tao 2.000 ho so gia lap bang generate_series.
-- CCCD de NULL vi khong can dung so dinh danh that; UNIQUE cho phep nhieu NULL.
INSERT INTO benh_nhan
    (ma_benh_nhan, ho_ten, ngay_sinh, gioi_tinh, cccd, so_dien_thoai, dia_chi)
SELECT
    'BN' || lpad(g.i::text, 6, '0'),
    (ARRAY['Nguyen Van', 'Tran Thi', 'Le Minh', 'Pham Thu', 'Hoang Gia',
           'Vu Ngoc', 'Dang Quoc', 'Bui Phuong', 'Do Thanh', 'Ngo Khanh'])[1 + ((g.i - 1) % 10)]
      || ' ' ||
    (ARRAY['An', 'Binh', 'Chau', 'Dung', 'Giang', 'Ha', 'Khanh', 'Linh',
           'Minh', 'Nam', 'Oanh', 'Phuc', 'Quan', 'Thao', 'Trang', 'Tuan'])[1 + ((g.i - 1) % 16)],
    DATE '1950-01-01' + ((g.i * 37) % 24000)::integer,
    CASE WHEN g.i % 3 = 0 THEN 'NAM'
         WHEN g.i % 3 = 1 THEN 'NU'
         ELSE 'KHAC' END,
    NULL,
    '09' || lpad((g.i % 100000000)::text, 8, '0'),
    (ARRAY['So 12 duong Hoa Phuong, Ha Noi',
           'Ngo 25 pho Bach Mai, Ha Noi',
           'To 8 phuong Tan Thinh, Thai Nguyen',
           'Duong Le Loi, Hai Phong',
           'Khu dan cu Hoa Lac, Ha Noi',
           'Duong Nguyen Trai, Ha Dong, Ha Noi',
           'Thon Dong, Gia Lam, Ha Noi',
           'Pho Tran Phu, Bac Ninh'])[1 + ((g.i - 1) % 8)]
FROM generate_series(1, 2000) AS g(i);

-- 6. THE_BHYT: tao 1.200 the gia lap, ma dung mau 2 chu + 13 so.
INSERT INTO the_bhyt
    (benh_nhan_id, ma_bhyt, muc_huong, tu_ngay, den_ngay, is_active)
SELECT
    g.i,
    (CASE WHEN g.i % 2 = 0 THEN 'AB' ELSE 'CD' END) || lpad(g.i::text, 13, '0'),
    CASE WHEN g.i % 4 = 0 THEN 100.00
         WHEN g.i % 4 = 1 THEN 80.00
         WHEN g.i % 4 = 2 THEN 95.00
         ELSE 80.00 END,
    DATE '2026-01-01',
    DATE '2027-12-31',
    TRUE
FROM generate_series(1, 1200) AS g(i);

-- 7. NHA_CUNG_CAP
INSERT INTO nha_cung_cap
    (ma_ncc, ten_ncc, so_dien_thoai, dia_chi, is_active)
VALUES
    ('NCC001', 'Cong ty Duoc Viet An', '0243000001', 'Quan Cau Giay, Ha Noi', TRUE),
    ('NCC002', 'Cong ty Duoc Minh Chau', '0243000002', 'Quan Dong Da, Ha Noi', TRUE),
    ('NCC003', 'Cong ty Thiet bi Y te Hoa Binh', '02253000003', 'Hai Phong', TRUE),
    ('NCC004', 'Nha phan phoi Duoc Phuong Nam', '0283000004', 'Quan 5, TP Ho Chi Minh', TRUE),
    ('NCC005', 'Cong ty Vat tu Y te Thanh Dat', '02363000005', 'Da Nang', TRUE);

-- 8. THUOC
INSERT INTO thuoc
    (ma_thuoc, ten_thuoc, hoat_chat, don_vi_tinh, gia_ban, nguong_canh_bao, thuoc_bhyt, is_active)
VALUES
    ('T001', 'Paracetamol 500 mg', 'Paracetamol', 'Vien', 1500, 20, TRUE, TRUE),
    ('T002', 'Amoxicillin 500 mg', 'Amoxicillin', 'Vien', 2500, 30, TRUE, TRUE),
    ('T003', 'Vitamin C 500 mg', 'Acid ascorbic', 'Vien', 1200, 20, FALSE, TRUE),
    ('T004', 'Oresol', 'Glucose va chat dien giai', 'Goi', 5000, 15, FALSE, TRUE),
    ('T005', 'Loratadin 10 mg', 'Loratadin', 'Vien', 1800, 20, TRUE, TRUE),
    ('T006', 'Omeprazol 20 mg', 'Omeprazol', 'Vien', 2200, 20, TRUE, TRUE),
    ('T007', 'Metformin 500 mg', 'Metformin', 'Vien', 1300, 25, TRUE, TRUE),
    ('T008', 'Natri clorid 0,9%', 'Natri clorid', 'Chai', 9000, 10, TRUE, TRUE),
    ('T009', 'Men vi sinh', 'Loi khuan co ich', 'Goi', 6500, 15, FALSE, TRUE),
    ('T010', 'Siro ho thao duoc', 'Cao thao duoc', 'Chai', 32000, 10, FALSE, TRUE),
    ('T011', 'Dung dich sat khuan', 'Povidone iodine', 'Chai', 18000, 10, FALSE, TRUE),
    ('T012', 'Kem boi ngoai da', 'Hoat chat boi da', 'Tuyp', 27000, 10, FALSE, TRUE);

-- 9. DICH_VU_CLS
INSERT INTO dich_vu_cls
    (ma_dich_vu, ten_dich_vu, loai_dich_vu, don_gia, thuoc_bhyt, is_active)
VALUES
    ('CLS001', 'Cong thuc mau', 'XET_NGHIEM', 120000, TRUE, TRUE),
    ('CLS002', 'Duong huyet mao mach', 'XET_NGHIEM', 50000, TRUE, TRUE),
    ('CLS003', 'Xet nghiem chuc nang gan', 'XET_NGHIEM', 180000, TRUE, TRUE),
    ('CLS004', 'Xet nghiem chuc nang than', 'XET_NGHIEM', 160000, TRUE, TRUE),
    ('CLS005', 'Tong phan tich nuoc tieu', 'XET_NGHIEM', 90000, TRUE, TRUE),
    ('CLS006', 'X-quang nguc thang', 'CHAN_DOAN_HINH_ANH', 150000, TRUE, TRUE),
    ('CLS007', 'Sieu am bung tong quat', 'CHAN_DOAN_HINH_ANH', 250000, TRUE, TRUE),
    ('CLS008', 'Sieu am tuyen giap', 'CHAN_DOAN_HINH_ANH', 220000, TRUE, TRUE),
    ('CLS009', 'Dien tim do', 'THAM_DO_CHUC_NANG', 100000, TRUE, TRUE),
    ('CLS010', 'Do dien nao', 'THAM_DO_CHUC_NANG', 350000, FALSE, TRUE),
    ('CLS011', 'Noi soi da day', 'CHAN_DOAN_HINH_ANH', 650000, FALSE, TRUE),
    ('CLS012', 'Do loang xuong', 'CHAN_DOAN_HINH_ANH', 400000, FALSE, TRUE);

-- 10. LO_THUOC: bang nay can co de kiem thu ton kho theo han su dung.
-- Thuoc T001, T002: ton it (5 va 3 vien).
-- Thuoc T010, T011: chi co lo het han, ton kho con so luong nhung khong duoc phep cap phat.
-- Cac lo het han co ngay san xuat truoc han su dung, thoa CHECK cua schema.
INSERT INTO lo_thuoc
    (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
VALUES
    (1, 'PARA-LOW-01', DATE '2026-01-01', DATE '2027-01-01', 5),
    (2, 'AMOX-LOW-01', DATE '2026-02-01', DATE '2027-02-01', 3),
    (3, 'VITC-LOT-01', DATE '2026-01-01', DATE '2027-06-01', 250),
    (4, 'ORESOL-LOT-01', DATE '2026-03-01', DATE '2027-03-01', 120),
    (5, 'LORA-LOT-01', DATE '2026-01-01', DATE '2027-01-01', 80),
    (6, 'OMEP-LOT-01', DATE '2026-02-01', DATE '2027-02-01', 90),
    (7, 'META-LOT-01', DATE '2026-02-01', DATE '2027-02-01', 150),
    (8, 'NACL-LOT-01', DATE '2026-04-01', DATE '2027-04-01', 60),
    (9, 'MENVI-LOT-01', DATE '2026-04-01', DATE '2027-04-01', 70),
    (10, 'SIRO-EXPIRED-01', DATE '2024-01-01', DATE '2025-01-01', 40),
    (11, 'SATKHUAN-EXPIRED-01', DATE '2024-02-01', DATE '2025-02-01', 25),
    (12, 'KEM-LOT-01', DATE '2026-05-01', DATE '2027-05-01', 45);

-- Dong bo sequence cho cac bang da chen ID tuong minh.
SELECT setval(pg_get_serial_sequence('public.khoa_phong', 'khoa_phong_id'),
              (SELECT MAX(khoa_phong_id) FROM khoa_phong), TRUE);
SELECT setval(pg_get_serial_sequence('public.vai_tro', 'vai_tro_id'),
              (SELECT MAX(vai_tro_id) FROM vai_tro), TRUE);
SELECT setval(pg_get_serial_sequence('public.nhan_vien', 'nhan_vien_id'),
              (SELECT MAX(nhan_vien_id) FROM nhan_vien), TRUE);
SELECT setval(pg_get_serial_sequence('public.tai_khoan', 'tai_khoan_id'),
              (SELECT MAX(tai_khoan_id) FROM tai_khoan), TRUE);

COMMIT;

-- KIEM TRA SO LUONG DU LIEU
SELECT 'khoa_phong' AS ten_bang, COUNT(*) AS so_ban_ghi FROM khoa_phong
UNION ALL SELECT 'vai_tro', COUNT(*) FROM vai_tro
UNION ALL SELECT 'nhan_vien', COUNT(*) FROM nhan_vien
UNION ALL SELECT 'tai_khoan', COUNT(*) FROM tai_khoan
UNION ALL SELECT 'benh_nhan', COUNT(*) FROM benh_nhan
UNION ALL SELECT 'the_bhyt', COUNT(*) FROM the_bhyt
UNION ALL SELECT 'thuoc', COUNT(*) FROM thuoc
UNION ALL SELECT 'nha_cung_cap', COUNT(*) FROM nha_cung_cap
UNION ALL SELECT 'dich_vu_cls', COUNT(*) FROM dich_vu_cls
UNION ALL SELECT 'lo_thuoc', COUNT(*) FROM lo_thuoc
ORDER BY ten_bang;

-- KIEM TRA CAC THUOC TON IT / CHI CO LO HET HAN
SELECT t.ma_thuoc, t.ten_thuoc, l.so_lo, l.han_su_dung, l.so_luong_ton
FROM thuoc t
JOIN lo_thuoc l ON l.thuoc_id = t.thuoc_id
WHERE t.ma_thuoc IN ('T001', 'T002', 'T010', 'T011')
ORDER BY t.ma_thuoc, l.han_su_dung;





        