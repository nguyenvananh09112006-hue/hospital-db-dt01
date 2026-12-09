package com.hospital.entity;

import java.math.BigDecimal;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "dich_vu_cls")
public class DichVuCls {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "dich_vu_cls_id")
	private Long dichVuClsId;

	@Column(name = "ma_dich_vu", nullable = false, unique = true, length = 20)
	private String maDichVu;

	@Column(name = "ten_dich_vu", nullable = false, length = 150)
	private String tenDichVu;

	@Column(name = "loai_dich_vu", nullable = false, length = 30)
	private String loaiDichVu;

	@Column(name = "don_gia", nullable = false, precision = 12, scale = 2)
	private BigDecimal donGia;

	@Column(name = "thuoc_bhyt", nullable = false)
	private Boolean thuocBhyt = Boolean.FALSE;

	@Column(name = "is_active", nullable = false)
	private Boolean isActive = Boolean.TRUE;

	public Long getDichVuClsId() {
		return dichVuClsId;
	}

	public void setDichVuClsId(Long dichVuClsId) {
		this.dichVuClsId = dichVuClsId;
	}

	public String getMaDichVu() {
		return maDichVu;
	}

	public void setMaDichVu(String maDichVu) {
		this.maDichVu = maDichVu;
	}

	public String getTenDichVu() {
		return tenDichVu;
	}

	public void setTenDichVu(String tenDichVu) {
		this.tenDichVu = tenDichVu;
	}

	public String getLoaiDichVu() {
		return loaiDichVu;
	}

	public void setLoaiDichVu(String loaiDichVu) {
		this.loaiDichVu = loaiDichVu;
	}

	public BigDecimal getDonGia() {
		return donGia;
	}

	public void setDonGia(BigDecimal donGia) {
		this.donGia = donGia;
	}

	public Boolean getThuocBhyt() {
		return thuocBhyt;
	}

	public void setThuocBhyt(Boolean thuocBhyt) {
		this.thuocBhyt = thuocBhyt;
	}

	public Boolean getIsActive() {
		return isActive;
	}

	public void setIsActive(Boolean isActive) {
		this.isActive = isActive;
	}
}
