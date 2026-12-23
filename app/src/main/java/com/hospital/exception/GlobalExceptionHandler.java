package com.hospital.exception;

import java.sql.SQLException;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

import com.hospital.dto.ApiResponse;
import jakarta.persistence.PersistenceException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataAccessException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class GlobalExceptionHandler {

	private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

	private record DbErrorRule(String prefix, HttpStatus status) {
	}

	private record DbErrorMatch(HttpStatus status, String message) {
	}

	private static final List<DbErrorRule> DB_ERROR_RULES = List.of(
			new DbErrorRule("BR01:", HttpStatus.CONFLICT),
			new DbErrorRule("BR02:", HttpStatus.CONFLICT),
			new DbErrorRule("BR03:", HttpStatus.CONFLICT),
			new DbErrorRule("BR04:", HttpStatus.CONFLICT),
			new DbErrorRule("BR05:", HttpStatus.CONFLICT),
			new DbErrorRule("BR07:", HttpStatus.CONFLICT),
			new DbErrorRule("BR09:", HttpStatus.CONFLICT),
			new DbErrorRule("BR11:", HttpStatus.CONFLICT),
			new DbErrorRule("BR14:", HttpStatus.CONFLICT),
			new DbErrorRule("BR12:", HttpStatus.FORBIDDEN),
			new DbErrorRule("sp_ke_don:", HttpStatus.BAD_REQUEST),
			new DbErrorRule("sp_xuat_kho_fefo:", HttpStatus.BAD_REQUEST)
	);

	@ExceptionHandler(BusinessException.class)
	public ResponseEntity<ApiResponse<Void>> handleBusinessException(BusinessException ex) {
		return ResponseEntity
				.status(ex.getStatus())
				.body(ApiResponse.error(ex.getMessage()));
	}

	@ExceptionHandler(MethodArgumentNotValidException.class)
	public ResponseEntity<ApiResponse<Void>> handleValidationException(MethodArgumentNotValidException ex) {
		String details = ex.getBindingResult().getFieldErrors().stream()
				.map(err -> err.getField() + ": " + err.getDefaultMessage())
				.collect(Collectors.joining("; "));
		return ResponseEntity
				.status(HttpStatus.BAD_REQUEST)
				.body(ApiResponse.error(details));
	}

	@ExceptionHandler({DataAccessException.class, PersistenceException.class, SQLException.class})
	public ResponseEntity<ApiResponse<Void>> handleDatabaseException(Exception ex) {
		Optional<DbErrorMatch> match = extractKnownDatabaseError(ex);
		if (match.isPresent()) {
			return ResponseEntity
					.status(match.get().status())
					.body(ApiResponse.error(match.get().message()));
		}
		log.error("Lỗi thao tác cơ sở dữ liệu không mong muốn", ex);
		return ResponseEntity
				.status(HttpStatus.INTERNAL_SERVER_ERROR)
				.body(ApiResponse.error("Lỗi hệ thống nội bộ"));
	}

	@ExceptionHandler(Exception.class)
	public ResponseEntity<ApiResponse<Void>> handleUnexpectedException(Exception ex) {
		Optional<DbErrorMatch> match = extractKnownDatabaseError(ex);
		if (match.isPresent()) {
			return ResponseEntity
					.status(match.get().status())
					.body(ApiResponse.error(match.get().message()));
		}
		log.error("Lỗi hệ thống nội bộ không mong muốn", ex);
		return ResponseEntity
				.status(HttpStatus.INTERNAL_SERVER_ERROR)
				.body(ApiResponse.error("Lỗi hệ thống nội bộ"));
	}

	private static Optional<DbErrorMatch> extractKnownDatabaseError(Throwable ex) {
		// Ưu tiên đọc SQLException gốc của PostgreSQL trước để tránh dính chuỗi SQL bao ngoài
		Throwable current = ex;
		while (current != null) {
			if (current instanceof SQLException sqlEx) {
				Optional<DbErrorMatch> matched = matchRule(sqlEx.getMessage(), sqlEx.getSQLState());
				if (matched.isPresent()) {
					return matched;
				}
			}
			current = current.getCause();
		}

		current = ex;
		while (current != null) {
			Optional<DbErrorMatch> matched = matchRule(current.getMessage(), null);
			if (matched.isPresent()) {
				return matched;
			}
			current = current.getCause();
		}
		return Optional.empty();
	}

	private static Optional<DbErrorMatch> matchRule(String message, String sqlState) {
		if (message == null) {
			return Optional.empty();
		}
		if (message.contains("uq_lich_hen_bac_si_khung_gio")) {
			return Optional.of(new DbErrorMatch(
					HttpStatus.CONFLICT,
					"BR01: Bác sĩ đã có lịch hẹn trùng ngày, ca khám và số thứ tự"
			));
		}
		if (message.contains("uq_hoa_don_ca_kham_hieu_luc")) {
			return Optional.of(new DbErrorMatch(
					HttpStatus.CONFLICT,
					"BR14: Ca khám đã có hóa đơn còn hiệu lực"
			));
		}
		if (message.contains("uq_don_thuoc_ca_kham_hieu_luc")) {
			return Optional.of(new DbErrorMatch(
					HttpStatus.CONFLICT,
					"Ca khám đã có đơn thuốc chưa hủy"
			));
		}
		if ("23505".equals(sqlState) && message.contains("chi_tiet_chi_dinh_ca_kham_id_dich_vu_cls_id_key")) {
			return Optional.of(new DbErrorMatch(
					HttpStatus.CONFLICT,
					"Dịch vụ cận lâm sàng này đã được chỉ định trong ca khám"
			));
		}
		for (DbErrorRule rule : DB_ERROR_RULES) {
			int idx = message.indexOf(rule.prefix());
			if (idx >= 0) {
				String tail = message.substring(idx);
				int newlineIdx = tail.indexOf('\n');
				String clean = (newlineIdx >= 0 ? tail.substring(0, newlineIdx) : tail).trim();
				if (clean.endsWith("]")) {
					clean = clean.substring(0, clean.length() - 1).trim();
				}
				return Optional.of(new DbErrorMatch(rule.status(), clean));
			}
		}
		return Optional.empty();
	}
}
