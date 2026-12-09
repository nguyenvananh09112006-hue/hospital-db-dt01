package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.VaiTro;
import org.springframework.data.jpa.repository.JpaRepository;

public interface VaiTroRepository extends JpaRepository<VaiTro, Long> {

	Optional<VaiTro> findByMaVaiTro(String maVaiTro);

	Optional<VaiTro> findByDbRoleName(String dbRoleName);
}
