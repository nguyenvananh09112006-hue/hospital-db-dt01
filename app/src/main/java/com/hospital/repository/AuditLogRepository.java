package com.hospital.repository;

import java.util.List;

import com.hospital.entity.AuditLog;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AuditLogRepository extends JpaRepository<AuditLog, Long> {

	List<AuditLog> findByTenBangAndBanGhiIdOrderByThoiDiemDesc(String tenBang, String banGhiId);
}
