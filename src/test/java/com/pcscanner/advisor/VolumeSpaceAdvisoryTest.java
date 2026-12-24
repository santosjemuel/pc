package com.pcscanner.advisor;

import org.junit.jupiter.api.Test;
import oshi.software.os.OSFileStore;

import java.lang.reflect.Proxy;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

import static org.junit.jupiter.api.Assertions.*;

class VolumeSpaceAdvisoryTest {

    private static final long GB = 1024L * 1024 * 1024;

    private static OSFileStore store(String mount, String description, long totalGb, long freeGb) {
        return (OSFileStore) Proxy.newProxyInstance(OSFileStore.class.getClassLoader(), new Class<?>[]{OSFileStore.class},
                (proxy, method, args) -> {
                    switch (method.getName()) {
                        case "getMount": return mount;
                        case "getDescription": return description;
                        case "getTotalSpace": return totalGb * GB;
                        case "getUsableSpace": return freeGb * GB;
                        default: throw new UnsupportedOperationException(method.getName());
                    }
                });
    }

    private static List<Advisory> check(OSFileStore... stores) {
        List<Advisory> advisories = new ArrayList<>();
        HardwareAdvisor.checkVolumeSpace(Arrays.asList(stores), advisories);
        return advisories;
    }

    @Test
    void noWarningWhenSystemDriveHasSpace() {
        assertTrue(check(store("C:\\", "Fixed drive", 1000, 150)).isEmpty());
    }

    @Test
    void suggestsDetectedDrivesWithMostFreeSpaceFirst() {
        List<Advisory> result = check(
                store("C:\\", "Fixed drive", 1000, 50),
                store("D:\\", "Fixed drive", 1000, 200),
                store("F:\\", "Fixed drive", 1000, 900),
                store("J:\\", "Fixed drive", 1000, 500));
        assertEquals(1, result.size());
        String action = result.get(0).getAction();
        assertTrue(action.contains("F:\\ (") && action.contains("J:\\ ("), action);
        assertTrue(action.indexOf("F:\\") < action.indexOf("J:\\"), action);
        assertFalse(action.contains("D:\\"), action);
    }

    @Test
    void ignoresUnsuitableDrives() {
        List<Advisory> result = check(
                store("C:\\", "Fixed drive", 1000, 50),
                store("D:\\", "Fixed drive", 1000, 100),
                store("G:\\", "Removable drive", 1000, 900),
                store("Z:\\", "Network drive", 1000, 900));
        assertTrue(result.get(0).getAction().contains("No other fixed drive"), result.get(0).getAction());
    }
}
