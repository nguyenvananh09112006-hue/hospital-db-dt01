package com.hospital.config;

import javax.sql.DataSource;

import com.hospital.security.DatabaseContextService;
import jakarta.persistence.EntityManagerFactory;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.transaction.PlatformTransactionManager;

@Configuration
public class TransactionConfig {

	@Bean
	PlatformTransactionManager transactionManager(
			EntityManagerFactory entityManagerFactory,
			DataSource dataSource,
			DatabaseContextService databaseContextService
	) {
		HospitalJpaTransactionManager txManager = new HospitalJpaTransactionManager(
				entityManagerFactory,
				databaseContextService
		);
		txManager.setDataSource(dataSource);
		return txManager;
	}
}
