package com.fixloop.analytics.dto;

import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/**
 * Operational dashboard metrics backed by database views.
 *
 * <p>The trailing fields are operational detail and are deliberately empty for a
 * STUDENT caller: MTTR, hotspots and department performance describe how the
 * campus responds, which is staff information, not reporter information.
 */
public record AnalyticsSummaryResponse(
        long totalComplaints,
        long openCount,
        long inProgressCount,
        long awaitingVerificationCount,
        long verifiedCount,
        long rejectedCount,
        long overdueCount,
        List<StatusCount> byStatus,
        List<DepartmentCount> byDepartment,
        List<DailyCreatedCount> createdPerDay,
        Double mttrHours,
        List<HotspotCount> hotspots,
        List<DepartmentPerformance> departmentPerformance) {

    public record StatusCount(String status, long count) {
    }

    public record DepartmentCount(
            UUID departmentId,
            String departmentCode,
            String departmentName,
            long openCount) {
    }

    public record DailyCreatedCount(LocalDate day, long count) {
    }

    /** A location that generated the most complaints in the reporting window. */
    public record HotspotCount(String locationName, long count) {
    }

    /** FR-1004: per-department throughput and time to resolve. */
    public record DepartmentPerformance(
            UUID departmentId,
            String departmentCode,
            String departmentName,
            long openCount,
            long resolvedCount,
            Double averageResolutionHours) {
    }
}
