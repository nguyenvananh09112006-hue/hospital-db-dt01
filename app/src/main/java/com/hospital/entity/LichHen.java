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

@Entity
@Table(name = "lich_hen")
public class LichHen {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "lich_hen_id")
	private Long lichHenId;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "benh_nhan_id", nullable = false)
	private BenhNhan benhNhan;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "bac_si_id", nullable = false)
	private NhanVien bacSi;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "khoa_phong_id", nullable = false)
	private KhoaPhong khoaPhong;

	@Column(name = "ngay_kham", nullable = false)
	private LocalDate ngayKham;

	@Column(name = "ca_kham", nullable = false, length = 20)
	private String caKham;

	@Column(name = "so_thu_tu", nullable = false)
	private Integer soThuTu;

	@Column(name = "trang_thai", nullable = false, length = 20)
	private String trangThai = "CHO_KHAM";

	@Column(name = "ly_do_huy", length = 255)
	private String lyDoHuy;

	public Long getLichHenId() {
		return lichHenId;
	}

	public void setLichHenId(Long lichHenId) {
		this.lichHenId = lichHenId;
	}

	public BenhNhan getBenhNhan() {
		return benhNhan;
	}

	public void setBenhNhan(BenhNhan benhNhan) {
		this.benhNhan = benhNhan;
	}

	public NhanVien getBacSi() {
		return bacSi;
	}

	public void setBacSi(NhanVien bacSi) {
		this.bacSi = bacSi;
	}

	public KhoaPhong getKhoaPhong() {
		return khoaPhong;
	}

	public void setKhoaPhong(KhoaPhong khoaPhong) {
		this.khoaPhong = khoaPhong;
	}

	public LocalDate getNgayKham() {
		return ngayKham;
	}

	public void setNgayKham(LocalDate ngayKham) {
		this.ngayKham = ngayKham;
	}

	public String getCaKham() {
		return caKham;
	}

	public void setCaKham(String caKham) {
		this.caKham = caKham;
	}

	public Integer getSoThuTu() {
		return soThuTu;
	}

	public void setSoThuTu(Integer soThuTu) {
		this.soThuTu = soThuTu;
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
