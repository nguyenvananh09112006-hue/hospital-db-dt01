package com.hospital.controller;

import com.hospital.dto.ApiResponse;
import com.hospital.dto.BatDauKhamRequest;
import com.hospital.dto.CaKhamResponse;
import com.hospital.dto.ChiDinhClsRequest;
import com.hospital.dto.ChiTietChiDinhResponse;
import com.hospital.dto.KetThucKhamRequest;
import com.hospital.security.AuthenticatedUser;
import com.hospital.service.CaKhamService;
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
@RequestMapping("/api/ca-kham")
@Tag(name = "2. Khám bệnh & Chỉ định CLS (BR02, BR12)", description = "Nghiệp vụ bắt đầu khám, chỉ định cận lâm sàng và kết thúc ca khám cho Bác sĩ")
@SecurityRequirement(name = "bearerAuth")
public class CaKhamController {

	private final CaKhamService caKhamService;

	public CaKhamController(CaKhamService caKhamService) {
		this.caKhamService = caKhamService;
	}

	@PostMapping("/{id}/bat-dau")
	@Operation(
			summary = "Bắt đầu ca khám (CHO_KHAM → DANG_KHAM)",
			description = "Bác sĩ phụ trách (BR12) chuyển trạng thái ca khám sang DANG_KHAM và ghi triệu chứng ban đầu."
	)
	public ApiResponse<CaKhamResponse> batDauKham(
			@PathVariable("id") Long caKhamId,
			@RequestBody(required = false) BatDauKhamRequest request,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		CaKhamResponse response = caKhamService.batDauKham(caKhamId, request, currentUser);
		return ApiResponse.ok("Bắt đầu ca khám thành công", response);
	}

	@PostMapping("/{id}/chi-dinh")
	@ResponseStatus(HttpStatus.CREATED)
	@Operation(
			summary = "Chỉ định dịch vụ cận lâm sàng (BR02)",
			description = "Chỉ cho phép khi ca khám đang DANG_KHAM và do bác sĩ đang đăng nhập phụ trách."
	)
	public ApiResponse<ChiTietChiDinhResponse> chiDinhCls(
			@PathVariable("id") Long caKhamId,
			@Valid @RequestBody ChiDinhClsRequest request,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		ChiTietChiDinhResponse response = caKhamService.chiDinhCls(caKhamId, request, currentUser);
		return ApiResponse.ok("Chỉ định cận lâm sàng thành công", response);
	}

	@PostMapping("/{id}/ket-thuc")
	@Operation(
			summary = "Kết thúc ca khám (DANG_KHAM → HOAN_THANH)",
			description = "Chốt chẩn đoán, hướng điều trị và chuyển ca khám sang HOAN_THANH để sẵn sàng lập hóa đơn."
	)
	public ApiResponse<CaKhamResponse> ketThucKham(
			@PathVariable("id") Long caKhamId,
			@Valid @RequestBody KetThucKhamRequest request,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		CaKhamResponse response = caKhamService.ketThucKham(caKhamId, request, currentUser);
		return ApiResponse.ok("Kết thúc ca khám thành công", response);
	}
}
