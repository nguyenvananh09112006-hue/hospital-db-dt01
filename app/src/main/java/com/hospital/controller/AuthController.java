package com.hospital.controller;

import com.hospital.dto.ApiResponse;
import com.hospital.dto.LoginRequest;
import com.hospital.dto.LoginResponse;
import com.hospital.service.AuthService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/auth")
@Tag(name = "0. Xác thực (UC22)", description = "Đăng nhập bằng BCrypt và cấp JWT Bearer token")
public class AuthController {

	private final AuthService authService;

	public AuthController(AuthService authService) {
		this.authService = authService;
	}

	@PostMapping("/login")
	@Operation(
			summary = "Đăng nhập hệ thống (UC22)",
			description = "Kiểm tra mật khẩu BCrypt với tai_khoan.mat_khau_hash và trả JWT token kèm vai trò nghiệp vụ/CSDL."
	)
	public ApiResponse<LoginResponse> login(@Valid @RequestBody LoginRequest request) {
		LoginResponse response = authService.login(request);
		return ApiResponse.ok("Đăng nhập thành công", response);
	}
}
