package com.hospital.controller;

import java.util.List;

import com.hospital.dto.ApiResponse;
import com.hospital.dto.DonThuocResponse;
import com.hospital.dto.KeDonRequest;
import com.hospital.dto.LichSuDonThuocItem;
import com.hospital.dto.SuaDonThuocRequest;
import com.hospital.dto.XuatKhoResponse;
import com.hospital.security.AuthenticatedUser;
import com.hospital.service.DonThuocService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/don-thuoc")
@Tag(name = "3, 4 & 6. Kê đơn (BR03), Xuất kho FEFO (BR11) & Lịch sử sửa đơn (BR06)",
		description = "Quản lý đơn thuốc điện tử, xuất kho theo lô FEFO và tra cứu nhật ký kiểm toán JSONB")
@SecurityRequirement(name = "bearerAuth")
public class DonThuocController {

	private final DonThuocService donThuocService;

	public DonThuocController(DonThuocService donThuocService) {
		this.donThuocService = donThuocService;
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	@Operation(
			summary = "Kê đơn thuốc điện tử qua sp_ke_don (BR03)",
			description = "Bác sĩ kê đơn trong 1 giao dịch; vượt tồn khả dụng trả HTTP 409 kèm thông báo trigger BR03."
	)
	public ApiResponse<DonThuocResponse> keDon(
			@Valid @RequestBody KeDonRequest request,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		DonThuocResponse response = donThuocService.keDon(request, currentUser);
		return ApiResponse.ok("Kê đơn thuốc thành công", response);
	}

	@PatchMapping("/{id}")
	@Operation(
			summary = "Sửa đơn thuốc chưa xuất (BR03, BR05, BR06)",
			description = "Bác sĩ sửa lời dặn hoặc số lượng thuốc khi đơn đang CHO_XUAT; tự động ghi audit_log JSONB."
	)
	public ApiResponse<DonThuocResponse> suaDon(
			@PathVariable("id") Long donThuocId,
			@Valid @RequestBody SuaDonThuocRequest request,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		DonThuocResponse response = donThuocService.suaDon(donThuocId, request, currentUser);
		return ApiResponse.ok("Cập nhật đơn thuốc thành công", response);
	}

	@PostMapping("/{id}/xuat-kho")
	@Operation(
			summary = "Xuất kho thuốc theo lô FEFO qua sp_xuat_kho_fefo (BR11)",
			description = "Dược sĩ xuất thuốc ưu tiên lô hết hạn sớm nhất còn hạn, trừ tồn kho và chuyển đơn sang DA_XUAT."
	)
	public ApiResponse<XuatKhoResponse> xuatKhoFefo(
			@PathVariable("id") Long donThuocId,
			@AuthenticationPrincipal AuthenticatedUser currentUser
	) {
		XuatKhoResponse response = donThuocService.xuatKhoFefo(donThuocId, currentUser);
		return ApiResponse.ok("Xuất kho thuốc theo FEFO thành công", response);
	}

	@GetMapping("/{id}/lich-su")
	@Operation(
			summary = "Tra cứu lịch sử sửa đơn thuốc qua fn_lich_su_don (BR06, UC16)",
			description = "Quản trị viên xem chi tiết từng lần sửa/xóa đơn và chi tiết đơn từ bảng audit_log JSONB."
	)
	public ApiResponse<List<LichSuDonThuocItem>> layLichSuSuaDon(@PathVariable("id") Long donThuocId) {
		List<LichSuDonThuocItem> lichSu = donThuocService.layLichSuSuaDon(donThuocId);
		return ApiResponse.ok("Lịch sử sửa đơn thuốc", lichSu);
	}
}
