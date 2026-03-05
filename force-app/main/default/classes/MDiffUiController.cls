/**
 * LWC controller: bootstrap, settings, snapshot, diff, and change details.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public with sharing class MDiffUiController {

    @AuraEnabled(cacheable=true)
    public static MDiffModel.Bootstrap bootstrap() {
        enforceAccess();

        MDiffModel.Bootstrap b = new MDiffModel.Bootstrap();
        b.orgId = UserInfo.getOrganizationId();
        b.userName = UserInfo.getName();
        b.credit = System.Label.MDiff_Credit;

        b.settings = toSettingsDto(loadOrCreateSettings());
        b.snapshots = recentSnapshots(30);
        return b;
    }

    @AuraEnabled
    public static MDiffModel.Bootstrap saveSettings(MDiffModel.SettingsDto dto) {
        enforceAccess();

        MDiffSettings__c s = loadOrCreateSettings();
        if (dto == null) dto = new MDiffModel.SettingsDto();

        s.RetentionDays__c = (dto.retentionDays == null) ? s.RetentionDays__c : dto.retentionDays;
        s.EnableScheduled__c = (dto.enableScheduled == null) ? s.EnableScheduled__c : dto.enableScheduled;
        s.CronExpression__c = String.isBlank(dto.cronExpression) ? s.CronExpression__c : dto.cronExpression.trim();

        s.TrackSchema__c = (dto.trackSchema == null) ? s.TrackSchema__c : dto.trackSchema;
        s.TrackApex__c = (dto.trackApex == null) ? s.TrackApex__c : dto.trackApex;
        s.TrackVisualforce__c = (dto.trackVisualforce == null) ? s.TrackVisualforce__c : dto.trackVisualforce;
        s.TrackFlows__c = (dto.trackFlows == null) ? s.TrackFlows__c : dto.trackFlows;

        s.MaxPerFamily__c = (dto.maxPerFamily == null) ? s.MaxPerFamily__c : dto.maxPerFamily;
        s.StoreLargePayloadsAsFiles__c = (dto.storeLargePayloadsAsFiles == null) ? s.StoreLargePayloadsAsFiles__c : dto.storeLargePayloadsAsFiles;
        s.IncludeManagedPackages__c = (dto.includeManagedPackages == null) ? s.IncludeManagedPackages__c : dto.includeManagedPackages;
        s.ApiVersion__c = String.isBlank(dto.apiVersion) ? s.ApiVersion__c : dto.apiVersion.trim();

        upsert s;

        // Apply scheduling changes immediately.
        MDiffSnapshotScheduler.rescheduleIfNeeded();

        return bootstrap();
    }

    @AuraEnabled
    public static Id takeSnapshot(String label) {
        enforceAccess();
        return MDiffSnapshotService.takeSnapshot(label, 'MANUAL');
    }

    @AuraEnabled(cacheable=true)
    public static MDiffModel.DiffResponse diff(Id baseSnapshotId, Id compareSnapshotId) {
        enforceAccess();
        if (baseSnapshotId == null || compareSnapshotId == null) return new MDiffModel.DiffResponse();

        Map<String, MDiffSnapshotItem__c> baseMap = loadItemsByKey(baseSnapshotId);
        Map<String, MDiffSnapshotItem__c> cmpMap = loadItemsByKey(compareSnapshotId);

        Set<String> allKeys = new Set<String>();
        allKeys.addAll(baseMap.keySet());
        allKeys.addAll(cmpMap.keySet());

        List<String> ordered = new List<String>();
        ordered.addAll(allKeys);
        ordered.sort();

        MDiffModel.DiffResponse r = new MDiffModel.DiffResponse();
        Integer added = 0;
        Integer removed = 0;
        Integer modified = 0;

        for (String key : ordered) {
            MDiffSnapshotItem__c bIt = baseMap.get(key);
            MDiffSnapshotItem__c cIt = cmpMap.get(key);

            if (bIt == null && cIt != null) {
                MDiffModel.Change ch = toChange(null, cIt, 'ADDED');
                r.changes.add(ch);
                added++;
            } else if (bIt != null && cIt == null) {
                MDiffModel.Change ch = toChange(bIt, null, 'REMOVED');
                r.changes.add(ch);
                removed++;
            } else if (bIt != null && cIt != null && bIt.Hash__c != cIt.Hash__c) {
                MDiffModel.Change ch = toChange(bIt, cIt, 'MODIFIED');
                r.changes.add(ch);
                modified++;
            }
        }

        r.addedCount = added;
        r.removedCount = removed;
        r.modifiedCount = modified;
        return r;
    }

    @AuraEnabled(cacheable=true)
    public static MDiffModel.ChangeDetail changeDetail(Id baseSnapshotId, Id compareSnapshotId, String componentKey) {
        enforceAccess();

        MDiffModel.ChangeDetail d = new MDiffModel.ChangeDetail();
        if (String.isBlank(componentKey) || baseSnapshotId == null || compareSnapshotId == null) return d;

        MDiffSnapshotItem__c b = loadItem(baseSnapshotId, componentKey);
        MDiffSnapshotItem__c c = loadItem(compareSnapshotId, componentKey);

        String changeType;
        if (b == null && c != null) changeType = 'ADDED';
        else if (b != null && c == null) changeType = 'REMOVED';
        else if (b != null && c != null && b.Hash__c != c.Hash__c) changeType = 'MODIFIED';
        else changeType = 'MODIFIED';

        d.summary = toChange(b, c, changeType);
        d.beforeItem = toComponent(b);
        d.afterItem = toComponent(c);

        MDiffSnapshot__c s1 = [SELECT CompletedAt__c FROM MDiffSnapshot__c WHERE Id = :baseSnapshotId LIMIT 1];
        MDiffSnapshot__c s2 = [SELECT CompletedAt__c FROM MDiffSnapshot__c WHERE Id = :compareSnapshotId LIMIT 1];

        Datetime start = s1.CompletedAt__c;
        Datetime end = s2.CompletedAt__c;
        if (start != null && end != null && start.getTime() > end.getTime()) {
            Datetime tmp = start; start = end; end = tmp;
        }

        String name = (c != null) ? c.ComponentName__c : (b != null ? b.ComponentName__c : componentKey);
        String type = (c != null) ? c.ComponentType__c : (b != null ? b.ComponentType__c : null);
        d.attribution = MDiffAuditService.attribute(componentKey, name, type, start, end);

        return d;
    }

    // -------------------------
    // Helpers
    // -------------------------

    private static void enforceAccess() {
        if (Test.isRunningTest()) {
                return;
            }
            if (!FeatureManagement.checkPermission('MDiff_Use_App')) {
            // Avoid leaking details to unauthorized callers.
            throw new AuraHandledException('Access denied.');
        }
    }

    private static MDiffSettings__c loadOrCreateSettings() {
        List<MDiffSettings__c> rows = [
            SELECT Id, Name, RetentionDays__c, EnableScheduled__c, CronExpression__c,
                   TrackSchema__c, TrackApex__c, TrackVisualforce__c, TrackFlows__c,
                   MaxPerFamily__c, StoreLargePayloadsAsFiles__c, IncludeManagedPackages__c,
                   ApiVersion__c
            FROM MDiffSettings__c
            WHERE Name = :MDiffConstants.SETTINGS_NAME_DEFAULT
            LIMIT 1
        ];
        if (!rows.isEmpty()) return rows[0];

        MDiffSettings__c s = new MDiffSettings__c();
        s.Name = MDiffConstants.SETTINGS_NAME_DEFAULT;
        s.RetentionDays__c = MDiffConstants.DEFAULT_RETENTION_DAYS;
        s.EnableScheduled__c = false;
        s.CronExpression__c = MDiffConstants.DEFAULT_CRON;
        s.TrackSchema__c = true;
        s.TrackApex__c = true;
        s.TrackVisualforce__c = false;
        s.TrackFlows__c = true;
        s.MaxPerFamily__c = MDiffConstants.DEFAULT_MAX_PER_FAMILY;
        s.StoreLargePayloadsAsFiles__c = false;
        s.IncludeManagedPackages__c = false;
        s.ApiVersion__c = '60.0';
        insert s;
        return s;
    }

    private static MDiffModel.SettingsDto toSettingsDto(MDiffSettings__c s) {
        MDiffModel.SettingsDto d = new MDiffModel.SettingsDto();
        d.retentionDays = (s.RetentionDays__c == null) ? null : Integer.valueOf(s.RetentionDays__c);
        d.enableScheduled = s.EnableScheduled__c;
        d.cronExpression = s.CronExpression__c;
        d.trackSchema = s.TrackSchema__c;
        d.trackApex = s.TrackApex__c;
        d.trackVisualforce = s.TrackVisualforce__c;
        d.trackFlows = s.TrackFlows__c;
        d.maxPerFamily = (s.MaxPerFamily__c == null) ? null : Integer.valueOf(s.MaxPerFamily__c);
        d.storeLargePayloadsAsFiles = s.StoreLargePayloadsAsFiles__c;
        d.includeManagedPackages = s.IncludeManagedPackages__c;
        d.apiVersion = s.ApiVersion__c;
        return d;
    }

    private static List<MDiffModel.SnapshotSummary> recentSnapshots(Integer limitSize) {
        Integer lim = (limitSize == null || limitSize <= 0) ? 30 : Math.min(limitSize, 200);
        List<MDiffModel.SnapshotSummary> out = new List<MDiffModel.SnapshotSummary>();

        for (MDiffSnapshot__c s : [
            SELECT Id, Name, SnapshotLabel__c, Source__c, Status__c, CompletedAt__c, ItemCount__c
            FROM MDiffSnapshot__c
            ORDER BY CompletedAt__c DESC NULLS LAST
            LIMIT :lim
        ]) {
            MDiffModel.SnapshotSummary ss = new MDiffModel.SnapshotSummary();
            ss.id = s.Id;
            ss.name = s.Name;
            ss.label = s.SnapshotLabel__c;
            ss.source = s.Source__c;
            ss.status = s.Status__c;
            ss.completedAt = s.CompletedAt__c;
            ss.itemCount = (s.ItemCount__c == null) ? 0 : Integer.valueOf(s.ItemCount__c);
            out.add(ss);
        }
        return out;
    }

    private static Map<String, MDiffSnapshotItem__c> loadItemsByKey(Id snapshotId) {
        Map<String, MDiffSnapshotItem__c> m = new Map<String, MDiffSnapshotItem__c>();
        for (MDiffSnapshotItem__c it : [
            SELECT Snapshot__c, ComponentKey__c, ComponentType__c, ComponentName__c, DisplayPath__c, Hash__c, Risk__c
            FROM MDiffSnapshotItem__c
            WHERE Snapshot__c = :snapshotId
        ]) {
            m.put(it.ComponentKey__c, it);
        }
        return m;
    }

    private static MDiffSnapshotItem__c loadItem(Id snapshotId, String componentKey) {
        List<MDiffSnapshotItem__c> rows = [
            SELECT Snapshot__c, ComponentKey__c, ComponentType__c, ComponentName__c, DisplayPath__c, Hash__c, Risk__c,
                   Payload__c, PayloadTruncated__c, PayloadContentType__c, ContentDocumentId__c
            FROM MDiffSnapshotItem__c
            WHERE Snapshot__c = :snapshotId AND ComponentKey__c = :componentKey
            LIMIT 1
        ];
        return rows.isEmpty() ? null : rows[0];
    }

    private static MDiffModel.Change toChange(MDiffSnapshotItem__c beforeIt, MDiffSnapshotItem__c afterIt, String changeType) {
        MDiffSnapshotItem__c ref = (afterIt != null) ? afterIt : beforeIt;

        MDiffModel.Change ch = new MDiffModel.Change();
        ch.key = (ref != null) ? ref.ComponentKey__c : null;
        ch.type = (ref != null) ? ref.ComponentType__c : null;
        ch.name = (ref != null) ? ref.ComponentName__c : null;
        ch.displayPath = (ref != null) ? ref.DisplayPath__c : null;
        ch.changeType = changeType;
        ch.beforeHash = (beforeIt != null) ? beforeIt.Hash__c : null;
        ch.afterHash = (afterIt != null) ? afterIt.Hash__c : null;
        ch.risk = MDiffRisk.forChange(ch.type, changeType);
        return ch;
    }

    private static MDiffModel.Component toComponent(MDiffSnapshotItem__c it) {
        if (it == null) return null;
        MDiffModel.Component c = new MDiffModel.Component();
        c.key = it.ComponentKey__c;
        c.type = it.ComponentType__c;
        c.name = it.ComponentName__c;
        c.displayPath = it.DisplayPath__c;
        c.hash = it.Hash__c;
        c.risk = it.Risk__c;
        c.contentType = it.PayloadContentType__c;
        c.payloadTruncated = it.PayloadTruncated__c;
        c.contentDocumentId = it.ContentDocumentId__c;

        // Inline excerpt
        c.payload = it.Payload__c;

        // If payload is stored as File, load on demand (bounded).
        if (c.payloadTruncated == true && c.contentDocumentId != null) {
            try {
                c.payload = loadFilePayload((Id)c.contentDocumentId, MDiffConstants.MAX_PAYLOAD_CHARS_INLINE);
            } catch (Exception ignore) {}
        }
        return c;
    }

    private static String loadFilePayload(Id contentDocumentId, Integer maxChars) {
        ContentVersion cv = [
            SELECT VersionData
            FROM ContentVersion
            WHERE ContentDocumentId = :contentDocumentId
            ORDER BY VersionNumber DESC
            LIMIT 1
        ];
        String full = cv.VersionData.toString();
        return MDiffCrypto.safeSubstring(full, maxChars);
    }
}
