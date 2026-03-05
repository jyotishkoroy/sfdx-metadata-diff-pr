/**
 * MDiff constants and type identifiers.
 *
 * Copyright 2026 Jyotishko Roy
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at http://www.apache.org/licenses/LICENSE-2.0
 */
public class MDiffConstants {
    public static final String SETTINGS_NAME_DEFAULT = 'Default';
    public static final String JOB_NAME = 'MDiffSnapshotScheduler';

    public static final Integer DEFAULT_RETENTION_DAYS = 30;
    public static final Integer DEFAULT_MAX_PER_FAMILY = 2000;
    public static final String DEFAULT_CRON = '0 15 2 * * ?'; // 02:15 AM daily

    public static final Integer MAX_PAYLOAD_CHARS_INLINE = 120000;

    public static final String TYPE_SCHEMA_OBJECT = 'Schema:Object';
    public static final String TYPE_SCHEMA_FIELD  = 'Schema:Field';
    public static final String TYPE_APEX_CLASS    = 'Apex:Class';
    public static final String TYPE_APEX_TRIGGER  = 'Apex:Trigger';
    public static final String TYPE_VF_PAGE       = 'VF:Page';
    public static final String TYPE_VF_COMPONENT  = 'VF:Component';
    public static final String TYPE_FLOW_DEF      = 'Flow:Definition';

    public static final String CONTENT_TEXT = 'text/plain';
    public static final String CONTENT_JSON = 'application/json';
}
