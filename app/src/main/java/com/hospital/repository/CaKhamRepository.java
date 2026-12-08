package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.CaKham;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CaKhamRepository extends JpaRepository<CaKham, Long> {

	Optional<CaKham> findByMaCaKham(String maCaKham);
}
