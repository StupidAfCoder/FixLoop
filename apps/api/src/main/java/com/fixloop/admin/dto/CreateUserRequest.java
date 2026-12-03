package com.fixloop.admin.dto;

import java.util.UUID;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * A staff account an administrator creates. The password is generated on the
 * server and returned once, so no weak password is ever chosen by hand.
 */
public record CreateUserRequest(
        @NotBlank(message = "is required")
        @Email(message = "must be a valid email address")
        @Size(max = 254, message = "must be at most 254 characters")
        String email,
        @NotBlank(message = "is required")
        @Size(min = 2, max = 120, message = "must be between 2 and 120 characters")
        String fullName,
        @NotBlank(message = "is required")
        String role,
        UUID departmentId,
        UUID scopeLocationId) {
}
