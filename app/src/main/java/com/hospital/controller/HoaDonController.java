package com.hospital.controller;

import com.hospital.dto.ApiResponse;
import com.hospital.dto.HoaDonResponse;
import com.hospital.dto.LapHoaDonRequest;
import com.hospital.security.AuthenticatedUser;
import com.hospital.service.HoaDonService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/hoa-don")
@Tag(name = "5. Lập & Thanh toán hóa đơn (BR07, BR14)", description = "Nghiệp vụ lập hóa đơn qua sp_lap_hoa_don và thu tiền viện phí cho Hành chính/Thu ngân")
@SecurityRequirement(name = "bearerAuth")
public class HoaDonController {

	private final HoaDonService hoaDonService;

	public HoaDonController(HoaDonService hoaDonService) {
		this.hoaDonService = hoaDonService;
	}

	@PostMapping("/lap")
	@ResponseStatus(HttpStatus.CREATED)
	@Operation(
			summary = "Lập hóa đơn viện phí qua sp_lap_hoa_don (BR07)",
			description = "Tính tiền khám, CLS (không tính DA_HUY), thuốc (DA_XUAT) và BHYT chi trả cho ca khám HOAN_THANH."
	)
	public ApiResponse<HoaDonResponse> lapHoaDon(
			@Valid @RequestBody LapHoaDonRequest request,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		HoaDonResponse response = hoaDonService.lapHoaDon(request, currentUser);
		return ApiResponse.ok("Lập hóa đơn viện phí thành công", response);
	}

	@PostMapping("/{id}/thanh-toan")
	@Operation(
			summary = "Thanh toán hóa đơn (BR14)",
			description = "Chuyển hóa đơn từ CHO_THANH_TOAN sang DA_THANH_TOAN; hóa đơn đã thanh toán hoặc đã hủy bị chặn (409)."
	)
	public ApiResponse<HoaDonResponse> thanhToan(
			@PathVariable("id") Long hoaDonId,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		HoaDonResponse response = hoaDonService.thanhToan(hoaDonId, currentUser);
		return ApiResponse.ok("Thanh toán hóa đơn thành công", response);
	}
}
