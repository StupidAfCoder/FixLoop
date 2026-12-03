package com.fixloop.analytics;

import java.math.BigDecimal;
import java.sql.Date;
import java.util.List;
import java.util.UUID;

import com.fixloop.analytics.dto.AnalyticsSummaryResponse.DailyCreatedCount;
import com.fixloop.analytics.dto.AnalyticsSummaryResponse.StatusCount;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

/**
 * Queries the analytics database views ({@code v_open_by_status},
 * {@code v_open_by_department}, {@code v_created_per_day}) plus direct
 * aggregates over {@code complaints} for MTTR, hotspots and department
 * performance. Nothing here is computed in Java from a full table scan.
 */
@Repository
public class AnalyticsRepository {
    private final JdbcTemplate jdbc;

    public AnalyticsRepository(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<StatusCount> findStatusCounts() {
        return jdbc.query(
            "SELECT status, total FROM v_open_by_status ORDER BY status ASC",
            (rs, rowNum) -> new StatusCount(rs.getString("status"), rs.getLong("total")));
    }

    public List<DepartmentRow> findOpenByDepartment() {
        return jdbc.query(
            "SELECT d.id AS department_id, d.code AS department_code, v.department AS department_name, "
                + "d.kind AS department_kind, v.total "
                + "FROM v_open_by_department v "
                + "JOIN departments d ON d.name = v.department "
                + "ORDER BY v.total DESC, v.department ASC",
            (rs, rowNum) -> new DepartmentRow(
                rs.getObject("department_id", UUID.class),
                rs.getString("department_code"),
                rs.getString("department_name"),
                rs.getString("department_kind"),
                rs.getLong("total")));
    }

    public List<DailyCreatedCount> findCreatedPerDay() {
        return jdbc.query(
            "SELECT day, total FROM v_created_per_day ORDER BY day ASC",
            (rs, rowNum) -> {
                Date day = rs.getDate("day");
                return new DailyCreatedCount(day == null ? null : day.toLocalDate(), rs.getLong("total"));
            });
    }

    public long countOverdueOpen() {
        Long count = jdbc.queryForObject(
            "SELECT count(*) FROM complaints "
                + "WHERE sla_due_at IS NOT NULL AND sla_due_at < now() "
                + "AND status NOT IN ('RESOLVED', 'VERIFIED', 'REJECTED')",
            Long.class);
        return count == null ? 0L : count;
    }

    /**
     * Mean hours from creation to resolution over a 90-day window.
     *
     * <p>Resolved complaints only: complaints still open would bias the mean
     * downwards, and a reopening resets {@code resolved_at}, so the value tracks
     * the current fix, not the first attempt.
     */
    public Double averageResolutionHours() {
        BigDecimal hours = jdbc.queryForObject(
            "SELECT avg(extract(epoch from (resolved_at - created_at)) / 3600.0) AS avg_hours "
                + "FROM complaints "
                + "WHERE resolved_at IS NOT NULL "
                + "AND created_at > now() - interval '90 days'",
            BigDecimal.class);
        return hours == null ? null : hours.doubleValue();
    }

    /** Top locations by intake volume in the same 90-day window. */
    public List<HotspotRow> findHotspots() {
        return jdbc.query(
            "SELECT l.name AS location_name, count(*) AS total "
                + "FROM complaints c "
                + "JOIN locations l ON l.id = c.location_id "
                + "WHERE c.created_at > now() - interval '90 days' "
                + "GROUP BY l.name "
                + "ORDER BY count(*) DESC, l.name ASC "
                + "LIMIT 5",
            (rs, rowNum) -> new HotspotRow(rs.getString("location_name"), rs.getLong("total")));
    }

    /** Per-department open/resolved volume and mean time to resolve. */
    public List<DepartmentPerformanceRow> findDepartmentPerformance() {
        return jdbc.query(
            "SELECT d.id AS department_id, d.code AS department_code, d.name AS department_name, "
                + "d.kind AS department_kind, "
                + "count(c.id) FILTER (WHERE c.status NOT IN ('VERIFIED', 'REJECTED')) AS open_count, "
                + "count(c.id) FILTER (WHERE c.status IN ('RESOLVED', 'VERIFIED')) AS resolved_count, "
                + "avg(extract(epoch from (c.resolved_at - c.created_at)) / 3600.0) "
                + "    FILTER (WHERE c.resolved_at IS NOT NULL) AS avg_hours "
                + "FROM departments d "
                + "LEFT JOIN complaints c ON c.department_id = d.id "
                + "GROUP BY d.id, d.code, d.name, d.kind "
                + "ORDER BY d.code ASC",
            (rs, rowNum) -> {
                BigDecimal avgHours = rs.getBigDecimal("avg_hours");
                return new DepartmentPerformanceRow(
                    rs.getObject("department_id", UUID.class),
                    rs.getString("department_code"),
                    rs.getString("department_name"),
                    rs.getString("department_kind"),
                    rs.getLong("open_count"),
                    rs.getLong("resolved_count"),
                    avgHours == null ? null : avgHours.doubleValue());
            });
    }

    public record DepartmentRow(
            UUID departmentId,
            String departmentCode,
            String departmentName,
            String departmentKind,
            long openCount) {
    }

    public record HotspotRow(String locationName, long count) {
    }

    public record DepartmentPerformanceRow(
            UUID departmentId,
            String departmentCode,
            String departmentName,
            String departmentKind,
            long openCount,
            long resolvedCount,
            Double averageResolutionHours) {
    }
}
