package com.fixloop.admin.dto;

import java.util.UUID;

/** A partial change: every null field keeps its current value. */
public record UpdateUserRequest(
        String role,
        UUID departmentId,
        UUID scopeLocationId,
        Boolean active) {
}
