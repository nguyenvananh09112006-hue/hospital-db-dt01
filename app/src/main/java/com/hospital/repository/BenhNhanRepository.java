package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.BenhNhan;
import org.springframework.data.jpa.repository.JpaRepository;

public interface BenhNhanRepository extends JpaRepository<BenhNhan, Long> {

	Optional<BenhNhan> findByMaBenhNhan(String maBenhNhan);

	Optional<BenhNhan> findByCccd(String cccd);
}
