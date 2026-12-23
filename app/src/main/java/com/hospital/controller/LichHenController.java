package com.hospital.controller;

import java.time.LocalDate;
import java.util.List;

import com.hospital.dto.ApiResponse;
import com.hospital.dto.DatLichRequest;
import com.hospital.dto.LichHenResponse;
import com.hospital.service.LichHenService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/lich-hen")
@Tag(name = "1. Đặt lịch khám (BR01)", description = "Nghiệp vụ tiếp đón & đặt lịch khám cho Nhân viên hành chính")
@SecurityRequirement(name = "bearerAuth")
public class LichHenController {

	private final LichHenService lichHenService;

	public LichHenController(LichHenService lichHenService) {
		this.lichHenService = lichHenService;
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	@Operation(
			summary = "Đặt lịch khám mới (BR01)",
			description = "Tạo lịch hẹn khám và tự động tạo ca khám CHO_KHAM đi kèm. Trùng (bác sĩ, ngày, ca, STT) trả HTTP 409."
	)
	public ApiResponse<LichHenResponse> datLich(@Valid @RequestBody DatLichRequest request) {
		LichHenResponse response = lichHenService.datLich(request);
		return ApiResponse.ok("Đặt lịch khám thành công", response);
	}

	@GetMapping
	@Operation(
			summary = "Tra cứu danh sách lịch hẹn theo ngày",
			description = "Trả danh sách lịch hẹn theo ngày (mặc định hôm nay), sắp theo ca khám và số thứ tự."
	)
	public ApiResponse<List<LichHenResponse>> layDanhSachLichHen(
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate ngayKham
	) {
		List<LichHenResponse> list = lichHenService.layLichHenTheoNgay(ngayKham);
		return ApiResponse.ok("Danh sách lịch hẹn", list);
	}
}
