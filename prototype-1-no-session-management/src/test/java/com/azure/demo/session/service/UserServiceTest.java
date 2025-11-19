package com.azure.demo.session.service;

import com.azure.demo.session.model.User;
import org.junit.jupiter.api.Test;
import org.springframework.security.core.userdetails.UsernameNotFoundException;

import static org.junit.jupiter.api.Assertions.*;

class UserServiceTest {

    private final UserService userService = new UserService();

    @Test
    void loadUserByUsername_ValidUser_ReturnsUser() {
        // Arrange & Act
        User user = (User) userService.loadUserByUsername("alice");

        // Assert
        assertNotNull(user);
        assertEquals("alice", user.getUsername());
        assertEquals("alice@example.com", user.email());
        assertEquals("Alice Johnson", user.displayName());
        assertTrue(user.isEnabled());
    }

    @Test
    void loadUserByUsername_InvalidUser_ThrowsException() {
        // Act & Assert
        assertThrows(UsernameNotFoundException.class, () -> {
            userService.loadUserByUsername("nonexistent");
        });
    }

    @Test
    void getUserByUsername_ValidUser_ReturnsUser() {
        // Act
        User user = userService.getUserByUsername("bob");

        // Assert
        assertNotNull(user);
        assertEquals("bob", user.getUsername());
        assertEquals("Bob Smith", user.displayName());
    }

    @Test
    void getUserByUsername_InvalidUser_ReturnsNull() {
        // Act
        User user = userService.getUserByUsername("invalid");

        // Assert
        assertNull(user);
    }

    @Test
    void passwordEncoder_IsNotNull() {
        // Assert
        assertNotNull(userService.getPasswordEncoder());
    }
}
