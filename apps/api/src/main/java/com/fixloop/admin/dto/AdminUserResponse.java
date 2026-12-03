package com.fixloop.admin.dto;

import java.util.UUID;

import com.fixloop.auth.Role;

/**
 * A user as an administrator sees them. The password hash is never part of this
 * view, so it cannot leak through an admin screen.
 */
public record AdminUserResponse(
        UUID id,
        String email,
        String fullName,
        Role role,
        UUID departmentId,
        String departmentName,
        UUID scopeLocationId,
        boolean active,
        boolean mustChangePassword) {
}
