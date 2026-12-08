package com.hospital.entity;

import java.math.BigDecimal;
import java.time.LocalDate;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "the_bhyt")
public class TheBhyt {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "the_bhyt_id")
	private Long theBhytId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "benh_nhan_id", nullable = false)
	private BenhNhan benhNhan;

	@Column(name = "ma_bhyt", nullable = false, unique = true, length = 15)
	private String maBhyt;

	@Column(name = "muc_huong", nullable = false, precision = 5, scale = 2)
	private BigDecimal mucHuong;

	@Column(name = "tu_ngay", nullable = false)
	private LocalDate tuNgay;

	@Column(name = "den_ngay", nullable = false)
	private LocalDate denNgay;

	@Column(name = "is_active", nullable = false)
	private Boolean isActive = Boolean.TRUE;

	public Long getTheBhytId() {
		return theBhytId;
	}

	public void setTheBhytId(Long theBhytId) {
		this.theBhytId = theBhytId;
	}

	public BenhNhan getBenhNhan() {
		return benhNhan;
	}

	public void setBenhNhan(BenhNhan benhNhan) {
		this.benhNhan = benhNhan;
	}

	public String getMaBhyt() {
		return maBhyt;
	}

	public void setMaBhyt(String maBhyt) {
		this.maBhyt = maBhyt;
	}

	public BigDecimal getMucHuong() {
		return mucHuong;
	}

	public void setMucHuong(BigDecimal mucHuong) {
		this.mucHuong = mucHuong;
	}

	public LocalDate getTuNgay() {
		return tuNgay;
	}

	public void setTuNgay(LocalDate tuNgay) {
		this.tuNgay = tuNgay;
	}

	public LocalDate getDenNgay() {
		return denNgay;
	}

	public void setDenNgay(LocalDate denNgay) {
		this.denNgay = denNgay;
	}

	public Boolean getIsActive() {
		return isActive;
	}

	public void setIsActive(Boolean isActive) {
		this.isActive = isActive;
	}
}
