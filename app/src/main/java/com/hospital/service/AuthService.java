package com.hospital.service;

import com.hospital.dto.LoginRequest;
import com.hospital.dto.LoginResponse;
import com.hospital.entity.TaiKhoan;
import com.hospital.exception.BusinessException;
import com.hospital.repository.TaiKhoanRepository;
import com.hospital.security.AuthenticatedUser;
import com.hospital.security.JwtTokenProvider;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

	private static final String INVALID_CREDENTIALS_MESSAGE = "Tên đăng nhập hoặc mật khẩu không đúng";

	private final TaiKhoanRepository taiKhoanRepository;
	private final PasswordEncoder passwordEncoder;
	private final JwtTokenProvider jwtTokenProvider;

	public AuthService(
			TaiKhoanRepository taiKhoanRepository,
			PasswordEncoder passwordEncoder,
			JwtTokenProvider jwtTokenProvider
	) {
		this.taiKhoanRepository = taiKhoanRepository;
		this.passwordEncoder = passwordEncoder;
		this.jwtTokenProvider = jwtTokenProvider;
	}

	@Transactional(readOnly = true)
	public LoginResponse login(LoginRequest request) {
		TaiKhoan taiKhoan = taiKhoanRepository.findByTenDangNhapWithDetails(request.tenDangNhap().trim())
				.orElseThrow(() -> new BusinessException(HttpStatus.UNAUTHORIZED, INVALID_CREDENTIALS_MESSAGE));

		if (!Boolean.TRUE.equals(taiKhoan.getIsActive())
				|| !Boolean.TRUE.equals(taiKhoan.getNhanVien().getIsActive())) {
			throw new BusinessException(HttpStatus.FORBIDDEN, "Tài khoản đã bị khóa hoặc ngừng hoạt động");
		}

		if (!passwordEncoder.matches(request.matKhau(), taiKhoan.getMatKhauHash())) {
			throw new BusinessException(HttpStatus.UNAUTHORIZED, INVALID_CREDENTIALS_MESSAGE);
		}

		AuthenticatedUser authenticatedUser = new AuthenticatedUser(
				taiKhoan.getTaiKhoanId(),
				taiKhoan.getNhanVien().getNhanVienId(),
				taiKhoan.getTenDangNhap(),
				taiKhoan.getVaiTro().getMaVaiTro(),
				taiKhoan.getVaiTro().getDbRoleName()
		);

		String accessToken = jwtTokenProvider.generateToken(authenticatedUser);
		return new LoginResponse(
				accessToken,
				"Bearer",
				jwtTokenProvider.getExpirationSeconds(),
				authenticatedUser.taiKhoanId(),
				authenticatedUser.nhanVienId(),
				authenticatedUser.tenDangNhap(),
				taiKhoan.getNhanVien().getHoTen(),
				authenticatedUser.maVaiTro(),
				authenticatedUser.dbRoleName()
		);
	}
}
