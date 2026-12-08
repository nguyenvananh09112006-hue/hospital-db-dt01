package com.hospital;

import java.util.List;

import com.hospital.security.AuthenticatedUser;
import com.hospital.security.DatabaseContextService;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

import static org.assertj.core.api.Assertions.assertThat;

class HospitalManagementApplicationTests extends AbstractIntegrationTest {

	@Autowired
	private JdbcTemplate jdbcTemplate;

	@Autowired
	private PlatformTransactionManager transactionManager;

	@Autowired
	private DatabaseContextService databaseContextService;

	@AfterEach
	void clearSecurityContext() {
		SecurityContextHolder.clearContext();
	}

	@Test
	void contextLoadsWithFlywayMigrationAndAll21EntitiesValidated() {
		Integer ping = jdbcTemplate.queryForObject("SELECT 1", Integer.class);
		assertThat(ping).isEqualTo(1);

		Integer appliedV1 = jdbcTemplate.queryForObject(
				"SELECT COUNT(*) FROM flyway_schema_history WHERE version = '1' AND success = TRUE",
				Integer.class
		);
		assertThat(appliedV1).isEqualTo(1);

		Integer tableCount = jdbcTemplate.queryForObject(
				"""
				SELECT COUNT(*) FROM information_schema.tables
				WHERE table_schema = 'public'
				  AND table_type = 'BASE TABLE'
				  AND table_name <> 'flyway_schema_history'
				""",
				Integer.class
		);
		assertThat(tableCount).isEqualTo(21);
	}

	@Test
	void writeTransactionAutomaticallyAppliesCurrentUserIdAndLocalRole() {
		jdbcTemplate.execute("""
				DO $$
				BEGIN
				    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'role_doctor') THEN
				        CREATE ROLE role_doctor NOLOGIN;
				    END IF;
				END $$;
				""");

		AuthenticatedUser doctorUser = new AuthenticatedUser(42L, 7L, "bs_test", "BAC_SI", "role_doctor");
		SecurityContextHolder.getContext().setAuthentication(
				new UsernamePasswordAuthenticationToken(
						doctorUser,
						null,
						List.of(new SimpleGrantedAuthority("ROLE_BAC_SI"))
				)
		);

		TransactionTemplate txTemplate = new TransactionTemplate(transactionManager);
		txTemplate.setReadOnly(false);

		String[] dbContext = txTemplate.execute(status -> {
			String currentUserId = jdbcTemplate.queryForObject(
					"SELECT current_setting('app.current_user_id', true)",
					String.class
			);
			String currentRole = jdbcTemplate.queryForObject("SELECT current_user", String.class);
			return new String[]{currentUserId, currentRole};
		});

		assertThat(dbContext).isNotNull();
		assertThat(dbContext[0]).isEqualTo("42");
		assertThat(dbContext[1]).isEqualTo("role_doctor");
		assertThat(DatabaseContextService.ALLOWED_DB_ROLES).contains("role_doctor");
	}
}
