package com.hospital.repository;

import java.util.List;
import java.util.Optional;

import com.hospital.entity.TheBhyt;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TheBhytRepository extends JpaRepository<TheBhyt, Long> {

	Optional<TheBhyt> findByMaBhyt(String maBhyt);

	List<TheBhyt> findByBenhNhanBenhNhanId(Long benhNhanId);
}
