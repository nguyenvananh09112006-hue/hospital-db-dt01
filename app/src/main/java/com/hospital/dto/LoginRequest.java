package com.hospital.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;

@Schema(description = "Thông tin đăng nhập hệ thống")
public record LoginRequest(
		@Schema(description = "Tên đăng nhập", example = "bs.noitongquat")
		@NotBlank(message = "Tên đăng nhập không được để trống")
		String tenDangNhap,

		@Schema(description = "Mật khẩu", example = "MatKhau@123")
		@NotBlank(message = "Mật khẩu không được để trống")
		String matKhau
) {
}
