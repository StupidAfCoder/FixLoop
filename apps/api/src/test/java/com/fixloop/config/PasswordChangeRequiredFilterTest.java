package com.fixloop.config;

import static org.assertj.core.api.Assertions.assertThat;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.fixloop.common.TraceIdFilter;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockFilterChain;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;

class PasswordChangeRequiredFilterTest {
    private final PasswordChangeRequiredFilter filter =
        new PasswordChangeRequiredFilter(new ObjectMapper());
    private final MockHttpServletRequest request = new MockHttpServletRequest();
    private final MockHttpServletResponse response = new MockHttpServletResponse();
    private final MockFilterChain chain = new MockFilterChain();

    @AfterEach
    void clearContext() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void aOneTimePasswordCannotOpenTheRestOfTheApp() throws Exception {
        authenticate(true);
        request.setRequestURI("/api/v1/complaints");
        request.setAttribute(TraceIdFilter.ATTRIBUTE, "trace-1");

        filter.doFilter(request, response, chain);

        assertThat(response.getStatus()).isEqualTo(403);
        assertThat(response.getContentAsString()).contains("PASSWORD_CHANGE_REQUIRED");
        assertThat(chain.getRequest()).isNull();
    }

    @Test
    void theCallsNeededToChangeThePasswordStayOpen() throws Exception {
        authenticate(true);
        request.setRequestURI("/api/v1/auth/change-password");

        filter.doFilter(request, response, chain);

        assertThat(response.getStatus()).isEqualTo(200);
        assertThat(chain.getRequest()).isNotNull();
    }

    @Test
    void anAccountThatChangedItsPasswordIsNotRestricted() throws Exception {
        authenticate(null);
        request.setRequestURI("/api/v1/complaints");

        filter.doFilter(request, response, chain);

        assertThat(chain.getRequest()).isNotNull();
    }

    private void authenticate(Boolean passwordChangePending) {
        Jwt.Builder builder = Jwt.withTokenValue("token")
            .header("alg", "HS256")
            .subject("3f1a6c1e-1111-4a2b-9a10-0c2b7d5e4f60");
        if (passwordChangePending != null) {
            builder.claim(AuthConfiguration.PASSWORD_CHANGE_CLAIM, passwordChangePending);
        }
        SecurityContextHolder.getContext()
            .setAuthentication(new JwtAuthenticationToken(builder.build()));
    }
}
