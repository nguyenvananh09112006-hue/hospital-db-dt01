package com.hospital.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

@Schema(description = "Chi tiết một loại thuốc trong đơn")
public record ThuocKeItem(
		@Schema(description = "ID thuốc", example = "1")
		@NotNull(message = "Mã thuốc không được để trống")
		Long thuocId,

		@Schema(description = "Số lượng kê (> 0)", example = "10")
		@NotNull(message = "Số lượng kê không được để trống")
		@Min(value = 1, message = "Số lượng kê phải lớn hơn 0")
		Integer soLuong,

		@Schema(description = "Liều dùng", example = "1 viên/lần, ngày 2 lần")
		@NotBlank(message = "Liều dùng không được để trống")
		String lieuDung,

		@Schema(description = "Số ngày dùng (> 0)", example = "5")
		@NotNull(message = "Số ngày dùng không được để trống")
		@Min(value = 1, message = "Số ngày dùng phải lớn hơn 0")
		Integer soNgayDung,

		@Schema(description = "Cách dùng", example = "Uống sau ăn 30 phút")
		@NotBlank(message = "Cách dùng không được để trống")
		String cachDung
) {
}
