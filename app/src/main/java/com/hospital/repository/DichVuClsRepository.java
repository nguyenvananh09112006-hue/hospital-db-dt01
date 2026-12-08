package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.DichVuCls;
import org.springframework.data.jpa.repository.JpaRepository;

public interface DichVuClsRepository extends JpaRepository<DichVuCls, Long> {

	Optional<DichVuCls> findByMaDichVu(String maDichVu);
}
