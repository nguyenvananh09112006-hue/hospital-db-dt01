package com.hospital;

import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;

/**
 * Lớp nền cho kiểm thử tích hợp trên PostgreSQL 18 thật qua Testcontainers.
 * Các thành viên (TV2, TV3, TV4, TV5) chỉ cần extends lớp này để viết ca kiểm thử CSDL/API.
 */
@SpringBootTest
@Import(TestcontainersConfiguration.class)
@ActiveProfiles("test")
public abstract class AbstractIntegrationTest {
}
