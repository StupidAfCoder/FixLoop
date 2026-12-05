package com.fixloop.admin;

import java.util.List;
import java.util.UUID;

import com.fixloop.admin.dto.AdminUserResponse;
import com.fixloop.admin.dto.CreateUserRequest;
import com.fixloop.admin.dto.CreatedAccountResponse;
import com.fixloop.admin.dto.ResetPasswordResponse;
import com.fixloop.admin.dto.UpdateUserRequest;
import com.fixloop.auth.AuthPrincipal;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** Administrator console: accounts, roles, departments and scopes. */
@RestController
@RequestMapping("/api/v1/admin")
@PreAuthorize("hasRole('ADMIN')")
public class AdminController {
    private final AdminService adminService;

    public AdminController(AdminService adminService) {
        this.adminService = adminService;
    }

    @GetMapping("/users")
    public List<AdminUserResponse> users(
            @AuthenticationPrincipal Jwt jwt,
            @RequestParam(required = false) String role,
            @RequestParam(required = false) UUID departmentId,
            @RequestParam(required = false) String q) {
        return adminService.listUsers(AuthPrincipal.userId(jwt), role, departmentId, q);
    }

    @PostMapping("/users")
    public ResponseEntity<CreatedAccountResponse> create(
            @AuthenticationPrincipal Jwt jwt,
            @Valid @RequestBody CreateUserRequest request) {
        CreatedAccountResponse created =
            adminService.createUser(AuthPrincipal.userId(jwt), request);
        return ResponseEntity.status(HttpStatus.CREATED).body(created);
    }

    /**
     * Replaces a forgotten password with a new one-time password. The response
     * carries it once; it cannot be looked up again afterwards.
     */
    @PostMapping("/users/{id}/reset-password")
    public ResetPasswordResponse resetPassword(@AuthenticationPrincipal Jwt jwt,
                                              @PathVariable UUID id) {
        return adminService.resetPassword(AuthPrincipal.userId(jwt), id);
    }

    @PatchMapping("/users/{id}")
    public AdminUserResponse update(
            @AuthenticationPrincipal Jwt jwt,
            @PathVariable UUID id,
            @RequestBody UpdateUserRequest request) {
        return adminService.updateUser(AuthPrincipal.userId(jwt), id, request);
    }
}
