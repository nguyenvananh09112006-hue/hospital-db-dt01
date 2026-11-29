-- =========================================================
-- DT01 - HE THONG QUAN LY BENH VIEN (POSTGRESQL 18.x - 3NF)
-- File: V1__init_schema.sql (20 tables)
-- =========================================================

-- 1. Khoa phong (ho tro cay phan cap parent_id, BR10)
CREATE TABLE khoa_phong (
    id BIGSERIAL PRIMARY KEY,
    ma_khoa VARCHAR(20) NOT NULL UNIQUE,
    ten_khoa VARCHAR(120) NOT NULL,
    parent_id BIGINT REFERENCES khoa_phong(id) ON DELETE RESTRICT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 2. Phong kham / phong chuc nang thuoc khoa phong
CREATE TABLE phong_kham (
    id BIGSERIAL PRIMARY KEY,
    ma_phong VARCHAR(20) NOT NULL UNIQUE,
    ten_phong VARCHAR(120) NOT NULL,
    loai_phong VARCHAR(30) NOT NULL
        CHECK (loai_phong IN ('KHAM_BENH', 'XET_NGHIEM', 'CHAN_DOAN_HINH_ANH')),
    khoa_phong_id BIGINT NOT NULL REFERENCES khoa_phong(id) ON DELETE RESTRICT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 3. Nhan vien (BR10, QĐ02: 1 bac si / nhan vien thuoc 1 khoa chinh)
CREATE TABLE nhan_vien (
    id BIGSERIAL PRIMARY KEY,
    ma_nv VARCHAR(20) NOT NULL UNIQUE,
    ho_ten VARCHAR(100) NOT NULL,
    chuc_vu VARCHAR(30) NOT NULL,
    khoa_phong_id BIGINT NOT NULL REFERENCES khoa_phong(id) ON DELETE RESTRICT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 4. Vai tro he thong & anh xa vai tro CSDL (BR13, NFR02)
CREATE TABLE vai_tro (
    id BIGSERIAL PRIMARY KEY,
    ma_vai_tro VARCHAR(30) NOT NULL UNIQUE
        CHECK (ma_vai_tro IN ('ADMIN', 'RECEPTIONIST', 'DOCTOR', 'PHARMACIST', 'TECHNICIAN')),
    ten_vai_tro VARCHAR(100) NOT NULL,
    db_role_name VARCHAR(50) NOT NULL UNIQUE
);

-- 5. Tai khoan (1-1 voi nhan_vien qua UNIQUE; NFR03)
CREATE TABLE tai_khoan (
    id BIGSERIAL PRIMARY KEY,
    nhan_vien_id BIGINT NOT NULL UNIQUE REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    vai_tro_id BIGINT NOT NULL REFERENCES vai_tro(id) ON DELETE RESTRICT,
    ten_dang_nhap VARCHAR(50) NOT NULL UNIQUE,
    mat_khau_hash VARCHAR(255) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    ngay_tao TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 6. Benh nhan (BR08, BR10, BR15)
CREATE TABLE benh_nhan (
    id BIGSERIAL PRIMARY KEY,
    ma_bn VARCHAR(20) NOT NULL UNIQUE,
    ho_ten VARCHAR(100) NOT NULL,
    ngay_sinh DATE NOT NULL,
    gioi_tinh VARCHAR(10) NOT NULL
        CHECK (gioi_tinh IN ('NAM', 'NU', 'KHAC')),
    cccd VARCHAR(12) UNIQUE
        CHECK (cccd IS NULL OR cccd ~ '^[0-9]{12}$'),
    so_dien_thoai VARCHAR(15),
    dia_chi TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 7. The BHYT (thuc the yeu cua benh_nhan, BR08)
CREATE TABLE the_bhyt (
    id BIGSERIAL PRIMARY KEY,
    benh_nhan_id BIGINT NOT NULL REFERENCES benh_nhan(id) ON DELETE RESTRICT,
    ma_bhyt VARCHAR(15) NOT NULL UNIQUE
        CHECK (ma_bhyt ~ '^[A-Z]{2}[0-9]{13}$'),
    tu_ngay DATE NOT NULL,
    den_ngay DATE NOT NULL,
    muc_huong SMALLINT NOT NULL
        CHECK (muc_huong BETWEEN 0 AND 100),
    thuoc_danh_muc_bhyt BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (den_ngay >= tu_ngay)
);

-- 8. Lich truc nhan vien theo ngay va phong (UC06, BR12)
CREATE TABLE lich_truc (
    id BIGSERIAL PRIMARY KEY,
    nhan_vien_id BIGINT NOT NULL REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    phong_kham_id BIGINT NOT NULL REFERENCES phong_kham(id) ON DELETE RESTRICT,
    ngay_truc DATE NOT NULL,
    ca_truc VARCHAR(20) NOT NULL,
    UNIQUE (nhan_vien_id, ngay_truc, ca_truc)
);

-- 9. Lich hen (BR01, BR02)
CREATE TABLE lich_hen (
    id BIGSERIAL PRIMARY KEY,
    benh_nhan_id BIGINT NOT NULL REFERENCES benh_nhan(id) ON DELETE RESTRICT,
    bac_si_id BIGINT NOT NULL REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    phong_kham_id BIGINT NOT NULL REFERENCES phong_kham(id) ON DELETE RESTRICT,
    ngay_kham DATE NOT NULL,
    ca_kham VARCHAR(20) NOT NULL,
    so_thu_tu INTEGER CHECK (so_thu_tu IS NULL OR so_thu_tu > 0),
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_KHAM'
        CHECK (trang_thai IN ('CHO_KHAM', 'DA_TIEP_NHAN', 'DA_HUY')),
    ly_do_huy TEXT,
    UNIQUE (bac_si_id, ngay_kham, ca_kham)
);

-- 10. Ca kham (BR02, BR07, BR12)
CREATE TABLE ca_kham (
    id BIGSERIAL PRIMARY KEY,
    lich_hen_id BIGINT REFERENCES lich_hen(id) ON DELETE RESTRICT,
    benh_nhan_id BIGINT NOT NULL REFERENCES benh_nhan(id) ON DELETE RESTRICT,
    bac_si_id BIGINT NOT NULL REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    phong_kham_id BIGINT NOT NULL REFERENCES phong_kham(id) ON DELETE RESTRICT,
    thoi_gian_bat_dau TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    thoi_gian_ket_thuc TIMESTAMP,
    tien_kham NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (tien_kham >= 0),
    trieu_chung TEXT,
    chan_doan TEXT,
    huong_dieu_tri TEXT,
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_KHAM'
        CHECK (trang_thai IN ('CHO_KHAM', 'DANG_KHAM', 'HOAN_THANH', 'DA_HUY')),
    ly_do_huy TEXT,
    CHECK (thoi_gian_ket_thuc IS NULL OR thoi_gian_ket_thuc >= thoi_gian_bat_dau)
);

-- 11. Dich vu can lam sang (BR10, BR15)
CREATE TABLE dich_vu_cls (
    id BIGSERIAL PRIMARY KEY,
    ma_dv VARCHAR(20) NOT NULL UNIQUE,
    ten_dv VARCHAR(150) NOT NULL,
    loai_dv VARCHAR(50) NOT NULL,
    don_gia NUMERIC(15, 2) NOT NULL CHECK (don_gia >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 12. Chi tiet chi dinh CLS (BR06, BR09, BR12, BR15)
CREATE TABLE chi_tiet_chi_dinh (
    id BIGSERIAL PRIMARY KEY,
    ca_kham_id BIGINT NOT NULL REFERENCES ca_kham(id) ON DELETE RESTRICT,
    dich_vu_cls_id BIGINT NOT NULL REFERENCES dich_vu_cls(id) ON DELETE RESTRICT,
    ky_thuat_vien_id BIGINT REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    so_luong INTEGER NOT NULL DEFAULT 1 CHECK (so_luong > 0),
    don_gia NUMERIC(15, 2) NOT NULL CHECK (don_gia >= 0),
    ket_qua TEXT,
    ket_luan TEXT,
    ly_do_huy TEXT,
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_THUC_HIEN'
        CHECK (trang_thai IN ('CHO_THUC_HIEN', 'DANG_THUC_HIEN', 'CO_KET_QUA', 'DA_HUY'))
);

-- 13. Thuoc (BR03, BR04, BR10, BR15)
CREATE TABLE thuoc (
    id BIGSERIAL PRIMARY KEY,
    ma_thuoc VARCHAR(20) NOT NULL UNIQUE,
    ten_thuoc VARCHAR(150) NOT NULL,
    hoat_chat VARCHAR(150) NOT NULL,
    don_vi_tinh VARCHAR(30) NOT NULL,
    gia_ban NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (gia_ban >= 0),
    nguong_canh_bao INTEGER NOT NULL DEFAULT 10 CHECK (nguong_canh_bao >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 14. Nha cung cap duoc pham (BR10)
CREATE TABLE nha_cung_cap (
    id BIGSERIAL PRIMARY KEY,
    ma_ncc VARCHAR(20) NOT NULL UNIQUE,
    ten_ncc VARCHAR(150) NOT NULL,
    so_dien_thoai VARCHAR(15),
    dia_chi TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 15. Lo thuoc (dinh danh theo (thuoc_id, so_lo), QĐ02: khong luu so_luong_tam_giu)
CREATE TABLE lo_thuoc (
    id BIGSERIAL PRIMARY KEY,
    thuoc_id BIGINT NOT NULL REFERENCES thuoc(id) ON DELETE RESTRICT,
    so_lo VARCHAR(50) NOT NULL,
    ngay_san_xuat DATE NOT NULL,
    han_su_dung DATE NOT NULL,
    so_luong_ton INTEGER NOT NULL DEFAULT 0 CHECK (so_luong_ton >= 0),
    UNIQUE (thuoc_id, so_lo),
    CHECK (han_su_dung > ngay_san_xuat)
);

-- 16. Phieu nhap kho (UC12)
CREATE TABLE phieu_nhap_kho (
    id BIGSERIAL PRIMARY KEY,
    ma_phieu VARCHAR(30) NOT NULL UNIQUE,
    nha_cung_cap_id BIGINT NOT NULL REFERENCES nha_cung_cap(id) ON DELETE RESTRICT,
    nguoi_nhap_id BIGINT NOT NULL REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    ngay_nhap TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ghi_chu TEXT
);

-- 17. Chi tiet phieu nhap (nhieu dot nhap cung 1 lo thuoc van giu 3NF)
CREATE TABLE chi_tiet_phieu_nhap (
    id BIGSERIAL PRIMARY KEY,
    phieu_nhap_id BIGINT NOT NULL REFERENCES phieu_nhap_kho(id) ON DELETE RESTRICT,
    lo_thuoc_id BIGINT NOT NULL REFERENCES lo_thuoc(id) ON DELETE RESTRICT,
    so_luong_nhap INTEGER NOT NULL CHECK (so_luong_nhap > 0),
    gia_nhap NUMERIC(15, 2) NOT NULL CHECK (gia_nhap >= 0),
    UNIQUE (phieu_nhap_id, lo_thuoc_id)
);

-- 18. Don thuoc & Chi tiet don thuoc (QĐ01: ke theo thuoc_id, snapshot don_gia)
CREATE TABLE don_thuoc (
    id BIGSERIAL PRIMARY KEY,
    ca_kham_id BIGINT NOT NULL REFERENCES ca_kham(id) ON DELETE RESTRICT,
    bac_si_id BIGINT NOT NULL REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    duoc_si_duyet_id BIGINT REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    ngay_ke TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ngay_xuat TIMESTAMP,
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_XUAT'
        CHECK (trang_thai IN ('CHO_XUAT', 'DA_XUAT', 'DA_HUY')),
    ly_do_huy TEXT,
    CHECK (ngay_xuat IS NULL OR ngay_xuat >= ngay_ke)
);

CREATE TABLE chi_tiet_don_thuoc (
    id BIGSERIAL PRIMARY KEY,
    don_thuoc_id BIGINT NOT NULL REFERENCES don_thuoc(id) ON DELETE RESTRICT,
    thuoc_id BIGINT NOT NULL REFERENCES thuoc(id) ON DELETE RESTRICT,
    so_luong INTEGER NOT NULL CHECK (so_luong > 0),
    don_gia NUMERIC(15, 2) NOT NULL CHECK (don_gia >= 0),
    lieu_dung TEXT NOT NULL,
    so_ngay_dung INTEGER CHECK (so_ngay_dung IS NULL OR so_ngay_dung > 0),
    cach_dung TEXT,
    UNIQUE (don_thuoc_id, thuoc_id)
);

-- 19. Chi tiet xuat lo theo FEFO & Hoa don (BR07, BR11, BR14)
CREATE TABLE chi_tiet_xuat_lo (
    id BIGSERIAL PRIMARY KEY,
    chi_tiet_don_thuoc_id BIGINT NOT NULL REFERENCES chi_tiet_don_thuoc(id) ON DELETE RESTRICT,
    lo_thuoc_id BIGINT NOT NULL REFERENCES lo_thuoc(id) ON DELETE RESTRICT,
    so_luong_xuat INTEGER NOT NULL CHECK (so_luong_xuat > 0),
    UNIQUE (chi_tiet_don_thuoc_id, lo_thuoc_id)
);

CREATE TABLE hoa_don (
    id BIGSERIAL PRIMARY KEY,
    ma_hoa_don VARCHAR(30) NOT NULL UNIQUE,
    ca_kham_id BIGINT NOT NULL REFERENCES ca_kham(id) ON DELETE RESTRICT,
    nguoi_thu_id BIGINT REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    tien_kham NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (tien_kham >= 0),
    tong_tien_cls NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (tong_tien_cls >= 0),
    tong_tien_thuoc NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (tong_tien_thuoc >= 0),
    tien_bhyt_chi_tra NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (tien_bhyt_chi_tra >= 0),
    tong_tien_thanh_toan NUMERIC(15, 2) NOT NULL DEFAULT 0 CHECK (tong_tien_thanh_toan >= 0),
    trang_thai VARCHAR(20) NOT NULL DEFAULT 'CHO_THANH_TOAN'
        CHECK (trang_thai IN ('CHO_THANH_TOAN', 'DA_THANH_TOAN', 'DA_HUY')),
    ly_do_huy TEXT,
    ngay_lap TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ngay_thanh_toan TIMESTAMP,
    CHECK (tong_tien_thanh_toan = tien_kham + tong_tien_cls + tong_tien_thuoc - tien_bhyt_chi_tra),
    CHECK (ngay_thanh_toan IS NULL OR ngay_thanh_toan >= ngay_lap)
);

CREATE UNIQUE INDEX uq_hoa_don_ca_kham_hieu_luc
    ON hoa_don (ca_kham_id)
    WHERE trang_thai <> 'DA_HUY';

-- 20. Audit log (BR06: luu trang thai cu/moi dang JSONB)
CREATE TABLE audit_log (
    id BIGSERIAL PRIMARY KEY,
    ten_bang VARCHAR(60) NOT NULL,
    ban_ghi_id BIGINT NOT NULL,
    hanh_dong VARCHAR(20) NOT NULL
        CHECK (hanh_dong IN ('INSERT', 'UPDATE', 'DELETE')),
    nguoi_thuc_hien_id BIGINT REFERENCES nhan_vien(id) ON DELETE RESTRICT,
    thoi_gian TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    data_changes JSONB NOT NULL
);