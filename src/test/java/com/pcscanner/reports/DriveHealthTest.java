package com.pcscanner.reports;

import com.pcscanner.utils.DiskMetadataResolver;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class DriveHealthTest {

    @Test
    void unresolvedDriveIsNotReportedHealthy() {
        assertEquals("Unknown", DiskMetadataResolver.resolve("No Such Drive Model 0000").getHealthStatus());
        assertEquals("Unknown", DiskMetadataResolver.resolve("").getHealthStatus());
    }

    @Test
    void badgeMatchesHealth() {
        assertEquals("tag-ok", HtmlReportGenerator.healthTagClass("Healthy"));
        assertEquals("tag-unknown", HtmlReportGenerator.healthTagClass("Unknown"));
        assertEquals("tag-bad", HtmlReportGenerator.healthTagClass("Warning"));
        assertEquals("tag-bad", HtmlReportGenerator.healthTagClass("Unhealthy"));
    }
}
