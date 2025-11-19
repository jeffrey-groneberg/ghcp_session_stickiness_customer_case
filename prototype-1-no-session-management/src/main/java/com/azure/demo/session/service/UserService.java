package com.azure.demo.session.service;

import com.azure.demo.session.model.User;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

import java.util.HashMap;
import java.util.Map;

/**
 * Service for managing user authentication.
 * Uses in-memory storage for demo purposes.
 */
@Service
public class UserService implements UserDetailsService {

    private final Map<String, User> users = new HashMap<>();
    private final PasswordEncoder passwordEncoder = new BCryptPasswordEncoder();

    public UserService() {
        // Initialize with demo users
        // Password for all users is "password"
        String encodedPassword = passwordEncoder.encode("password");
        
        users.put("alice", new User(
            "alice", 
            encodedPassword, 
            "alice@example.com", 
            "Alice Johnson", 
            true
        ));
        
        users.put("bob", new User(
            "bob", 
            encodedPassword, 
            "bob@example.com", 
            "Bob Smith", 
            true
        ));
        
        users.put("charlie", new User(
            "charlie", 
            encodedPassword, 
            "charlie@example.com", 
            "Charlie Brown", 
            true
        ));
    }

    @Override
    public UserDetails loadUserByUsername(String username) throws UsernameNotFoundException {
        User user = users.get(username);
        if (user == null) {
            throw new UsernameNotFoundException("User not found: " + username);
        }
        return user;
    }

    /**
     * Get user by username for display purposes.
     */
    public User getUserByUsername(String username) {
        return users.get(username);
    }

    /**
     * Get the password encoder used by this service.
     */
    public PasswordEncoder getPasswordEncoder() {
        return passwordEncoder;
    }
}
