package com.hospital.config;

import java.util.List;

import com.hospital.dto.ApiResponse;
import com.hospital.security.JwtAuthenticationFilter;
import jakarta.servlet.DispatcherType;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;
import tools.jackson.databind.ObjectMapper;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

	@Bean
	PasswordEncoder passwordEncoder() {
		return new BCryptPasswordEncoder();
	}

	@Bean
	CorsConfigurationSource corsConfigurationSource() {
		CorsConfiguration config = new CorsConfiguration();
		config.setAllowedOriginPatterns(List.of("http://localhost:*", "http://127.0.0.1:*"));
		config.setAllowedMethods(List.of("GET", "POST", "PATCH", "PUT", "DELETE", "OPTIONS"));
		config.setAllowedHeaders(List.of("Authorization", "Content-Type", "Accept"));
		config.setExposedHeaders(List.of("Authorization"));
		config.setAllowCredentials(false);
		config.setMaxAge(3600L);

		UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
		source.registerCorsConfiguration("/api/**", config);
		return source;
	}

	@Bean
	SecurityFilterChain securityFilterChain(
			HttpSecurity http,
			JwtAuthenticationFilter jwtAuthenticationFilter,
			ObjectMapper objectMapper
	) throws Exception {
		return http
				.cors(Customizer.withDefaults())
				.csrf(AbstractHttpConfigurer::disable)
				.sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
				.authorizeHttpRequests(auth -> auth
						.dispatcherTypeMatchers(DispatcherType.FORWARD, DispatcherType.ERROR).permitAll()
						.requestMatchers(HttpMethod.OPTIONS, "/api/**").permitAll()
						.requestMatchers(
								"/",
								"/index.html",
								"/css/**",
								"/js/**",
								"/favicon.ico",
								"/error",
								"/api/health",
								"/api/auth/login",
								"/swagger-ui/**",
								"/swagger-ui.html",
								"/v3/api-docs/**"
						).permitAll()
						.requestMatchers(HttpMethod.POST, "/api/lich-hen").hasRole("HANH_CHINH")
						.requestMatchers(HttpMethod.GET, "/api/lich-hen").hasAnyRole("HANH_CHINH", "BAC_SI")
						.requestMatchers(HttpMethod.POST, "/api/ca-kham/*/bat-dau").hasRole("BAC_SI")
						.requestMatchers(HttpMethod.POST, "/api/ca-kham/*/chi-dinh").hasRole("BAC_SI")
						.requestMatchers(HttpMethod.POST, "/api/ca-kham/*/ket-thuc").hasRole("BAC_SI")
						.requestMatchers(HttpMethod.POST, "/api/don-thuoc").hasRole("BAC_SI")
						.requestMatchers(HttpMethod.PATCH, "/api/don-thuoc/*").hasRole("BAC_SI")
						.requestMatchers(HttpMethod.POST, "/api/don-thuoc/*/xuat-kho").hasRole("DUOC_SI")
						.requestMatchers(HttpMethod.POST, "/api/hoa-don/lap").hasRole("HANH_CHINH")
						.requestMatchers(HttpMethod.POST, "/api/hoa-don/*/thanh-toan").hasRole("HANH_CHINH")
						.requestMatchers(HttpMethod.GET, "/api/don-thuoc/*/lich-su").hasRole("ADMIN")
						.requestMatchers("/api/**").authenticated()
						.anyRequest().denyAll()
				)
				.exceptionHandling(ex -> ex
						.authenticationEntryPoint((request, response, authException) -> {
							response.setStatus(HttpStatus.UNAUTHORIZED.value());
							response.setContentType(MediaType.APPLICATION_JSON_VALUE);
							response.setCharacterEncoding("UTF-8");
							objectMapper.writeValue(
									response.getWriter(),
									ApiResponse.error("Chưa xác thực hoặc phiên đăng nhập đã hết hạn")
							);
						})
						.accessDeniedHandler((request, response, accessDeniedException) -> {
							response.setStatus(HttpStatus.FORBIDDEN.value());
							response.setContentType(MediaType.APPLICATION_JSON_VALUE);
							response.setCharacterEncoding("UTF-8");
							objectMapper.writeValue(
									response.getWriter(),
									ApiResponse.error("Bạn không có quyền truy cập tài nguyên này")
							);
						})
				)
				.addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class)
				.build();
	}
}
