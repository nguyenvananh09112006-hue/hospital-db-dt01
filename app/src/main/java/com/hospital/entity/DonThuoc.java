package com.hospital.entity;

import java.time.OffsetDateTime;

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
@Table(name = "don_thuoc")
public class DonThuoc {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "don_thuoc_id")
	private Long donThuocId;

	@Column(name = "ma_don_thuoc", nullable = false, unique = true, length = 25)
	private String maDonThuoc;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "ca_kham_id", nullable = false)
	private CaKham caKham;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "bac_si_id", nullable = false)
	private NhanVien bacSi;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "duoc_si_xuat_id")
	private NhanVien duocSiXuat;

	@Column(name = "ngay_ke", nullable = false)
	private OffsetDateTime ngayKe = OffsetDateTime.now();

	@Column(name = "thoi_gian_xuat")
	private OffsetDateTime thoiGianXuat;

	@Column(name = "loi_dan", columnDefinition = "TEXT")
	private String loiDan;

	@Column(name = "trang_thai", nullable = false, length = 20)
	private String trangThai = "CHO_XUAT";

	@Column(name = "ly_do_huy", length = 255)
	private String lyDoHuy;

	public Long getDonThuocId() {
		return donThuocId;
	}

	public void setDonThuocId(Long donThuocId) {
		this.donThuocId = donThuocId;
	}

	public String getMaDonThuoc() {
		return maDonThuoc;
	}

	public void setMaDonThuoc(String maDonThuoc) {
		this.maDonThuoc = maDonThuoc;
	}

	public CaKham getCaKham() {
		return caKham;
	}

	public void setCaKham(CaKham caKham) {
		this.caKham = caKham;
	}

	public NhanVien getBacSi() {
		return bacSi;
	}

	public void setBacSi(NhanVien bacSi) {
		this.bacSi = bacSi;
	}

	public NhanVien getDuocSiXuat() {
		return duocSiXuat;
	}

	public void setDuocSiXuat(NhanVien duocSiXuat) {
		this.duocSiXuat = duocSiXuat;
	}

	public OffsetDateTime getNgayKe() {
		return ngayKe;
	}

	public void setNgayKe(OffsetDateTime ngayKe) {
		this.ngayKe = ngayKe;
	}

	public OffsetDateTime getThoiGianXuat() {
		return thoiGianXuat;
	}

	public void setThoiGianXuat(OffsetDateTime thoiGianXuat) {
		this.thoiGianXuat = thoiGianXuat;
	}

	public String getLoiDan() {
		return loiDan;
	}

	public void setLoiDan(String loiDan) {
		this.loiDan = loiDan;
	}

	public String getTrangThai() {
		return trangThai;
	}

	public void setTrangThai(String trangThai) {
		this.trangThai = trangThai;
	}

	public String getLyDoHuy() {
		return lyDoHuy;
	}

	public void setLyDoHuy(String lyDoHuy) {
		this.lyDoHuy = lyDoHuy;
	}
}
