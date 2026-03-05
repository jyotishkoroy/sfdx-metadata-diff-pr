/**
 * Assigns risk labels based on component type and change kind.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public class MDiffRisk {
    public static String forType(String componentType) {
        if (String.isBlank(componentType)) return 'MEDIUM';
        if (componentType == MDiffConstants.TYPE_APEX_TRIGGER) return 'HIGH';
        if (componentType.startsWith('Schema:')) return 'MEDIUM';
        if (componentType == MDiffConstants.TYPE_APEX_CLASS) return 'MEDIUM';
        if (componentType.startsWith('VF:')) return 'LOW';
        if (componentType.startsWith('Flow:')) return 'MEDIUM';
        return 'MEDIUM';
    }

    public static String forChange(String componentType, String changeType) {
        String base = forType(componentType);
        if (changeType == 'REMOVED' && (componentType.startsWith('Schema:') || componentType.startsWith('Flow:'))) {
            return 'HIGH';
        }
        return base;
    }
}
