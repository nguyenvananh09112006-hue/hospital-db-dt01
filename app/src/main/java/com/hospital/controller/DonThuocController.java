package com.hospital.controller;

import java.util.List;

import com.hospital.dto.ApiResponse;
import com.hospital.dto.DonThuocResponse;
import com.hospital.dto.KeDonRequest;
import com.hospital.dto.LichSuDonThuocItem;
import com.hospital.security.AuthenticatedUser;
import com.hospital.service.DonThuocService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/don-thuoc")
public class DonThuocController {

	private final DonThuocService donThuocService;

	public DonThuocController(DonThuocService donThuocService) {
		this.donThuocService = donThuocService;
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	public ApiResponse<DonThuocResponse> keDon(
			@Valid @RequestBody KeDonRequest request,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		DonThuocResponse response = donThuocService.keDon(request, currentUser);
		return ApiResponse.ok("Kê đơn thuốc thành công", response);
	}

	@GetMapping("/{id}/lich-su")
	public ApiResponse<List<LichSuDonThuocItem>> layLichSuSuaDon(@PathVariable("id") Long donThuocId) {
		List<LichSuDonThuocItem> lichSu = donThuocService.layLichSuSuaDon(donThuocId);
		return ApiResponse.ok("Lịch sử sửa đơn thuốc", lichSu);
	}
}
