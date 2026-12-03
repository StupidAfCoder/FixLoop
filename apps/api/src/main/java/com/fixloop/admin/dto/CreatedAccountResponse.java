package com.fixloop.admin.dto;

/**
 * The created account plus its one-time temporary password. The administrator
 * hands the password to the person; the account must change it at first sign-in.
 */
public record CreatedAccountResponse(AdminUserResponse user, String temporaryPassword) {
}
