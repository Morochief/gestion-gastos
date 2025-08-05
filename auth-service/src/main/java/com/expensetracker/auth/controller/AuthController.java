package com.expensetracker.auth.controller;

import com.expensetracker.auth.dto.*;
import com.expensetracker.auth.service.AuthService;
import com.expensetracker.auth.service.UserService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
@CrossOrigin(origins = "*")
public class AuthController {
    
    private final AuthService authService;
    private final UserService userService;
    
    @PostMapping("/register")
    public ResponseEntity<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
        AuthResponse response = authService.register(request);
        return ResponseEntity.ok(response);
    }
    
    @PostMapping("/login")
    public ResponseEntity<AuthResponse> login(@Valid @RequestBody LoginRequest request) {
        AuthResponse response = authService.login(request);
        return ResponseEntity.ok(response);
    }
    
    @PostMapping("/refresh")
    public ResponseEntity<AuthResponse> refresh(@Valid @RequestBody RefreshTokenRequest request) {
        AuthResponse response = authService.refreshToken(request);
        return ResponseEntity.ok(response);
    }
    
    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@RequestHeader("Authorization") String authHeader) {
        String token = authHeader.substring(7); // Remove "Bearer "
        authService.logout(token);
        return ResponseEntity.ok().build();
    }
    
    @GetMapping("/profile")
    public ResponseEntity<UserProfileResponse> getProfile(@AuthenticationPrincipal UserDetails userDetails) {
        UserProfileResponse profile = userService.getUserProfile(userDetails.getUsername());
        return ResponseEntity.ok(profile);
    }
    
    @PutMapping("/profile")
    public ResponseEntity<UserProfileResponse> updateProfile(
            @AuthenticationPrincipal UserDetails userDetails,
            @Valid @RequestBody UpdateProfileRequest request) {
        UserProfileResponse profile = userService.updateProfile(userDetails.getUsername(), request);
        return ResponseEntity.ok(profile);
    }
    
    @PostMapping("/change-password")
    public ResponseEntity<Void> changePassword(
            @AuthenticationPrincipal UserDetails userDetails,
            @Valid @RequestBody ChangePasswordRequest request) {
        userService.changePassword(userDetails.getUsername(), request);
        return ResponseEntity.ok().build();
    }
    
    @GetMapping("/validate")
    public ResponseEntity<Void> validateToken(@RequestHeader("Authorization") String authHeader) {
        // Este endpoint es usado por el API Gateway para validar tokens
        return ResponseEntity.ok().build();
    }
    
    @GetMapping("/health")
    public ResponseEntity<HealthResponse> health() {
        return ResponseEntity.ok(HealthResponse.builder()
                .status("healthy")
                .service("auth-service")
                .timestamp(java.time.LocalDateTime.now())
                .build());
    }
}

// DTOs
@lombok.Data
@lombok.Builder
class AuthResponse {
    private String accessToken;
    private String refreshToken;
    private String tokenType = "Bearer";
    private Long expiresIn;
    private UserProfileResponse user;
}

@lombok.Data
class RegisterRequest {
    @jakarta.validation.constraints.NotBlank
    private String firstName;
    
    @jakarta.validation.constraints.NotBlank
    private String lastName;
    
    @jakarta.validation.constraints.Email
    @jakarta.validation.constraints.NotBlank
    private String email;
    
    @jakarta.validation.constraints.Size(min = 6)
    @jakarta.validation.constraints.NotBlank
    private String password;
    
    private String phoneNumber;
    private Double monthlyBudget;
    private String currency;
}

@lombok.Data
class LoginRequest {
    @jakarta.validation.constraints.Email
    @jakarta.validation.constraints.NotBlank
    private String email;
    
    @jakarta.validation.constraints.NotBlank
    private String password;
    
    private Boolean rememberMe = false;
}

@lombok.Data
class RefreshTokenRequest {
    @jakarta.validation.constraints.NotBlank
    private String refreshToken;
}

@lombok.Data
@lombok.Builder
class UserProfileResponse {
    private Long id;
    private String firstName;
    private String lastName;
    private String email;
    private String phoneNumber;
    private Double monthlyBudget;
    private String currency;
    private java.time.LocalDateTime createdAt;
    private java.time.LocalDateTime lastLogin;
    private Boolean emailVerified;
    private java.util.Set<String> roles;
}

@lombok.Data
class UpdateProfileRequest {
    private String firstName;
    private String lastName;
    private String phoneNumber;
    private Double monthlyBudget;
    private String currency;
}

@lombok.Data
class ChangePasswordRequest {
    @jakarta.validation.constraints.NotBlank
    private String currentPassword;
    
    @jakarta.validation.constraints.Size(min = 6)
    @jakarta.validation.constraints.NotBlank
    private String newPassword;
}

@lombok.Data
@lombok.Builder
class HealthResponse {
    private String status;
    private String service;
    private java.time.LocalDateTime timestamp;
}