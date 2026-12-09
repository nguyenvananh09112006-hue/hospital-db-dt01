package com.hospital.exception;

import java.sql.SQLException;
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
	private static final String BR03_PREFIX = "BR03:";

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
		Optional<String> br03Message = extractBr03Message(ex);
		if (br03Message.isPresent()) {
			return ResponseEntity
					.status(HttpStatus.CONFLICT)
					.body(ApiResponse.error(br03Message.get()));
		}
		log.error("Lỗi thao tác cơ sở dữ liệu không mong muốn", ex);
		return ResponseEntity
				.status(HttpStatus.INTERNAL_SERVER_ERROR)
				.body(ApiResponse.error("Lỗi hệ thống nội bộ"));
	}

	@ExceptionHandler(Exception.class)
	public ResponseEntity<ApiResponse<Void>> handleUnexpectedException(Exception ex) {
		Optional<String> br03Message = extractBr03Message(ex);
		if (br03Message.isPresent()) {
			return ResponseEntity
					.status(HttpStatus.CONFLICT)
					.body(ApiResponse.error(br03Message.get()));
		}
		log.error("Lỗi hệ thống nội bộ không mong muốn", ex);
		return ResponseEntity
				.status(HttpStatus.INTERNAL_SERVER_ERROR)
				.body(ApiResponse.error("Lỗi hệ thống nội bộ"));
	}

	static Optional<String> extractBr03Message(Throwable ex) {
		// Ưu tiên tìm trong SQLException gốc của PostgreSQL trước để tránh dính chuỗi câu lệnh SQL bao ngoài
		Throwable current = ex;
		while (current != null) {
			if (current instanceof SQLException) {
				Optional<String> extracted = parseBr03FromMessage(current.getMessage());
				if (extracted.isPresent()) {
					return extracted;
				}
			}
			current = current.getCause();
		}

		current = ex;
		while (current != null) {
			Optional<String> extracted = parseBr03FromMessage(current.getMessage());
			if (extracted.isPresent()) {
				return extracted;
			}
			current = current.getCause();
		}
		return Optional.empty();
	}

	private static Optional<String> parseBr03FromMessage(String message) {
		if (message == null) {
			return Optional.empty();
		}
		int idx = message.indexOf(BR03_PREFIX);
		if (idx < 0) {
			return Optional.empty();
		}
		String tail = message.substring(idx);
		int newlineIdx = tail.indexOf('\n');
		String clean = (newlineIdx >= 0 ? tail.substring(0, newlineIdx) : tail).trim();
		if (clean.endsWith("]")) {
			clean = clean.substring(0, clean.length() - 1).trim();
		}
		return Optional.of(clean);
	}
}
