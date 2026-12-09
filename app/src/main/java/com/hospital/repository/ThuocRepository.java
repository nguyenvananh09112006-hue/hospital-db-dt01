package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.Thuoc;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ThuocRepository extends JpaRepository<Thuoc, Long> {

	Optional<Thuoc> findByMaThuoc(String maThuoc);
}
