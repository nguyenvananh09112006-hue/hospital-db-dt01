package com.hospital.config;

import io.swagger.v3.oas.annotations.OpenAPIDefinition;
import io.swagger.v3.oas.annotations.enums.SecuritySchemeType;
import io.swagger.v3.oas.annotations.info.Info;
import io.swagger.v3.oas.annotations.security.SecurityScheme;
import org.springframework.context.annotation.Configuration;

@Configuration
@OpenAPIDefinition(
		info = @Info(
				title = "DT01 – Hệ thống quản lý bệnh viện API",
				version = "1.0.0",
				description = """
						API tích hợp 6 nghiệp vụ chính cho đồ án CSDL DT01:
						1. Đặt lịch khám (BR01)
						2. Bắt đầu khám, chỉ định CLS & kết thúc ca khám (BR02, BR12)
						3. Kê đơn thuốc qua thủ tục sp_ke_don & sửa đơn (BR03, BR05, BR06)
						4. Xuất kho FEFO qua thủ tục sp_xuat_kho_fefo (BR11)
						5. Lập & thanh toán hóa đơn qua thủ tục sp_lap_hoa_don (BR07, BR14)
						6. Tra cứu lịch sử sửa đơn từ fn_lich_su_don / audit_log JSONB (BR06, BR13)

						Hướng dẫn dùng Swagger UI: gọi POST /api/auth/login để lấy accessToken,
						sau đó bấm nút Authorize (góc trên bên phải) và dán token để thử các API.
						"""
		)
)
@SecurityScheme(
		name = "bearerAuth",
		type = SecuritySchemeType.HTTP,
		scheme = "bearer",
		bearerFormat = "JWT",
		description = "Dán JWT accessToken nhận được từ POST /api/auth/login"
)
public class OpenApiConfig {
}
