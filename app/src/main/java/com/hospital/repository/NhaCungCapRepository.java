package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.NhaCungCap;
import org.springframework.data.jpa.repository.JpaRepository;

public interface NhaCungCapRepository extends JpaRepository<NhaCungCap, Long> {

	Optional<NhaCungCap> findByMaNcc(String maNcc);
}
