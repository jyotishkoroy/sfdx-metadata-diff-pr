/**
 * Reads effective app configuration from MDiffSettings__c and provides safe defaults.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public class MDiffConfig {
    public Integer retentionDays;
    public Boolean enableScheduled;
    public String cronExpression;
    public Boolean trackSchema;
    public Boolean trackApex;
    public Boolean trackVisualforce;
    public Boolean trackFlows;
    public Integer maxPerFamily;
    public Boolean storeLargePayloadsAsFiles;
    public Boolean includeManagedPackages;
    public String apiVersion;

    public static MDiffConfig load() {
        MDiffSettings__c s;
        List<MDiffSettings__c> rows = [
            SELECT Name, RetentionDays__c, EnableScheduled__c, CronExpression__c,
                   TrackSchema__c, TrackApex__c, TrackVisualforce__c, TrackFlows__c,
                   MaxPerFamily__c, StoreLargePayloadsAsFiles__c, IncludeManagedPackages__c,
                   ApiVersion__c
            FROM MDiffSettings__c
            WHERE Name = :MDiffConstants.SETTINGS_NAME_DEFAULT
            LIMIT 1
        ];
        if (!rows.isEmpty()) s = rows[0];

        MDiffConfig c = new MDiffConfig();
        c.retentionDays = (s != null && s.RetentionDays__c != null) ? Integer.valueOf(s.RetentionDays__c) : MDiffConstants.DEFAULT_RETENTION_DAYS;
        c.enableScheduled = (s != null) ? s.EnableScheduled__c : false;
        c.cronExpression = (s != null && !String.isBlank(s.CronExpression__c)) ? s.CronExpression__c.trim() : MDiffConstants.DEFAULT_CRON;

        c.trackSchema = (s != null) ? s.TrackSchema__c : true;
        c.trackApex = (s != null) ? s.TrackApex__c : true;
        c.trackVisualforce = (s != null) ? s.TrackVisualforce__c : false;
        c.trackFlows = (s != null) ? s.TrackFlows__c : true;

        c.maxPerFamily = (s != null && s.MaxPerFamily__c != null) ? Integer.valueOf(s.MaxPerFamily__c) : MDiffConstants.DEFAULT_MAX_PER_FAMILY;
        c.storeLargePayloadsAsFiles = (s != null) ? s.StoreLargePayloadsAsFiles__c : false;
        c.includeManagedPackages = (s != null) ? s.IncludeManagedPackages__c : false;

        c.apiVersion = (s != null && !String.isBlank(s.ApiVersion__c)) ? s.ApiVersion__c.trim() : '60.0';
        return c;
    }

    public String fingerprint() {
        // Stable fingerprint used to tag snapshots taken under these settings.
        String canonical =
            'retentionDays=' + retentionDays + '\n' +
            'enableScheduled=' + enableScheduled + '\n' +
            'cron=' + cronExpression + '\n' +
            'trackSchema=' + trackSchema + '\n' +
            'trackApex=' + trackApex + '\n' +
            'trackVisualforce=' + trackVisualforce + '\n' +
            'trackFlows=' + trackFlows + '\n' +
            'maxPerFamily=' + maxPerFamily + '\n' +
            'storeLargeAsFiles=' + storeLargePayloadsAsFiles + '\n' +
            'includeManagedPackages=' + includeManagedPackages + '\n' +
            'apiVersion=' + apiVersion + '\n';
        return MDiffCrypto.sha256Hex(canonical);
    }
}
