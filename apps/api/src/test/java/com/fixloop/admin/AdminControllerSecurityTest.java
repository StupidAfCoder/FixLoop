package com.fixloop.admin;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;
import java.util.UUID;

import com.fixloop.admin.dto.AdminUserResponse;
import com.fixloop.admin.dto.CreatedAccountResponse;
import com.fixloop.admin.dto.ResetPasswordResponse;
import com.fixloop.auth.Role;
import com.fixloop.config.AuthConfiguration;
import com.fixloop.config.SecurityConfiguration;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;

@WebMvcTest(AdminController.class)
@Import({SecurityConfiguration.class, AuthConfiguration.class})
class AdminControllerSecurityTest {
    private static final UUID CALLER_ID = UUID.fromString("3f1a6c1e-1111-4a2b-9a10-0c2b7d5e4f60");
    private static final UUID TARGET_ID = UUID.fromString("9a7d2b40-2222-4c3d-8e5f-1a2b3c4d5e6f");
    private static final UUID DEPARTMENT_ID = UUID.fromString("6c5d4e3f-3333-4a1b-9c2d-3e4f5a6b7c8d");

    @Autowired
    private MockMvc mvc;

    @MockitoBean
    private AdminService adminService;

    @Test
    void accountListRequiresAuthentication() throws Exception {
        mvc.perform(get("/api/v1/admin/users"))
            .andExpect(status().isUnauthorized())
            .andExpect(jsonPath("$.code").value("UNAUTHENTICATED"));
    }

    @Test
    void supervisorsCannotUseTheAdminConsole() throws Exception {
        mvc.perform(get("/api/v1/admin/users")
                .with(jwt().jwt(t -> t.subject(CALLER_ID.toString()).claim("role", "SUPERVISOR"))
                    .authorities(new SimpleGrantedAuthority("ROLE_SUPERVISOR"))))
            .andExpect(status().isForbidden())
            .andExpect(jsonPath("$.code").value("FORBIDDEN"));
    }

    @Test
    void studentsCannotCreateAccounts() throws Exception {
        mvc.perform(post("/api/v1/admin/users")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"new.staff@bmu.edu.in\",\"fullName\":\"New Staff\",\"role\":\"STAFF\"}")
                .with(jwt().jwt(t -> t.subject(CALLER_ID.toString()).claim("role", "STUDENT"))
                    .authorities(new SimpleGrantedAuthority("ROLE_STUDENT"))))
            .andExpect(status().isForbidden());
    }

    @Test
    void administratorsCanListAccounts() throws Exception {
        when(adminService.listUsers(CALLER_ID, null, null, null))
            .thenReturn(List.of(new AdminUserResponse(TARGET_ID, "tech.fac@bmu.edu.in",
                "Ramesh Kumar", Role.STAFF, DEPARTMENT_ID, "Facilities", null, true, false)));

        mvc.perform(get("/api/v1/admin/users")
                .with(adminJwt()))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].email").value("tech.fac@bmu.edu.in"))
            .andExpect(jsonPath("$[0].role").value("STAFF"));
    }

    @Test
    void administratorsCanCreateAnAccount() throws Exception {
        when(adminService.createUser(any(), any()))
            .thenReturn(new CreatedAccountResponse(
                new AdminUserResponse(TARGET_ID, "new.staff@bmu.edu.in", "New Staff",
                    Role.STAFF, DEPARTMENT_ID, "Facilities", null, true, true),
                "TemporaryPass2345"));

        mvc.perform(post("/api/v1/admin/users")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"email\":\"new.staff@bmu.edu.in\",\"fullName\":\"New Staff\","
                    + "\"role\":\"STAFF\",\"departmentId\":\"" + DEPARTMENT_ID + "\"}")
                .with(adminJwt()))
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.temporaryPassword").value("TemporaryPass2345"))
            .andExpect(jsonPath("$.user.mustChangePassword").value(true));
    }

    @Test
    void administratorsCanResetAForgottenPassword() throws Exception {
        when(adminService.resetPassword(any(), any()))
            .thenReturn(new ResetPasswordResponse(
                new AdminUserResponse(TARGET_ID, "head.fac@bmu.edu.in", "Anil Kapoor",
                    Role.SUPERVISOR, DEPARTMENT_ID, "Facilities", null, true, true),
                "FreshPass2345Abcd"));

        mvc.perform(post("/api/v1/admin/users/" + TARGET_ID + "/reset-password")
                .with(adminJwt()))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.temporaryPassword").value("FreshPass2345Abcd"))
            .andExpect(jsonPath("$.user.mustChangePassword").value(true));
    }

    @Test
    void supervisorsCannotResetPasswords() throws Exception {
        mvc.perform(post("/api/v1/admin/users/" + TARGET_ID + "/reset-password")
                .with(jwt().jwt(t -> t.subject(CALLER_ID.toString()).claim("role", "SUPERVISOR"))
                    .authorities(new SimpleGrantedAuthority("ROLE_SUPERVISOR"))))
            .andExpect(status().isForbidden())
            .andExpect(jsonPath("$.code").value("FORBIDDEN"));
    }

    @Test
    void administratorsCanUpdateADepartment() throws Exception {
        when(adminService.updateUser(any(), any(), any()))
            .thenReturn(new AdminUserResponse(TARGET_ID, "tech.fac@bmu.edu.in", "Ramesh Kumar",
                Role.SUPERVISOR, DEPARTMENT_ID, "Facilities", null, true, false));

        mvc.perform(patch("/api/v1/admin/users/" + TARGET_ID)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"role\":\"SUPERVISOR\"}")
                .with(adminJwt()))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.role").value("SUPERVISOR"));
    }

    private static org.springframework.test.web.servlet.request.RequestPostProcessor adminJwt() {
        return jwt().jwt(t -> t.subject(CALLER_ID.toString()).claim("role", "ADMIN"))
            .authorities(new SimpleGrantedAuthority("ROLE_ADMIN"));
    }
}
