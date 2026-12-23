package com.hospital;

import java.math.BigDecimal;
import java.nio.charset.StandardCharsets;
import java.time.LocalDate;
import java.util.List;

import com.hospital.dto.BatDauKhamRequest;
import com.hospital.dto.KeDonRequest;
import com.hospital.dto.LapHoaDonRequest;
import com.hospital.dto.LoginRequest;
import com.hospital.dto.SuaDonThuocRequest;
import com.hospital.dto.ThuocKeItem;
import com.hospital.entity.BenhNhan;
import com.hospital.entity.CaKham;
import com.hospital.entity.ChiTietDonThuoc;
import com.hospital.entity.DonThuoc;
import com.hospital.entity.KhoaPhong;
import com.hospital.entity.LoThuoc;
import com.hospital.entity.NhanVien;
import com.hospital.entity.TaiKhoan;
import com.hospital.entity.TheBhyt;
import com.hospital.entity.Thuoc;
import com.hospital.entity.VaiTro;
import com.hospital.repository.BenhNhanRepository;
import com.hospital.repository.CaKhamRepository;
import com.hospital.repository.ChiTietDonThuocRepository;
import com.hospital.repository.DonThuocRepository;
import com.hospital.repository.KhoaPhongRepository;
import com.hospital.repository.LoThuocRepository;
import com.hospital.repository.NhanVienRepository;
import com.hospital.repository.TaiKhoanRepository;
import com.hospital.repository.TheBhytRepository;
import com.hospital.repository.ThuocRepository;
import com.hospital.repository.VaiTroRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.core.io.ClassPathResource;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.hamcrest.Matchers.startsWith;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@AutoConfigureMockMvc
class SecurityAndBusinessRulesIntegrationTest extends AbstractIntegrationTest {

	@Autowired
	private MockMvc mockMvc;

	@Autowired
	private ObjectMapper objectMapper;

	@Autowired
	private JdbcTemplate jdbcTemplate;

	@Autowired
	private PasswordEncoder passwordEncoder;

	@Autowired
	private KhoaPhongRepository khoaPhongRepository;

	@Autowired
	private VaiTroRepository vaiTroRepository;

	@Autowired
	private NhanVienRepository nhanVienRepository;

	@Autowired
	private TaiKhoanRepository taiKhoanRepository;

	@Autowired
	private BenhNhanRepository benhNhanRepository;

	@Autowired
	private CaKhamRepository caKhamRepository;

	@Autowired
	private ThuocRepository thuocRepository;

	@Autowired
	private LoThuocRepository loThuocRepository;

	@Autowired
	private DonThuocRepository donThuocRepository;

	@Autowired
	private ChiTietDonThuocRepository chiTietDonThuocRepository;

	@Autowired
	private TheBhytRepository theBhytRepository;

	private Long caKhamBacSiAId;
	private Long donThuocHetHanId;
	private Long donThuocDaXuatId;
	private Long benhNhanSecId;

	@BeforeEach
	void setUpFixtures() throws Exception {
		ensureDatabaseProceduresExist();
		ensureDatabaseRolesAndGrants();

		KhoaPhong khoaNoi = khoaPhongRepository.findByMaKhoa("K_SEC_TEST").orElseGet(() -> {
			KhoaPhong k = new KhoaPhong();
			k.setMaKhoa("K_SEC_TEST");
			k.setTenKhoa("Khoa Kiểm Thử Bảo Mật");
			k.setLoaiKhoa("KHOA_LAM_SANG");
			return khoaPhongRepository.save(k);
		});

		VaiTro vtHc = ensureRole("HANH_CHINH", "Nhân viên hành chính", "role_receptionist");
		VaiTro vtBs = ensureRole("BAC_SI", "Bác sĩ", "role_doctor");
		VaiTro vtDs = ensureRole("DUOC_SI", "Dược sĩ", "role_pharmacist");

		ensureAccount("HC_SEC_01", "hc.sec", "Lê Hành Chính Sec", vtHc, khoaNoi);
		NhanVien bacSiA = ensureAccount("BS_SEC_A", "bs.sec.a", "BS. Nguyễn Văn A", vtBs, khoaNoi);
		ensureAccount("BS_SEC_B", "bs.sec.b", "BS. Trần Văn B", vtBs, khoaNoi);
		ensureAccount("DS_SEC_01", "ds.sec", "DS. Phạm Thị Dược", vtDs, khoaNoi);

		BenhNhan bn = benhNhanRepository.findByMaBenhNhan("BN_SEC_01").orElseGet(() -> {
			BenhNhan entity = new BenhNhan();
			entity.setMaBenhNhan("BN_SEC_01");
			entity.setHoTen("Bệnh nhân Kiểm thử Bảo mật");
			entity.setNgaySinh(LocalDate.of(1988, 11, 5));
			entity.setGioiTinh("NAM");
			return benhNhanRepository.save(entity);
		});
		benhNhanSecId = bn.getBenhNhanId();

		CaKham ckA = caKhamRepository.findByMaCaKham("CK_SEC_BR12_A").orElseGet(() -> {
			CaKham ck = new CaKham();
			ck.setMaCaKham("CK_SEC_BR12_A");
			ck.setBenhNhan(bn);
			ck.setBacSi(bacSiA);
			ck.setKhoaPhong(khoaNoi);
			ck.setTrangThai("CHO_KHAM");
			ck.setTienKham(new BigDecimal("150000.00"));
			return caKhamRepository.save(ck);
		});
		caKhamBacSiAId = ckA.getCaKhamId();

		// Tạo thuốc có lô còn hạn lúc kê đơn, sau đó hết hạn trước khi xuất kho để kiểm thử BR04 / BR11
		Thuoc thuocHetHan = thuocRepository.findByMaThuoc("T_SEC_EXPIRED").orElseGet(() -> {
			Thuoc t = new Thuoc();
			t.setMaThuoc("T_SEC_EXPIRED");
			t.setTenThuoc("Thuốc Chỉ Có Lô Hết Hạn");
			t.setHoatChat("ExpiredTest");
			t.setDonViTinh("Viên");
			t.setGiaBan(new BigDecimal("10000.00"));
			t.setNguongCanhBao(5);
			t.setThuocBhyt(Boolean.FALSE);
			t = thuocRepository.save(t);

			LoThuoc loCu = new LoThuoc();
			loCu.setThuoc(t);
			loCu.setSoLo("LO-EXPIRED-01");
			loCu.setNgaySanXuat(LocalDate.now().minusYears(2));
			loCu.setHanSuDung(LocalDate.now().plusDays(5));
			loCu.setSoLuongTon(50);
			loThuocRepository.save(loCu);
			return t;
		});

		CaKham ckExpired = caKhamRepository.findByMaCaKham("CK_SEC_EXPIRED").orElseGet(() -> {
			CaKham ck = new CaKham();
			ck.setMaCaKham("CK_SEC_EXPIRED");
			ck.setBenhNhan(bn);
			ck.setBacSi(bacSiA);
			ck.setKhoaPhong(khoaNoi);
			ck.setTrangThai("DANG_KHAM");
			ck.setTienKham(new BigDecimal("150000.00"));
			return caKhamRepository.save(ck);
		});

		DonThuoc dtExpired = donThuocRepository.findByMaDonThuoc("DT_SEC_EXPIRED").orElseGet(() -> {
			DonThuoc dt = new DonThuoc();
			dt.setMaDonThuoc("DT_SEC_EXPIRED");
			dt.setCaKham(ckExpired);
			dt.setBacSi(bacSiA);
			dt.setTrangThai("CHO_XUAT");
			dt.setLoiDan("Test xuất lô hết hạn");
			dt = donThuocRepository.save(dt);

			ChiTietDonThuoc ct = new ChiTietDonThuoc();
			ct.setDonThuoc(dt);
			ct.setThuoc(thuocHetHan);
			ct.setSoLuong(2);
			ct.setDonGia(thuocHetHan.getGiaBan());
			ct.setLieuDung("1 viên/ngày");
			ct.setSoNgayDung(2);
			ct.setCachDung("Uống sau ăn");
			chiTietDonThuocRepository.save(ct);

			// Chuyển lô thuốc sang hết hạn sau khi đã kê đơn
			List<LoThuoc> lots = loThuocRepository.findByThuocThuocIdOrderByHanSuDungAsc(thuocHetHan.getThuocId());
			for (LoThuoc lot : lots) {
				lot.setHanSuDung(LocalDate.now().minusDays(10));
				loThuocRepository.save(lot);
			}
			return dt;
		});
		donThuocHetHanId = dtExpired.getDonThuocId();

		CaKham ckDaXuat = caKhamRepository.findByMaCaKham("CK_SEC_BR05").orElseGet(() -> {
			CaKham ck = new CaKham();
			ck.setMaCaKham("CK_SEC_BR05");
			ck.setBenhNhan(bn);
			ck.setBacSi(bacSiA);
			ck.setKhoaPhong(khoaNoi);
			ck.setTrangThai("DANG_KHAM");
			ck.setTienKham(new BigDecimal("150000.00"));
			return caKhamRepository.save(ck);
		});

		DonThuoc dtDaXuat = donThuocRepository.findByMaDonThuoc("DT_SEC_BR05").orElseGet(() -> {
			DonThuoc dt = new DonThuoc();
			dt.setMaDonThuoc("DT_SEC_BR05");
			dt.setCaKham(ckDaXuat);
			dt.setBacSi(bacSiA);
			dt.setTrangThai("DA_XUAT");
			dt.setLoiDan("Đơn đã xuất thuốc");
			return donThuocRepository.save(dt);
		});
		donThuocDaXuatId = dtDaXuat.getDonThuocId();
	}

	@Test
	void shouldForbidReceptionistFromPrescribingMedicineWithHttp403() throws Exception {
		String hcToken = loginAndGetToken("hc.sec", "MatKhau@123");
		KeDonRequest req = new KeDonRequest(
				caKhamBacSiAId,
				"Không hợp lệ",
				List.of(new ThuocKeItem(1L, 1, "1 viên", 1, "Uống"))
		);

		mockMvc.perform(post("/api/don-thuoc")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + hcToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(req)))
				.andExpect(status().isForbidden())
				.andExpect(jsonPath("$.success").value(false));
	}

	@Test
	void shouldForbidDoctorFromDispensingWarehouseOrBillingWithHttp403() throws Exception {
		String bsToken = loginAndGetToken("bs.sec.a", "MatKhau@123");

		mockMvc.perform(post("/api/don-thuoc/{id}/xuat-kho", donThuocHetHanId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + bsToken))
				.andExpect(status().isForbidden())
				.andExpect(jsonPath("$.success").value(false));

		LapHoaDonRequest hdReq = new LapHoaDonRequest(caKhamBacSiAId);
		mockMvc.perform(post("/api/hoa-don/lap")
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + bsToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(hdReq)))
				.andExpect(status().isForbidden())
				.andExpect(jsonPath("$.success").value(false));
	}

	@Test
	void shouldForbidPharmacistAndDoctorFromViewingAuditHistoryWithHttp403() throws Exception {
		String dsToken = loginAndGetToken("ds.sec", "MatKhau@123");
		String bsToken = loginAndGetToken("bs.sec.a", "MatKhau@123");

		mockMvc.perform(get("/api/don-thuoc/{id}/lich-su", donThuocHetHanId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + dsToken))
				.andExpect(status().isForbidden());

		mockMvc.perform(get("/api/don-thuoc/{id}/lich-su", donThuocHetHanId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + bsToken))
				.andExpect(status().isForbidden());
	}

	@Test
	void shouldRejectUnauthenticatedApiCallWithHttp401() throws Exception {
		mockMvc.perform(get("/api/lich-hen"))
				.andExpect(status().isUnauthorized())
				.andExpect(jsonPath("$.success").value(false));
	}

	@Test
	void shouldRejectDispensingExpiredOnlyMedicineWithHttp409() throws Exception {
		String dsToken = loginAndGetToken("ds.sec", "MatKhau@123");

		// Lô duy nhất đã hết hạn -> sp_xuat_kho_fefo không được lấy lô hết hạn (BR04/BR11) -> HTTP 409
		mockMvc.perform(post("/api/don-thuoc/{id}/xuat-kho", donThuocHetHanId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + dsToken))
				.andExpect(status().isConflict())
				.andExpect(jsonPath("$.success").value(false))
				.andExpect(jsonPath("$.message", startsWith("BR11:")));
	}

	@Test
	void shouldRejectDoctorModifyingAnotherDoctorsVisitWithHttp403Br12() throws Exception {
		String doctorBToken = loginAndGetToken("bs.sec.b", "MatKhau@123");
		BatDauKhamRequest req = new BatDauKhamRequest("Thử truy cập trái phép", "Không có quyền");

		mockMvc.perform(post("/api/ca-kham/{id}/bat-dau", caKhamBacSiAId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorBToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(req)))
				.andExpect(status().isForbidden())
				.andExpect(jsonPath("$.success").value(false))
				.andExpect(jsonPath("$.message", startsWith("BR12:")));
	}

	@Test
	void shouldServeStaticWebUiAndAllowLocalhostCorsPreflight() throws Exception {
		mockMvc.perform(get("/"))
				.andExpect(status().isOk());

		MvcResult htmlResult = mockMvc.perform(get("/index.html"))
				.andExpect(status().isOk())
				.andReturn();
		String html = new String(htmlResult.getResponse().getContentAsByteArray(), StandardCharsets.UTF_8);
		assertThat(html).contains("Bệnh Viện Hồng Ngọc");

		mockMvc.perform(options("/api/lich-hen")
						.header(HttpHeaders.ORIGIN, "http://localhost:5173")
						.header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "POST")
						.header(HttpHeaders.ACCESS_CONTROL_REQUEST_HEADERS, "Authorization, Content-Type"))
				.andExpect(status().isOk())
				.andExpect(header().string(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN, "http://localhost:5173"));
	}

	@Test
	void shouldRejectModifyingDispensedPrescriptionWithHttp409Br05() throws Exception {
		String doctorAToken = loginAndGetToken("bs.sec.a", "MatKhau@123");
		SuaDonThuocRequest req = new SuaDonThuocRequest("Thử sửa đơn đã xuất", null, null);

		mockMvc.perform(patch("/api/don-thuoc/{id}", donThuocDaXuatId)
						.header(HttpHeaders.AUTHORIZATION, "Bearer " + doctorAToken)
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(req)))
				.andExpect(status().isConflict())
				.andExpect(jsonPath("$.success").value(false))
				.andExpect(jsonPath("$.message", startsWith("BR05:")));
	}

	@Test
	void shouldRejectInvalidBhytFormatWithCheckConstraintBr08() {
		BenhNhan bn = benhNhanRepository.findById(benhNhanSecId).orElseThrow();
		TheBhyt invalidThe = new TheBhyt();
		invalidThe.setBenhNhan(bn);
		invalidThe.setMaBhyt("SAI-DINH-DANG");
		invalidThe.setMucHuong(new BigDecimal("80.00"));
		invalidThe.setTuNgay(LocalDate.now().minusMonths(1));
		invalidThe.setDenNgay(LocalDate.now().plusMonths(6));
		invalidThe.setIsActive(Boolean.TRUE);

		assertThatThrownBy(() -> theBhytRepository.saveAndFlush(invalidThe))
				.isInstanceOf(DataAccessException.class);
	}

	@Test
	void shouldRejectFutureBirthDateWithTriggerBr15() {
		BenhNhan futureBn = new BenhNhan();
		futureBn.setMaBenhNhan("BN_FUTURE_BR15");
		futureBn.setHoTen("Bệnh nhân Ngày sinh Tương lai");
		futureBn.setNgaySinh(LocalDate.now().plusDays(10));
		futureBn.setGioiTinh("NAM");

		assertThatThrownBy(() -> benhNhanRepository.saveAndFlush(futureBn))
				.isInstanceOf(DataAccessException.class)
				.hasStackTraceContaining("BR15");
	}

	private VaiTro ensureRole(String ma, String ten, String dbRole) {
		return vaiTroRepository.findByMaVaiTro(ma).orElseGet(() -> {
			VaiTro vt = new VaiTro();
			vt.setMaVaiTro(ma);
			vt.setTenVaiTro(ten);
			vt.setDbRoleName(dbRole);
			return vaiTroRepository.save(vt);
		});
	}

	private NhanVien ensureAccount(String maNv, String username, String hoTen, VaiTro vaiTro, KhoaPhong khoa) {
		NhanVien nv = nhanVienRepository.findByMaNhanVien(maNv).orElseGet(() -> {
			NhanVien entity = new NhanVien();
			entity.setMaNhanVien(maNv);
			entity.setHoTen(hoTen);
			entity.setChucDanh(vaiTro.getTenVaiTro());
			entity.setKhoaPhong(khoa);
			return nhanVienRepository.save(entity);
		});
		taiKhoanRepository.findByTenDangNhapWithDetails(username).orElseGet(() -> {
			TaiKhoan tk = new TaiKhoan();
			tk.setNhanVien(nv);
			tk.setVaiTro(vaiTro);
			tk.setTenDangNhap(username);
			tk.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
			tk.setIsActive(Boolean.TRUE);
			return taiKhoanRepository.save(tk);
		});
		return nv;
	}

	private String loginAndGetToken(String username, String password) throws Exception {
		LoginRequest loginRequest = new LoginRequest(username, password);
		MvcResult result = mockMvc.perform(post("/api/auth/login")
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(loginRequest)))
				.andExpect(status().isOk())
				.andReturn();
		JsonNode root = objectMapper.readTree(result.getResponse().getContentAsString());
		return root.path("data").path("accessToken").asText();
	}

	private void ensureDatabaseProceduresExist() throws Exception {
		String spKeDon = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('sp_ke_don(bigint,bigint,jsonb,text,bigint)')::text", String.class);
		String fnLichSu = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('fn_lich_su_don(bigint)')::text", String.class);
		if (spKeDon == null || fnLichSu == null) {
			ClassPathResource resource = new ClassPathResource("sql/test_v3_v4_compat.sql");
			String sql = new String(resource.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
			jdbcTemplate.execute(sql);
		}

		String spLapHoaDon = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('sp_lap_hoa_don(bigint,bigint)')::text", String.class);
		String spXuatKho = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('sp_xuat_kho_fefo(bigint,bigint)')::text", String.class);
		String fnBr05 = jdbcTemplate.queryForObject(
				"SELECT to_regprocedure('fn_br05_chan_sua_don_da_xuat()')::text", String.class);
		if (spLapHoaDon == null || spXuatKho == null || fnBr05 == null) {
			ClassPathResource resource = new ClassPathResource("sql/test_v5_v6_compat.sql");
			String sql = new String(resource.getInputStream().readAllBytes(), StandardCharsets.UTF_8);
			jdbcTemplate.execute(sql);
		}
	}

	private void ensureDatabaseRolesAndGrants() {
		jdbcTemplate.execute("""
				DO $$
				BEGIN
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_receptionist') THEN
				        CREATE ROLE role_receptionist NOLOGIN;
				    END IF;
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_doctor') THEN
				        CREATE ROLE role_doctor NOLOGIN;
				    END IF;
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_pharmacist') THEN
				        CREATE ROLE role_pharmacist NOLOGIN;
				    END IF;
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_admin') THEN
				        CREATE ROLE role_admin NOLOGIN;
				    END IF;
				END $$;

				GRANT USAGE ON SCHEMA public TO role_receptionist, role_doctor, role_pharmacist, role_admin;
				GRANT SELECT ON TABLE benh_nhan, khoa_phong, the_bhyt TO role_receptionist;
				GRANT SELECT, INSERT, UPDATE ON TABLE lich_hen, ca_kham, hoa_don TO role_receptionist;
				GRANT USAGE, SELECT ON SEQUENCE lich_hen_lich_hen_id_seq, ca_kham_ca_kham_id_seq, hoa_don_hoa_don_id_seq, seq_hoa_don_ma TO role_receptionist;
				GRANT EXECUTE ON PROCEDURE sp_lap_hoa_don(BIGINT, BIGINT) TO role_receptionist;
				GRANT EXECUTE ON FUNCTION fn_tinh_vien_phi(BIGINT) TO role_receptionist;

				GRANT SELECT ON TABLE benh_nhan, khoa_phong, dich_vu_cls, thuoc, nhan_vien, lich_hen TO role_doctor;
				GRANT SELECT, INSERT, UPDATE ON TABLE ca_kham, chi_tiet_chi_dinh, don_thuoc, chi_tiet_don_thuoc TO role_doctor;
				GRANT USAGE, SELECT ON SEQUENCE ca_kham_ca_kham_id_seq, chi_tiet_chi_dinh_chi_tiet_cd_id_seq, don_thuoc_don_thuoc_id_seq, chi_tiet_don_thuoc_chi_tiet_dt_id_seq, seq_ma_don_thuoc TO role_doctor;
				GRANT EXECUTE ON PROCEDURE sp_ke_don(BIGINT, BIGINT, JSONB, TEXT, BIGINT) TO role_doctor;

				GRANT SELECT ON TABLE don_thuoc, chi_tiet_don_thuoc, thuoc, lo_thuoc, chi_tiet_xuat_lo TO role_pharmacist;
				GRANT EXECUTE ON PROCEDURE sp_xuat_kho_fefo(BIGINT, BIGINT) TO role_pharmacist;

				GRANT SELECT ON TABLE audit_log, tai_khoan, nhan_vien TO role_admin;
				GRANT EXECUTE ON FUNCTION fn_lich_su_don(BIGINT) TO role_admin;
				""");
	}
}
