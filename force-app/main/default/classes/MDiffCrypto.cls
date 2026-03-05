/**
 * Hashing utilities (SHA-256) and small string helpers.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public class MDiffCrypto {
    public static String sha256Hex(String input) {
        if (input == null) input = '';
        Blob b = Blob.valueOf(input);
        Blob digest = Crypto.generateDigest('SHA-256', b);
        return EncodingUtil.convertToHex(digest).toLowerCase();
    }

    public static String safeSubstring(String s, Integer maxChars) {
        if (s == null) return null;
        if (maxChars == null || maxChars <= 0) return '';
        if (s.length() <= maxChars) return s;
        return s.substring(0, maxChars);
    }

    public static Boolean isNamespaced(String apiName) {
        // Rough heuristic: namespace prefix pattern "ns__Thing__c"
        if (String.isBlank(apiName)) return false;
        return apiName.contains('__') && apiName.indexOf('__') > 0 && apiName.indexOf('__') <= 15;
    }
}
