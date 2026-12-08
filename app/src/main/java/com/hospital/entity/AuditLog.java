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
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

@Entity
@Table(name = "audit_log")
public class AuditLog {

	@Id
	@GeneratedValue(strategy = GenerationType.IDENTITY)
	@Column(name = "audit_log_id")
	private Long auditLogId;

	@Column(name = "ten_bang", nullable = false, length = 63)
	private String tenBang;

	@Column(name = "ban_ghi_id", nullable = false, length = 64)
	private String banGhiId;

	@Column(name = "hanh_dong", nullable = false, length = 20)
	private String hanhDong;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "nguoi_thuc_hien")
	private TaiKhoan nguoiThucHien;

	@Column(name = "thoi_diem", nullable = false)
	private OffsetDateTime thoiDiem = OffsetDateTime.now();

	@JdbcTypeCode(SqlTypes.JSON)
	@Column(name = "data_changes", nullable = false, columnDefinition = "jsonb")
	private String dataChanges;

	public Long getAuditLogId() {
		return auditLogId;
	}

	public void setAuditLogId(Long auditLogId) {
		this.auditLogId = auditLogId;
	}

	public String getTenBang() {
		return tenBang;
	}

	public void setTenBang(String tenBang) {
		this.tenBang = tenBang;
	}

	public String getBanGhiId() {
		return banGhiId;
	}

	public void setBanGhiId(String banGhiId) {
		this.banGhiId = banGhiId;
	}

	public String getHanhDong() {
		return hanhDong;
	}

	public void setHanhDong(String hanhDong) {
		this.hanhDong = hanhDong;
	}

	public TaiKhoan getNguoiThucHien() {
		return nguoiThucHien;
	}

	public void setNguoiThucHien(TaiKhoan nguoiThucHien) {
		this.nguoiThucHien = nguoiThucHien;
	}

	public OffsetDateTime getThoiDiem() {
		return thoiDiem;
	}

	public void setThoiDiem(OffsetDateTime thoiDiem) {
		this.thoiDiem = thoiDiem;
	}

	public String getDataChanges() {
		return dataChanges;
	}

	public void setDataChanges(String dataChanges) {
		this.dataChanges = dataChanges;
	}
}
