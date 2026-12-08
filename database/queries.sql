-- =====================================================================
-- DT01 – Quản lý bệnh viện: truy vấn nghiệp vụ (≥ 20 câu)
-- Mỗi câu ghi: số thứ tự, câu hỏi nghiệp vụ, người viết, loại kỹ thuật.
-- =====================================================================

-- Q01. <Câu hỏi nghiệp vụ>
-- Người viết: TVx | Kỹ thuật: JOIN >= 3 bảng
-- SELECT ...;

-- =====================================================================
-- PHẦN TV5 (Q17 – Q20) – Đinh Tuấn Cường
-- =====================================================================

-- Q17. Liệt kê các bác sĩ có lịch trực trong tuần hiện tại nhưng không có lịch hẹn nào (không tính lịch hẹn đã hủy).
-- Người viết: TV5 – Đinh Tuấn Cường | Kỹ thuật: OUTER JOIN (LEFT JOIN)
SELECT
    nv.nhan_vien_id,
    nv.ma_nhan_vien,
    nv.ho_ten,
    kp.ten_khoa,
    COUNT(DISTINCT lt.lich_truc_id) AS so_ca_truc_trong_tuan
FROM lich_truc lt
JOIN nhan_vien nv ON nv.nhan_vien_id = lt.nhan_vien_id
JOIN khoa_phong kp ON kp.khoa_phong_id = nv.khoa_phong_id
JOIN tai_khoan tk ON tk.nhan_vien_id = nv.nhan_vien_id
JOIN vai_tro vt ON vt.vai_tro_id = tk.vai_tro_id
LEFT JOIN lich_hen lh
       ON lh.bac_si_id = nv.nhan_vien_id
      AND lh.ngay_kham >= date_trunc('week', CURRENT_DATE)::DATE
      AND lh.ngay_kham < (date_trunc('week', CURRENT_DATE) + INTERVAL '7 days')::DATE
      AND lh.trang_thai <> 'DA_HUY'
WHERE vt.ma_vai_tro = 'BAC_SI'
  AND lt.ngay_truc >= date_trunc('week', CURRENT_DATE)::DATE
  AND lt.ngay_truc < (date_trunc('week', CURRENT_DATE) + INTERVAL '7 days')::DATE
  AND lh.lich_hen_id IS NULL
GROUP BY nv.nhan_vien_id, nv.ma_nhan_vien, nv.ho_ten, kp.ten_khoa
ORDER BY nv.ma_nhan_vien;

-- Q18. Thống kê doanh thu các hóa đơn đã thanh toán theo từng tháng và từng khoa, kèm dòng tổng theo tháng và tổng toàn bệnh viện.
-- Người viết: TV5 – Đinh Tuấn Cường | Kỹ thuật: GROUP BY ROLLUP
SELECT
    CASE
        WHEN GROUPING(TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM')) = 1 THEN 'TỔNG CỘNG'
        ELSE TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM')
    END AS thang,
    CASE
        WHEN GROUPING(TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM')) = 1 THEN 'Tất cả khoa'
        WHEN GROUPING(kp.ten_khoa) = 1 THEN 'Tổng trong tháng'
        ELSE kp.ten_khoa
    END AS ten_khoa,
    COUNT(hd.hoa_don_id) AS so_hoa_don,
    SUM(hd.tong_tien) AS tong_doanh_thu
FROM hoa_don hd
JOIN ca_kham ck ON ck.ca_kham_id = hd.ca_kham_id
JOIN khoa_phong kp ON kp.khoa_phong_id = ck.khoa_phong_id
WHERE hd.trang_thai = 'DA_THANH_TOAN'
GROUP BY ROLLUP (
    TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM'),
    kp.ten_khoa
)
ORDER BY
    GROUPING(TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM')),
    TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM'),
    GROUPING(kp.ten_khoa),
    kp.ten_khoa;

-- Q19. So sánh doanh thu hóa đơn đã thanh toán của mỗi tháng với tháng liền trước (chênh lệch và tỷ lệ tăng trưởng %).
-- Người viết: TV5 – Đinh Tuấn Cường | Kỹ thuật: CTE (WITH) + Window Function (LAG)
WITH doanh_thu_thang AS (
    SELECT
        TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM') AS thang,
        COUNT(hd.hoa_don_id) AS so_hoa_don,
        SUM(hd.tong_tien) AS doanh_thu
    FROM hoa_don hd
    WHERE hd.trang_thai = 'DA_THANH_TOAN'
    GROUP BY TO_CHAR(COALESCE(hd.ngay_thanh_toan, hd.ngay_lap), 'YYYY-MM')
)
SELECT
    thang,
    so_hoa_don,
    doanh_thu,
    LAG(doanh_thu) OVER (ORDER BY thang) AS doanh_thu_thang_truoc,
    doanh_thu - LAG(doanh_thu) OVER (ORDER BY thang) AS chenh_lech,
    ROUND(
        100.0 * (doanh_thu - LAG(doanh_thu) OVER (ORDER BY thang))
        / NULLIF(LAG(doanh_thu) OVER (ORDER BY thang), 0),
        2
    ) AS ty_le_tang_truong_pct
FROM doanh_thu_thang
ORDER BY thang;

-- Q20. Tính tỷ lệ lịch hẹn bị hủy theo từng bác sĩ để đánh giá mức độ hủy lịch và phân bổ nguồn lực.
-- Người viết: TV5 – Đinh Tuấn Cường | Kỹ thuật: GROUP BY + Aggregate FILTER
SELECT
    bs.nhan_vien_id,
    bs.ma_nhan_vien,
    bs.ho_ten AS ten_bac_si,
    kp.ten_khoa,
    COUNT(lh.lich_hen_id) AS tong_lich_hen,
    COUNT(lh.lich_hen_id) FILTER (WHERE lh.trang_thai = 'DA_HUY') AS so_lich_huy,
    ROUND(
        100.0 * COUNT(lh.lich_hen_id) FILTER (WHERE lh.trang_thai = 'DA_HUY')
        / NULLIF(COUNT(lh.lich_hen_id), 0),
        2
    ) AS ty_le_huy_pct
FROM lich_hen lh
JOIN nhan_vien bs ON bs.nhan_vien_id = lh.bac_si_id
JOIN khoa_phong kp ON kp.khoa_phong_id = bs.khoa_phong_id
GROUP BY bs.nhan_vien_id, bs.ma_nhan_vien, bs.ho_ten, kp.ten_khoa
ORDER BY ty_le_huy_pct DESC, tong_lich_hen DESC;
