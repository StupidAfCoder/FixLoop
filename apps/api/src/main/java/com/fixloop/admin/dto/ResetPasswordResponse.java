package com.fixloop.admin.dto;

/**
 * The account after an administrator reset its password, plus the new one-time
 * password. Like creation, the plaintext exists only in this response: the
 * database keeps a Bcrypt hash, so it can never be looked up again.
 */
public record ResetPasswordResponse(AdminUserResponse user, String temporaryPassword) {
}
