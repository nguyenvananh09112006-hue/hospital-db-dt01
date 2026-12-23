package com.hospital.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotNull;

public record LapHoaDonRequest(
		@Schema(description = "ID ca khám đã HOAN_THANH cần lập hóa đơn", example = "1")
		@NotNull(message = "Mã ca khám không được để trống")
		Long caKhamId
) {
}
