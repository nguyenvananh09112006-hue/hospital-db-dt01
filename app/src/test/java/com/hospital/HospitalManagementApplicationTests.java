package com.hospital;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;

import static org.assertj.core.api.Assertions.assertThat;

class HospitalManagementApplicationTests extends AbstractIntegrationTest {

	@Autowired
	private JdbcTemplate jdbcTemplate;

	@Test
	void contextLoadsAndConnectsToPostgresViaTestcontainers() {
		Integer result = jdbcTemplate.queryForObject("SELECT 1", Integer.class);
		assertThat(result).isEqualTo(1);
	}

	@Test
	void flywayShouldInitializeSchemaHistoryTable() {
		String tableName = jdbcTemplate.queryForObject(
				"SELECT to_regclass('public.flyway_schema_history')::text",
				String.class
		);
		assertThat(tableName).isEqualTo("flyway_schema_history");
	}
}
