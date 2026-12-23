package com.hospital.dto;

import java.math.BigDecimal;
import java.time.LocalDate;

import io.swagger.v3.oas.annotations.media.Schema;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

public record DatLichRequest(
		@Schema(description = "ID bệnh nhân", example = "1")
		@NotNull(message = "Mã bệnh nhân không được để trống")
		Long benhNhanId,

		@Schema(description = "ID bác sĩ phụ trách", example = "2")
		@NotNull(message = "Mã bác sĩ không được để trống")
		Long bacSiId,

		@Schema(description = "ID khoa/phòng khám", example = "2")
		@NotNull(message = "Mã khoa phòng không được để trống")
		Long khoaPhongId,

		@Schema(description = "Ngày khám (YYYY-MM-DD)", example = "2026-12-25")
		@NotNull(message = "Ngày khám không được để trống")
		LocalDate ngayKham,

		@Schema(description = "Ca khám: SANG, CHIEU hoặc TOI", example = "SANG")
		@NotBlank(message = "Ca khám không được để trống")
		@Pattern(regexp = "SANG|CHIEU|TOI", message = "Ca khám phải là SANG, CHIEU hoặc TOI")
		String caKham,

		@Schema(description = "Số thứ tự khám trong ca (>= 1)", example = "1")
		@NotNull(message = "Số thứ tự không được để trống")
		@Min(value = 1, message = "Số thứ tự phải lớn hơn 0")
		Integer soThuTu,

		@Schema(description = "Tiền khám dự kiến (mặc định 150000)", example = "150000")
		@DecimalMin(value = "0", message = "Tiền khám không được âm")
		BigDecimal tienKham,

		@Schema(description = "Tự động tạo ca khám CHO_KHAM đi kèm (mặc định true)", example = "true")
		Boolean taoCaKham
) {
}
