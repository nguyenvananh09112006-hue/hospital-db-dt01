package com.hospital.security;

import java.nio.charset.StandardCharsets;
import java.security.InvalidKeyException;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Instant;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Optional;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;
import tools.jackson.core.type.TypeReference;
import tools.jackson.databind.ObjectMapper;

@Component
public class JwtTokenProvider {

	private static final String HMAC_ALGORITHM = "HmacSHA256";
	private static final Base64.Encoder URL_ENCODER = Base64.getUrlEncoder().withoutPadding();
	private static final Base64.Decoder URL_DECODER = Base64.getUrlDecoder();

	private final ObjectMapper objectMapper;
	private final byte[] secretBytes;
	private final long expirationSeconds;

	public JwtTokenProvider(
			ObjectMapper objectMapper,
			@Value("${app.security.jwt-secret}") String jwtSecret,
			@Value("${app.security.jwt-expiration-seconds:3600}") long expirationSeconds
	) {
		this.objectMapper = objectMapper;
		this.secretBytes = jwtSecret.getBytes(StandardCharsets.UTF_8);
		this.expirationSeconds = expirationSeconds;
	}

	public long getExpirationSeconds() {
		return expirationSeconds;
	}

	public String generateToken(AuthenticatedUser user) {
		Instant now = Instant.now();
		long iat = now.getEpochSecond();
		long exp = now.plusSeconds(expirationSeconds).getEpochSecond();

		Map<String, Object> header = Map.of("alg", "HS256", "typ", "JWT");
		Map<String, Object> payload = new LinkedHashMap<>();
		payload.put("sub", user.tenDangNhap());
		payload.put("taiKhoanId", user.taiKhoanId());
		payload.put("nhanVienId", user.nhanVienId());
		payload.put("maVaiTro", user.maVaiTro());
		payload.put("dbRoleName", user.dbRoleName());
		payload.put("iat", iat);
		payload.put("exp", exp);

		String encodedHeader = URL_ENCODER.encodeToString(objectMapper.writeValueAsBytes(header));
		String encodedPayload = URL_ENCODER.encodeToString(objectMapper.writeValueAsBytes(payload));
		String signingInput = encodedHeader + "." + encodedPayload;
		String signature = URL_ENCODER.encodeToString(sign(signingInput));
		return signingInput + "." + signature;
	}

	public Optional<AuthenticatedUser> parseAndValidate(String token) {
		if (token == null || token.isBlank()) {
			return Optional.empty();
		}
		String[] parts = token.split("\\.");
		if (parts.length != 3) {
			return Optional.empty();
		}
		try {
			String signingInput = parts[0] + "." + parts[1];
			byte[] expectedSig = sign(signingInput);
			byte[] actualSig = URL_DECODER.decode(parts[2]);
			if (!MessageDigest.isEqual(expectedSig, actualSig)) {
				return Optional.empty();
			}

			byte[] payloadBytes = URL_DECODER.decode(parts[1]);
			Map<String, Object> claims = objectMapper.readValue(payloadBytes, new TypeReference<>() {});
			long exp = ((Number) claims.get("exp")).longValue();
			if (Instant.now().getEpochSecond() >= exp) {
				return Optional.empty();
			}

			Long taiKhoanId = ((Number) claims.get("taiKhoanId")).longValue();
			Long nhanVienId = ((Number) claims.get("nhanVienId")).longValue();
			String tenDangNhap = (String) claims.get("sub");
			String maVaiTro = (String) claims.get("maVaiTro");
			String dbRoleName = (String) claims.get("dbRoleName");

			return Optional.of(new AuthenticatedUser(taiKhoanId, nhanVienId, tenDangNhap, maVaiTro, dbRoleName));
		} catch (Exception ex) {
			return Optional.empty();
		}
	}

	private byte[] sign(String input) {
		try {
			Mac mac = Mac.getInstance(HMAC_ALGORITHM);
			mac.init(new SecretKeySpec(secretBytes, HMAC_ALGORITHM));
			return mac.doFinal(input.getBytes(StandardCharsets.UTF_8));
		} catch (NoSuchAlgorithmException | InvalidKeyException ex) {
			throw new IllegalStateException("Không thể ký JWT", ex);
		}
	}
}
