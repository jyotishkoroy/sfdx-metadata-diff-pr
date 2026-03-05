/**
 * Shared DTOs for UI and services.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public class MDiffModel {
    public class Component {
        @AuraEnabled public String key;
        @AuraEnabled public String type;
        @AuraEnabled public String name;
        @AuraEnabled public String displayPath;
        @AuraEnabled public String hash;
        @AuraEnabled public String risk;
        @AuraEnabled public String contentType;
        @AuraEnabled public String payload; // bounded excerpt or canonical text
        @AuraEnabled public Boolean payloadTruncated;
        @AuraEnabled public String contentDocumentId;

        public Component() {}
    }

    public class SnapshotSummary {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String label;
        @AuraEnabled public String source;
        @AuraEnabled public String status;
        @AuraEnabled public Datetime completedAt;
        @AuraEnabled public Integer itemCount;
    }

    public class Change {
        @AuraEnabled public String key;
        @AuraEnabled public String type;
        @AuraEnabled public String name;
        @AuraEnabled public String displayPath;
        @AuraEnabled public String changeType; // ADDED / REMOVED / MODIFIED
        @AuraEnabled public String risk;       // LOW / MEDIUM / HIGH
        @AuraEnabled public String beforeHash;
        @AuraEnabled public String afterHash;
    }

    public class AuditEntry {
        @AuraEnabled public Datetime createdDate;
        @AuraEnabled public String createdBy;
        @AuraEnabled public String action;
        @AuraEnabled public String display;
    }

    public class DeploymentWindow {
        @AuraEnabled public Datetime start;
        @AuraEnabled public Datetime end;
        @AuraEnabled public String label;
        @AuraEnabled public Integer eventCount;
    }

    public class Attribution {
        @AuraEnabled public List<AuditEntry> matches = new List<AuditEntry>();
        @AuraEnabled public List<DeploymentWindow> windows = new List<DeploymentWindow>();
        @AuraEnabled public String note;
    }

    public class SettingsDto {
        @AuraEnabled public Integer retentionDays;
        @AuraEnabled public Boolean enableScheduled;
        @AuraEnabled public String cronExpression;
        @AuraEnabled public Boolean trackSchema;
        @AuraEnabled public Boolean trackApex;
        @AuraEnabled public Boolean trackVisualforce;
        @AuraEnabled public Boolean trackFlows;
        @AuraEnabled public Integer maxPerFamily;
        @AuraEnabled public Boolean storeLargePayloadsAsFiles;
        @AuraEnabled public Boolean includeManagedPackages;
        @AuraEnabled public String apiVersion;
    }

    public class Bootstrap {
        @AuraEnabled public List<SnapshotSummary> snapshots = new List<SnapshotSummary>();
        @AuraEnabled public SettingsDto settings;
        @AuraEnabled public String orgId;
        @AuraEnabled public String userName;
        @AuraEnabled public String credit;
    }

    public class DiffResponse {
        @AuraEnabled public List<Change> changes = new List<Change>();
        @AuraEnabled public Integer addedCount;
        @AuraEnabled public Integer removedCount;
        @AuraEnabled public Integer modifiedCount;
    }

    public class ChangeDetail {
        @AuraEnabled public Change summary;
        @AuraEnabled public Component beforeItem;
        @AuraEnabled public Component afterItem;
        @AuraEnabled public Attribution attribution;
    }
}
