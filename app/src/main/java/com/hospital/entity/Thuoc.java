package com.hospital.entity;

import java.math.BigDecimal;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "thuoc")
public class Thuoc {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "thuoc_id")
	private Long thuocId;

	@Column(name = "ma_thuoc", nullable = false, unique = true, length = 20)
	private String maThuoc;

	@Column(name = "ten_thuoc", nullable = false, length = 150)
	private String tenThuoc;

	@Column(name = "hoat_chat", length = 150)
	private String hoatChat;

	@Column(name = "don_vi_tinh", nullable = false, length = 30)
	private String donViTinh;

	@Column(name = "gia_ban", nullable = false, precision = 12, scale = 2)
	private BigDecimal giaBan;

	@Column(name = "nguong_canh_bao", nullable = false)
	private Integer nguongCanhBao = 0;

	@Column(name = "thuoc_bhyt", nullable = false)
	private Boolean thuocBhyt = Boolean.FALSE;

	@Column(name = "is_active", nullable = false)
	private Boolean isActive = Boolean.TRUE;

	public Long getThuocId() {
		return thuocId;
	}

	public void setThuocId(Long thuocId) {
		this.thuocId = thuocId;
	}

	public String getMaThuoc() {
		return maThuoc;
	}

	public void setMaThuoc(String maThuoc) {
		this.maThuoc = maThuoc;
	}

	public String getTenThuoc() {
		return tenThuoc;
	}

	public void setTenThuoc(String tenThuoc) {
		this.tenThuoc = tenThuoc;
	}

	public String getHoatChat() {
		return hoatChat;
	}

	public void setHoatChat(String hoatChat) {
		this.hoatChat = hoatChat;
	}

	public String getDonViTinh() {
		return donViTinh;
	}

	public void setDonViTinh(String donViTinh) {
		this.donViTinh = donViTinh;
	}

	public BigDecimal getGiaBan() {
		return giaBan;
	}

	public void setGiaBan(BigDecimal giaBan) {
		this.giaBan = giaBan;
	}

	public Integer getNguongCanhBao() {
		return nguongCanhBao;
	}

	public void setNguongCanhBao(Integer nguongCanhBao) {
		this.nguongCanhBao = nguongCanhBao;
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
