package com.hospital.repository;

import java.util.Optional;

import com.hospital.entity.TaiKhoan;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface TaiKhoanRepository extends JpaRepository<TaiKhoan, Long> {

	@Query("""
			SELECT tk FROM TaiKhoan tk
			JOIN FETCH tk.nhanVien nv
			JOIN FETCH tk.vaiTro vt
			WHERE tk.tenDangNhap = :tenDangNhap
			""")
	Optional<TaiKhoan> findByTenDangNhapWithDetails(@Param("tenDangNhap") String tenDangNhap);
}
