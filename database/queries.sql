
-- ==========================================
-- Q05 - LEFT JOIN
-- Danh sach benh nhan va the BHYT con hieu luc
-- Ke ca benh nhan khong co the BHYT
-- ==========================================

SELECT
    bn.benh_nhan_id,
    bn.ma_benh_nhan,
    bn.ho_ten,
    bhyt.ma_bhyt,
    bhyt.muc_huong,
    bhyt.tu_ngay,
    bhyt.den_ngay
FROM benh_nhan bn
LEFT JOIN the_bhyt bhyt
    ON bn.benh_nhan_id = bhyt.benh_nhan_id
    AND bhyt.is_active = TRUE
    AND CURRENT_DATE BETWEEN bhyt.tu_ngay AND bhyt.den_ngay
ORDER BY bn.benh_nhan_id;


-- ==========================================
-- Q06 - CTE DE QUY
-- Cay khoa/phong tu khoa goc den phong con
-- ==========================================

WITH RECURSIVE cay_khoa_phong AS (
    SELECT
        khoa_phong_id,
        ma_khoa,
        ten_khoa,
        parent_id,
        0 AS cap_do
    FROM khoa_phong
    WHERE parent_id IS NULL

    UNION ALL

    SELECT
        kp.khoa_phong_id,
        kp.ma_khoa,
        kp.ten_khoa,
        kp.parent_id,
        cay.cap_do + 1
    FROM khoa_phong kp
    JOIN cay_khoa_phong cay
        ON kp.parent_id = cay.khoa_phong_id
)
SELECT
    khoa_phong_id,
    ma_khoa,
    ten_khoa,
    parent_id,
    cap_do
FROM cay_khoa_phong
ORDER BY cap_do, khoa_phong_id;


-- ==========================================
-- Q07 - GROUP BY
-- Thong ke benh nhan theo nhom tuoi va gioi tinh
-- ==========================================

WITH thong_ke_tuoi AS (
    SELECT
        benh_nhan_id,
        gioi_tinh,
        EXTRACT(YEAR FROM AGE(CURRENT_DATE, ngay_sinh))::INT AS tuoi
    FROM benh_nhan
)
SELECT
    CASE
        WHEN tuoi < 18 THEN 'Duoi 18 tuoi'
        WHEN tuoi BETWEEN 18 AND 35 THEN '18 - 35 tuoi'
        WHEN tuoi BETWEEN 36 AND 60 THEN '36 - 60 tuoi'
        ELSE 'Tren 60 tuoi'
    END AS nhom_tuoi,
    gioi_tinh,
    COUNT(*) AS so_benh_nhan
FROM thong_ke_tuoi
GROUP BY
    CASE
        WHEN tuoi < 18 THEN 'Duoi 18 tuoi'
        WHEN tuoi BETWEEN 18 AND 35 THEN '18 - 35 tuoi'
        WHEN tuoi BETWEEN 36 AND 60 THEN '36 - 60 tuoi'
        ELSE 'Tren 60 tuoi'
    END,
    gioi_tinh
ORDER BY nhom_tuoi, gioi_tinh;


-- ==========================================
-- Q08 - SUBQUERY CO TUONG QUAN
-- Benh nhan co so lan kham cao hon trung binh
-- ==========================================

SELECT
    bn.benh_nhan_id,
    bn.ma_benh_nhan,
    bn.ho_ten,
    (
        SELECT COUNT(*)
        FROM ca_kham ck
        WHERE ck.benh_nhan_id = bn.benh_nhan_id
    ) AS so_lan_kham
FROM benh_nhan bn
WHERE
    (
        SELECT COUNT(*)
        FROM ca_kham ck
        WHERE ck.benh_nhan_id = bn.benh_nhan_id
    )
    >
    (
        SELECT AVG(thong_ke.so_lan_kham)
        FROM (
            SELECT
                bn2.benh_nhan_id,
                COUNT(ck2.ca_kham_id) AS so_lan_kham
            FROM benh_nhan bn2
            LEFT JOIN ca_kham ck2
                ON bn2.benh_nhan_id = ck2.benh_nhan_id
            GROUP BY bn2.benh_nhan_id
        ) AS thong_ke
    )
ORDER BY so_lan_kham DESC;

SELECT COUNT(*) AS tong_benh_nhan
FROM benh_nhan;

SELECT COUNT(*) AS tong_luot_kham
FROM ca_kham;

SELECT
    (SELECT COUNT(*) FROM benh_nhan) AS so_benh_nhan,
    (SELECT COUNT(*) FROM ca_kham) AS so_ca_kham;

SELECT
    (SELECT COUNT(*) FROM nhan_vien) AS so_nhan_vien,
    (SELECT COUNT(*) FROM khoa_phong) AS so_khoa_phong,
    (SELECT COUNT(*) FROM lich_hen) AS so_lich_hen,
    (SELECT COUNT(*) FROM ca_kham) AS so_ca_kham;