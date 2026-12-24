package com.pcscanner.utils;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;

class FormatUtilsTest {

    @Test
    void formatsBytes() {
        assertEquals("0 B", FormatUtils.formatBytes(0));
        assertEquals("1023 B", FormatUtils.formatBytes(1023));
        assertEquals(String.format("%.2f KB", 1.5), FormatUtils.formatBytes(1536));
        assertEquals(String.format("%.2f TB", 2.0), FormatUtils.formatBytes(2L << 40));
    }

    @Test
    void formatsFrequencyAndPercentage() {
        assertEquals("999 Hz", FormatUtils.formatHertz(999));
        assertEquals(String.format("%.2f GHz", 4.8), FormatUtils.formatHertz(4_800_000_000L));
        assertEquals(String.format("%.1f%%", 12.5), FormatUtils.formatPercentage(0.125));
    }
}
