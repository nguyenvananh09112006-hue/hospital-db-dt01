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
