/**
 * Creates snapshots and persists component hashes + payload excerpts.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public with sharing class MDiffSnapshotService {
    @TestVisible private static MDiffScanner SCANNER = new MDiffDefaultScanner();

    public static void setScannerForTest(MDiffScanner scanner) {
        SCANNER = scanner;
    }

    public static Id takeSnapshot(String label, String source) {
        MDiffConfig cfg = MDiffConfig.load();
        return takeSnapshot(label, source, cfg);
    }

    public static Id takeSnapshot(String label, String source, MDiffConfig cfg) {
        Datetime started = System.now();
        String orgId = UserInfo.getOrganizationId();

        MDiffSnapshot__c snap = new MDiffSnapshot__c();
        snap.Name = buildSnapshotName(started);
        snap.SnapshotLabel__c = String.isBlank(label) ? 'Snapshot' : label.trim();
        snap.Source__c = String.isBlank(source) ? 'UNKNOWN' : source.trim();
        snap.Status__c = 'SUCCESS';
        snap.StartedAt__c = started;
        snap.OrgId__c = orgId;
        snap.ConfigFingerprint__c = (cfg == null) ? null : cfg.fingerprint();
        insert snap;

        List<MDiffSnapshotItem__c> itemsToInsert = new List<MDiffSnapshotItem__c>();
        String warnings = null;

        try {
            List<MDiffModel.Component> comps = (SCANNER == null) ? new List<MDiffModel.Component>() : SCANNER.scan(cfg);

                if (SCANNER instanceof MDiffDefaultScanner) {
                    for (String w : MDiffDefaultScanner.consumeWarnings()) {
                        warnings = appendLine(warnings, w);
                    }
                }

            for (MDiffModel.Component c : comps) {
                MDiffSnapshotItem__c row = new MDiffSnapshotItem__c();
                row.Name = safeItemName(c.displayPath, c.key);
                row.Snapshot__c = snap.Id;
                row.ComponentType__c = c.type;
                row.ComponentName__c = c.name;
                row.ComponentKey__c = c.key;
                row.DisplayPath__c = c.displayPath;
                row.Hash__c = c.hash;
                row.Risk__c = (c.risk == null) ? MDiffRisk.forType(c.type) : c.risk;
                row.PayloadContentType__c = String.isBlank(c.contentType) ? MDiffConstants.CONTENT_TEXT : c.contentType;

                String fullPayload = (c.payload == null) ? '' : c.payload;
                Boolean tooLarge = fullPayload.length() > MDiffConstants.MAX_PAYLOAD_CHARS_INLINE;

                if (tooLarge && cfg != null && cfg.storeLargePayloadsAsFiles) {
                    try {
                        Id docId = storePayloadAsFile(snap.Id, c.displayPath, row.PayloadContentType__c, fullPayload);
                        row.ContentDocumentId__c = (docId == null) ? null : String.valueOf(docId);
                    } catch (Exception e) {
                        warnings = appendLine(warnings, 'File storage failed for ' + c.displayPath + ': ' + e.getMessage());
                        // Fall back to truncation
                    }
                }

                if (tooLarge) {
                    row.Payload__c = MDiffCrypto.safeSubstring(fullPayload, MDiffConstants.MAX_PAYLOAD_CHARS_INLINE);
                    row.PayloadTruncated__c = true;
                } else {
                    row.Payload__c = fullPayload;
                    row.PayloadTruncated__c = false;
                }

                itemsToInsert.add(row);
            }

            if (!itemsToInsert.isEmpty()) {
                insert itemsToInsert;
            }

            snap.ItemCount__c = itemsToInsert.size();
            snap.Warnings__c = warnings;
            snap.CompletedAt__c = System.now();
            update snap;

            // Post-step cleanup (best effort)
            cleanupOldSnapshots(cfg);

            return snap.Id;
        } catch (Exception ex) {
            snap.Status__c = 'FAILED';
            snap.ErrorMessage__c = ex.getMessage() + '\n' + ex.getStackTraceString();
            snap.Warnings__c = warnings;
            snap.CompletedAt__c = System.now();
            update snap;
            throw ex;
        }
    }

    private static String buildSnapshotName(Datetime dt) {
        return 'SNAP-' + dt.formatGmt('yyyy-MM-dd'T'HH:mm:ss'Z'');
    }

    private static String safeItemName(String displayPath, String key) {
        String n = !String.isBlank(displayPath) ? displayPath : key;
        if (n.length() <= 80) return n;
        return n.substring(0, 80);
    }

    private static String appendLine(String existing, String line) {
        if (String.isBlank(existing)) return line;
        return existing + '\n' + line;
    }

    private static Id storePayloadAsFile(Id snapshotId, String displayPath, String contentType, String payload) {
        // Store payload as a File linked to the snapshot record.
        // We return ContentDocumentId for later retrieval.
        String safeTitle = String.isBlank(displayPath) ? 'mdiff-payload' : displayPath.replace('/', '_');
        if (safeTitle.length() > 80) safeTitle = safeTitle.substring(0, 80);

        String ext = '.txt';
        if (contentType == MDiffConstants.CONTENT_JSON) ext = '.json';

        ContentVersion cv = new ContentVersion();
        cv.Title = safeTitle;
        cv.PathOnClient = safeTitle + ext;
        cv.VersionData = Blob.valueOf(payload);
        cv.FirstPublishLocationId = snapshotId;
        insert cv;

        cv = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1];
        return cv.ContentDocumentId;
    }

    private static void cleanupOldSnapshots(MDiffConfig cfg) {
        Integer days = (cfg != null && cfg.retentionDays != null) ? cfg.retentionDays : MDiffConstants.DEFAULT_RETENTION_DAYS;
        if (days <= 0) return;

        Datetime cutoff = System.now().addDays(-days);

        List<MDiffSnapshot__c> oldSnaps = [
            SELECT Id
            FROM MDiffSnapshot__c
            WHERE CompletedAt__c != null AND CompletedAt__c < :cutoff
            LIMIT 200
        ];
        if (oldSnaps.isEmpty()) return;

        // Best effort delete of linked files (optional feature); ignore failures.
        if (cfg != null && cfg.storeLargePayloadsAsFiles) {
            try {
                Set<Id> snapIds = new Set<Id>();
                for (MDiffSnapshot__c s : oldSnaps) snapIds.add(s.Id);

                Set<Id> docIds = new Set<Id>();
                for (MDiffSnapshotItem__c it : [
                    SELECT ContentDocumentId__c
                    FROM MDiffSnapshotItem__c
                    WHERE Snapshot__c IN :snapIds AND ContentDocumentId__c != null
                ]) {
                    docIds.add((Id)it.ContentDocumentId__c);
                }

                if (!docIds.isEmpty()) {
                    delete [SELECT Id FROM ContentDocument WHERE Id IN :docIds];
                }
            } catch (Exception ignore) {}
        }

        delete oldSnaps;
    }
}
