package com.hospital.entity;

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
import jakarta.persistence.UniqueConstraint;

@Entity
@Table(
		name = "lo_thuoc",
		uniqueConstraints = @UniqueConstraint(columnNames = {"thuoc_id", "so_lo"})
)
public class LoThuoc {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "lo_thuoc_id")
	private Long loThuocId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "thuoc_id", nullable = false)
	private Thuoc thuoc;

	@Column(name = "so_lo", nullable = false, length = 50)
	private String soLo;

	@Column(name = "ngay_san_xuat", nullable = false)
	private LocalDate ngaySanXuat;

	@Column(name = "han_su_dung", nullable = false)
	private LocalDate hanSuDung;

	@Column(name = "so_luong_ton", nullable = false)
	private Integer soLuongTon = 0;

	public Long getLoThuocId() {
		return loThuocId;
	}

	public void setLoThuocId(Long loThuocId) {
		this.loThuocId = loThuocId;
	}

	public Thuoc getThuoc() {
		return thuoc;
	}

	public void setThuoc(Thuoc thuoc) {
		this.thuoc = thuoc;
	}

	public String getSoLo() {
		return soLo;
	}

	public void setSoLo(String soLo) {
		this.soLo = soLo;
	}

	public LocalDate getNgaySanXuat() {
		return ngaySanXuat;
	}

	public void setNgaySanXuat(LocalDate ngaySanXuat) {
		this.ngaySanXuat = ngaySanXuat;
	}

	public LocalDate getHanSuDung() {
		return hanSuDung;
	}

	public void setHanSuDung(LocalDate hanSuDung) {
		this.hanSuDung = hanSuDung;
	}

	public Integer getSoLuongTon() {
		return soLuongTon;
	}

	public void setSoLuongTon(Integer soLuongTon) {
		this.soLuongTon = soLuongTon;
	}
}
