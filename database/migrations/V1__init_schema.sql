-- 1. Khoa / Phòng ban / Chuyên khoa (phân cấp cây)
CREATE TABLE khoa_phong (
    khoa_phong_id   BIGSERIAL PRIMARY KEY,
    ma_khoa         VARCHAR(20) NOT NULL UNIQUE,
    ten_khoa        VARCHAR(120) NOT NULL,
    loai_khoa       VARCHAR(30) NOT NULL CHECK (loai_khoa IN ('KHOA_LAM_SANG', 'CAN_LAM_SANG', 'DUOC', 'HANH_CHINH', 'QUAN_TRI')),
    parent_id       BIGINT REFERENCES khoa_phong(khoa_phong_id) ON DELETE RESTRICT,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (parent_id IS NULL OR parent_id <> khoa_phong_id)
);

-- 2. Vai trò người dùng & ánh xạ vai trò CSDL
CREATE TABLE vai_tro (
    vai_tro_id      BIGSERIAL PRIMARY KEY,
    ma_vai_tro      VARCHAR(30) NOT NULL UNIQUE, -- ADMIN, HANH_CHINH, BAC_SI, DUOC_SI, KTV
    ten_vai_tro     VARCHAR(80) NOT NULL,
    db_role_name    VARCHAR(63) NOT NULL UNIQUE -- role_admin, role_receptionist, role_doctor, role_pharmacist, role_technician
);

-- 3. Nhân viên y tế & hành chính (mỗi nhân viên thuộc 1 khoa chính)
CREATE TABLE nhan_vien (
    nhan_vien_id    BIGSERIAL PRIMARY KEY,
    ma_nhan_vien    VARCHAR(20) NOT NULL UNIQUE,
    ho_ten          VARCHAR(120) NOT NULL,
    so_dien_thoai   VARCHAR(15),
    email           VARCHAR(120),
    chuc_danh       VARCHAR(50) NOT NULL,
    khoa_phong_id   BIGINT NOT NULL REFERENCES khoa_phong(khoa_phong_id) ON DELETE RESTRICT,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

-- 4. Tài khoản đăng nhập (quan hệ 1-1 với nhan_vien)
CREATE TABLE tai_khoan (
    tai_khoan_id    BIGSERIAL PRIMARY KEY,
    nhan_vien_id    BIGINT NOT NULL UNIQUE REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    vai_tro_id      BIGINT NOT NULL REFERENCES vai_tro(vai_tro_id) ON DELETE RESTRICT,
    ten_dang_nhap   VARCHAR(60) NOT NULL UNIQUE,
    mat_khau_hash   VARCHAR(255) NOT NULL, -- BCrypt
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    ngay_tao        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
-- 5. Hồ sơ bệnh nhân
CREATE TABLE benh_nhan (
    benh_nhan_id    BIGSERIAL PRIMARY KEY,
    ma_benh_nhan    VARCHAR(20) NOT NULL UNIQUE,
    ho_ten          VARCHAR(120) NOT NULL,
    ngay_sinh       DATE NOT NULL,
    gioi_tinh       VARCHAR(10) NOT NULL CHECK (gioi_tinh IN ('NAM', 'NU', 'KHAC')),
    cccd            VARCHAR(12) UNIQUE CHECK (cccd IS NULL OR cccd ~ '^[0-9]{12}$'),
    so_dien_thoai   VARCHAR(15),
    dia_chi         VARCHAR(255),
    ngay_tao        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. Thẻ BHYT (thực thể yếu phụ thuộc benh_nhan)
CREATE TABLE the_bhyt (
    the_bhyt_id     BIGSERIAL PRIMARY KEY,
    benh_nhan_id    BIGINT NOT NULL REFERENCES benh_nhan(benh_nhan_id) ON DELETE RESTRICT,
    ma_bhyt         VARCHAR(15) NOT NULL UNIQUE CHECK (ma_bhyt ~ '^[A-Z]{2}[0-9]{13}$'),
    muc_huong       NUMERIC(5,2) NOT NULL CHECK (muc_huong >= 0 AND muc_huong <= 100),
    tu_ngay         DATE NOT NULL,
    den_ngay        DATE NOT NULL,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    CHECK (den_ngay >= tu_ngay)
);

-- 7. Lịch trực theo ngày & khoa/phòng (phục vụ UC06)
CREATE TABLE lich_truc (
    lich_truc_id    BIGSERIAL PRIMARY KEY,
    nhan_vien_id    BIGINT NOT NULL REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    khoa_phong_id   BIGINT NOT NULL REFERENCES khoa_phong(khoa_phong_id) ON DELETE RESTRICT,
    ngay_truc       DATE NOT NULL,
    ca_truc         VARCHAR(20) NOT NULL CHECK (ca_truc IN ('SANG', 'CHIEU', 'TOI')),
    phong_kham      VARCHAR(50),
    UNIQUE (nhan_vien_id, ngay_truc, ca_truc)
);

-- 8. Lịch hẹn khám (BR01 tránh trùng lịch bác sĩ)
CREATE TABLE lich_hen (
    lich_hen_id     BIGSERIAL PRIMARY KEY,
    benh_nhan_id    BIGINT NOT NULL REFERENCES benh_nhan(benh_nhan_id) ON DELETE RESTRICT,
    bac_si_id       BIGINT NOT NULL REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    khoa_phong_id   BIGINT NOT NULL REFERENCES khoa_phong(khoa_phong_id) ON DELETE RESTRICT,
    ngay_kham       DATE NOT NULL,
    ca_kham         VARCHAR(20) NOT NULL CHECK (ca_kham IN ('SANG', 'CHIEU', 'TOI')),
    so_thu_tu       INT NOT NULL CHECK (so_thu_tu > 0),
    trang_thai      VARCHAR(20) NOT NULL DEFAULT 'CHO_KHAM' CHECK (trang_thai IN ('CHO_KHAM', 'DANG_KHAM', 'HOAN_THANH', 'DA_HUY')),
        ly_do_huy       VARCHAR(255)
);

-- BR01: một bác sĩ không có 2 lịch hẹn còn hiệu lực trùng (ngày, ca, số thứ tự); lịch đã hủy không chiếm chỗ
CREATE UNIQUE INDEX uq_lich_hen_bac_si_khung_gio
    ON lich_hen (bac_si_id, ngay_kham, ca_kham, so_thu_tu)
    WHERE trang_thai <> 'DA_HUY';

-- 9. Ca khám ngoại trú
CREATE TABLE ca_kham (
    ca_kham_id      BIGSERIAL PRIMARY KEY,
    ma_ca_kham      VARCHAR(25) NOT NULL UNIQUE,
    benh_nhan_id    BIGINT NOT NULL REFERENCES benh_nhan(benh_nhan_id) ON DELETE RESTRICT,
    bac_si_id       BIGINT NOT NULL REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    khoa_phong_id   BIGINT NOT NULL REFERENCES khoa_phong(khoa_phong_id) ON DELETE RESTRICT,
    lich_hen_id     BIGINT UNIQUE REFERENCES lich_hen(lich_hen_id) ON DELETE RESTRICT,
    thoi_gian_kham  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    trieu_chung     TEXT,
    chan_doan       TEXT,
    huong_dieu_tri  TEXT,
    tien_kham       NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (tien_kham >= 0),
    trang_thai      VARCHAR(20) NOT NULL DEFAULT 'CHO_KHAM' CHECK (trang_thai IN ('CHO_KHAM', 'DANG_KHAM', 'HOAN_THANH', 'DA_HUY')),
    ly_do_huy       VARCHAR(255)
);
-- 10. Danh mục dịch vụ cận lâm sàng
CREATE TABLE dich_vu_cls (
    dich_vu_cls_id  BIGSERIAL PRIMARY KEY,
    ma_dich_vu      VARCHAR(20) NOT NULL UNIQUE,
    ten_dich_vu     VARCHAR(150) NOT NULL,
    loai_dich_vu    VARCHAR(30) NOT NULL CHECK (loai_dich_vu IN ('XET_NGHIEM', 'CHAN_DOAN_HINH_ANH', 'THAM_DO_CHUC_NANG')),
    don_gia         NUMERIC(12,2) NOT NULL CHECK (don_gia >= 0),
    thuoc_bhyt      BOOLEAN NOT NULL DEFAULT FALSE,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

-- 11. Chi tiết chỉ định cận lâm sàng (n-n giữa ca_kham và dich_vu_cls)
CREATE TABLE chi_tiet_chi_dinh (
    chi_tiet_cd_id  BIGSERIAL PRIMARY KEY,
    ca_kham_id      BIGINT NOT NULL REFERENCES ca_kham(ca_kham_id) ON DELETE RESTRICT,
    dich_vu_cls_id  BIGINT NOT NULL REFERENCES dich_vu_cls(dich_vu_cls_id) ON DELETE RESTRICT,
    ktv_id          BIGINT REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    so_luong        INT NOT NULL DEFAULT 1 CHECK (so_luong > 0),
    don_gia         NUMERIC(12,2) NOT NULL CHECK (don_gia >= 0), -- giá chụp tại thời điểm chỉ định
    ket_qua         TEXT,
    ket_luan        TEXT,
    trang_thai      VARCHAR(20) NOT NULL DEFAULT 'CHO_THUC_HIEN' CHECK (trang_thai IN ('CHO_THUC_HIEN', 'DANG_THUC_HIEN', 'CO_KET_QUA', 'DA_HUY')),
    ly_do_huy       VARCHAR(255),
    UNIQUE (ca_kham_id, dich_vu_cls_id)
);
-- 12. Nhà cung cấp dược phẩm
CREATE TABLE nha_cung_cap (
    nha_cung_cap_id BIGSERIAL PRIMARY KEY,
    ma_ncc          VARCHAR(20) NOT NULL UNIQUE,
    ten_ncc         VARCHAR(150) NOT NULL,
    so_dien_thoai   VARCHAR(15),
    dia_chi         VARCHAR(255),
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

-- 13. Danh mục thuốc
CREATE TABLE thuoc (
    thuoc_id        BIGSERIAL PRIMARY KEY,
    ma_thuoc        VARCHAR(20) NOT NULL UNIQUE,
    ten_thuoc       VARCHAR(150) NOT NULL,
    hoat_chat       VARCHAR(150),
    don_vi_tinh     VARCHAR(30) NOT NULL,
    gia_ban         NUMERIC(12,2) NOT NULL CHECK (gia_ban >= 0),
    nguong_canh_bao INT NOT NULL DEFAULT 0 CHECK (nguong_canh_bao >= 0),
    thuoc_bhyt      BOOLEAN NOT NULL DEFAULT FALSE,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

-- 14. Phiếu nhập kho thuốc
CREATE TABLE phieu_nhap_kho (
    phieu_nhap_id   BIGSERIAL PRIMARY KEY,
    ma_phieu_nhap   VARCHAR(25) NOT NULL UNIQUE,
    nha_cung_cap_id BIGINT NOT NULL REFERENCES nha_cung_cap(nha_cung_cap_id) ON DELETE RESTRICT,
    nguoi_nhap_id   BIGINT NOT NULL REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    ngay_nhap       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ghi_chu         TEXT
);

-- 15. Lô thuốc (thực thể yếu của thuoc, gắn phiếu nhập)
CREATE TABLE lo_thuoc (
    lo_thuoc_id     BIGSERIAL PRIMARY KEY,
    thuoc_id        BIGINT NOT NULL REFERENCES thuoc(thuoc_id) ON DELETE RESTRICT,
    so_lo           VARCHAR(50) NOT NULL,
    ngay_san_xuat   DATE NOT NULL,
    han_su_dung     DATE NOT NULL,
   so_luong_ton    INT NOT NULL DEFAULT 0 CHECK (so_luong_ton >= 0),
    UNIQUE (thuoc_id, so_lo),
    CHECK (han_su_dung > ngay_san_xuat)
);

-- 16. Đơn thuốc điện tử
CREATE TABLE don_thuoc (
    don_thuoc_id    BIGSERIAL PRIMARY KEY,
    ma_don_thuoc    VARCHAR(25) NOT NULL UNIQUE,
    ca_kham_id      BIGINT NOT NULL REFERENCES ca_kham(ca_kham_id) ON DELETE RESTRICT,
    bac_si_id       BIGINT NOT NULL REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    duoc_si_xuat_id BIGINT REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    ngay_ke         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    thoi_gian_xuat  TIMESTAMPTZ,
    loi_dan         TEXT,
    trang_thai      VARCHAR(20) NOT NULL DEFAULT 'CHO_XUAT' CHECK (trang_thai IN ('CHO_XUAT', 'DA_XUAT', 'DA_HUY')),
    ly_do_huy       VARCHAR(255)
);

-- 17. Chi tiết đơn thuốc (mỗi thuốc tối đa 1 dòng trong 1 đơn, lưu giá chụp)
CREATE TABLE chi_tiet_don_thuoc (
    chi_tiet_dt_id  BIGSERIAL PRIMARY KEY,
    don_thuoc_id    BIGINT NOT NULL REFERENCES don_thuoc(don_thuoc_id) ON DELETE RESTRICT,
    thuoc_id        BIGINT NOT NULL REFERENCES thuoc(thuoc_id) ON DELETE RESTRICT,
    so_luong        INT NOT NULL CHECK (so_luong > 0),
    don_gia         NUMERIC(12,2) NOT NULL CHECK (don_gia >= 0),
    lieu_dung       VARCHAR(120) NOT NULL,
    so_ngay_dung    INT NOT NULL CHECK (so_ngay_dung > 0),
    cach_dung       VARCHAR(120) NOT NULL,
    UNIQUE (don_thuoc_id, thuoc_id)
);

-- 18. Chi tiết xuất kho theo lô FEFO (n-n giữa chi_tiet_don_thuoc và lo_thuoc)
CREATE TABLE chi_tiet_xuat_lo (
    chi_tiet_xl_id  BIGSERIAL PRIMARY KEY,
    chi_tiet_dt_id  BIGINT NOT NULL REFERENCES chi_tiet_don_thuoc(chi_tiet_dt_id) ON DELETE RESTRICT,
    lo_thuoc_id     BIGINT NOT NULL REFERENCES lo_thuoc(lo_thuoc_id) ON DELETE RESTRICT,
    so_luong_xuat   INT NOT NULL CHECK (so_luong_xuat > 0),
    UNIQUE (chi_tiet_dt_id, lo_thuoc_id)
);
-- 19. Hóa đơn viện phí (BR07, BR14)
CREATE TABLE hoa_don (
    hoa_don_id      BIGSERIAL PRIMARY KEY,
    ma_hoa_don      VARCHAR(25) NOT NULL UNIQUE,
    ca_kham_id      BIGINT NOT NULL REFERENCES ca_kham(ca_kham_id) ON DELETE RESTRICT,
    thu_ngan_id     BIGINT REFERENCES nhan_vien(nhan_vien_id) ON DELETE RESTRICT,
    tien_kham       NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (tien_kham >= 0),
    tien_cls        NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (tien_cls >= 0),
    tien_thuoc      NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (tien_thuoc >= 0),
    bhyt_chi_tra    NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (bhyt_chi_tra >= 0),
    tong_tien       NUMERIC(12,2) NOT NULL CHECK (tong_tien >= 0),
    trang_thai      VARCHAR(20) NOT NULL DEFAULT 'CHO_THANH_TOAN' CHECK (trang_thai IN ('CHO_THANH_TOAN', 'DA_THANH_TOAN', 'DA_HUY')),
    ngay_lap        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    ngay_thanh_toan TIMESTAMPTZ,
    ly_do_huy       VARCHAR(255),
    CHECK (tong_tien = tien_kham + tien_cls + tien_thuoc - bhyt_chi_tra)
);
-- BR14: mỗi ca khám có tối đa một hóa đơn còn hiệu lực (hóa đơn đã hủy không tính)
CREATE UNIQUE INDEX uq_hoa_don_ca_kham_hieu_luc
    ON hoa_don (ca_kham_id)
    WHERE trang_thai <> 'DA_HUY';

-- 20. Nhật ký kiểm toán JSONB (BR06, UC16)
CREATE TABLE audit_log (
    audit_log_id    BIGSERIAL PRIMARY KEY,
    ten_bang        VARCHAR(63) NOT NULL,
    ban_ghi_id      VARCHAR(64) NOT NULL,
    hanh_dong       VARCHAR(20) NOT NULL CHECK (hanh_dong IN ('INSERT', 'UPDATE', 'DELETE')),
    nguoi_thuc_hien BIGINT REFERENCES tai_khoan(tai_khoan_id) ON DELETE RESTRICT,
    thoi_diem       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    data_changes    JSONB NOT NULL
);


-- 15. Chi tiết phiếu nhập thuốc
CREATE TABLE chi_tiet_phieu_nhap (
    chi_tiet_phieu_nhap_id BIGSERIAL PRIMARY KEY,
    phieu_nhap_id BIGINT NOT NULL
        REFERENCES phieu_nhap_kho(phieu_nhap_id)
        ON DELETE RESTRICT,
       lo_thuoc_id BIGINT NOT NULL
        REFERENCES lo_thuoc(lo_thuoc_id)
        ON DELETE RESTRICT,
    so_luong_nhap INT NOT NULL
        CHECK (so_luong_nhap > 0),
    gia_nhap NUMERIC(12,2) NOT NULL
        CHECK (gia_nhap >= 0),

    UNIQUE (phieu_nhap_id, lo_thuoc_id)
);
