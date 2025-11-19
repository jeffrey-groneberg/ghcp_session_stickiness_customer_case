package com.azure.demo.session.controller;

import com.azure.demo.session.model.User;
import com.azure.demo.session.service.UserService;
import jakarta.servlet.http.HttpSession;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Controller;
import org.springframework.ui.Model;
import org.springframework.web.bind.annotation.GetMapping;

import java.net.InetAddress;
import java.net.UnknownHostException;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;

/**
 * Controller for protected dashboard page.
 * Displays user-specific information and session details.
 */
@Controller
public class DashboardController {

    private final UserService userService;

    public DashboardController(UserService userService) {
        this.userService = userService;
    }

    @GetMapping("/dashboard")
    public String dashboard(Model model, HttpSession session) {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        String username = authentication.getName();
        
        User user = userService.getUserByUsername(username);
        
        // Add user information to model
        model.addAttribute("username", username);
        model.addAttribute("displayName", user.displayName());
        model.addAttribute("email", user.email());
        
        // Add session information
        model.addAttribute("sessionId", session.getId());
        model.addAttribute("sessionCreationTime", 
            LocalDateTime.ofInstant(
                java.time.Instant.ofEpochMilli(session.getCreationTime()),
                java.time.ZoneId.systemDefault()
            ).format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"))
        );
        model.addAttribute("sessionLastAccessTime", 
            LocalDateTime.ofInstant(
                java.time.Instant.ofEpochMilli(session.getLastAccessedTime()),
                java.time.ZoneId.systemDefault()
            ).format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"))
        );
        model.addAttribute("sessionMaxInactiveInterval", session.getMaxInactiveInterval());
        
        // Add server information to demonstrate which instance is serving the request
        try {
            String hostname = InetAddress.getLocalHost().getHostName();
            String ipAddress = InetAddress.getLocalHost().getHostAddress();
            model.addAttribute("serverHostname", hostname);
            model.addAttribute("serverIpAddress", ipAddress);
        } catch (UnknownHostException e) {
            model.addAttribute("serverHostname", "Unknown");
            model.addAttribute("serverIpAddress", "Unknown");
        }
        
        // Add current time
        model.addAttribute("currentTime", 
            LocalDateTime.now().format(DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"))
        );
        
        return "dashboard";
    }
}
