package com.hospital;

import java.sql.CallableStatement;
import java.sql.Types;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * 4 ca kiểm thử tích hợp (JUnit 5 + Testcontainers PostgreSQL 18) cho yêu cầu riêng DT01 (TV3 - Issue #50):
 *   1. BR03: Kê đơn vượt tồn kho khả dụng bị chặn và hoàn tác toàn bộ giao dịch.
 *   2. BR06: Sửa đơn thuốc ghi audit_log JSONB đúng giá trị cũ/mới và truy vết được qua fn_lich_su_don.
 *   3. BR05: Đơn thuốc đã xuất (DA_XUAT) không được sửa hoặc xóa.
 *   4. BR11: Xuất kho FEFO trừ đúng lô hết hạn sớm nhất trước, bỏ qua lô đã hết hạn.
 */
class Dt01NghiepVuIntegrationTest extends AbstractIntegrationTest {

	@Autowired
	private JdbcTemplate jdbcTemplate;

	@Autowired
	private PlatformTransactionManager transactionManager;

	private Long khoaId;
	private Long bacSiId;
	private Long bacSiTaiKhoanId;
	private Long duocSiId;
	private Long benhNhanId;

	@BeforeEach
	void setUpBaseFixtures() {
		String suffix = UUID.randomUUID().toString().substring(0, 8).toUpperCase();

		khoaId = jdbcTemplate.queryForObject(
				"""
				INSERT INTO khoa_phong (ma_khoa, ten_khoa, loai_khoa)
				VALUES (?, 'Khoa Nội Test DT01', 'KHOA_LAM_SANG')
				RETURNING khoa_phong_id
				""",
				Long.class,
				"K_DT01_" + suffix
		);

		Long vaiTroBacSiId = jdbcTemplate.query(
				"SELECT vai_tro_id FROM vai_tro WHERE ma_vai_tro = 'BAC_SI'",
				(rs, rowNum) -> rs.getLong(1)
		).stream().findFirst().orElseGet(() -> jdbcTemplate.queryForObject(
				"""
				INSERT INTO vai_tro (ma_vai_tro, ten_vai_tro, db_role_name)
				VALUES ('BAC_SI', 'Bác sĩ', 'role_doctor')
				RETURNING vai_tro_id
				""",
				Long.class
		));

		bacSiId = jdbcTemplate.queryForObject(
				"""
				INSERT INTO nhan_vien (ma_nhan_vien, ho_ten, chuc_danh, khoa_phong_id)
				VALUES (?, 'BS. Kiểm Thử DT01', 'Bác sĩ điều trị', ?)
				RETURNING nhan_vien_id
				""",
				Long.class,
				"BS_DT01_" + suffix, khoaId
		);

		bacSiTaiKhoanId = jdbcTemplate.queryForObject(
				"""
				INSERT INTO tai_khoan (nhan_vien_id, vai_tro_id, ten_dang_nhap, mat_khau_hash, is_active)
				VALUES (?, ?, ?, '$2a$10$dummyhashfordt01integrationtest0000000000000000000000', TRUE)
				RETURNING tai_khoan_id
				""",
				Long.class,
				bacSiId, vaiTroBacSiId, "bs.dt01." + suffix.toLowerCase()
		);

		duocSiId = jdbcTemplate.queryForObject(
				"""
				INSERT INTO nhan_vien (ma_nhan_vien, ho_ten, chuc_danh, khoa_phong_id)
				VALUES (?, 'DS. Kiểm Thử DT01', 'Dược sĩ kho', ?)
				RETURNING nhan_vien_id
				""",
				Long.class,
				"DS_DT01_" + suffix, khoaId
		);

		benhNhanId = jdbcTemplate.queryForObject(
				"""
				INSERT INTO benh_nhan (ma_benh_nhan, ho_ten, ngay_sinh, gioi_tinh)
				VALUES (?, 'Nguyễn Văn Bệnh Nhân DT01', DATE '1995-04-20', 'NAM')
				RETURNING benh_nhan_id
				""",
				Long.class,
				"BN_DT01_" + suffix
		);
	}

	// -------------------------------------------------------------------------
	// Test 1: BR03 – Kê vượt tồn kho khả dụng bị chặn và hoàn tác toàn bộ đơn
	// -------------------------------------------------------------------------
	@Test
	@DisplayName("BR03: Kê đơn vượt tồn khả dụng bị chặn và hoàn tác toàn bộ đơn thuốc")
	void br03_keDonVuotTonKho_biChanVaHoanTac() {
		Long caKhamId = taoCaKhamDangKham();
		Long thuocId = taoThuoc("Paracetamol BR03");
		taoLoThuoc(thuocId, "LO-BR03-A", LocalDate.now().plusMonths(6), 5);

		Integer tonTruoc = jdbcTemplate.queryForObject(
				"SELECT fn_ton_kha_dung(?)", Integer.class, thuocId);
		assertThat(tonTruoc).isEqualTo(5);

		String dsThuocVuotTon = """
				[{"thuoc_id": %d, "so_luong": 8, "lieu_dung": "1 viên x 2 lần/ngày",
				  "so_ngay_dung": 4, "cach_dung": "Uống sau ăn"}]
				""".formatted(thuocId);

		assertThatThrownBy(() -> goiSpKeDon(caKhamId, bacSiId, dsThuocVuotTon, "Kê vượt tồn"))
				.isInstanceOf(DataAccessException.class)
				.hasMessageContaining("BR03:");

		// Giao dịch bị hoàn tác: không có đơn thuốc nào được lưu cho ca khám này
		Integer soDon = jdbcTemplate.queryForObject(
				"SELECT COUNT(*) FROM don_thuoc WHERE ca_kham_id = ?", Integer.class, caKhamId);
		assertThat(soDon).isZero();
	}

	// -------------------------------------------------------------------------
	// Test 2: BR06 – Sửa đơn ghi audit_log JSONB đúng giá trị cũ/mới
	// -------------------------------------------------------------------------
	@Test
	@DisplayName("BR06: Sửa số lượng đơn thuốc ghi audit_log JSONB đúng cũ/mới và truy được qua fn_lich_su_don")
	void br06_suaDonThuoc_ghiAuditLogJsonbDungCuMoi() {
		Long caKhamId = taoCaKhamDangKham();
		Long thuocId = taoThuoc("Amoxicillin BR06");
		taoLoThuoc(thuocId, "LO-BR06-A", LocalDate.now().plusMonths(12), 50);

		String dsThuoc = """
				[{"thuoc_id": %d, "so_luong": 3, "lieu_dung": "1 viên x 3 lần/ngày",
				  "so_ngay_dung": 1, "cach_dung": "Uống trước ăn"}]
				""".formatted(thuocId);

		Long donThuocId = goiSpKeDon(caKhamId, bacSiId, dsThuoc, "Kê ban đầu");
		assertThat(donThuocId).isNotNull();

		// Thực hiện UPDATE chi_tiet_don_thuoc trong giao dịch có app.current_user_id = bacSiTaiKhoanId
		TransactionTemplate tx = new TransactionTemplate(transactionManager);
		tx.executeWithoutResult(status -> {
			jdbcTemplate.execute(
					"SELECT set_config('app.current_user_id', '" + bacSiTaiKhoanId + "', true)");
			jdbcTemplate.update(
					"UPDATE chi_tiet_don_thuoc SET so_luong = 6 WHERE don_thuoc_id = ? AND thuoc_id = ?",
					donThuocId, thuocId);
		});

		// Kiểm tra bản ghi audit_log JSONB
		Map<String, Object> auditRow = jdbcTemplate.queryForMap(
				"""
				SELECT hanh_dong,
				       nguoi_thuc_hien,
				       (data_changes -> 'changed' -> 'so_luong' ->> 'old')::INT AS cu,
				       (data_changes -> 'changed' -> 'so_luong' ->> 'new')::INT AS moi
				FROM audit_log
				WHERE ten_bang = 'chi_tiet_don_thuoc'
				  AND data_changes -> 'old' ->> 'don_thuoc_id' = ?
				ORDER BY audit_log_id DESC
				LIMIT 1
				""",
				donThuocId.toString()
		);

		assertThat(auditRow.get("hanh_dong")).isEqualTo("UPDATE");
		assertThat(((Number) auditRow.get("nguoi_thuc_hien")).longValue()).isEqualTo(bacSiTaiKhoanId);
		assertThat(((Number) auditRow.get("cu")).intValue()).isEqualTo(3);
		assertThat(((Number) auditRow.get("moi")).intValue()).isEqualTo(6);

		// Kiểm tra hàm fn_lich_su_don trả về đúng trường so_luong từ 3 -> 6
		List<Map<String, Object>> lichSu = jdbcTemplate.queryForList(
				"SELECT ten_bang, hanh_dong, truong, gia_tri_cu, gia_tri_moi FROM fn_lich_su_don(?)",
				donThuocId
		);
		assertThat(lichSu).anySatisfy(row -> {
			assertThat(row.get("ten_bang")).isEqualTo("chi_tiet_don_thuoc");
			assertThat(row.get("hanh_dong")).isEqualTo("UPDATE");
			assertThat(row.get("truong")).isEqualTo("so_luong");
			assertThat(row.get("gia_tri_cu")).isEqualTo("3");
			assertThat(row.get("gia_tri_moi")).isEqualTo("6");
		});
	}

	// -------------------------------------------------------------------------
	// Test 3: BR05 – Đơn đã xuất (DA_XUAT) không được sửa hoặc xóa
	// -------------------------------------------------------------------------
	@Test
	@DisplayName("BR05: Đơn thuốc sau khi xuất kho (DA_XUAT) bị khóa vĩnh viễn, không sửa/xóa được")
	void br05_donDaXuat_khongDuocSuaHoacXoa() {
		Long caKhamId = taoCaKhamDangKham();
		Long thuocId = taoThuoc("Vitamin C BR05");
		taoLoThuoc(thuocId, "LO-BR05-A", LocalDate.now().plusMonths(8), 30);

		String dsThuoc = """
				[{"thuoc_id": %d, "so_luong": 4, "lieu_dung": "1 viên/ngày",
				  "so_ngay_dung": 4, "cach_dung": "Uống buổi sáng"}]
				""".formatted(thuocId);

		Long donThuocId = goiSpKeDon(caKhamId, bacSiId, dsThuoc, "Đơn chờ xuất");
		jdbcTemplate.update("CALL sp_xuat_kho_fefo(?, ?)", donThuocId, duocSiId);

		String trangThai = jdbcTemplate.queryForObject(
				"SELECT trang_thai FROM don_thuoc WHERE don_thuoc_id = ?", String.class, donThuocId);
		assertThat(trangThai).isEqualTo("DA_XUAT");

		// Cấm sửa tiêu đề đơn đã xuất
		assertThatThrownBy(() -> jdbcTemplate.update(
				"UPDATE don_thuoc SET loi_dan = 'Sửa trái phép' WHERE don_thuoc_id = ?", donThuocId))
				.isInstanceOf(DataAccessException.class)
				.hasMessageContaining("BR05:");

		// Cấm sửa dòng chi tiết của đơn đã xuất
		assertThatThrownBy(() -> jdbcTemplate.update(
				"UPDATE chi_tiet_don_thuoc SET so_luong = 10 WHERE don_thuoc_id = ?", donThuocId))
				.isInstanceOf(DataAccessException.class)
				.hasMessageContaining("BR05:");

		// Cấm xóa đơn đã xuất
		assertThatThrownBy(() -> jdbcTemplate.update(
				"DELETE FROM don_thuoc WHERE don_thuoc_id = ?", donThuocId))
				.isInstanceOf(DataAccessException.class)
				.hasMessageContaining("BR05:");
	}

	// -------------------------------------------------------------------------
	// Test 4: BR11 – Xuất kho FEFO trừ đúng lô hết hạn sớm nhất trước
	// -------------------------------------------------------------------------
	@Test
	@DisplayName("BR11: Xuất kho FEFO trừ hết lô hết hạn sớm trước, sang lô kế tiếp và bỏ qua lô đã hết hạn")
	void br11_xuatKhoFefo_truDungLoHetHanSomTruoc() {
		Long caKhamId = taoCaKhamDangKham();
		Long thuocId = taoThuoc("Omeprazole FEFO");

		// Lô hết hạn (không được đụng tới)
		Long loHetHanId = taoLoThuoc(thuocId, "LO-FEFO-EXPIRED", LocalDate.now().minusDays(2), 100);
		// Lô A hết hạn sớm hơn (tồn 5 -> phải trừ hết về 0)
		Long loSomId = taoLoThuoc(thuocId, "LO-FEFO-A", LocalDate.now().plusDays(30), 5);
		// Lô B hết hạn muộn hơn (tồn 20 -> trừ phần còn lại 7 -> còn 13)
		Long loMuonId = taoLoThuoc(thuocId, "LO-FEFO-B", LocalDate.now().plusDays(180), 20);

		String dsThuoc = """
				[{"thuoc_id": %d, "so_luong": 12, "lieu_dung": "1 viên x 2 lần/ngày",
				  "so_ngay_dung": 6, "cach_dung": "Uống trước ăn 30 phút"}]
				""".formatted(thuocId);

		Long donThuocId = goiSpKeDon(caKhamId, bacSiId, dsThuoc, "Kê 12 viên kiểm tra FEFO");
		jdbcTemplate.update("CALL sp_xuat_kho_fefo(?, ?)", donThuocId, duocSiId);

		// Kiểm tra tồn kho của từng lô sau khi xuất
		Integer tonLoHetHan = jdbcTemplate.queryForObject(
				"SELECT so_luong_ton FROM lo_thuoc WHERE lo_thuoc_id = ?", Integer.class, loHetHanId);
		Integer tonLoSom = jdbcTemplate.queryForObject(
				"SELECT so_luong_ton FROM lo_thuoc WHERE lo_thuoc_id = ?", Integer.class, loSomId);
		Integer tonLoMuon = jdbcTemplate.queryForObject(
				"SELECT so_luong_ton FROM lo_thuoc WHERE lo_thuoc_id = ?", Integer.class, loMuonId);

		assertThat(tonLoHetHan).isEqualTo(100);
		assertThat(tonLoSom).isZero();
		assertThat(tonLoMuon).isEqualTo(13);

		// Kiểm tra chi_tiet_xuat_lo ghi đúng 2 dòng phân bổ (A=5, B=7)
		List<Map<String, Object>> dongXuat = jdbcTemplate.queryForList(
				"""
				SELECT xl.lo_thuoc_id, xl.so_luong_xuat
				FROM chi_tiet_xuat_lo xl
				JOIN chi_tiet_don_thuoc ct ON ct.chi_tiet_dt_id = xl.chi_tiet_dt_id
				WHERE ct.don_thuoc_id = ?
				ORDER BY xl.chi_tiet_xl_id
				""",
				donThuocId
		);
		assertThat(dongXuat).hasSize(2);
		assertThat(((Number) dongXuat.get(0).get("lo_thuoc_id")).longValue()).isEqualTo(loSomId);
		assertThat(((Number) dongXuat.get(0).get("so_luong_xuat")).intValue()).isEqualTo(5);
		assertThat(((Number) dongXuat.get(1).get("lo_thuoc_id")).longValue()).isEqualTo(loMuonId);
		assertThat(((Number) dongXuat.get(1).get("so_luong_xuat")).intValue()).isEqualTo(7);

		// Kiểm tra trạng thái đơn và dược sĩ xuất
		Map<String, Object> don = jdbcTemplate.queryForMap(
				"SELECT trang_thai, duoc_si_xuat_id, thoi_gian_xuat FROM don_thuoc WHERE don_thuoc_id = ?",
				donThuocId
		);
		assertThat(don.get("trang_thai")).isEqualTo("DA_XUAT");
		assertThat(((Number) don.get("duoc_si_xuat_id")).longValue()).isEqualTo(duocSiId);
		assertThat(don.get("thoi_gian_xuat")).isNotNull();
	}

	// -------------------------------------------------------------------------
	// Các hàm tiện ích tạo dữ liệu test cô lập
	// -------------------------------------------------------------------------
	private Long taoCaKhamDangKham() {
		String suffix = UUID.randomUUID().toString().substring(0, 8).toUpperCase();
		return jdbcTemplate.queryForObject(
				"""
				INSERT INTO ca_kham (ma_ca_kham, benh_nhan_id, bac_si_id, khoa_phong_id, trang_thai, tien_kham)
				VALUES (?, ?, ?, ?, 'DANG_KHAM', 150000.00)
				RETURNING ca_kham_id
				""",
				Long.class,
				"CK_DT01_" + suffix, benhNhanId, bacSiId, khoaId
		);
	}

	private Long taoThuoc(String tenThuoc) {
		String suffix = UUID.randomUUID().toString().substring(0, 8).toUpperCase();
		return jdbcTemplate.queryForObject(
				"""
				INSERT INTO thuoc (ma_thuoc, ten_thuoc, hoat_chat, don_vi_tinh, gia_ban, nguong_canh_bao, thuoc_bhyt, is_active)
				VALUES (?, ?, 'Hoạt chất test', 'Viên', 2500.00, 10, TRUE, TRUE)
				RETURNING thuoc_id
				""",
				Long.class,
				"T_DT01_" + suffix, tenThuoc + " " + suffix
		);
	}

	private Long taoLoThuoc(Long thuocId, String soLoPrefix, LocalDate hanSuDung, int soLuongTon) {
		String suffix = UUID.randomUUID().toString().substring(0, 6).toUpperCase();
		return jdbcTemplate.queryForObject(
				"""
				INSERT INTO lo_thuoc (thuoc_id, so_lo, ngay_san_xuat, han_su_dung, so_luong_ton)
				VALUES (?, ?, ?, ?, ?)
				RETURNING lo_thuoc_id
				""",
				Long.class,
				thuocId, soLoPrefix + "-" + suffix, LocalDate.now().minusMonths(2), hanSuDung, soLuongTon
		);
	}

	private Long goiSpKeDon(Long caKhamId, Long bacSiId, String dsThuocJson, String loiDan) {
		return jdbcTemplate.execute(
				con -> {
					CallableStatement cs = con.prepareCall("CALL sp_ke_don(?, ?, ?::jsonb, ?, ?)");
					cs.setLong(1, caKhamId);
					cs.setLong(2, bacSiId);
					cs.setString(3, dsThuocJson);
					cs.setString(4, loiDan);
					cs.registerOutParameter(5, Types.BIGINT);
					cs.setNull(5, Types.BIGINT);
					return cs;
				},
				(CallableStatement cs) -> {
					cs.execute();
					long id = cs.getLong(5);
					return cs.wasNull() ? null : id;
				}
		);
	}
}
