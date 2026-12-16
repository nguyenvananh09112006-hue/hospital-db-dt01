package com.hospital.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

public record ThuocKeItem(
		@NotNull(message = "Mã thuốc không được để trống")
		Long thuocId,

		@NotNull(message = "Số lượng kê không được để trống")
		@Min(value = 1, message = "Số lượng kê phải lớn hơn 0")
		Integer soLuong,

		@NotBlank(message = "Liều dùng không được để trống")
		String lieuDung,

		@NotNull(message = "Số ngày dùng không được để trống")
		@Min(value = 1, message = "Số ngày dùng phải lớn hơn 0")
		Integer soNgayDung,

		@NotBlank(message = "Cách dùng không được để trống")
		String cachDung
) {
}
