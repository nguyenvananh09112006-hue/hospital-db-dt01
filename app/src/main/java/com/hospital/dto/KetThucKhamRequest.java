package com.hospital.dto;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.NotBlank;

public record KetThucKhamRequest(
		@Schema(description = "Chẩn đoán xác định cuối cùng", example = "Viêm họng cấp")
		@NotBlank(message = "Chẩn đoán không được để trống khi kết thúc ca khám")
		String chanDoan,

		@Schema(description = "Hướng điều trị / hẹn tái khám", example = "Điều trị ngoại trú theo đơn, tái khám sau 5 ngày")
		String huongDieuTri
) {
}
