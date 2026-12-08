package com.hospital.controller;

import java.util.Map;

import com.hospital.dto.ApiResponse;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/health")
public class HealthController {

	@GetMapping
	public ApiResponse<Map<String, String>> checkHealth() {
		return ApiResponse.ok(
				"Hệ thống quản lý bệnh viện DT01 đang hoạt động",
				Map.of("service", "hospital-management", "status", "UP")
		);
	}
}
