package com.hospital.entity;

import java.time.LocalDate;
import java.time.OffsetDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "benh_nhan")
public class BenhNhan {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "benh_nhan_id")
	private Long benhNhanId;

	@Column(name = "ma_benh_nhan", nullable = false, unique = true, length = 20)
	private String maBenhNhan;

	@Column(name = "ho_ten", nullable = false, length = 120)
	private String hoTen;

	@Column(name = "ngay_sinh", nullable = false)
	private LocalDate ngaySinh;

	@Column(name = "gioi_tinh", nullable = false, length = 10)
	private String gioiTinh;

	@Column(name = "cccd", unique = true, length = 12)
	private String cccd;

	@Column(name = "so_dien_thoai", length = 15)
	private String soDienThoai;

	@Column(name = "dia_chi", length = 255)
	private String diaChi;

	@Column(name = "ngay_tao", nullable = false)
	private OffsetDateTime ngayTao = OffsetDateTime.now();

	public Long getBenhNhanId() {
		return benhNhanId;
	}

	public void setBenhNhanId(Long benhNhanId) {
		this.benhNhanId = benhNhanId;
	}

	public String getMaBenhNhan() {
		return maBenhNhan;
	}

	public void setMaBenhNhan(String maBenhNhan) {
		this.maBenhNhan = maBenhNhan;
	}

	public String getHoTen() {
		return hoTen;
	}

	public void setHoTen(String hoTen) {
		this.hoTen = hoTen;
	}

	public LocalDate getNgaySinh() {
		return ngaySinh;
	}

	public void setNgaySinh(LocalDate ngaySinh) {
		this.ngaySinh = ngaySinh;
	}

	public String getGioiTinh() {
		return gioiTinh;
	}

	public void setGioiTinh(String gioiTinh) {
		this.gioiTinh = gioiTinh;
	}

	public String getCccd() {
		return cccd;
	}

	public void setCccd(String cccd) {
		this.cccd = cccd;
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

	public OffsetDateTime getNgayTao() {
		return ngayTao;
	}

	public void setNgayTao(OffsetDateTime ngayTao) {
		this.ngayTao = ngayTao;
	}
}
