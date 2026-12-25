-- =====================================================================
-- V9__chi_muc_kho_va_audit.sql (Tuần 4 - TV3, Issue #50)
-- Tác giả: TV3 – Lương Tiến Dũng
-- Mục đích: Bổ sung 3 chỉ mục tối ưu hiệu năng cho kho thuốc và audit JSONB:
--   1. Covering index trên lo_thuoc cho fn_ton_kha_dung (Q10) & xuất kho FEFO (BR11)
--   2. Covering index trên chi_tiet_don_thuoc cho tính tạm giữ (BR03) & thống kê Q09
--   3. Chỉ mục GIN (jsonb_path_ops) trên audit_log.data_changes cho lọc JSONB (Q12)
--
-- Kiểm tra trùng tên với V4__audit_log.sql:
--   V4 đã tạo: idx_audit_log_truy_vet, idx_audit_log_ct_don_thuoc.
--   Các chỉ mục dưới đây dùng tên mới hoàn toàn và có IF NOT EXISTS.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Covering Index trên lo_thuoc (thuoc_id, han_su_dung) INCLUDE (so_luong_ton)
--    Lý do:
--    - Hàm fn_ton_kha_dung(p_thuoc_id) (V3, dùng trong Q10 và BR03) lọc theo
--      WHERE thuoc_id = ? AND han_su_dung > CURRENT_DATE và tính SUM(so_luong_ton).
--    - Thủ tục sp_xuat_kho_fefo (V6, BR11) lọc theo thuoc_id, han_su_dung > CURRENT_DATE
--      và sắp xếp ORDER BY han_su_dung để chọn lô hết hạn sớm nhất.
--    - Đưa so_luong_ton vào mệnh đề INCLUDE giúp PostgreSQL thực hiện
--      Index Only Scan (không cần truy cập heap table lo_thuoc), giảm mạnh buffers.
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_lo_thuoc_fefo_covering
    ON lo_thuoc (thuoc_id, han_su_dung)
    INCLUDE (so_luong_ton);

COMMENT ON INDEX idx_lo_thuoc_fefo_covering IS
    'Covering index tối ưu fn_ton_kha_dung (Q10/BR03) và truy vấn FEFO trong sp_xuat_kho_fefo (BR11).';

-- ---------------------------------------------------------------------
-- 2. Covering Index trên chi_tiet_don_thuoc (thuoc_id) INCLUDE (don_thuoc_id, so_luong)
--    Lý do:
--    - Hàm fn_ton_kha_dung(p_thuoc_id) (V3, dùng trong Q10 và BR03) cộng tổng
--      so_luong tạm giữ bằng cách lọc chi_tiet_don_thuoc.thuoc_id = p_thuoc_id
--      rồi JOIN don_thuoc theo don_thuoc_id để lọc trang_thai = ''CHO_XUAT''.
--    - Truy vấn Q09 (top 5 thuốc kê nhiều nhất theo tháng) cũng nhóm theo thuoc_id,
--      JOIN don_thuoc theo don_thuoc_id và tính SUM(so_luong).
--    - INCLUDE (don_thuoc_id, so_luong) cho phép Index Only Scan trên chi_tiet_don_thuoc
--      mà không phải đọc từng trang dữ liệu gốc của bảng chi tiết.
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_ct_don_thuoc_tam_giu_covering
    ON chi_tiet_don_thuoc (thuoc_id)
    INCLUDE (don_thuoc_id, so_luong);

COMMENT ON INDEX idx_ct_don_thuoc_tam_giu_covering IS
    'Covering index tối ưu tính số lượng tạm giữ trong fn_ton_kha_dung (BR03/Q10) và thống kê Q09.';

-- ---------------------------------------------------------------------
-- 3. Chỉ mục GIN trên audit_log.data_changes (jsonb_path_ops)
--    Lý do:
--    - Bảng audit_log lưu thay đổi dưới dạng JSONB {old, new, changed} (BR06, V4).
--    - Truy vấn Q12 và các truy vấn kiểm toán lọc sâu theo khóa/giá trị bên trong
--      data_changes (ví dụ: data_changes @? ''$.changed.so_luong'' hoặc toán tử @>).
--    - Dùng operator class jsonb_path_ops vì kích thước chỉ mục nhỏ hơn ~2–3 lần
--      và tìm kiếm đường dẫn/chứa (@>, @?, @@) nhanh hơn jsonb_ops mặc định.
-- ---------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_audit_log_data_changes_gin
    ON audit_log USING gin (data_changes jsonb_path_ops);

COMMENT ON INDEX idx_audit_log_data_changes_gin IS
    'Chỉ mục GIN (jsonb_path_ops) tối ưu truy vấn lọc trên cột JSONB data_changes của audit_log (Q12/BR06).';
