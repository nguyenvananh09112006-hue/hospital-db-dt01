package com.hospital.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "vai_tro")
public class VaiTro {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "vai_tro_id")
	private Long vaiTroId;

	@Column(name = "ma_vai_tro", nullable = false, unique = true, length = 30)
	private String maVaiTro;

	@Column(name = "ten_vai_tro", nullable = false, length = 80)
	private String tenVaiTro;

	@Column(name = "db_role_name", nullable = false, unique = true, length = 63)
	private String dbRoleName;

	public Long getVaiTroId() {
		return vaiTroId;
	}

	public void setVaiTroId(Long vaiTroId) {
		this.vaiTroId = vaiTroId;
	}

	public String getMaVaiTro() {
		return maVaiTro;
	}

	public void setMaVaiTro(String maVaiTro) {
		this.maVaiTro = maVaiTro;
	}

	public String getTenVaiTro() {
		return tenVaiTro;
	}

	public void setTenVaiTro(String tenVaiTro) {
		this.tenVaiTro = tenVaiTro;
	}

	public String getDbRoleName() {
		return dbRoleName;
	}

	public void setDbRoleName(String dbRoleName) {
		this.dbRoleName = dbRoleName;
	}
}
