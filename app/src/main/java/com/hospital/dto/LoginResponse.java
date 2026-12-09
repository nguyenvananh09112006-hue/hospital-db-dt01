package com.hospital.dto;

public record LoginResponse(
		String accessToken,
		String tokenType,
		long expiresIn,
		Long taiKhoanId,
		Long nhanVienId,
		String tenDangNhap,
		String hoTen,
		String maVaiTro,
		String dbRoleName
) {
}
