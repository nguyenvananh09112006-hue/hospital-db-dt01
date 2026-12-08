package com.hospital;

import com.hospital.dto.LoginRequest;
import com.hospital.entity.KhoaPhong;
import com.hospital.entity.NhanVien;
import com.hospital.entity.TaiKhoan;
import com.hospital.entity.VaiTro;
import com.hospital.exception.GlobalExceptionHandler;
import com.hospital.repository.KhoaPhongRepository;
import com.hospital.repository.NhanVienRepository;
import com.hospital.repository.TaiKhoanRepository;
import com.hospital.repository.VaiTroRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.web.servlet.MockMvc;
import tools.jackson.databind.ObjectMapper;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.catchThrowableOfType;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@AutoConfigureMockMvc
class AuthIntegrationTest extends AbstractIntegrationTest {

	@Autowired
	private MockMvc mockMvc;

	@Autowired
	private ObjectMapper objectMapper;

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
	private JdbcTemplate jdbcTemplate;

	@Autowired
	private GlobalExceptionHandler globalExceptionHandler;

	@BeforeEach
	void setUpUserFixture() {
		if (taiKhoanRepository.findByTenDangNhapWithDetails("bs.nguyenvana").isPresent()) {
			return;
		}

		KhoaPhong khoaNoi = new KhoaPhong();
		khoaNoi.setMaKhoa("K_NOI_TEST");
		khoaNoi.setTenKhoa("Khoa Nội Tổng Quát");
		khoaNoi.setLoaiKhoa("KHOA_LAM_SANG");
		khoaNoi = khoaPhongRepository.save(khoaNoi);

		VaiTro vaiTroBacSi = new VaiTro();
		vaiTroBacSi.setMaVaiTro("BAC_SI");
		vaiTroBacSi.setTenVaiTro("Bác sĩ");
		vaiTroBacSi.setDbRoleName("role_doctor");
		vaiTroBacSi = vaiTroRepository.save(vaiTroBacSi);

		NhanVien bacSi = new NhanVien();
		bacSi.setMaNhanVien("BS_TEST_01");
		bacSi.setHoTen("BS. Nguyễn Văn A");
		bacSi.setChucDanh("Bác sĩ điều trị");
		bacSi.setKhoaPhong(khoaNoi);
		bacSi = nhanVienRepository.save(bacSi);

		TaiKhoan taiKhoan = new TaiKhoan();
		taiKhoan.setNhanVien(bacSi);
		taiKhoan.setVaiTro(vaiTroBacSi);
		taiKhoan.setTenDangNhap("bs.nguyenvana");
		taiKhoan.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
		taiKhoan.setIsActive(Boolean.TRUE);
		taiKhoanRepository.save(taiKhoan);

		NhanVien bacSiKhoa = new NhanVien();
		bacSiKhoa.setMaNhanVien("BS_TEST_02");
		bacSiKhoa.setHoTen("BS. Trần Văn B");
		bacSiKhoa.setChucDanh("Bác sĩ điều trị");
		bacSiKhoa.setKhoaPhong(khoaNoi);
		bacSiKhoa = nhanVienRepository.save(bacSiKhoa);

		TaiKhoan taiKhoanKhoa = new TaiKhoan();
		taiKhoanKhoa.setNhanVien(bacSiKhoa);
		taiKhoanKhoa.setVaiTro(vaiTroBacSi);
		taiKhoanKhoa.setTenDangNhap("bs.bikhoa");
		taiKhoanKhoa.setMatKhauHash(passwordEncoder.encode("MatKhau@123"));
		taiKhoanKhoa.setIsActive(Boolean.FALSE);
		taiKhoanRepository.save(taiKhoanKhoa);
	}

	@Test
	void shouldLoginSuccessfullyWithValidBcryptedPassword() throws Exception {
		LoginRequest request = new LoginRequest("bs.nguyenvana", "MatKhau@123");

		mockMvc.perform(post("/api/auth/login")
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(request)))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.success").value(true))
				.andExpect(jsonPath("$.data.accessToken").isNotEmpty())
				.andExpect(jsonPath("$.data.tokenType").value("Bearer"))
				.andExpect(jsonPath("$.data.tenDangNhap").value("bs.nguyenvana"))
				.andExpect(jsonPath("$.data.maVaiTro").value("BAC_SI"))
				.andExpect(jsonPath("$.data.dbRoleName").value("role_doctor"));
	}

	@Test
	void shouldRejectLoginWithWrongPasswordOrLockedAccount() throws Exception {
		LoginRequest wrongPass = new LoginRequest("bs.nguyenvana", "SaiMatKhau");

		mockMvc.perform(post("/api/auth/login")
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(wrongPass)))
				.andExpect(status().isUnauthorized())
				.andExpect(jsonPath("$.success").value(false));

		LoginRequest lockedAccount = new LoginRequest("bs.bikhoa", "MatKhau@123");

		mockMvc.perform(post("/api/auth/login")
						.contentType(MediaType.APPLICATION_JSON)
						.content(objectMapper.writeValueAsString(lockedAccount)))
				.andExpect(status().isForbidden())
				.andExpect(jsonPath("$.success").value(false));
	}

	@Test
	void shouldTranslateDatabaseBr03ExceptionToHttp409Conflict() {
		DataAccessException dbEx = catchThrowableOfType(
				DataAccessException.class,
				() -> jdbcTemplate.execute("""
						DO $$
						BEGIN
						    RAISE EXCEPTION 'BR03: Thuốc Paracetamol 500mg chỉ còn 5 đơn vị khả dụng';
						END $$;
						""")
		);

		assertThat(dbEx).isNotNull();
		var response = globalExceptionHandler.handleDatabaseException(dbEx);

		assertThat(response.getStatusCode()).isEqualTo(HttpStatus.CONFLICT);
		assertThat(response.getBody()).isNotNull();
		assertThat(response.getBody().success()).isFalse();
		assertThat(response.getBody().message())
				.isEqualTo("BR03: Thuốc Paracetamol 500mg chỉ còn 5 đơn vị khả dụng");
	}
}
