-- =====================================================================
-- DT01 – Hệ thống quản lý bệnh viện: 20 truy vấn nghiệp vụ (Q01 – Q20)
-- Nhóm 1 – Lớp 75DCHT23
--
-- Mỗi câu ghi: số thứ tự, câu hỏi nghiệp vụ, người viết, kỹ thuật.
-- Chạy trên dữ liệu mẫu (database/seed). Các câu có "hôm nay / tuần này /
-- tháng này" tính theo múi giờ của phiên làm việc, nên chạy trước:
--     SET TIME ZONE 'Asia/Ho_Chi_Minh';
-- =====================================================================
--
-- BẢNG ĐỐI CHIẾU 7 KỸ THUẬT BẮT BUỘC (yêu cầu chung, hạng mục 7)
-- ---------------------------------------------------------------------
--  #  Kỹ thuật                              Truy vấn dùng
--  1  JOIN từ 3 bảng trở lên                Q01, Q14 (thêm Q17, Q18)
--  2  OUTER JOIN                            Q04, Q05, Q17
--  3  GROUP BY + HAVING                     Q02, Q13
--  4  Truy vấn con tương quan               Q08, Q11
--  5  CTE và CTE đệ quy                     Q19 (CTE), Q06 (WITH RECURSIVE)
--  6  Window function                       Q09 (RANK), Q16 (SUM OVER), Q19 (LAG)
--  7  Phép chia / NOT EXISTS                Q15 (phép chia), Q03 (NOT EXISTS)
-- ---------------------------------------------------------------------
--
-- DANH SÁCH 20 TRUY VẤN
-- ---------------------------------------------------------------------
--  Q01  TV1  JOIN ≥ 3 bảng     Lịch hẹn hôm nay của từng bác sĩ
--  Q02  TV1  GROUP BY + HAVING Khoa có hơn N ca khám hoàn thành trong tháng
--  Q03  TV1  NOT EXISTS        Bệnh nhân đã có hồ sơ nhưng chưa từng khám
--  Q04  TV1  LEFT JOIN         Số ca khám tuần này của mọi bác sĩ (kể cả 0 ca)
--  Q05  TV2  LEFT JOIN         Bệnh nhân kèm thẻ BHYT còn hiệu lực
--  Q06  TV2  CTE đệ quy        Cây khoa – phòng kèm cấp độ
--  Q07  TV2  GROUP BY          Số bệnh nhân theo nhóm tuổi và giới tính
--  Q08  TV2  Con tương quan    Bệnh nhân khám nhiều hơn mức trung bình
--  Q09  TV3  Window (RANK)     Xếp hạng thuốc được kê nhiều nhất theo tháng
--  Q10  TV3  Hàm               Tồn khả dụng từng thuốc, cảnh báo sắp hết
--  Q11  TV3  Con tương quan    Ca khám có tiền thuốc cao hơn TB của cùng bác sĩ
--  Q12  TV3  JSONB             Đơn bị sửa số lượng trong tuần (cũ/mới)
--  Q13  TV4  GROUP BY + HAVING Thuốc có tồn còn hạn dưới ngưỡng cảnh báo
--  Q14  TV4  JOIN ≥ 3 bảng     Lô hết hạn trong 30 ngày tới (FEFO)
--  Q15  TV4  Phép chia         Nhà cung cấp đã cung cấp mọi thuốc BHYT
--  Q16  TV4  Window (SUM OVER) Số lượng nhập lũy kế theo tháng
--  Q17  TV5  OUTER JOIN        Bác sĩ có lịch trực nhưng không có lịch hẹn
--  Q18  TV5  GROUP BY ROLLUP   Doanh thu theo tháng và khoa, có dòng tổng
--  Q19  TV5  CTE + LAG         Doanh thu tháng so với tháng trước
--  Q20  TV5  GROUP BY          Tỉ lệ lịch hẹn bị hủy theo bác sĩ
-- ---------------------------------------------------------------------
-- Ai đổi kỹ thuật của câu mình viết thì sửa luôn hai bảng trên.
-- Mỗi người chỉ viết trong phần của mình để tránh xung đột khi merge.
-- =====================================================================


-- =====================================================================
-- PHẦN TV1 (Q01 – Q04) – Nguyễn Vân Anh
-- =====================================================================

-- Q01. Hôm nay mỗi bác sĩ có những lịch hẹn nào (bệnh nhân, khoa, ca, số thứ tự)?
-- Người viết: TV1 – Nguyễn Vân Anh | Kỹ thuật: JOIN ≥ 3 bảng
--   (lich_hen, benh_nhan, nhan_vien, khoa_phong)
SELECT
    nv.ma_nhan_vien,
    nv.ho_ten       AS bac_si,
    kp.ten_khoa,
    lh.ca_kham,
    lh.so_thu_tu,
    bn.ma_benh_nhan,
    bn.ho_ten       AS benh_nhan,
    lh.trang_thai
FROM lich_hen lh
JOIN benh_nhan  bn ON bn.benh_nhan_id  = lh.benh_nhan_id
JOIN nhan_vien  nv ON nv.nhan_vien_id  = lh.bac_si_id
JOIN khoa_phong kp ON kp.khoa_phong_id = lh.khoa_phong_id
WHERE lh.ngay_kham = CURRENT_DATE
  AND lh.trang_thai <> 'DA_HUY'
ORDER BY
    nv.ho_ten,
    CASE lh.ca_kham WHEN 'SANG' THEN 1 WHEN 'CHIEU' THEN 2 ELSE 3 END,
    lh.so_thu_tu;

-- Q02. Những khoa nào có hơn 50 ca khám hoàn thành trong tháng này?
-- Người viết: TV1 – Nguyễn Vân Anh | Kỹ thuật: GROUP BY + HAVING
--   N = 50: đổi số ở dòng HAVING khi cần.
--   Lọc theo khoảng thời gian (>= đầu tháng, < đầu tháng sau) để dùng được chỉ mục.
SELECT
    kp.ma_khoa,
    kp.ten_khoa,
    COUNT(*) AS so_ca_hoan_thanh
FROM ca_kham ck
JOIN khoa_phong kp ON kp.khoa_phong_id = ck.khoa_phong_id
WHERE ck.trang_thai = 'HOAN_THANH'
  AND ck.thoi_gian_kham >= date_trunc('month', CURRENT_DATE)
  AND ck.thoi_gian_kham <  date_trunc('month', CURRENT_DATE) + INTERVAL '1 month'
GROUP BY kp.khoa_phong_id, kp.ma_khoa, kp.ten_khoa
HAVING COUNT(*) > 50
ORDER BY so_ca_hoan_thanh DESC;

-- Q03. Bệnh nhân nào đã có hồ sơ nhưng chưa từng có ca khám nào?
-- Người viết: TV1 – Nguyễn Vân Anh | Kỹ thuật: NOT EXISTS
--   (lễ tân dùng để gọi nhắc bệnh nhân đăng ký mà chưa đến khám)
SELECT
    bn.ma_benh_nhan,
    bn.ho_ten,
    bn.so_dien_thoai,
    bn.ngay_tao::date AS ngay_dang_ky
FROM benh_nhan bn
WHERE NOT EXISTS (
    SELECT 1
    FROM ca_kham ck
    WHERE ck.benh_nhan_id = bn.benh_nhan_id
)
ORDER BY bn.ngay_tao;

-- Q04. Tuần này mỗi bác sĩ đã có bao nhiêu ca khám (kể cả bác sĩ chưa có ca nào)?
-- Người viết: TV1 – Nguyễn Vân Anh | Kỹ thuật: OUTER JOIN (LEFT JOIN) + GROUP BY
--   Điều kiện của ca_kham đặt trong ON, không đặt trong WHERE: nếu đặt trong
--   WHERE, các bác sĩ 0 ca bị loại và LEFT JOIN trở thành INNER JOIN.
--   COUNT(ck.ca_kham_id) đếm 0 cho bác sĩ không có ca (COUNT(*) sẽ ra 1).
SELECT
    nv.ma_nhan_vien,
    nv.ho_ten  AS bac_si,
    kp.ten_khoa,
    COUNT(ck.ca_kham_id)                                        AS so_ca_tuan_nay,
    COUNT(ck.ca_kham_id) FILTER (WHERE ck.trang_thai = 'HOAN_THANH') AS so_ca_hoan_thanh
FROM nhan_vien nv
JOIN tai_khoan  tk ON tk.nhan_vien_id  = nv.nhan_vien_id
JOIN vai_tro    vt ON vt.vai_tro_id    = tk.vai_tro_id
JOIN khoa_phong kp ON kp.khoa_phong_id = nv.khoa_phong_id
LEFT JOIN ca_kham ck
       ON ck.bac_si_id = nv.nhan_vien_id
      AND ck.trang_thai <> 'DA_HUY'
      AND ck.thoi_gian_kham >= date_trunc('week', CURRENT_DATE)
      AND ck.thoi_gian_kham <  date_trunc('week', CURRENT_DATE) + INTERVAL '7 days'
WHERE vt.ma_vai_tro = 'BAC_SI'
  AND nv.is_active
GROUP BY nv.nhan_vien_id, nv.ma_nhan_vien, nv.ho_ten, kp.ten_khoa
ORDER BY so_ca_tuan_nay DESC, nv.ho_ten;


-- =====================================================================
-- PHẦN TV2 (Q05 – Q08) – Nguyễn Thị Thùy Dung
-- =====================================================================
-- (TV2 viết Q05 – Q08 tại đây)


-- =====================================================================
-- PHẦN TV3 (Q09 – Q12) – Lương Tiến Dũng
-- =====================================================================
-- (TV3 viết Q09 – Q12 tại đây)


-- =====================================================================
-- PHẦN TV4 (Q13 – Q16) – Phùng Thị Minh Ánh
-- =====================================================================
-- (TV4 viết Q13 – Q16 tại đây)


-- =====================================================================
-- MẪU GHI MỘT CÂU TRUY VẤN (chép 3 dòng dưới khi viết câu mới, đổi số Q và nội dung)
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
