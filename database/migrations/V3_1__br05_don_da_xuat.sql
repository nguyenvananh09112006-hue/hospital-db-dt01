-- =====================================================================
-- V3_1 – BR05: Bất biến đơn thuốc đã xuất
-- Người viết: TV1 – Nguyễn Vân Anh (hỗ trợ TV3, issue #26)
--
-- Quy tắc (đặc tả mục BR05): khi đơn đã chuyển sang DA_XUAT thì bị khóa
-- vĩnh viễn:
--   - cấm UPDATE, DELETE trên don_thuoc của đơn đó;
--   - cấm INSERT, UPDATE, DELETE trên chi_tiet_don_thuoc của đơn đó.
-- Bước chuyển CHO_XUAT → DA_XUAT (dược sĩ xuất thuốc) vẫn được phép, vì
-- lúc đó trạng thái CŨ (OLD) còn là CHO_XUAT.
--
-- Flyway chạy theo thứ tự phiên bản 3 → 3.1 → 4, nên file này phải được
-- merge SAU khi V3 của TV3 đã vào main.
--
-- Tên trigger bắt đầu bằng "trg_br05_" để chạy TRƯỚC "trg_chan_ke_vuot_ton"
-- (PostgreSQL chạy các trigger cùng loại theo thứ tự tên): sửa số lượng của
-- đơn đã xuất sẽ báo lỗi BR05, không đi vào bước tính tồn kho của BR03.
-- =====================================================================

-- 1. Trên bảng don_thuoc: chặn sửa, xóa đơn đã xuất
CREATE OR REPLACE FUNCTION fn_br05_chan_sua_don_da_xuat()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.trang_thai = 'DA_XUAT' THEN
        RAISE EXCEPTION 'BR05: Đơn % đã xuất thuốc, không được sửa hoặc xóa', OLD.ma_don_thuoc;
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_br05_don_thuoc
    BEFORE UPDATE OR DELETE ON don_thuoc
    FOR EACH ROW
    EXECUTE FUNCTION fn_br05_chan_sua_don_da_xuat();

-- 2. Trên bảng chi_tiet_don_thuoc: chặn thêm, sửa, xóa dòng của đơn đã xuất
CREATE OR REPLACE FUNCTION fn_br05_chan_sua_chi_tiet_don_da_xuat()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_trang_thai don_thuoc.trang_thai%TYPE;
    v_ma_don     don_thuoc.ma_don_thuoc%TYPE;
BEGIN
    -- Đơn chứa dòng cũ (khi sửa, xóa). FOR SHARE: nếu dược sĩ đang xuất đơn này
    -- (đã khóa dòng don_thuoc) thì chờ giao dịch đó xong rồi đọc trạng thái mới nhất.
    IF TG_OP IN ('UPDATE', 'DELETE') THEN
        SELECT trang_thai, ma_don_thuoc
          INTO v_trang_thai, v_ma_don
          FROM don_thuoc
         WHERE don_thuoc_id = OLD.don_thuoc_id
           FOR SHARE;

        IF v_trang_thai = 'DA_XUAT' THEN
            RAISE EXCEPTION 'BR05: Đơn % đã xuất thuốc, không được thêm, sửa hoặc xóa thuốc trong đơn', v_ma_don;
        END IF;
    END IF;

    -- Đơn nhận dòng mới (khi thêm, hoặc khi sửa chuyển dòng sang đơn khác)
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        SELECT trang_thai, ma_don_thuoc
          INTO v_trang_thai, v_ma_don
          FROM don_thuoc
         WHERE don_thuoc_id = NEW.don_thuoc_id
           FOR SHARE;

        IF v_trang_thai = 'DA_XUAT' THEN
            RAISE EXCEPTION 'BR05: Đơn % đã xuất thuốc, không được thêm, sửa hoặc xóa thuốc trong đơn', v_ma_don;
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    END IF;
    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_br05_chi_tiet_don_thuoc
    BEFORE INSERT OR UPDATE OR DELETE ON chi_tiet_don_thuoc
    FOR EACH ROW
    EXECUTE FUNCTION fn_br05_chan_sua_chi_tiet_don_da_xuat();
