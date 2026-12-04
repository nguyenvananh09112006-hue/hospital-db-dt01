# ERD – Hệ thống quản lý bệnh viện (DT01)

ERD được sinh tự động bằng DBeaver từ `database/migrations/V1__init_schema.sql`
(21 bảng, 32 khóa ngoại, tất cả ON DELETE RESTRICT).

## Ghi chú các ràng buộc ERD không hiển thị đúng

| Quan hệ / ràng buộc | DBeaver hiển thị | Ý nghĩa thực tế |
| --- | --- | --- |
| `ca_kham` – `hoa_don` | 1 – 1 | 1 – n: một ca khám có thể có nhiều hóa đơn, nhưng tối đa 1 hóa đơn `trang_thai <> 'DA_HUY'` (BR14, partial unique index `uq_hoa_don_ca_kham_hieu_luc`) |
| `nhan_vien` – `tai_khoan` | 1 – 1 | 1 – 0..1: nhân viên có thể chưa được cấp tài khoản (`tai_khoan.nhan_vien_id` UNIQUE) |
| `lich_hen` – `ca_kham` | 0..1 – 1 | 0..1 – 0..1: lịch hẹn bị hủy thì không thành ca khám; khám không hẹn thì `lich_hen_id` NULL |
| BR01 trên `lich_hen` | không hiện | UNIQUE (bac_si_id, ngay_kham, ca_kham, so_thu_tu) khi `trang_thai <> 'DA_HUY'` |

## UNIQUE nhiều cột
- `chi_tiet_don_thuoc (don_thuoc_id, thuoc_id)`
- `chi_tiet_xuat_lo (chi_tiet_dt_id, lo_thuoc_id)`
- `chi_tiet_phieu_nhap (phieu_nhap_id, lo_thuoc_id)`
- `chi_tiet_chi_dinh (ca_kham_id, dich_vu_cls_id)`
- `lo_thuoc (thuoc_id, so_lo)`
- `lich_truc (nhan_vien_id, ngay_truc, ca_truc)`
