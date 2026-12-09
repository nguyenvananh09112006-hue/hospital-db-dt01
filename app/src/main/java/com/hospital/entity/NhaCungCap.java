package com.hospital.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "nha_cung_cap")
public class NhaCungCap {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "nha_cung_cap_id")
	private Long nhaCungCapId;

	@Column(name = "ma_ncc", nullable = false, unique = true, length = 20)
	private String maNcc;

	@Column(name = "ten_ncc", nullable = false, length = 150)
	private String tenNcc;

	@Column(name = "so_dien_thoai", length = 15)
	private String soDienThoai;

	@Column(name = "dia_chi", length = 255)
	private String diaChi;

	@Column(name = "is_active", nullable = false)
	private Boolean isActive = Boolean.TRUE;

	public Long getNhaCungCapId() {
		return nhaCungCapId;
	}

	public void setNhaCungCapId(Long nhaCungCapId) {
		this.nhaCungCapId = nhaCungCapId;
	}

	public String getMaNcc() {
		return maNcc;
	}

	public void setMaNcc(String maNcc) {
		this.maNcc = maNcc;
	}

	public String getTenNcc() {
		return tenNcc;
	}

	public void setTenNcc(String tenNcc) {
		this.tenNcc = tenNcc;
	}

	public String getSoDienThoai() {
		return soDienThoai;
	}

	public void setSoDienThoai(String soDienThoai) {
		this.soDienThoai = soDienThoai;
	}

	public String getDiaChi() {
		return diaChi;
	}

	public void setDiaChi(String diaChi) {
		this.diaChi = diaChi;
	}

	public Boolean getIsActive() {
		return isActive;
	}

	public void setIsActive(Boolean isActive) {
		this.isActive = isActive;
	}
}
