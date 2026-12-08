package com.hospital.security;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.Set;

import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.hibernate.Session;
import org.springframework.stereotype.Service;

/**
 * Thiết lập ngữ cảnh giao dịch CSDL cho audit log (BR06) và phân quyền vai trò (BR13):
 * - SET LOCAL app.current_user_id = <tai_khoan_id> (qua set_config tham số hóa)
 * - SET LOCAL ROLE <db_role_name> (kiểm tra danh sách trắng trước khi thực thi)
 */
@Service
public class DatabaseContextService {

	public static final Set<String> ALLOWED_DB_ROLES = Set.of(
			"role_admin",
			"role_receptionist",
			"role_doctor",
			"role_pharmacist",
			"role_technician"
	);

	@PersistenceContext
	private EntityManager entityManager;

	public void applyCurrentTransactionContext(Long taiKhoanId, String dbRoleName) {
		Session session = entityManager.unwrap(Session.class);
		session.doWork(connection -> applyTransactionContext(connection, taiKhoanId, dbRoleName));
	}

	public void applyTransactionContext(Connection connection, Long taiKhoanId, String dbRoleName) throws SQLException {
		if (taiKhoanId == null) {
			throw new IllegalArgumentException("taiKhoanId không được null khi thiết lập ngữ cảnh giao dịch");
		}
		if (dbRoleName == null || !ALLOWED_DB_ROLES.contains(dbRoleName)) {
			throw new IllegalArgumentException("Vai trò CSDL không hợp lệ: " + dbRoleName);
		}

		// Dùng set_config(..., true) tương đương SET LOCAL và đảm bảo tham số hóa hoàn toàn
		try (PreparedStatement ps = connection.prepareStatement("SELECT set_config('app.current_user_id', ?, true)")) {
			ps.setString(1, String.valueOf(taiKhoanId));
			ps.execute();
		}

		// dbRoleName đã được kiểm tra chặt trong ALLOWED_DB_ROLES nên không thể xảy ra SQL injection
		try (Statement stmt = connection.createStatement()) {
			stmt.execute("SET LOCAL ROLE " + dbRoleName);
		}
	}
}
