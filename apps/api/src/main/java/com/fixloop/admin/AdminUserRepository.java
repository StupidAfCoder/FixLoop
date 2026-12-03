package com.fixloop.admin;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import com.fixloop.admin.dto.AdminUserResponse;
import com.fixloop.auth.Role;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

/** Plain-SQL reads and writes for administrator account management. */
@Repository
public class AdminUserRepository {
    private static final String SELECT_COLUMNS =
        "SELECT u.id, u.email, u.full_name, u.role, u.department_id, d.name AS department_name, "
            + "u.scope_location_id, u.active, u.must_change_password FROM users u "
            + "LEFT JOIN departments d ON d.id = u.department_id";

    private static final RowMapper<AdminUserResponse> MAPPER = AdminUserRepository::mapRow;

    private final JdbcTemplate jdbc;

    public AdminUserRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<AdminUserResponse> findUsers(String role, UUID departmentId, String query) {
        StringBuilder sql = new StringBuilder(SELECT_COLUMNS).append(" WHERE TRUE");
        List<Object> params = new ArrayList<>();
        if (role != null && !role.isBlank()) {
            sql.append(" AND u.role = ?");
            params.add(role);
        }
        if (departmentId != null) {
            sql.append(" AND u.department_id = ?");
            params.add(departmentId);
        }
        if (query != null && !query.isBlank()) {
            String pattern = "%" + escapeLike(query.trim()) + "%";
            sql.append(" AND (u.full_name ILIKE ? ESCAPE '\\' OR u.email ILIKE ? ESCAPE '\\')");
            params.add(pattern);
            params.add(pattern);
        }
        // Administrators first, then supervisors, staff, and students.
        sql.append(" ORDER BY CASE u.role WHEN 'ADMIN' THEN 0 WHEN 'SUPERVISOR' THEN 1 "
            + "WHEN 'STAFF' THEN 2 ELSE 3 END, u.full_name ASC");
        return jdbc.query(sql.toString(), MAPPER, params.toArray());
    }

    public Optional<AdminUserResponse> findUserById(UUID id) {
        List<AdminUserResponse> rows =
            jdbc.query(SELECT_COLUMNS + " WHERE u.id = ?", MAPPER, id);
        return rows.stream().findFirst();
    }

    public UUID insertUser(String email, String passwordHash, String fullName, Role role,
                           UUID departmentId, UUID scopeLocationId) {
        return jdbc.queryForObject(
            "INSERT INTO users (email, password_hash, full_name, role, department_id, "
                + "scope_location_id, must_change_password) VALUES (?, ?, ?, ?, ?, ?, true) "
                + "RETURNING id",
            UUID.class, email, passwordHash, fullName, role.name(), departmentId,
            scopeLocationId);
    }

    public int updateUser(UUID id, Role role, UUID departmentId, UUID scopeLocationId,
                          boolean active) {
        return jdbc.update(
            "UPDATE users SET role = ?, department_id = ?, scope_location_id = ?, active = ? "
                + "WHERE id = ?",
            role.name(), departmentId, scopeLocationId, active, id);
    }

    /** Counted so the last active administrator can never remove themselves. */
    public int countActiveAdminsExcluding(UUID excludedId) {
        Integer count = jdbc.queryForObject(
            "SELECT count(*) FROM users WHERE role = 'ADMIN' AND active = true AND id <> ?",
            Integer.class, excludedId);
        return count == null ? 0 : count;
    }

    private static AdminUserResponse mapRow(ResultSet rs, int rowNumber) throws SQLException {
        return new AdminUserResponse(
            rs.getObject("id", UUID.class),
            rs.getString("email"),
            rs.getString("full_name"),
            Role.valueOf(rs.getString("role")),
            rs.getObject("department_id", UUID.class),
            rs.getString("department_name"),
            rs.getObject("scope_location_id", UUID.class),
            rs.getBoolean("active"),
            rs.getBoolean("must_change_password"));
    }

    private static String escapeLike(String value) {
        return value.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_");
    }
}
