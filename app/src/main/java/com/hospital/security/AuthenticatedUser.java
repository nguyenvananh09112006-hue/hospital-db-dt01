package com.hospital.security;

public record AuthenticatedUser(
		Long taiKhoanId,
		Long nhanVienId,
		String tenDangNhap,
		String maVaiTro,
		String dbRoleName
) {
}
