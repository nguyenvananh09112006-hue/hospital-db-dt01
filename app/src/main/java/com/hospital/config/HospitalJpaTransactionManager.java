package com.hospital.config;

import com.hospital.security.AuthenticatedUser;
import com.hospital.security.DatabaseContextService;
import jakarta.persistence.EntityManagerFactory;
import org.hibernate.Session;
import org.springframework.orm.jpa.EntityManagerHolder;
import org.springframework.orm.jpa.JpaTransactionManager;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionSynchronizationManager;

/**
 * Tự động thiết lập app.current_user_id và SET LOCAL ROLE cho mỗi giao dịch ghi dữ liệu
 * khi người dùng đã đăng nhập qua Spring Security.
 */
public class HospitalJpaTransactionManager extends JpaTransactionManager {

	private final DatabaseContextService databaseContextService;

	public HospitalJpaTransactionManager(
			EntityManagerFactory entityManagerFactory,
			DatabaseContextService databaseContextService
	) {
		super(entityManagerFactory);
		this.databaseContextService = databaseContextService;
	}

	@Override
	protected void doBegin(Object transaction, TransactionDefinition definition) {
		super.doBegin(transaction, definition);
		if (definition.isReadOnly()) {
			return;
		}
		Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
		if (authentication == null || !(authentication.getPrincipal() instanceof AuthenticatedUser user)) {
			return;
		}
		EntityManagerHolder emHolder = (EntityManagerHolder) TransactionSynchronizationManager
				.getResource(obtainEntityManagerFactory());
		if (emHolder != null) {
			Session session = emHolder.getEntityManager().unwrap(Session.class);
			session.doWork(conn -> databaseContextService.applyTransactionContext(
					conn,
					user.taiKhoanId(),
					user.dbRoleName()
			));
		}
	}
}
