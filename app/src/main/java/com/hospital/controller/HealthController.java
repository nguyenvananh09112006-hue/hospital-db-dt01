package com.hospital.controller;

import java.util.Map;

import com.hospital.dto.ApiResponse;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/health")
@Tag(name = "0. Hệ thống", description = "Kiểm tra trạng thái hoạt động của ứng dụng")
public class HealthController {

	@GetMapping
	@Operation(summary = "Kiểm tra tình trạng dịch vụ")
	public ApiResponse<Map<String, String>> checkHealth() {
		return ApiResponse.ok(
				"Hệ thống quản lý bệnh viện DT01 đang hoạt động",
				Map.of("service", "hospital-management", "status", "UP")
		);
	}
}
