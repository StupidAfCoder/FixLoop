package com.fixloop.admin;

import java.security.SecureRandom;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

import com.fixloop.admin.dto.AdminUserResponse;
import com.fixloop.admin.dto.CreateUserRequest;
import com.fixloop.admin.dto.CreatedAccountResponse;
import com.fixloop.admin.dto.ResetPasswordResponse;
import com.fixloop.admin.dto.UpdateUserRequest;
import com.fixloop.auth.AuthService;
import com.fixloop.auth.PasswordPolicy;
import com.fixloop.auth.RefreshTokenRepository;
import com.fixloop.auth.Role;
import com.fixloop.auth.UserAccount;
import com.fixloop.auth.UserRepository;
import com.fixloop.common.ApiException;
import com.fixloop.directory.DirectoryRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * The administrator console: staff accounts, roles, departments and scopes.
 *
 * <p>Two lock-outs are refused outright: an administrator cannot change their
 * own role or active flag, and the last active administrator cannot be demoted
 * or disabled. A change revokes the affected sessions, because the role and
 * department live inside the access token.
 */
@Service
public class AdminService {
    private static final Logger log = LoggerFactory.getLogger(AdminService.class);

    /** No 0/O, 1/l/I: the password is read aloud or typed from a message. */
    private static final String TEMP_PASSWORD_ALPHABET =
        "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789";
    private static final int TEMP_PASSWORD_LENGTH = 16;
    private static final SecureRandom RANDOM = new SecureRandom();

    private final AdminUserRepository adminUsers;
    private final UserRepository users;
    private final RefreshTokenRepository refreshTokens;
    private final DirectoryRepository directory;
    private final AuthService authService;
    private final PasswordEncoder passwordEncoder;

    public AdminService(AdminUserRepository adminUsers, UserRepository users,
                        RefreshTokenRepository refreshTokens, DirectoryRepository directory,
                        AuthService authService, PasswordEncoder passwordEncoder) {
        this.adminUsers = adminUsers;
        this.users = users;
        this.refreshTokens = refreshTokens;
        this.directory = directory;
        this.authService = authService;
        this.passwordEncoder = passwordEncoder;
    }

    @Transactional(readOnly = true)
    public List<AdminUserResponse> listUsers(UUID callerId, String role, UUID departmentId,
                                             String query) {
        requireAdmin(callerId);
        String normalisedRole = null;
        if (role != null && !role.isBlank()) {
            normalisedRole = parseRole(role).name();
        }
        return adminUsers.findUsers(normalisedRole, departmentId, query);
    }

    @Transactional
    public CreatedAccountResponse createUser(UUID callerId, CreateUserRequest request) {
        requireAdmin(callerId);
        String email = normaliseEmail(request.email());
        String fullName = normaliseName(request.fullName());
        Role role = parseRole(request.role());
        if (role == Role.STUDENT) {
            throw ApiException.badRequest("INVALID_ROLE",
                "Students create their own accounts through registration.");
        }
        if (users.emailExists(email)) {
            throw ApiException.conflict("EMAIL_ALREADY_REGISTERED",
                "An account already exists for this address.");
        }

        UUID departmentId = request.departmentId();
        if (role == Role.STAFF && departmentId == null) {
            throw ApiException.badRequest("DEPARTMENT_REQUIRED",
                "A staff member must belong to a department.");
        }
        if (departmentId != null) {
            requireActiveDepartment(departmentId);
        }
        if (request.scopeLocationId() != null) {
            directory.findActiveLocationById(request.scopeLocationId())
                .orElseThrow(() -> ApiException.unprocessable("INVALID_LOCATION",
                    "Selected scope location does not exist or is inactive."));
        }

        String temporaryPassword = newTemporaryPassword();
        UUID id = adminUsers.insertUser(email, passwordEncoder.encode(temporaryPassword),
            fullName, role, departmentId, request.scopeLocationId());
        AdminUserResponse created = adminUsers.findUserById(id)
            .orElseThrow(() -> new IllegalStateException("Created account not found"));
        log.info("Administrator {} created {} account {}", callerId, role, id);
        return new CreatedAccountResponse(created, temporaryPassword);
    }

    /**
     * Replaces a forgotten password with a new one-time password, so a
     * supervisor does not need a duplicate account.
     *
     * <p>The old password stops working immediately and every refresh token is
     * revoked, so no other device can renew a session; an access token already
     * issued remains valid for at most its short lifetime. The account is marked
     * {@code must_change_password}, so the token it can obtain is confined to
     * changing the password (see {@code PasswordChangeRequiredFilter}).
     *
     * <p>An administrator cannot reset their own password here: that would end
     * their own session mid-action. Another administrator can do it.
     */
    @Transactional
    public ResetPasswordResponse resetPassword(UUID callerId, UUID userId) {
        requireAdmin(callerId);
        if (userId.equals(callerId)) {
            throw ApiException.forbidden("SELF_RESET_FORBIDDEN",
                "Ask another administrator to reset your password.");
        }
        adminUsers.findUserById(userId)
            .orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND",
                "That account does not exist."));

        String temporaryPassword = newTemporaryPassword();
        users.updatePasswordHash(userId, passwordEncoder.encode(temporaryPassword), true);
        refreshTokens.revokeAllForUser(userId);
        log.info("Administrator {} reset the password for account {}", callerId, userId);
        AdminUserResponse updated = adminUsers.findUserById(userId)
            .orElseThrow(() -> new IllegalStateException("Reset account not found"));
        return new ResetPasswordResponse(updated, temporaryPassword);
    }

    @Transactional
    public AdminUserResponse updateUser(UUID callerId, UUID userId, UpdateUserRequest request) {
        UserAccount caller = requireAdmin(callerId);
        AdminUserResponse current = adminUsers.findUserById(userId)
            .orElseThrow(() -> ApiException.notFound("USER_NOT_FOUND",
                "That account does not exist."));

        Role newRole = request.role() == null || request.role().isBlank()
            ? current.role()
            : parseRole(request.role());
        boolean newActive = request.active() == null ? current.active() : request.active();
        UUID newDepartmentId = request.departmentId() == null
            ? current.departmentId()
            : request.departmentId();
        UUID newScopeLocationId = request.scopeLocationId() == null
            ? current.scopeLocationId()
            : request.scopeLocationId();

        boolean roleChanged = newRole != current.role();
        boolean activeChanged = newActive != current.active();

        if (userId.equals(caller.id()) && (roleChanged || activeChanged)) {
            throw ApiException.forbidden("SELF_UPDATE_FORBIDDEN",
                "Ask another administrator to change your own role or status.");
        }
        if (current.role() == Role.ADMIN && (newRole != Role.ADMIN || !newActive)
                && adminUsers.countActiveAdminsExcluding(userId) == 0) {
            throw ApiException.conflict("LAST_ADMIN",
                "At least one active administrator must remain.");
        }
        if (newRole == Role.STAFF && newDepartmentId == null) {
            throw ApiException.unprocessable("STAFF_DEPARTMENT_REQUIRED",
                "A staff member must belong to a department.");
        }
        if (request.departmentId() != null) {
            requireActiveDepartment(request.departmentId());
        }
        if (request.scopeLocationId() != null) {
            directory.findActiveLocationById(request.scopeLocationId())
                .orElseThrow(() -> ApiException.unprocessable("INVALID_LOCATION",
                    "Selected scope location does not exist or is inactive."));
        }

        boolean departmentChanged = !same(newDepartmentId, current.departmentId());
        boolean scopeChanged = !same(newScopeLocationId, current.scopeLocationId());
        if (!roleChanged && !activeChanged && !departmentChanged && !scopeChanged) {
            return current;
        }

        adminUsers.updateUser(userId, newRole, newDepartmentId, newScopeLocationId, newActive);
        // The old access token still carries the old role and department.
        refreshTokens.revokeAllForUser(userId);
        log.info("Administrator {} updated account {} (role {}, active {})",
            callerId, userId, newRole, newActive);
        return adminUsers.findUserById(userId)
            .orElseThrow(() -> new IllegalStateException("Updated account not found"));
    }

    private UserAccount requireAdmin(UUID callerId) {
        UserAccount caller = authService.requireActiveUser(callerId);
        if (caller.role() != Role.ADMIN) {
            throw ApiException.forbidden("FORBIDDEN",
                "Only administrators can manage accounts.");
        }
        return caller;
    }

    private void requireActiveDepartment(UUID departmentId) {
        directory.findActiveDepartmentById(departmentId)
            .orElseThrow(() -> ApiException.unprocessable("INVALID_DEPARTMENT",
                "Selected department does not exist or is inactive."));
    }

    private static Role parseRole(String raw) {
        try {
            return Role.valueOf(raw.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException | NullPointerException exception) {
            throw ApiException.badRequest("INVALID_ROLE",
                "Role must be STAFF, SUPERVISOR or ADMIN.");
        }
    }

    private static String normaliseEmail(String email) {
        String trimmed = email == null ? "" : email.trim().toLowerCase(Locale.ROOT);
        if (trimmed.length() < 3 || trimmed.indexOf('@') <= 0) {
            throw ApiException.badRequest("VALIDATION_FAILED",
                "A valid email address is required.");
        }
        return trimmed;
    }

    private static String normaliseName(String fullName) {
        String collapsed = fullName == null ? "" : fullName.trim().replaceAll("\\s+", " ");
        if (collapsed.length() < 2) {
            throw ApiException.badRequest("VALIDATION_FAILED", "A name is required.");
        }
        return collapsed;
    }

    private static String newTemporaryPassword() {
        StringBuilder builder = new StringBuilder(TEMP_PASSWORD_LENGTH);
        for (int i = 0; i < TEMP_PASSWORD_LENGTH; i++) {
            builder.append(TEMP_PASSWORD_ALPHABET.charAt(
                RANDOM.nextInt(TEMP_PASSWORD_ALPHABET.length())));
        }
        // Keep the generated value valid by construction, never by chance.
        String password = builder.toString();
        if (password.length() < PasswordPolicy.MINIMUM_LENGTH) {
            throw new IllegalStateException("Temporary password policy drift");
        }
        return password;
    }

    private static boolean same(Object left, Object right) {
        return left == null ? right == null : left.equals(right);
    }
}
