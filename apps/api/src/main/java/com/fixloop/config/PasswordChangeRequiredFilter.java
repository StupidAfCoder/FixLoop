package com.fixloop.config;

import java.io.IOException;
import java.util.Set;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fixloop.common.ApiError;
import com.fixloop.common.TraceIdFilter;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.MediaType;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * An account an administrator created, or whose password an administrator
 * reset, must choose its own password before it can do anything else
 * (bible 14.2, FR-105). Without this, the one-time password is enough to
 * report, claim and resolve complaints, which defeats the point of forcing a
 * change at first sign-in.
 *
 * <p>The flag travels in the access token, so this check costs no database
 * round trip. Only the three calls needed to finish the change are allowed:
 * {@code GET /me}, {@code POST /auth/change-password} and
 * {@code POST /auth/logout}. Everything else answers 403
 * {@code PASSWORD_CHANGE_REQUIRED} until the person signs in again with the
 * password they chose, because that issues a token without the flag.
 */
@Component
public class PasswordChangeRequiredFilter extends OncePerRequestFilter {
    private static final Set<String> ALLOWED_PATHS = Set.of(
        "/api/v1/me",
        "/api/v1/auth/change-password",
        "/api/v1/auth/logout");

    private final ObjectMapper objectMapper;

    public PasswordChangeRequiredFilter(ObjectMapper objectMapper) {
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response,
                                    FilterChain chain) throws ServletException, IOException {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication instanceof JwtAuthenticationToken token
                && Boolean.TRUE.equals(token.getToken()
                    .getClaim(AuthConfiguration.PASSWORD_CHANGE_CLAIM))
                && !ALLOWED_PATHS.contains(request.getRequestURI())) {
            response.setStatus(HttpServletResponse.SC_FORBIDDEN);
            response.setContentType(MediaType.APPLICATION_JSON_VALUE);
            objectMapper.writeValue(response.getOutputStream(), new ApiError(
                "PASSWORD_CHANGE_REQUIRED",
                "Set a new password before using the rest of the app.",
                (String) request.getAttribute(TraceIdFilter.ATTRIBUTE)));
            return;
        }
        chain.doFilter(request, response);
    }
}
