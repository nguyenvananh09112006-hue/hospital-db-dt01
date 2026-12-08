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
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "tai_khoan")
public class TaiKhoan {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "tai_khoan_id")
	private Long taiKhoanId;

	@OneToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "nhan_vien_id", nullable = false, unique = true)
	private NhanVien nhanVien;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "vai_tro_id", nullable = false)
	private VaiTro vaiTro;

	@Column(name = "ten_dang_nhap", nullable = false, unique = true, length = 60)
	private String tenDangNhap;

	@Column(name = "mat_khau_hash", nullable = false, length = 255)
	private String matKhauHash;

	@Column(name = "is_active", nullable = false)
	private Boolean isActive = Boolean.TRUE;

	@Column(name = "ngay_tao", nullable = false)
	private OffsetDateTime ngayTao = OffsetDateTime.now();

	public Long getTaiKhoanId() {
		return taiKhoanId;
	}

	public void setTaiKhoanId(Long taiKhoanId) {
		this.taiKhoanId = taiKhoanId;
	}

	public NhanVien getNhanVien() {
		return nhanVien;
	}

	public void setNhanVien(NhanVien nhanVien) {
		this.nhanVien = nhanVien;
	}

	public VaiTro getVaiTro() {
		return vaiTro;
	}

	public void setVaiTro(VaiTro vaiTro) {
		this.vaiTro = vaiTro;
	}

	public String getTenDangNhap() {
		return tenDangNhap;
	}

	public void setTenDangNhap(String tenDangNhap) {
		this.tenDangNhap = tenDangNhap;
	}

	public String getMatKhauHash() {
		return matKhauHash;
	}

	public void setMatKhauHash(String matKhauHash) {
		this.matKhauHash = matKhauHash;
	}

	public Boolean getIsActive() {
		return isActive;
	}

	public void setIsActive(Boolean isActive) {
		this.isActive = isActive;
	}

	public OffsetDateTime getNgayTao() {
		return ngayTao;
	}

	public void setNgayTao(OffsetDateTime ngayTao) {
		this.ngayTao = ngayTao;
	}
}
