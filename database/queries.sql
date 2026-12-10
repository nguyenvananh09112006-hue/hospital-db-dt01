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
-- Q09. Mỗi tháng, 5 thuốc nào được kê nhiều nhất (theo tổng số lượng kê)?
-- Người viết: TV3 – Lương Tiến Dũng | Kỹ thuật: Window function RANK() OVER (PARTITION BY tháng)
--   Bỏ đơn DA_HUY. RANK cho các thuốc bằng tổng cùng hạng, nên một tháng có thể
--   ra hơn 5 dòng khi có đồng hạng ở hạng 5.
WITH thang_thuoc AS (
    SELECT date_trunc('month', d.ngay_ke)::DATE AS thang,
           t.thuoc_id, t.ma_thuoc, t.ten_thuoc,
           SUM(ct.so_luong) AS tong_so_luong
    FROM chi_tiet_don_thuoc ct
    JOIN don_thuoc d ON d.don_thuoc_id = ct.don_thuoc_id
    JOIN thuoc t     ON t.thuoc_id     = ct.thuoc_id
    WHERE d.trang_thai <> 'DA_HUY'
    GROUP BY date_trunc('month', d.ngay_ke), t.thuoc_id, t.ma_thuoc, t.ten_thuoc
)
SELECT thang, hang, ma_thuoc, ten_thuoc, tong_so_luong
FROM (
    SELECT tt.*,
           RANK() OVER (PARTITION BY tt.thang ORDER BY tt.tong_so_luong DESC) AS hang
    FROM thang_thuoc tt
) x
WHERE hang <= 5
ORDER BY thang DESC, hang, ten_thuoc;

-- Q10. Tồn khả dụng của từng thuốc là bao nhiêu, thuốc nào đã hết hoặc sắp hết?
-- Người viết: TV3 – Lương Tiến Dũng | Kỹ thuật: Gọi hàm fn_ton_kha_dung qua LATERAL, so với nguong_canh_bao
--   Tồn khả dụng = lô còn hạn − số lượng trong đơn CHO_XUAT (BR03, V3).
SELECT t.ma_thuoc,
       t.ten_thuoc,
       k.ton_kha_dung,
       t.nguong_canh_bao,
       CASE
           WHEN k.ton_kha_dung <= 0                 THEN 'HET_HANG'
           WHEN k.ton_kha_dung <= t.nguong_canh_bao THEN 'SAP_HET'
           ELSE 'DU'
       END AS canh_bao
FROM thuoc t
CROSS JOIN LATERAL (SELECT fn_ton_kha_dung(t.thuoc_id) AS ton_kha_dung) k
WHERE t.is_active
ORDER BY (k.ton_kha_dung - t.nguong_canh_bao), t.ten_thuoc;

-- Q11. Những ca khám nào có tiền thuốc cao hơn mức trung bình của chính bác sĩ khám ca đó?
-- Người viết: TV3 – Lương Tiến Dũng | Kỹ thuật: Truy vấn con tương quan (AVG của cùng bac_si_id)
--   Bỏ ca khám DA_HUY và đơn DA_HUY. Ca khám không kê thuốc tính tiền thuốc = 0
--   (vẫn là một ca của bác sĩ đó nên được tính vào mức trung bình).
WITH tien_thuoc_ca AS (
    SELECT ck.ca_kham_id, ck.ma_ca_kham, ck.bac_si_id,
           COALESCE(SUM(ct.so_luong * ct.don_gia), 0) AS tien_thuoc
    FROM ca_kham ck
    LEFT JOIN don_thuoc d ON d.ca_kham_id = ck.ca_kham_id AND d.trang_thai <> 'DA_HUY'
    LEFT JOIN chi_tiet_don_thuoc ct ON ct.don_thuoc_id = d.don_thuoc_id
    WHERE ck.trang_thai <> 'DA_HUY'
    GROUP BY ck.ca_kham_id, ck.ma_ca_kham, ck.bac_si_id
)
SELECT a.ma_ca_kham,
       nv.ho_ten AS bac_si,
       a.tien_thuoc,
       ROUND((SELECT AVG(b.tien_thuoc)
              FROM tien_thuoc_ca b
              WHERE b.bac_si_id = a.bac_si_id), 2) AS trung_binh_cua_bac_si
FROM tien_thuoc_ca a
JOIN nhan_vien nv ON nv.nhan_vien_id = a.bac_si_id
WHERE a.tien_thuoc > (SELECT AVG(b.tien_thuoc)
                      FROM tien_thuoc_ca b
                      WHERE b.bac_si_id = a.bac_si_id)
ORDER BY nv.ho_ten, a.tien_thuoc DESC;

-- Q12. Tuần này những đơn thuốc nào bị sửa số lượng thuốc, ai sửa, từ bao nhiêu thành bao nhiêu?
-- Người viết: TV3 – Lương Tiến Dũng | Kỹ thuật: JSONB (data_changes->'changed'->'so_luong'->>'old'/'new')
--   Đọc audit_log do trigger BR06 (V4) ghi; "tuần này" tính từ 0 giờ thứ Hai.
SELECT d.ma_don_thuoc,
       th.ten_thuoc,
       a.thoi_diem,
       COALESCE(nv.ho_ten || ' (' || tk.ten_dang_nhap || ')', 'Không xác định') AS nguoi_sua,
       (a.data_changes -> 'changed' -> 'so_luong' ->> 'old')::INT AS so_luong_cu,
       (a.data_changes -> 'changed' -> 'so_luong' ->> 'new')::INT AS so_luong_moi
FROM audit_log a
JOIN don_thuoc d ON d.don_thuoc_id = (a.data_changes -> 'old' ->> 'don_thuoc_id')::BIGINT
JOIN thuoc th    ON th.thuoc_id    = (a.data_changes -> 'old' ->> 'thuoc_id')::BIGINT
LEFT JOIN tai_khoan tk ON tk.tai_khoan_id = a.nguoi_thuc_hien
LEFT JOIN nhan_vien nv ON nv.nhan_vien_id = tk.nhan_vien_id
WHERE a.ten_bang  = 'chi_tiet_don_thuoc'
  AND a.hanh_dong = 'UPDATE'
  AND a.data_changes -> 'changed' -> 'so_luong' IS NOT NULL
  AND a.thoi_diem >= date_trunc('week', NOW())
ORDER BY a.thoi_diem DESC;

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
